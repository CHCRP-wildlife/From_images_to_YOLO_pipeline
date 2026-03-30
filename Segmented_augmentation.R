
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

#txt_file_dir = "C:/Users/david/Documents/Train_sm/labels/train"

#Function to get the number of images per class, 
##Takes in the path to the txt files and the desired number of images per class after augmentation
get_class_table <- function(txt_file_dir, n_img_per_class, method_prop){
  
  df <- as.data.frame(list.files(txt_file_dir))
  colnames(df) <- c("file")
  
  #Get the class name
  ###Get class function comes from Main function
  df$class <- lapply(df$file, get_class) %>% unlist()
  
  
  #Count the number of occurence per class
  
  class_table <- df %>%
    group_by(class) %>%
    summarise(n = n()) %>% 
    as.data.frame() %>%
    filter(class != "classes.txt") %>%
    #Evaluate the discrepancy between the amount of images we have and the number we need
    mutate(prop_aug = n_img_per_class/n, #We need x times more pictures
           n_aug = ceiling((n_img_per_class - n)* method_prop )) #We need x additional pictures. These will be gathered by segmented augmentation
  
  return(class_table)
}

#class_table <- get_class_table(paste0(train_pic_path,"/labels/train"), 2000, method_prop = 0.5)





# List all .txt files in the folder and find those where the animal is fully visible
#By visible I mean between the x and y relative buffer
find_segmentation_file <- function(txt_file_dir, class_table, n_img_per_class, x_buffer, y_buffer, min_prop_seg, buffer_exempt, remove_if_contains, min_area = NULL){
  
  future::plan('multisession')
  
  # List all text files in the directory
  files <- list.files(txt_file_dir, full.names = TRUE)
  
  # If remove_if_contains is provided, build a regex pattern and filter out matching files.
  if (!is.null(remove_if_contains) && length(remove_if_contains) > 0) {
    pattern <- paste(remove_if_contains, collapse = "|")
    files <- files[ !grepl(pattern, basename(files)) ]
  }
  
  #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")
  
  process_file_seg <- function(file, x_buffer, y_buffer, min_area) {
    
    base_name <- tools::file_path_sans_ext(basename(file))
    
    # Read polygon data efficiently
    polygon_data <- data.table::fread(file, header = FALSE, sep = " ",fill = T)
    
    print(base_name)
    
    row = unlist(polygon_data[1,])
    
    polygon_in_buffer <- function(row, min_area) {
      # Store the class id from the first element
      class_id <- row[1]
      # Convert the remaining elements to numeric and remove NA values (from fill = TRUE)
      coords <- as.numeric(row[-1])
      valid_coords <- coords[!is.na(coords)]
      
      # Ensure there are enough valid coordinates (and an even number for complete x,y pairs)
      if (length(valid_coords) < 4 || length(valid_coords) %% 2 != 0) return(FALSE)
      
      # Convert valid coordinates into a matrix with two columns (x and y)
      coords_matrix <- matrix(valid_coords, ncol = 2, byrow = TRUE)
      
      # Compute the polygon area using the Shoelace formula
      # This wraps around by appending the first point to the end of the sequence
      x <- coords_matrix[, 1]
      y <- coords_matrix[, 2]
      
      if(!is.null(min_area)){
        area <- abs(sum(x * c(y[-1], y[1]) - y * c(x[-1], x[1]))) / 2
        
        # Reject the file if the polygon area is smaller than the given threshold
        if (area < min_area) return(FALSE)
      }
      
      # Check if all x and y coordinates are within the given buffer limits
      in_x <- all(between(x, x_buffer, 1 - x_buffer))
      in_y <- all(between(y, y_buffer, 1 - y_buffer))
      
      return(in_x && in_y)
    }
    
    # Apply the check to every row (each polygon)
    within_buffer <- apply(polygon_data, 1, polygon_in_buffer, min_area = min_area)
    
    
    # Check if the animal is fully visible
    if (!FALSE %in% within_buffer |
        get_class(file) %in% buffer_exempt
    ) {
      return(file)
    }
    
    return(NULL)
    
  }
  
  
  
  
  
  # Apply the processing function to all files in parallel
  seg_paths <- future_lapply(files, process_file_seg, x_buffer = x_buffer, y_buffer = y_buffer, min_area = min_area)
  seg_paths <- unlist(seg_paths)  # Unlist results
  
  #seg_paths <- unlist(Map(process_file_seg, file = files, 
  #                       MoreArgs = list(x_buffer = x_buffer, y_buffer = y_buffer))) %>% unname()
  seg_paths <- seg_paths[!is.null(seg_paths)]  # Remove NULLs
  
  #How many images are available for each class?
  
  seg_table <-  sapply(seg_paths,get_class) %>% 
    table()
  
  seg_table <- as.data.frame(seg_table)
  colnames(seg_table) <- c("class", "Count")       
  
  #Join the number of augmented images needed
  seg_table <- seg_table %>% left_join(class_table[,c("class", "n_aug")])
  
  #If there's no need for segmented augmentation,
  #still make sure that 10% of each class has segmented pictures
  #to avoid that segmented features are too associated to a given class.
  #Otherwise, if there's more that 10% needed, keep n_aug as is
  
  seg_table$n_aug <- ifelse(seg_table$n_aug < min_prop_seg*n_img_per_class, 
                            min_prop_seg*n_img_per_class, seg_table$n_aug)
  
  
  #Select the files for augmentation
  
  selected_files <- c()
  
  for(class in seg_table$class){
    
    #If there's enough original pictures, sample without redraw
    if(seg_table[which(seg_table$class == class), "Count"] >= 
       seg_table[which(seg_table$class == class), "n_aug"]){
      
      
      selected_files <- c(selected_files, sample(seg_paths[grepl(class, seg_paths)], size = seg_table[which(seg_table$class == class), "n_aug"], replace = F))
      
      
    }else{
      #Otherwise, sample with redraw. 
      
      selected_files <- c(selected_files, sample(seg_paths[grepl(class, seg_paths)], size = seg_table[which(seg_table$class == class), "n_aug"], replace = T))
      
      
    }
    
  }
  
  return(selected_files)
  
}
# selected_files <- find_segmentation_file(txt_file_dir = paste0(train_pic_path,"/labels/train"), #The path to the .txt files
#                                          class_table = class_table, #The class table previously generated
#                                          n_img_per_class = 20, #The desired number of images per class
#                                          x_buffer = 0.15, #To be selected for segmentation, objects must be further than x_buffer and y_buffer from the image margin
#                                          y_buffer = 0.15,
#                                          min_prop_seg = 0.1) #The minimal amount of images that are to be augmented by segmentation even if the class contains enough pictures


# #Get the empty pictures
# 
# empty <- read.csv(annotation) %>% filter(empty == "true")
# 
# #Get the path to those pictures
# {empty_path <- paste0(pic_path, "/", empty$RelativePath, "/", empty$File) 
# empty_path <- gsub("\\\\", "/", empty_path) 
# empty_path <- gsub(" ", "", empty_path)}


segmented_aug <- function(source_txt_list, empty_img_list, output_img_dir, output_lab_dir, mirror_options, angle, range_limits, 
                          obj_prop, black_band_width, print_polygon
){
  
  reticulate::use_virtualenv(virtualenv= SAM_env)
  
  dir.create(output_img_dir)
  dir.create(output_lab_dir)
  
  
  if(print_polygon == "True"){
    dir.create(paste0(dirname(output_img_dir),"/seg_aug"))
  }
  #
  get_image_from_txt <- function(txt_file, extension){
    gsub("txt", extension, gsub("labels", "images", txt_file))
  }
  
  # Loop through all .txt files and empty image paths
  
  
  #for (i in seq_along(source_txt_list)){
  seg_augment_image <- function(i){    
    source_txt <- source_txt_list[i]
    empty_img <- sample(empty_img_list, 1)  # Assuming both lists are of equal length
    
    r_angle <- sample(c(0:angle, (360-angle):360), size = 1) 
    mir <- sample(mirror_options, 1)  # Randomly select mirror option
    
    # Get the corresponding image from txt file
    source_img <- get_image_from_txt(source_txt, "jpg")
    
    base_name <- tools::file_path_sans_ext(basename(source_txt))
    output_name <- paste0(output_img_dir, "/", base_name,"_(",i, ")_seg.jpg")
    new_base_name <- basename(output_name)
    
    #Directory to print the images with polygons
    
    output_name_poly <- paste0(dirname(output_img_dir), "/seg_aug/", base_name,"_(",i, ")_seg.jpg")
    
    obj_prop <- obj_prop
    
    rx_limits_numeric <- lapply(range_limits[c(1,2)], function(x) {
      if(x == "None") "None" else as.numeric(x)
    })
    rx_limits <- paste0("[", paste(unlist(rx_limits_numeric), collapse = ", "), "]")
    
    
    ry_limits_numeric <- lapply(range_limits[c(4,3)], function(x) {
      if(x == "None") "None" else as.numeric(x)
    })
    ry_limits <- paste0("[", paste(unlist(ry_limits_numeric), collapse = ", "), "]")
    
    
    
    # x_position <- sample(seq(range_x_min, range_x_max, by = 0.05), 1)
    # y_position <- sample(seq(from =( 1 - range_y_max), to = ( 1 - range_y_min), by = 0.05), 1)
    # 
    
    py_code <- glue::glue('

import cv2
import numpy as np
from random import sample
from shapely.geometry import Polygon

print("Starting", "{output_name}")

# === PARAMETERS ===
rotate_angle = {r_angle}         # Rotation angle in degrees
mirror = "{mir}"                 # Options: "horizontal", "vertical", or None
black_band_width = int({black_band_width})
obj_prop = {obj_prop}             # Scale factor for placement
rx_limits = eval("{rx_limits}")
ry_limits = eval("{ry_limits}")

# === PATHS ===
target_image_path = "{empty_img}"
file_path = "{source_txt}"
source_image_path = "{source_img}"


# === READ IMAGE ===
src_image = cv2.imread(source_image_path)
target_image = cv2.imread(target_image_path)
if src_image is None:
    print("Original image not found:", source_image_path, "- skipping iteration.")
else:
    
    image_height, image_width = src_image.shape[:2]
    if target_image.shape[2] == 3:
        target_image = cv2.cvtColor(target_image, cv2.COLOR_BGR2BGRA)
    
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
    
    # --- Create a union mask from all polygons (only inside polygon areas are kept) ---
    union_mask = np.zeros((image_height, image_width), dtype=np.uint8)
    cv2.fillPoly(union_mask, polygons, 255)
    
        # Create union mask from polygons
    union_mask = np.zeros((image_height, image_width), dtype=np.uint8)
    cv2.fillPoly(union_mask, polygons, 255)
    #cv2.imwrite("1_debug_union_mask.jpg", union_mask)

    
    # Compute the bounding rectangle for the nonzero mask region.
    x, y, w, h = cv2.boundingRect(union_mask)
    
    # Crop the source image and union mask to that bounding box.
    cropped_src = src_image[y:y+h, x:x+w]
    cropped_mask = union_mask[y:y+h, x:x+w]
    #cv2.imwrite("2_debug_cropped_src.jpg", cropped_src)
    #cv2.imwrite("3_debug_cropped_mask.jpg", cropped_mask)
    
    # Create an RGBA image from the cropped source using the cropped mask as alpha.
    b, g, r = cv2.split(cropped_src)
    cropped_alpha = cropped_mask
    union_with_alpha = cv2.merge((b, g, r, cropped_alpha))
    #cv2.imwrite("4_debug_union_with_alpha.png", union_with_alpha)

    
    # --- Center the cropped union image in a larger canvas ---
    large_dim = int(((w**2 + h**2)**0.5) * 1.2)
    centered_union = np.zeros((large_dim, large_dim, 4), dtype=np.uint8)
    # Compute offset to center the cropped image.
    paste_offset_in_union = ((large_dim - w) // 2, (large_dim - h) // 2)
    centered_union[paste_offset_in_union[1]:paste_offset_in_union[1]+h,
                   paste_offset_in_union[0]:paste_offset_in_union[0]+w] = union_with_alpha
    #cv2.imwrite("5_debug_centered_union.png", centered_union)

    union_cropped_final = centered_union.copy()
    alpha_cropped = union_cropped_final[:, :, 3]
    
    # --- Apply rotation if needed ---
    M = None
    if rotate_angle != 0:
        center = (large_dim // 2, large_dim // 2)
        M = cv2.getRotationMatrix2D(center, rotate_angle, 1.0)
        union_cropped_final = cv2.warpAffine(union_cropped_final, M, (large_dim, large_dim),
                                             flags=cv2.INTER_NEAREST, borderMode=cv2.BORDER_CONSTANT,
                                             borderValue=(0,0,0,0))
        #cv2.imwrite("6_debug_rotated_union.png", union_cropped_final)

        alpha_cropped = cv2.warpAffine(alpha_cropped, M, (large_dim, large_dim),
                                       flags=cv2.INTER_NEAREST, borderMode=cv2.BORDER_CONSTANT,
                                       borderValue=(0,))
    
    # --- Apply mirroring if needed ---
    if mirror == "horizontal":
        union_cropped_final = cv2.flip(union_cropped_final, 1)
        alpha_cropped = cv2.flip(alpha_cropped, 1)
    elif mirror == "vertical":
        union_cropped_final = cv2.flip(union_cropped_final, 0)
        alpha_cropped = cv2.flip(alpha_cropped, 0)
    #cv2.imwrite("7_debug_transformed_union.png", union_cropped_final)

    
    # --- Remove any extra border after transformation and record final crop offset ---
# --- Remove any extra border after transformation and record final crop offset ---
    contours, _ = cv2.findContours(alpha_cropped, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if contours:
        # Select the largest contour by area
        largest_contour = max(contours, key=cv2.contourArea)
        x_crop, y_crop, w_crop, h_crop = cv2.boundingRect(largest_contour)
        
        # Ensure the bounding rectangle is within the image limits
        H, W = union_cropped_final.shape[:2]
        x_crop = max(0, x_crop)
        y_crop = max(0, y_crop)
        if x_crop + w_crop > W:
            w_crop = W - x_crop
        if y_crop + h_crop > H:
            h_crop = H - y_crop
        
        # Crop both the union image and the alpha mask using the clamped bounding rectangle
        union_cropped_final = union_cropped_final[y_crop:y_crop+h_crop, x_crop:x_crop+w_crop]
        alpha_cropped = alpha_cropped[y_crop:y_crop+h_crop, x_crop:x_crop+w_crop]
        final_crop_offset = (x_crop, y_crop)
    else:
        final_crop_offset = (0, 0)
    
    # Create a 3x3 kernel for erosion
    kernel = np.ones((3, 3), np.uint8)
    alpha_cropped = cv2.erode(alpha_cropped, kernel, iterations=1)
    h2, w2 = alpha_cropped.shape[:2]
    union_cropped_final = union_cropped_final[:h2, :w2]
    
    #cv2.imwrite("8_debug_transformed_union.png", union_cropped_final)

 

    
    # --- Determine global paste position for the union object ---
    rx_limits2 = [val * image_width if isinstance(val, (int, float)) else val for val in rx_limits]
    rx_min, rx_max = rx_limits2
    ry_limits2 = [1 - val * image_height if isinstance(val, (int, float)) else val for val in ry_limits]
    ry_limits3 = [abs(val) if isinstance(val, (int, float)) else val for val in ry_limits2]
    ry_min, ry_max = ry_limits3
    
    x1_lim = [-obj_prop * w2, rx_min]
    range_x_min = max([val for val in x1_lim if isinstance(val, (int, float))])
    x2_lim = [image_width - obj_prop * w2, rx_max]
    range_x_max = min([val for val in x2_lim if isinstance(val, (int, float))])
    y1_lim = [-obj_prop * h2, ry_min]
    range_y_min = max([val for val in y1_lim if isinstance(val, (int, float))])
    y2_lim = [image_height - obj_prop * h2, ry_max]
    range_y_max = min([val for val in y2_lim if isinstance(val, (int, float))])
    if int(min(range_x_min, range_x_max)) == int(max(range_x_min, range_x_max)):
        range_x_max += 1
    if int(min(range_y_min, range_y_max)) == int(max(range_y_min, range_y_max)):
        range_y_max += 1
    
    x_position = sample(range(int(min(range_x_min, range_x_max)), int(max(range_x_min, range_x_max))), 1)[0]
    y_position = sample(range(int(min(range_y_min, range_y_max)), int(max(range_y_min, range_y_max))), 1)[0] - (h2 // 2)
    global_paste_offset = (x_position, y_position)
    
    # --- Paste the union image onto the target ---
    x1_target = max(x_position, 0)
    y1_target = max(y_position, black_band_width)
    x2_target = min(x_position + w2, image_width)
    y2_target = min(y_position + h2, image_height - black_band_width)
    roi = target_image[y1_target:y2_target, x1_target:x2_target]

    offset_x = x1_target - x_position
    offset_y = y1_target - y_position
    effective_union = union_cropped_final[offset_y:offset_y+(y2_target-y1_target), offset_x:offset_x+(x2_target-x1_target)]
    effective_alpha = alpha_cropped[offset_y:offset_y+(y2_target-y1_target), offset_x:offset_x+(x2_target-x1_target)]
    #cv2.imwrite("9_debug_effective_union.png", effective_union)

    
    for c in range(4):
        roi[:, :, c] = np.where(effective_alpha > 0, effective_union[:, :, c], roi[:, :, c])
    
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
    
    # --- Define a function to apply the same full transformation to each original polygon ---
    def transform_point(p, origin, centering_offset, M, mirror, canvas_dim, final_crop_offset, target_offset, inner_slice_offset):
        # p: original point in source coordinates.
        # origin: (x, y) of the union bounding box.
        # centering_offset: paste_offset_in_union.
        # M: rotation matrix (or None).
        # mirror: "horizontal", "vertical", or None.
        # canvas_dim: large_dim.
        # final_crop_offset: offset from extra border removal.
        # target_offset: x1_target, y1_target
        # inner_slice_offset: offset_x, offset_y
        p1 = np.array(p) - np.array(origin)       # relative to union bbox
        p2 = p1 + np.array(centering_offset)        # centering in canvas
        if M is not None:
            p2_hom = np.array([p2[0], p2[1], 1])
            p3 = np.dot(M, p2_hom)
        else:
            p3 = p2
        if mirror == "horizontal":
            p3 = np.array([canvas_dim - p3[0], p3[1]])
        elif mirror == "vertical":
            p3 = np.array([p3[0], canvas_dim - p3[1]])
        else:
            p3 = p3
        # remove the crop you did after rotation
        p4 = p3 - np.array(final_crop_offset)
    
        # remove the extra slice you did because of clamping
        p5 = p4 - np.array(inner_slice_offset)
    
        # finally add the actual place where you pasted on the target
        p_final = p5 + np.array(target_offset)
        return p_final
    
    # --- Update individual polygon coordinates accordingly ---
    updated_yolo_lines = []
    updated_polygons = []  # for drawing
    # origin is (x, y) from the union bounding box computed earlier.
    inner_slice_offset = (offset_x, offset_y)
    target_offset = (x1_target, y1_target)
    
    for cid, poly in zip(class_ids, polygons):
        # Apply the full transformation to each point.
        transformed_poly = np.array([transform_point(p, (x, y), paste_offset_in_union,
                                                      M if rotate_angle != 0 else None, mirror,
                                                      large_dim, final_crop_offset, target_offset, inner_slice_offset)
                                     for p in poly])
        # Now clip the transformed polygon so it does not cross image limits.
        clipped_poly = clip_polygon(transformed_poly, image_width, black_band_width, image_height)
        updated_polygons.append(clipped_poly)
        norm_coords = [(pt[0] / image_width, pt[1] / image_height) for pt in clipped_poly]
        yolo_line = f"{{cid}} " + " ".join([f"{{pt[0]:.6f}} {{pt[1]:.6f}}" for pt in norm_coords])
        updated_yolo_lines.append(yolo_line)
    yolo_lines = updated_yolo_lines
    
    # --- Save the updated YOLO lines ---
    output_txt_path = "{output_lab_dir}/{base_name}_({i})_seg.txt"
    with open(output_txt_path, "w") as f:
        f.write("\\n".join(yolo_lines))
    
    cv2.imwrite("{output_name}", target_image)
    print("Created new image ", "{new_base_name}")
    
    # --- Optionally, draw polygons on the target image ---
    if {print_polygon}:
        for poly in updated_polygons:
            cv2.polylines(target_image, [np.int32(poly)], isClosed=True, color=(0, 255, 0), thickness=2)
        cv2.imwrite("{output_name_poly}", target_image)


    ')
    
    # main <- reticulate::import_main()
    # main$rx_limits <- range_limits[c(1,2)]
    # main$ry_limits <- range_limits[c(4,3)]
    # 
    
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
      seg_augment_image(i)
    }, future.seed = TRUE)
  })
  
}
# 

source_txt_list <- sample(list.files(lab_dir_train, pattern = "Red squirrel"), size = 4)

segmented_aug(source_txt_list = source_txt_list,
              empty_img_list = empty_path,
              #Where should the augmented images be stored?
              output_img_dir = img_dir_train,
              output_lab_dir = lab_dir_train,
              #How can the cropped objects be flipped? Options are "horizontal", "vertical" and "None"
              mirror_options = c("horizontal","None"),
              #What's the maximal angle at which the cropped object can be rotated?
              angle = 30,
              #Set the relative range in which the cropped objects can be pasted.
              ##Keep in mind that it's better to paste objects in realistic positions. 
              range_limits = list("None", "None", "None", 0.55), #Order is x_min, x_max, y_min, y_max. Write "None" for no limits at that position
              black_band_width = 35, #How thick is the black band above and under the image? #in pixels
              obj_prop = 0.5, #What's the minimal proportion of an object that has to be visible?
              print_polygon = "False" #Either "True" or "False"
)
# 
# # Folder containing the files
# file_paths <- list.files(file.path(train_pic_path,"labels", "test"), full.names = TRUE, pattern = "\\.txt$") # Change pattern if needed