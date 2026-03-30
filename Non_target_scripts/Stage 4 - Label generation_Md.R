

################################################################################
################################################################################


#           - - - - - STAGE 4: LABELS GENERATION - - - - -


################################################################################
################################################################################


# The MegaDetector object detector model identifies objects in the images distinguishing them in three categories (humans, animals, vehicles), and When none of them is present it tags the image as empty. 
# The model produces a result file in .json format containing the coordinates of the bounding boxes for the subjects detected, the class to which they belong and the confidence level of the predictions

# The following code extracts the results of MegaDetector, assigns to each image the numeric values associated to the species contained based on the image name and data.yaml file
# Then, the coordinates of the bounding boxes are converted in a format suitable for YOLO models. 
# With all the above information, the code produces a text file (label) for each image to store the transformed coordinates along with the species numeric value
# Finally, images in which the MegaDetector model did not find anything are removed

# Load the functions file
# source(".../Supplementary 1 - Main_functions.R")
source("Path_setup.R")
source("Species_names.R")
library(dplyr)
source(path_func)

# Define the folder in which the labels for the training images will be stored within the dataset directory
dataset_dir <- train_pic_path
lab_tr_dir <- file.path(dataset_dir, "labels", "train")

setwd(lab_tr_dir)

# #install.packages(c("jsonlite","tidyr","purrr"))
 library(jsonlite)
 library(dplyr)
 library(tidyr)
 library(purrr)
 library(stringr)

# Parse the JSON data
#json_data <- fromJSON("C:/Users/.../yolo_train.json")
json_data <- jsonlite::fromJSON(paste0(run_dir,"/yolo_train.json"))  #choose the yolo_train.json file from stage 3


#Training pictures directory
train_dir <- paste0(dataset_dir,"/images/train")

#To annote directory

manual_bbox_dir <- paste0(dataset_dir,"/images/manual")
dir.create(manual_bbox_dir)
#Copy the images which have no bbox in another folder to annotate manually 

###Extract file names of bbox-less images

bbl_list <- json_data$annotations %>% mutate(unlist = (sapply(bbox, unlist))) %>% filter(sapply(unlist, is.null)) %>% mutate(image_path = paste0(train_dir, "/", img_id)) %>% select(image_path)


# Loop through each image path and copy to the destination directory
  for (image_path in bbl_list$image_path) {
    if (file.exists(image_path)) {
      # Extract the file name from the image path
      file_name <- basename(image_path)
      
     
      # Construct the destination file path with progressive number
      destination_path <- file.path(manual_bbox_dir, file_name)
      
      # Copy the image to the destination directory
      file.copy(image_path, destination_path)
      
    #  cat("Copied:", image_path, "to", destination_path, "\n")
      
    } else {
     # cat("File not found:", image_path, "\n")
    }
  }


# Filter the dataset retaining only the images.file and the images.detections columns
json_df <- as.data.frame(json_data)
labels_df <- json_df %>%
  select(annotations.img_id,annotations.bbox) %>%
  #Keep only images with one bounding boxe
  mutate(nb_bbox = map_int(annotations.bbox, length)/4) %>%
  filter(nb_bbox == 1)

# Extract images.file and bbox attributes
#labels_extracted <- labels_df %>%
#  transmute(annotations.img_id, bbox = map(annotations.bbox, pluck, "bbox"))

# Unnest bbox to separate the list into rows
#labels_unnested <- labels_extracted %>%
#  unnest(cols = bbox)

# Separate the bbox column into four numeric columns and remove "c(" and ")"
labels_separated <- labels_df %>%
  separate(annotations.bbox, into = c("bbox_1", "bbox_2", "bbox_3", "bbox_4"), sep = ", ", convert = TRUE) %>%
  mutate(
    bbox_1 = gsub("^c\\(", "", bbox_1),
    bbox_4 = gsub("\\)$", "", bbox_4)
  )

# Convert the new columns to numeric format
labels_separated$bbox_1 <- as.numeric(labels_separated$bbox_1)
labels_separated$bbox_4 <- as.numeric(labels_separated$bbox_4)

# Create a new column based on species common names (in the same order as in the data.yaml file) 
# The code associates the name of the image with the corresponding numeric value

labels_species <- labels_separated %>%
  mutate(
    # Create a column with the species common name numerical category
    category = sapply(annotations.img_id, function(file) {
      match <- which(str_detect(file, species_com_names))
      if (length(match) > 0) match[1] - 1 else NA_integer_
    })
  )

# Reorder the columns from the labels_species dataframe
labels_def <- labels_species[, c(1,6,2:5)]

# calculate_yolo_coordinates: convert the Megadetector coordinates (in xmin, ymin, width, height)
# to yolo-compatible ones (in x_center, y_center, width, height)

# Create an empty vector to store YOLOv8-compatible coordinates
yolo_coordinates <- character(0)

# Iterate the function to calculate xcenter and ycenter for all the bounding boxes in all images
for (i in 1:nrow(labels_def)) {
  row <- labels_def[i, ]
  yolo_coord <- calculate_yolo_coordinates(row)
  yolo_coordinates <- c(yolo_coordinates, yolo_coord)
}

# Add the YOLOv8-compatible coordinates as a new column
labels_def$yolo_format <- yolo_coordinates

# Use the separate function to split x_center and y_center into separate columns
labels_def <- labels_def %>%
  separate(yolo_format, into = c("x_center", "y_center"), sep = " ")


# Split the data frame by unique image names
unique_images <- unique(labels_df$annotations.img_id)

# create_text_file: function to create the text files (labels) for each image, containing the YOLO-compatible coordinates of the bounding boxes for each subject and the numeric values associated to the species contained based on image name and data.yaml file 
# The labels are stored in the labels/train folder (working directory)

lapply(unique_images, create_text_file)


# Remove the images in which the MegaDetector model did not find anything and their corresponding labels


library(tools)

# Define the folder containing the training images in the dataset directory
dataset_dir <- train_pic_path
img_tr_dir <- file.path(dataset_dir, "images", "train")

# List all the image files in the directory
image_files <- list.files(img_tr_dir, pattern = "\\.jpg$", full.names = TRUE)

# Iterate through the image files
for (image_file in image_files) {
  # Extract the image file name (without extension)
  image_name <- tools::file_path_sans_ext(basename(image_file))
  
  # Construct the corresponding text file path
  text_file <- file.path(lab_tr_dir, paste0(image_name, ".txt"))
  
  # Check if the text file exists
  if (file.exists(text_file)) {
    # Read the content of the text file
    text_content <- readLines(text_file)
    
    # Check if the text contains "NA NA NA NA NA"   #all components (species, x_center, y_center, width, height are NA)
    if ("NA NA NA NA NA" %in% text_content) {
      # Delete the image file
      file.remove(image_file)
      
      # Delete the text file
      file.remove(text_file)
      
      cat("Deleted:", image_file, "and", text_file, "\n")
    }
  }
}


# Count the number of images remaining for each species after removing the ones in which MegaDetector did not find subjects

train_images_N <- data.frame(Species= species_com_names,
                                  Numbers=unlist(lapply(species_com_names, get_image_number, dest_dir = img_tr_dir)))

sum(train_images_N$Numbers)
