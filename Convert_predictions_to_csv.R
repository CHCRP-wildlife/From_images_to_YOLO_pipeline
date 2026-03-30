
# Load the functions file

source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)
library(reticulate)
library(stringr)
library(utils)
library(dplyr)
# Load the working environment
#### train_env_path comes from Path_setup.R
reticulate::use_python(paste0(py_venv_path,"/Scripts/python.exe"),required=T)

# Activate the working environment for YOLOv11
reticulate::use_virtualenv(py_venv_path, required = TRUE)




###################
## PYTHON FUNCTIONS
###################

py_run_string('

###CONVERT PREDICTIONS TO CSV

def find_image_path(file_path, pred_folder, inference_path):
    """
              Given a YOLO prediction .txt file path, return the matching image path.
              Assumes YOLO wrote labels under pred_folder/<subdirs>/labels/<stem>.txt
              and images live under inference_path/<subdirs>/<stem>.<ext>.
              
              file_path can be either:
                - a full path to the .txt file, or
              - a path relative to pred_folder.
              """

    # If we only got a relative name, anchor it under pred_folder
    if not os.path.isabs(file_path):
        file_path = os.path.join(pred_folder, file_path)

    # Relative path from the prediction root
    rel = os.path.relpath(file_path, pred_folder)  # e.g. "loc_01/labels/img_0001.txt"
    parts = rel.split(os.sep)

 
            # Remove the literal "labels" folder wherever it appears
    parts_no_yolo = [p for p in parts if p != "labels"]
    parts_no_yolo = [p for p in parts_no_yolo if p != "track"]

    # Path to the image *stem* under inference_path (no extension yet)
    stem_path = os.path.join(inference_path, *parts_no_yolo)
    stem_path = os.path.splitext(stem_path)[0]  # drop ".txt"

    img_dir = os.path.dirname(stem_path)
    img_stem = os.path.basename(stem_path)

    try:
        for fname in os.listdir(img_dir):
            full = os.path.join(img_dir, fname)
            if os.path.isfile(full) and os.path.splitext(fname)[0] == img_stem:
                return full  # e.g. ".../RCNX0001.JPG"
    except FileNotFoundError:
        return None

    return None


def polygon_properties(coords):
    # Sassurer que le nombre de coordonnées est pair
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

def compute_mean_intensity(image_path, coords, debug=False):
    try:
        with Image.open(image_path) as img:
            # Convert image to greyscale
            img = img.convert("L")
            mask = Image.new("L", img.size, 0)
            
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
            
            if mask_np.sum() == 0:
                if debug:
                    print("Mask is empty. Check the polygon coordinates.")
                return None
            
            # Compute the mean intensity only for pixels within the polygon
            mean_intensity = img_np[mask_np == 255].mean()/255
            
            return mean_intensity
    except Exception as e:
        if debug:
            print("Error during computation:", e)
        return None


def adjust_coords(coords, width, height):
    """
              Converts relative coordinates into absolute values using the provided width and height.
              """
    adjusted = []
    for i, c in enumerate(coords):
        if i % 2 == 0:
            adjusted.append(c * width)
        else:
            adjusted.append(c * height)
    return adjusted

def get_image_metadata(image_path):
    """
              Extracts metadata (time, width, height) from the image using its EXIF data.
              """
    #meta_time = ""
    width = 0
    height = 0
    try:
        with open(image_path, "rb") as f:
            tags = exifread.process_file(f, details=False)
        #meta_time = str(tags.get("EXIF DateTimeOriginal", ""))
        if "EXIF ExifImageWidth" in tags:
            width = int(str(tags["EXIF ExifImageWidth"]))
        if "EXIF ExifImageLength" in tags:
            height = int(str(tags["EXIF ExifImageLength"]))
    except Exception as e:
        # In case of an error (e.g. file not found or no EXIF data), leave metadata as default.
        pass
    return width, height

def convert_yolov11_predictions_to_csv(file_list, output_csv, inference_path, class_mapping, compute_intensity):
    """
              Processes each prediction text file, extracts prediction details, computes polygon properties,
              retrieves image metadata, and compiles the results into a CSV file.
              """
    data = []
    for file_path in file_list:
        # Derive photo_name from the file name (without extension)
        #photo_name = os.path.basename(file_path).replace(".txt", "")
        # Search for the full path of the image containing photo_name
        #image_path = find_image_path(file_path=file_path, pred_folder=pred_folder , inference_path=inference_path)
        image_path = find_image_path(
        file_path=file_path,
        pred_folder=pred_path,
        inference_path=inference_path
        )
        if image_path is not None:
            photo_id = os.path.relpath(image_path, inference_path).replace("\\n", "/")
            photo_name = os.path.basename(image_path)
        else:
            photo_id = os.path.splitext(os.path.basename(file_path))[0]
            photo_name = os.path.basename(file_path).replace(".txt", "")
        width, height = 0, 0
        if image_path is not None:
            width, height = get_image_metadata(image_path)
        with open(file_path, "r") as f:
            lines = f.readlines()
        for line in lines:
            parts = line.strip().split()
            if len(parts) < 4:
                continue
            # Get the prediction class code as a string
            pred_class = parts[0]
            # Replace numeric code with class name if available in the mapping
            if pred_class in class_mapping:
                pred_class = class_mapping[pred_class]
            try:
                # Convert the rest of the values to float
                values = [float(x) for x in parts[1:]]
            except ValueError:
                continue
            # The last value is the detection confidence
            confidence = values[-2]
            object_id = values[-1]
            # All remaining values represent the coordinates
            rel_coords = values[:-2]
            
            # Adjust coordinates if image dimensions are available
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
                if image_path is not None and compute_intensity:
                    mean_intensity = compute_mean_intensity(image_path, coords)
                else:
                    mean_intensity = None
            data.append({
                "photo_id": photo_id, # unique relative path
                "photo_name":photo_name, # basename only
                "image_path": image_path, # full path, if needed
                "class": pred_class,
                "object_id": object_id,
                "confidence": confidence,
                "area": area,
                "centroid": centroid,
                "x_min": x_min,
                "x_max": x_max,
                "y_min": y_min,
                "y_max": y_max,
                "mean_intensity": mean_intensity,
                "coordinates": coords,  # confidence has been removed from here
                "img_width":width,
                "img_height":height
                
            })
    df = pd.DataFrame(data)
    df.to_csv(output_csv, index=False)
    print(f"CSV file saved to {output_csv}")

def pred_to_csv(labels, save_path, inference_path, class_com_names, compute_intensity=False):
    """
              Main function to convert YOLOv11 prediction text files to a CSV file.
              
              Parameters:
                labels: List of file paths for prediction text files.
              save_path: Path where the output CSV will be saved.
              inference_path: Root folder where the original images are stored.
              class_com_names: Either a list of class names or a dictionary mapping (will convert keys to strings).
              """
    # Convert class_com_names into a mapping with string keys.
    if isinstance(class_com_names, list):
        class_mapping = {str(i): name for i, name in enumerate(class_com_names)}
    elif isinstance(class_com_names, dict):
        class_mapping = {str(k): v for k, v in class_com_names.items()}
    else:
        raise ValueError("class_com_names must be a list or a dictionary.")
    
    convert_yolov11_predictions_to_csv(labels, save_path, inference_path, class_mapping, compute_intensity)
    
')


py_run_string(glue::glue("

from shapely.geometry import Polygon #type: ignore
import os

import yaml #type: ignore

import shutil

import numpy as np #type: ignore
from PIL import Image, ImageDraw #type: ignore

import pandas as pd #type: ignore
from shapely.geometry import Polygon #type: ignore
import exifread # type: ignore
import glob

import os
pred_path ='C:/Users/david/Documents/Train_minimal/Model_predictions'
labels = glob.glob(os.path.join(pred_path, '**', '*.txt'), recursive=True)
              
              
              "))



py$pred_to_csv(labels = py$labels, 
               save_path = file.path(pred_path, "output_predictions.csv"),
               inference_path = raw_pic_path, class_com_names = class_com_names,
               compute_intensity='False')
