
source("Path_setup.R")
source("Training_parameters.R")
source(path_func)

library(reticulate)
library(dplyr)
library(data.table)
library(future.apply)
library(glue)
library(tools)
library(parallel)
library(progressr)
##Find files for flipping augmentation

# txt_file_dir = lab_dir_train #The path to the .txt files
# class_table = class_table_train #The class table previously generated
# n_img_per_class = n_img_per_class #The desired number of images per class
# min_prop_flip = 0.01
# #Vector of classes for which the limits to pasting do not apply
# remove_if_contains = "Background"




reticulate::use_virtualenv(virtualenv= py_venv_path)



flipping_aug <- function(source_txt_list, output_img_dir, output_lab_dir, mirror_options, print_polygon = "False"){
  
  reticulate::use_virtualenv(virtualenv= py_venv_path)
  
  dir.create(output_img_dir)
  dir.create(output_lab_dir)
  
  if(print_polygon == "True"){
    dir.create(paste0(dirname(output_img_dir), "/flip_aug"))
    
  }
  
  #
  get_image_from_txt <- function(txt_file, extension){
    gsub("txt", extension, gsub("labels", "images", txt_file))
  }
  
  # Loop through all .txt file paths
  #  for (i in seq_along(source_txt_list)){
  
  flip_aug_fun = function(i){
    
    source_txt <- source_txt_list[i]
    
    mir <- sample(size = 1, mirror_options)  # Select mirror option
    
    # Get the corresponding image from txt file
    source_img <- get_image_from_txt(source_txt, "jpg")
    
    #Abreviation of mirroring option
    mir_short <- substr(mir, 1,2)
    
    base_name <- tools::file_path_sans_ext(basename(source_txt))
    output_name <- paste0(output_img_dir, "/", base_name,"_(",i, ")_",mir_short,"!!!.jpg")
    new_base_name <- basename(output_name)
    
    output_name_poly <- paste0(dirname(output_img_dir), "/flip_aug/", base_name,"_(",i, ")_",mir_short,"!!!.jpg")
    
    
    
    py_code = glue::glue('

import cv2
import numpy as np

    # === PARAMETERS ===
rotate_angle = 0    
mirror = "{mir}"     # Options: "horizontal", "vertical", or None

      # === PATHS ===
source_image_path = "{source_img}"
file_path = "{source_txt}"

      # === READ IMAGE ===
src_image = cv2.imread(source_image_path)
if src_image is None:
    print("Original image not found:", source_image_path, "- skipping iteration.")
else:
    image_height, image_width = src_image.shape[:2]
    
    
          # === MIRROR (FLIP) ===
    if mirror == "horizontal":
        flip_src_image = cv2.flip(src_image, 1)
    
    elif mirror == "vertical":
        flip_src_image = cv2.flip(src_image, 0)
    
    
    # === TRACK AND SAVE TRANSFORMED POLYGON ===
    
          # Read polygon coordinates
    with open(file_path, "r") as file:
        lines = file.read().strip().splitlines()
    
    polygons = []
    yolo_lines = []  # This will store YOLO-formatted strings for each polygon
    
    for line in lines:
        parts = line.split()
        class_id = parts[0]
        coords = parts[1:]
        poly = np.array([
             [float(coords[i]) * image_width, float(coords[i+1]) * image_height]
             for i in range(0, len(coords), 2)
        ], dtype=np.int32)
        polygons.append(poly)
    
    # Process each polygon separately and write them to a .txt file 
    # Process each polygon separately and write them to a .txt file 
    for idx, polygon in enumerate(polygons):
        # Skip empty polygons (if no points are present)
        if polygon.size == 0:
            continue
    
        # Tight crop around the polygon: compute the bounding rectangle for the current polygon.
        x, y, w, h = cv2.boundingRect(polygon)
        
        # === MIRROR (FLIP) CROP ===
        if mirror == "horizontal":
            # Create a copy of the polygon and adjust the x-coordinates: flip horizontally.
            transformed_polygon = polygon.copy()
            transformed_polygon[:, 0] = image_width - polygon[:, 0]
        elif mirror == "vertical":
            # Create a copy of the polygon and adjust the y-coordinates: flip vertically.
            transformed_polygon = polygon.copy()
            transformed_polygon[:, 1] = image_height - polygon[:, 1]
        else:
            # If no mirroring, keep the polygon unchanged.
            transformed_polygon = polygon
    
        # Compute normalized coordinates for the transformed polygon.
        normalized_coords = [
             (x_coord / image_width, y_coord / image_height)
             for x_coord, y_coord in transformed_polygon
        ]
        
        # Create one YOLO-formatted line: class id followed by normalized coordinates.
        yolo_line = f"{{class_id}} " + " ".join([f"{{pt[0]:.6f}} {{pt[1]:.6f}}" for pt in normalized_coords])
        yolo_lines.append(yolo_line)
        
        if {print_polygon}:
            # Draw the transformed polygon on the flipped image.
            cv2.polylines(flip_src_image, [np.int32(transformed_polygon)], isClosed=True, color=(0, 255, 0), thickness=2)
            cv2.imwrite("{output_name_poly}", flip_src_image)

    
     #=== SAVE FINAL LABELS ===
    # Write all YOLO lines (one per polygon) into the output text file
    output_txt_path = "{output_lab_dir}/{base_name}_({i})_{mir_short}!!!.txt"
    with open(output_txt_path, "w") as f:
        f.write("\\n".join(yolo_lines))
    
    cv2.imwrite("{output_name}", flip_src_image)
    
    print("Created new image", "{new_base_name}")
    
    
    # === END OF AUGMENTATION ===
    
    

    ')
    
    
    # Run the Python code for this image
    reticulate::py_run_string(py_code)
    
    # Return output name for logging
    return(output_name)
    
  }
  
  # Set up future plan (e.g., multisession using all cores)
  future::plan(multisession, workers = parallel::detectCores()-1)
  
  # Use progressr to track progress
  handlers("handler_progress")  # or choose your preferred handler
  
  results <- with_progress({
    p <- progressor(along = source_txt_list)
    future_lapply(seq_along(source_txt_list), function(i) {
      # Print the name of the image being processed via the progressor
      base_name <- file_path_sans_ext(basename(source_txt_list[i]))
      p(message = sprintf("Processing %s", base_name))
      flip_aug_fun(i)
    }, future.seed = TRUE)
  })
  
}
