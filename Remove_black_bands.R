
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




cut_black_bands <- function(source_txt_list, black_band_width, print_polygon
){
  
  reticulate::use_virtualenv(virtualenv= py_venv_path)
  py_config()
  # 
  # dir.create(output_img_dir)
  # dir.create(output_lab_dir)
  
  
  get_image_from_txt <- function(txt_file, extension){
    gsub("txt", extension, gsub("labels", "images", txt_file))
  }
  
  output_img_dir <- dirname(gsub("labels", "images", source_txt_list) )[1]
  
  output_img_dir <- file.path(dirname(output_img_dir), "cut_band")
  
  dir.create(output_img_dir, recursive = TRUE, showWarnings = FALSE)
  

  
  cut_bands <- function(i){    
    source_txt <- source_txt_list[i]
    source_img <- get_image_from_txt(source_txt, "jpg")
    base_name <- tools::file_path_sans_ext(basename(source_txt))
    output_name_poly <- file.path(output_img_dir, paste0(base_name, ".jpg"))
    
    

# 
#     rx_limits_numeric <- lapply(range_limits[c(1,2)], function(x) {
#       if(x == "None") "None" else as.numeric(x)
#     })
#     rx_limits <- paste0("[", paste(unlist(rx_limits_numeric), collapse = ", "), "]")
#     
#     
#     ry_limits_numeric <- lapply(range_limits[c(4,3)], function(x) {
#       if(x == "None") "None" else as.numeric(x)
#     })
#     ry_limits <- paste0("[", paste(unlist(ry_limits_numeric), collapse = ", "), "]")
#     
#     
    
    # x_position <- sample(seq(range_x_min, range_x_max, by = 0.05), 1)
    # y_position <- sample(seq(from =( 1 - range_y_max), to = ( 1 - range_y_min), by = 0.05), 1)
    # 
    
    py_code <- glue::glue('

import cv2
import numpy as np
from random import sample
from shapely.geometry import Polygon

print("Starting", "{base_name}")

# === PARAMETERS ===
black_band_width = int({black_band_width})


# === PATHS ===
file_path = "{source_txt}"
source_image_path = "{source_img}"


# === READ IMAGE ===
src_image = cv2.imread(source_image_path)
if src_image is None:
    print("Original image not found:", source_image_path, "- skipping iteration.")
else:
    
    image_height, image_width = src_image.shape[:2]
   
# === READ POLYGON COORDINATES FROM FILE ===
with open(file_path, "r") as file:
    lines = file.read().strip().splitlines()

# Parse all polygons (absolute pixel coordinates) and record class IDs.
polygons = []   # List of numpy arrays for each polygon.
class_ids = []  # List of corresponding class ids.
for line in lines:
    parts = line.split()
    class_ids.append(parts[0])
    coords = list(map(float, parts[1:]))
    poly = np.array([[coords[i] * image_width, coords[i+1] * image_height]
                     for i in range(0, len(coords), 2)], dtype=np.int32)
    polygons.append(poly)
    
# --- Define a function to clip a polygon to the image borders ---
def clip_polygon(poly, image_width, black_band_width, image_height):
    img_x_min, img_x_max = 0, image_width
    img_y_min, img_y_max = black_band_width, image_height - black_band_width
    image_pol = Polygon([
        (img_x_min, img_y_min),
        (img_x_max, img_y_min),
        (img_x_max, img_y_max),
        (img_x_min, img_y_max)
    ])
    # Fix the polygon if invalid.
    object_pol = Polygon(poly)
    if not object_pol.is_valid:
        object_pol = object_pol.buffer(0)
    try:
        intersection = object_pol.intersection(image_pol)
    except Exception as e:
        object_pol = object_pol.buffer(0)
        intersection = object_pol.intersection(image_pol)
    if intersection.is_empty:
        print("No intersection found. Returning original polygon.")
        poly_out = np.array(object_pol.exterior.coords, dtype=np.int32)
    else:
        if intersection.geom_type == "Polygon":
            largest_poly = intersection
        elif intersection.geom_type in ["MultiPolygon", "GeometryCollection"]:
            polys = [geom for geom in intersection.geoms if geom.geom_type == "Polygon"]
            if polys:
                largest_poly = max(polys, key=lambda p: p.area)
            else:
                print("No polygon components found in the intersection. Using original polygon.")
                poly_out = np.array(object_pol.exterior.coords, dtype=np.int32)
                return poly_out
        poly_out = np.array(largest_poly.exterior.coords[:-1], dtype=np.int32)
    mask = ((poly_out[:, 0] >= 0) & (poly_out[:, 0] <= image_width) &
            (poly_out[:, 1] >= black_band_width) & (poly_out[:, 1] <= (image_height - black_band_width)))
    poly_out = poly_out[mask]
    return poly_out

    
# --- Update individual polygon coordinates accordingly ---
updated_yolo_lines = []
updated_polygons = []  # for drawing
for cid, poly in zip(class_ids, polygons):

       # Now clip the transformed polygon so it does not cross image limits.
    clipped_poly = clip_polygon(poly, image_width, black_band_width, image_height)
    updated_polygons.append(clipped_poly)
    norm_coords = [(pt[0] / image_width, pt[1] / image_height) for pt in clipped_poly]
    yolo_line = f"{{cid}} " + " ".join([f"{{pt[0]:.6f}} {{pt[1]:.6f}}" for pt in norm_coords])
    updated_yolo_lines.append(yolo_line)
yolo_lines = updated_yolo_lines

# --- Save the updated YOLO lines ---
output_txt_path = file_path
with open(output_txt_path, "w") as f:
    f.write("\\n".join(yolo_lines))
    
# --- Optionally, draw polygons on the target image ---
if {print_polygon}:
    for poly in polygons:
        cv2.polylines(src_image, [np.int32(poly)], isClosed=True, color=(0, 255, 0), thickness=2)
    cv2.imwrite("{output_name_poly}", src_image)



    ')
    
    # main <- reticulate::import_main()
    # main$rx_limits <- range_limits[c(1,2)]
    # main$ry_limits <- range_limits[c(4,3)]
    # 
    
    # Run the Python code for this image
    
    reticulate::py_run_string(py_code)
    
    # Return output name for logging
    return(base_name)
    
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
      cut_bands(i)
    }, future.seed = TRUE)
  })
  
}
