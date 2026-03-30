################################################################################
################################################################################


#      - - - - - STAGES X: FROM PICTURES TO .CSV - - - - -


################################################################################
################################################################################

# Load the functions file
# source(".../Supplementary 1 - Main_functions.R")
library(here)
setwd(here())
source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)
library(reticulate)
library(stringr)
library(utils)
library(dplyr)
library(exifr)
# Load the working environment
#### train_env_path comes from Path_setup.R
reticulate::use_python(paste0(train_env_path,"/Scripts/python.exe"),required=T)

# Activate the working environment for YOLOv11
reticulate::use_virtualenv(train_env_path, required = TRUE)


#Get the directory that contains the model
yolov11_dir <- run_dir

#Set the directory to store prediction results
dir.create(pred_path)

#Name of the prediction subfolder
sub_name = "test"


py_run_string(paste("import os; os.chdir('", yolov11_dir, "')", sep = ""))
# Use reticulate to set the environment variable
py_run_string(sprintf("import os; os.environ['KMP_DUPLICATE_LIB_OK'] = 'TRUE'"))


# Specify the directory in which the inference images are stored 
inference_path <- "C:/Users/david/Documents/GitHub/Doctorat/camera_trap_workflow-main/camera_trap_workflow-main/data/images_renamed_myproject/bylot_zoo/CamZoo2"
# Use list.dirs() to list the sub-folders (recursive = TRUE)
subfolder_inf_names <- list.dirs(inference_path, full.names = FALSE, recursive = TRUE)
subfolder_inf_names <- subfolder_inf_names[-1] #remove the first name (usually empty value)

command_pred <- list()


#Find latest training
train <- list.files(paste0(yolov11_dir,"/runs/segment"))  

train2 <- train[(stringr::str_detect(train, "train"))]

#Remove previous predictions
unlink(paste0(pred_path,"/", sub_name), recursive = T)


# Iterate through sub-folder names and create corresponding 'yolo predict' commands

for (subfolder in subfolder_inf_names) {
  command <- paste(
    "yolo predict",
    glue::glue("model={run_dir}/runs/segment/{train2[length(train2)]}/weights/best.pt"),     # this argument defines the path to the model to use for inference
    paste0("source=", inference_path,"/", subfolder), # this argument defines the directory and sub-folders containing the images
    "device=0",                      # For non-NVIDIA users working on CPU, use device=cpu
    "conf=0.2",                      # confidence threshold for detection (confidence threshold to accept a classification)
    "save=True",                     # whether or not to save a copy of the picture with the bounding boxes
    "save_txt=True",                 # whether or not to save the results of the process in a text file
    "save_conf=True",                # whether or not to save the confidence level of the model guesses
    "imgsz=1280",                    # image size for the inference task should match the image size for the trained model
#    "agnostic_nms=True",
#    "visualize = True",
#    "show = True",
    paste0("project=", pred_path,"/", sub_name),
    #"name={sub_name}",
    paste0("name=",subfolder),
    "classes = [0,1]",
    sep = " "
  )
  
  # Replace backslashes with forward slashes in the source argument
  command <- gsub("\\\\", "/", command)
  
  command_pred <- c(command_pred, list(command))
}

# Print the list of 'yolo predict' commands (should have forward slashes)
print(command_pred)


# Process the images with the custom model

for (i in 1:length(command_pred)){
  system(command_pred[[i]])
}


#Get the labels
all_files <- list.files(pred_path, recursive = T, full.names = T)
all_labels <- all_files[grepl(".txt", all_files)] 


pred_to_csv <- function(labels, save_path, inference_path, class_com_names) {
  # Name the classes so that the first class corresponds to code "0"
  names(class_com_names) <- as.character(0:(length(class_com_names)-1))
  
  # Create a string representing a Python dictionary from the named vector
  class_dict_str <- paste0("{", paste0("'", names(class_com_names), "': '", class_com_names, "'", collapse = ", "), "}")
  
  # Transformation du vecteur de chemins en une chaîne représentant une liste Python
  labels_str <- paste0("['", paste(labels, collapse = "', '"), "']")
  
  code <- glue::glue("
import os
import pandas as pd
from shapely.geometry import Polygon
import exifread
from PIL import Image, ImageDraw
import matplotlib.pyplot as plt
import numpy as np


# Mapping from numeric class codes (as strings) to class names
class_mapping = {class_dict_str}

def find_image_path(photo_name, inference_path):
    # Recherche récursive dans inference_path d'un fichier dont le nom contient photo_name
    for root, dirs, files in os.walk(inference_path):
        for f in files:
            if photo_name in f:
                return os.path.join(root, f)
    return None

def polygon_properties(coords):
    # S'assurer que le nombre de coordonnées est pair
    if len(coords) % 2 != 0:
        coords = coords[:-1]
    points = [(coords[i], coords[i+1]) for i in range(0, len(coords), 2)]
    # Fermer le polygone si nécessaire
    if points[0] != points[-1]:
        points.append(points[0])
    poly = Polygon(points)
    area = poly.area
    centroid = (poly.centroid.x, poly.centroid.y)
    y_min = max([p[1] for p in points])
    y_max = min([p[1] for p in points])
    x_min = min([p[0] for p in points])
    x_max = max([p[0] for p in points])
    return area, centroid, x_min, x_max, y_min, y_max
    

import numpy as np
from PIL import Image, ImageDraw
import matplotlib.pyplot as plt


import numpy as np
from PIL import Image, ImageDraw
import matplotlib.pyplot as plt

def compute_mean_intensity(image_path, coords, debug=False):
    try:
        with Image.open(image_path) as img:
            # Convert image to greyscale
            img = img.convert('L')
            mask = Image.new('L', img.size, 0)
            
            # Convert flat coords into integer coordinate pairs
            int_coords = [(int(x), int(y)) for x, y in zip(coords[0::2], coords[1::2])]
            if int_coords[0] != int_coords[-1]:
                int_coords.append(int_coords[0])
            
            # Draw the polygon on the mask
            draw = ImageDraw.Draw(mask)
            draw.polygon(int_coords, fill=255)
            
            # Convert images to numpy arrays
            mask_np = np.array(mask)
            img_np = np.array(img)
            
            if debug:
                # Display the original greyscale image
                plt.figure()
                plt.imshow(img_np, cmap='gray')
                plt.title('Greyscale Image')
                plt.axis('off')
                plt.show()
                
                # Display the mask
                plt.figure()
                plt.imshow(mask_np, cmap='gray')
                plt.title('Mask')
                plt.axis('off')
                plt.show()
                
                # Display the combined image (mask applied to the image)
                combined_image = img_np * (mask_np / 255)
                plt.figure()
                plt.imshow(combined_image, cmap='gray')
                plt.title('Combined Image (Mask Applied)')
                plt.axis('off')
                plt.show()
            
            if mask_np.sum() == 0:
                if debug:
                    print('Mask is empty. Check the polygon coordinates.')
                return None
            
            # Compute the mean intensity only for pixels within the polygon
            mean_intensity = img_np[mask_np == 255].mean()/255
            
            if debug:
                print('Mean intensity:', mean_intensity)
                
                # Display the original image with the mean intensity value overlaid
                plt.figure()
                plt.imshow(img_np, cmap='gray')
                plt.title('Image with Mean Intensity')
                plt.text(10, 20, f'Mean Intensity: {{mean_intensity:.2f}}', 
                         color='red', fontsize=12, 
                         bbox=dict(facecolor='white', alpha=0.7))
                plt.axis('off')
                plt.show()
            
            return mean_intensity
    except Exception as e:
        if debug:
            print('Error during computation:', e)
        return None




def adjust_coords(coords, width, height):
    # Convertir des coordonnées relatives en coordonnées absolues selon width et height
    adjusted = []
    for i, c in enumerate(coords):
        if i % 2 == 0:
            adjusted.append(c * width)
        else:
            adjusted.append(c * height)
    return adjusted

def get_image_metadata(image_path):
    time = ''
    width = 0
    height = 0
    try:
        with open(image_path, 'rb') as f:
            tags = exifread.process_file(f, details=False)
        time = str(tags.get('EXIF DateTimeOriginal', ''))
        if 'EXIF ExifImageWidth' in tags:
            width = int(str(tags['EXIF ExifImageWidth']))
        if 'EXIF ExifImageLength' in tags:
            height = int(str(tags['EXIF ExifImageLength']))
    except Exception as e:
        pass
    return time, width, height

def convert_yolov11_predictions_to_csv(file_list, output_csv, inference_path):
    data = []
    for file_path in file_list:
        # photo_name est dérivé du nom du fichier .txt (sans extension)
        photo_name = file_path.split('/')[-1].replace('.txt', '')
        # Recherche du chemin complet de l'image contenant photo_name
        image_path = find_image_path(photo_name, inference_path)
        meta_time, width, height = '', 0, 0
        if image_path is not None:
            meta_time, width, height = get_image_metadata(image_path)
        with open(file_path, 'r') as f:
            lines = f.readlines()
        for line in lines:
            parts = line.strip().split()
            if len(parts) < 2:
                continue
            # pred_class is the numeric class code as a string
            pred_class = parts[0]
            # Replace numeric code with class name if found in the mapping
            if pred_class in class_mapping:
                pred_class = class_mapping[pred_class]
            try:
                rel_coords = [float(x) for x in parts[1:]]
            except ValueError:
                continue
            # Ajustement des coordonnées selon la largeur et la hauteur extraites des métadonnées
            if width > 0 and height > 0:
                coords = adjust_coords(rel_coords, width, height)
            else:
                coords = rel_coords
            if len(coords) < 6:
                area = 0.0
                centroid = (0.0, 0.0)
                x_min = 0.0
                x_max = 0.0
                y_min = 0.0
                y_max = 0.0
                mean_intensity = None
            else:
                area, centroid, x_min, x_max, y_min, y_max = polygon_properties(coords)
                if image_path is not None:
                    mean_intensity = compute_mean_intensity(image_path, coords)
                else:
                    mean_intensity = None
            data.append({{
                'photo_id': photo_name,
                'class': pred_class,
                'time': meta_time,
                'area': area,
                'centroid': centroid,
                'x_min': x_min,
                'x_max': x_max,
                'y_min': y_min,
                'y_max': y_max,
                'mean_intensity': mean_intensity,
                'coordinates': coords,
            }})
    df = pd.DataFrame(data)
    df.to_csv(output_csv, index=False)

file_list = {labels_str}
output_csv = '{save_path}'
inference_path = '{inference_path}'

convert_yolov11_predictions_to_csv(file_list, output_csv, inference_path)
")
  
  reticulate::py_run_string(code)
}



new_file <- file.path(pred_path, "test_pred.csv")

pred_to_csv(all_labels, new_file, inference_path = inference_path, class_com_names = class_com_names)


df <- read.csv(new_file, stringsAsFactors = FALSE)


#Get the metadata from all pictures and join to the df

all_pics = list.files(inference_path, recursive = T, full.names = T)
  
file_names_lower <- sub("\\.JPG$", ".jpg", all_pics)

all_pics = file_names_lower[grepl(".jpg", file_names_lower)]

exif_data = read_exif(all_pics, tags = c("AmbientTemperature", "BatteryVoltage", "Sequence", "TriggerMode", "UserLabel"))

exif_data$photo_id = tools::file_path_sans_ext(basename(exif_data$SourceFile))

df2 <- left_join(exif_data, df) %>% 
          mutate(location = sapply(strsplit(photo_id, "_"), `[`, 1)) 

write.csv(df2, file.path(pred_path, "Image_Data.csv"))


