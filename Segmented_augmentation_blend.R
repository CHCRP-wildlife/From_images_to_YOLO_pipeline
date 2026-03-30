
source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)

library(reticulate)
library(dplyr)
library(data.table)
library(future.apply)
library(glue)
library(tools)
library(parallel)
library(progressr)

#txt_file_dir = file.path(train_pic_path, "labels", "train")

# txt_file_dir = lab_dir_train #The path to the .txt files
#                        class_table = class_table_train #The class table previously generated
#                        n_img_per_class = n_img_per_class #The desired number of images per class
#                        x_buffer = 0.15 #To be selected for segmentation, objects must be further than x_buffer and y_buffer from the image margin
#                        y_buffer = 0.15
#                        min_prop_seg = min_prop_seg#The minimal amount of images that are to be augmented by segmentation even if the class contains enough pictures
#                        #Vector of classes for which the limits to pasting do not apply
#                        buffer_exempt = c("Chipmunk", "Fisher", "Marten", "Squirrel", "Flying squirrel", "Nest", "Mink")
#                        remove_if_contains = "Background"
#                        min_area = 0.0035
# metadata_csv = metadata_csv


#Function to get the number of images per class, 
##Takes in the path to the txt files and the desired number of images per class after augmentation

polygon_in_buffer <- function(row, min_area, x_buffer, y_buffer) {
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

get_ids <- function(row, class_names){
  class_names[row[1]]
  
}

process_file_seg <- function(file, x_buffer, y_buffer, min_area, class_names, buffer_exempt) {
  
  base_name <- tools::file_path_sans_ext(basename(file))
  
  # Read polygon data efficiently
  polygon_data <- data.table::fread(file, header = FALSE, sep = " ",fill = T)
 
  print(base_name)
  
  row = unlist(polygon_data[1,])

  #Skip if the image is empty (no polygon data)
  
  if(!is.null(row)){
  
  class_ids <- apply(polygon_data, 1, get_ids, class_names) 
  
  # Store the class id from the first element
  
  # Apply the check to every row (each polygon)
  within_buffer <- apply(polygon_data, 1, polygon_in_buffer, min_area = min_area, 
                         x_buffer = x_buffer, y_buffer = y_buffer)
  
  
  # Check if the animal is fully visible
  if (!FALSE %in% within_buffer |
      any(class_ids %in% buffer_exempt)
  ) {
    return(file)
  }
}
  return(NULL)
  
}

    
    
#class_table <- get_class_table(paste0(train_pic_path,"/labels/train"), 2000, method_prop = 0.5)





# List all .txt files in the folder and find those where the animal is fully visible
#By visible I mean between the x and y relative buffer
  
  find_segmentation_file <- function(txt_file_dir = NULL, class_table, n_img_per_class, x_buffer, y_buffer, min_prop_seg, buffer_exempt, remove_if_contains, min_area = NULL, resample = FALSE,
                                     metadata_csv_path = NULL, meta_data = NULL
                                     ){
    
    future::plan('multisession')
    
    # List all text files in the directory
    files <- list.files(txt_file_dir, full.names = TRUE)
    
    if(is.null(meta_data)){
      meta_data <- read.csv(metadata_csv_path)
    }
    
    # If remove_if_contains is provided, build a regex pattern and filter out matching files.
    if (!is.null(remove_if_contains) && length(remove_if_contains) > 0) {
      pattern <- paste(remove_if_contains, collapse = "|")
      files <- files[ !grepl(pattern, basename(files)) ]
    }
    
    #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")
    
   
    # Apply the processing function to all files in parallel
    seg_paths <- future_lapply(files, process_file_seg, x_buffer = x_buffer, 
                               y_buffer = y_buffer, min_area = min_area, 
                               class_names= class_table$class, 
                               buffer_exempt = buffer_exempt)
    seg_paths <- unlist(seg_paths)  # Unlist results
    
    #seg_paths <- unlist(Map(process_file_seg, file = files, 
    #                       MoreArgs = list(x_buffer = x_buffer, y_buffer = y_buffer))) %>% unname()
    seg_paths <- seg_paths[!is.null(seg_paths)]  # Remove NULLs
    
    #How many images are available for each class?
    
    # seg_table <-  sapply(seg_paths,get_class) %>% 
    #   table()
    
    seg_table <- get_class_table_metadata(file_list = seg_paths, meta_data = meta_data) %>% select(class, n)
    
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
    selected_files <- sample_multiclass(seg_paths,class_names = seg_table$class,
                                        need_vector = seg_table$n_aug, resample = TRUE, 
                                        meta_data = meta_data)
    
    return(selected_files)
  }


# #Get the empty pictures
# 
# empty <- read.csv(annotation) %>% filter(empty == "true")
# 
# #Get the path to those pictures
# {empty_path <- paste0(pic_path, "/", empty$RelativePath, "/", empty$File) 
# empty_path <- gsub("\\\\", "/", empty_path) 
# empty_path <- gsub(" ", "", empty_path)}
#IS THE SOURCE IMAGE COLORED OR BLACK AND WHITE?
  # one-time helper you can keep in your script:
  init_is_grayscale_py <- function() {
    # activate env BEFORE importing anything python
    reticulate::use_virtualenv(py_venv_path, required = TRUE)
    
    main <- reticulate::import_main()
    if (!reticulate::py_has_attr(main, "is_grayscale_in_center")) {py_run_string("
from PIL import Image, ImageStat, ImageChops, ImageOps

def is_grayscale_in_center(image_path, crop_frac=0.6, tolerance=2):
   # 
   # Returns True if the *center region* of an image is effectively grayscale.
   # 
   # Parameters
   # ----------
   #   image_path : str
   # Path to the image.
   # crop_frac : float
   # Size of the centered square as a fraction of the shorter image side (0<crop_frac<=1).
   # e.g., 0.5 = center half-size; 1.0 = whole image.
   # tolerance : int (0-255)
   # Max per-pixel channel difference allowed (8-bit). Use 1–3 for night images.
   # 
    try:
        img = Image.open(image_path)
        # Respect EXIF orientation
        img = ImageOps.exif_transpose(img)

        # Quick pass: if already single-channel
        if img.mode == 'L':
            # Still crop to stay consistent with your “center only” requirement
            w, h = img.size
            side = int(min(w, h) * crop_frac)
            left = (w - side) // 2
            top  = (h - side) // 2
            _ = img.crop((left, top, left + side, top + side))
            return True

        # Normalize to RGB
        img = img.convert('RGB')
        w, h = img.size

        # Center crop (square by default)
        side = int(min(w, h) * crop_frac)
        side = max(1, side)  # avoid 0
        left = (w - side) // 2
        top  = (h - side) // 2
        crop = img.crop((left, top, left + side, top + side))

        # Channel differences
        r, g, b = crop.split()
        drg = ImageChops.difference(r, g)
        drb = ImageChops.difference(r, b)
        dgb = ImageChops.difference(g, b)

        # Max channel difference across the crop
        max_diff = max(drg.getextrema()[1], drb.getextrema()[1], dgb.getextrema()[1])
        return max_diff <= tolerance

    except FileNotFoundError:
        print(f'Error: Image not found at {image_path}')
        return False
    
                  ")
}
reticulate::import_main()$is_grayscale_in_center
}
  




segmented_aug <- function(source_txt_list, empty_img_list, output_img_dir, output_lab_dir, mirror_options, angle, range_limits, 
                          obj_prop, black_band_width, print_polygon
){
  
  reticulate::use_virtualenv(virtualenv= py_venv_path)
  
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
  
  

  seg_augment_image <- function(i){ 
    pyfun <- init_is_grayscale_py()
    
    source_txt <- source_txt_list[i]
    
    # Get the corresponding image from txt file
    source_img <- get_image_from_txt(source_txt, "jpg")
    
    #Is the image colored or black and white?
    img_state <- ifelse(pyfun(source_img), "Grayscale", "RBG")
    
    #Find a matching empty image
    
    empty_state <- "Nada"
    while(empty_state != img_state){
    empty_img <- sample(empty_img_list, 1)  # Assuming both lists are of equal length
    
    
    empty_state <- ifelse(pyfun(empty_img), "Grayscale", "RBG")
    
    }
    
    r_angle <- sample(c(0:angle, (360-angle):360), size = 1) 
    mir <- sample(mirror_options, 1)  # Randomly select mirror option
    

    
    base_name <- tools::file_path_sans_ext(basename(source_txt))
    output_name <- paste0(output_img_dir, "/", base_name,"_(",i, ")_seg!!!.jpg")
    new_base_name <- basename(output_name)
    
    #Directory to print the images with polygons
    
    output_name_poly <- paste0(dirname(output_img_dir), "/seg_aug/", base_name,"_(",i, ")_seg!!!.jpg")
    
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
from shapely.geometry import Polygon, MultiPolygon, GeometryCollection
from shapely.ops import unary_union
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
    target_image_height, target_image_width = target_image.shape[:2]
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
        # concatenate all contour points and make one big bbox
        all_pts = np.vstack(contours).squeeze(1)   # shape (N,2)
        x_min = all_pts[:,0].min()
        x_max = all_pts[:,0].max()
        y_min = all_pts[:,1].min()
        y_max = all_pts[:,1].max()
    
        union_cropped_final = union_cropped_final[y_min:y_max+1, x_min:x_max+1]
        alpha_cropped       = alpha_cropped[y_min:y_max+1, x_min:x_max+1]
        final_crop_offset   = (x_min, y_min)
    else:
        final_crop_offset = (0, 0)
    
    # Create a 3x3 kernel for erosion
    kernel = np.ones((3, 3), np.uint8)
    alpha_cropped = cv2.erode(alpha_cropped, kernel, iterations=1)
    h2, w2 = alpha_cropped.shape[:2]
    union_cropped_final = union_cropped_final[:h2, :w2]
    
    #cv2.imwrite("8_debug_transformed_union.png", union_cropped_final)
    
    
            # --- OPTIONAL: allow small objects to be enlarged  ---
            #That matters when you have different camera-traps with different image sizes
    allow_upscale = True        #  set to True if you also want enlargements
    
    # --- Calculate the isotropic scale factor ------------------------------ 
    max_w = (target_image_width  - 2 * black_band_width)
    max_h = (target_image_height  - 2 * black_band_width)
    scale = min(max_w / image_width, max_h / image_height)
    
    if scale < 1.0 or (scale > 1.0 and allow_upscale):
        # choose an interpolation that keeps masks crisp
        interp = cv2.INTER_NEAREST if scale >= 1 else cv2.INTER_AREA
        union_cropped_final = cv2.resize(union_cropped_final, None,
                                         fx=scale, fy=scale,
                                         interpolation=interp)
        alpha_cropped       = cv2.resize(alpha_cropped, None,
                                         fx=scale, fy=scale,
                                         interpolation=interp)
        h2, w2 = alpha_cropped.shape[:2]   # refresh size variables
    else:
        scale = 1.0

    
   # cv2.imwrite("8_debug_transformed_union.png", union_cropped_final)


 

    
    # --- Determine global paste position for the union object ---

    rx_limits2 = [val * target_image_width if isinstance(val, (int, float)) else val for val in rx_limits]
    rx_min, rx_max = rx_limits2
    ry_limits2 = [1 - val * target_image_height if isinstance(val, (int, float)) else val for val in ry_limits]
    ry_limits3 = [abs(val) if isinstance(val, (int, float)) else val for val in ry_limits2]
    ry_min, ry_max = ry_limits3
    
    x1_lim = [-obj_prop * w2, rx_min]
    range_x_min = max([val for val in x1_lim if isinstance(val, (int, float))])
    x2_lim = [target_image_width - obj_prop * w2, rx_max]
    range_x_max = min([val for val in x2_lim if isinstance(val, (int, float))])
    y1_lim = [-obj_prop * h2, ry_min]
    range_y_min = max([val for val in y1_lim if isinstance(val, (int, float))])
    y2_lim = [target_image_height - obj_prop * h2, ry_max]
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
    x2_target = min(x_position + w2, target_image_width)
    y2_target = min(y_position + h2, target_image_height - black_band_width)
    roi = target_image[y1_target:y2_target, x1_target:x2_target]
    
    offset_x = x1_target - x_position
    offset_y = y1_target - y_position
    effective_union = union_cropped_final[offset_y:offset_y+(y2_target-y1_target), offset_x:offset_x+(x2_target-x1_target)]
    effective_alpha = alpha_cropped[offset_y:offset_y+(y2_target-y1_target), offset_x:offset_x+(x2_target-x1_target)]
    #cv2.imwrite("9_debug_effective_union.png", effective_union)
    
    def blend_edges(target,
                    pasted_rgba,
                    alpha,
                    x1, y1,
                    feather_px=8,             # width of the inward fade (in pixels)
                    gain_clip=(0.8, 1.2),     # color harmonization bounds
                    mode="inward"             # "inward" (recommended) or "gaussian"
                    ):

    
        tgt = target.astype(np.float32)
        H, W = tgt.shape[:2]
        h, w = alpha.shape[:2]
    
        # Clamp ROI to image bounds
        x1 = max(0, min(x1, W - 1))
        y1 = max(0, min(y1, H - 1))
        w  = min(w, W - x1)
        h  = min(h, H - y1)
    
        roi      = tgt[y1:y1+h, x1:x1+w]
        roi_rgb  = roi[:, :, :3]
        obj_rgb  = pasted_rgba[:h, :w, :3].astype(np.float32)
        a        = alpha[:h, :w].astype(np.float32)
    
        # --- Build soft alpha ---
        mask = (a > 0).astype(np.uint8)
    
        if mode == "inward":
            # Distance inside the mask; 0 at boundary, grows inward
            dist = cv2.distanceTransform(mask, cv2.DIST_L2, 3).astype(np.float32)
            # Normalize by feather width; clamp to [0,1]
            soft_alpha = np.clip(dist / max(1.0, float(feather_px)), 0.0, 1.0)
            soft_alpha = soft_alpha[..., None]  # (h,w,1)
        else:
            # Gaussian outward blur + color bleed near the edge
            k = int(max(3, (feather_px // 2) * 2 + 1))     # odd >=3
            soft_alpha = cv2.GaussianBlur(a / 255.0, (k, k), 0)[..., None]
            # Color bleed: extend edge colors into the zero-RGB band outside the mask
            kernel = np.ones((k, k), np.uint8)
            dilated_rgb = cv2.dilate(obj_rgb, kernel, iterations=1)
            ring = (soft_alpha[..., 0] > 0) & (mask == 0)
            # Broadcast-safe assignment
            obj_rgb[ring] = dilated_rgb[ring]
    
        # --- Simple per-channel color harmonization ---
        bg_mean  = roi_rgb.mean(axis=(0, 1))
        obj_mean = np.maximum(obj_rgb.mean(axis=(0, 1)), 1e-6)
        lo, hi   = gain_clip
        gain     = np.clip(bg_mean / obj_mean, lo, hi)
        obj_rgb  = obj_rgb * gain
    
        # --- Blend ---
        blended_rgb = soft_alpha * obj_rgb + (1.0 - soft_alpha) * roi_rgb
        roi[:, :, :3] = blended_rgb
        tgt[y1:y1+h, x1:x1+w] = roi
    
        return np.clip(tgt, 0, 255).astype(np.uint8)
           

    
    target_image = blend_edges(target_image, effective_union, effective_alpha, x1_target, y1_target)
    
    #cv2.imwrite("10_blend.png", target_image)

    # for c in range(4):
    #     roi[:, :, c] = np.where(effective_alpha > 0, effective_union[:, :, c], roi[:, :, c])
    
    # --- Define a function to clip a polygon to the image borders ---
    # def clip_polygon(poly, image_width, black_band_width, image_height):
    #     img_x_min, img_x_max = 0, image_width
    #     img_y_min, img_y_max = black_band_width, image_height - black_band_width
    #     image_pol = Polygon([
    #         (img_x_min, img_y_min),
    #         (img_x_max, img_y_min),
    #         (img_x_max, img_y_max),
    #         (img_x_min, img_y_max)
    #     ])
    #     # Fix the polygon if invalid.
    #     object_pol = Polygon(poly)
    #     if not object_pol.is_valid:
    #         object_pol = object_pol.buffer(0)
    #     try:
    #         intersection = object_pol.intersection(image_pol)
    #     except Exception as e:
    #         object_pol = object_pol.buffer(0)
    #         intersection = object_pol.intersection(image_pol)
    #     if intersection.is_empty:
    #         print("No intersection found. Returning original polygon.")
    #         poly_out = np.array(object_pol.exterior.coords, dtype=np.int32)
    #     else:
    #         if intersection.geom_type == "Polygon":
    #             largest_poly = intersection
    #         elif intersection.geom_type in ["MultiPolygon", "GeometryCollection"]:
    #             polys = [geom for geom in intersection.geoms if geom.geom_type == "Polygon"]
    #             if polys:
    #                 largest_poly = max(polys, key=lambda p: p.area)
    #             else:
    #                 print("No polygon components found in the intersection. Using original polygon.")
    #                 poly_out = np.array(object_pol.exterior.coords, dtype=np.int32)
    #                 return poly_out
    #         poly_out = np.array(largest_poly.exterior.coords[:-1], dtype=np.int32)
    #     mask = ((poly_out[:, 0] >= 0) & (poly_out[:, 0] <= image_width) &
    #             (poly_out[:, 1] >= black_band_width) & (poly_out[:, 1] <= (image_height - black_band_width)))
    #     poly_out = poly_out[mask]
    #     return poly_out

    
    def _largest_polygon(geom):
        """Return the largest Polygon in a geometry or None."""
        if geom.is_empty:
            return None
        if isinstance(geom, Polygon):
            return geom
        if isinstance(geom, MultiPolygon):
            polys = list(geom.geoms)
            return max(polys, key=lambda p: p.area) if polys else None
        if isinstance(geom, GeometryCollection):
            polys = [g for g in geom.geoms if isinstance(g, Polygon)]
            return max(polys, key=lambda p: p.area) if polys else None
        return None
    
    def _to_valid_polygon(coords):
        """Fix self-intersections; return largest valid polygon or None."""
        g = Polygon(coords)
        if not g.is_valid:
            g = g.buffer(0)  # may return MultiPolygon
        return _largest_polygon(g)
    
    # def clip_polygon(poly, image_width, black_band_width, image_height):
    #     """
    #     Clip polygon to image rectangle (respecting top/bottom black bands).
    #     Returns an Nx2 int array of vertices. If nothing usable, returns an empty array.
    #     """
    #     # Target image window
    #     img_x_min, img_x_max = 0, image_width
    #     img_y_min, img_y_max = black_band_width, image_height - black_band_width
    #     image_pol = Polygon([
    #         (img_x_min, img_y_min),
    #         (img_x_max, img_y_min),
    #         (img_x_max, img_y_max),
    #         (img_x_min, img_y_max),
    #     ])
    # 
    #     # Fix input polygon if needed
    #     object_pol = _to_valid_polygon(poly)
    #     if object_pol is None:
    #         return np.empty((0, 2), dtype=np.int32)
    # 
    #     # Intersect and pick largest polygonal result
    #     inter = object_pol.intersection(image_pol)
    #     largest = _largest_polygon(inter)
    #     if largest is None:
    #         return np.empty((0, 2), dtype=np.int32)
    # 
    #     # Extract exterior (drop closing vertex), clamp to image + bands, and int32
    #     coords = np.array(largest.exterior.coords[:-1], dtype=float)
    # 
    #     # Clamp (robustness)
    #     coords[:, 0] = np.clip(coords[:, 0], 0, image_width)
    #     coords[:, 1] = np.clip(coords[:, 1], black_band_width, image_height - black_band_width)
    # 
    #     # Remove any NaN/Inf and ensure we still have at least a triangle
    #     coords = coords[~np.isnan(coords).any(axis=1)]
    #     if coords.shape[0] < 3:
    #         return np.empty((0, 2), dtype=np.int32)
    # 
    #     return coords.astype(np.int32)
    
        # --- Define a function to clip a polygon to the image borders ---
    def clip_polygon(poly, target_image_width, black_band_width, target_image_height):
        img_x_min, img_x_max = 0, target_image_width
        img_y_min, img_y_max = black_band_width, target_image_height - black_band_width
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
        mask = ((poly_out[:, 0] >= 0) & (poly_out[:, 0] <= target_image_width) &
                (poly_out[:, 1] >= black_band_width) & (poly_out[:, 1] <= (target_image_height - black_band_width)))
        poly_out = poly_out[mask]
        return poly_out

    
    
    
    # --- Define a function to apply the same full transformation to each original polygon ---
    def transform_point(p, origin, centering_offset, M, mirror,
                    canvas_dim, final_crop_offset, global_offset,
                    scale=1.0):
     ## so here were following the process on the image and applying it to the polygon coordinates
     ## centre → rotate → mirror → crop → scale → paste
        # --- 1. find polygon coordinates center  -------------------------
        p2 = (np.array(p, dtype=np.float32) - np.array(origin,dtype=np.float32)) \ +  np.array(centering_offset, dtype=np.float32)
    
        # --- 2. rotation ----------------------------------------------------
        if M is not None:
            p2_hom = np.array([p2[0], p2[1], 1.0], dtype=np.float32)
            p3 = M.dot(p2_hom)
        else:
            p3 = p2
    
        # --- 3. mirroring ---------------------------------------------------
        if mirror == "horizontal":
            p3[0] = canvas_dim - p3[0]
        elif mirror == "vertical":
            p3[1] = canvas_dim - p3[1]
    
        # --- 4. crop away the empty border ---------------------------------
        p4 = p3 - np.array(final_crop_offset, dtype=np.float32)
    
        # --- 5. single, isotropic resize -----------------------------------
        p4 *= scale
    
        # --- 6. global paste offset in target frame ------------------------
        p_final = p4 + np.array(global_paste_offset, dtype=np.float32)
    
        return p_final
    
    # --- Update individual polygon coordinates accordingly ---
    
    updated_yolo_lines = []
    updated_polygons = []
    
    inner_slice_offset = (offset_x, offset_y)
    target_offset = (x1_target, y1_target)
    
    for cid, poly in zip(class_ids, polygons):
        transformed = np.array([transform_point(p, (x, y), paste_offset_in_union,
                                                M if rotate_angle != 0 else None, mirror,
                                                large_dim, final_crop_offset, global_paste_offset, scale)
                                for p in poly])
        clipped = clip_polygon(transformed, target_image_width, black_band_width, target_image_height)
    
        # ⬇️ Skip degenerate outputs
        if clipped.shape[0] < 3:
            continue
    
        updated_polygons.append(clipped)
        norm = [(pt[0] / target_image_width, pt[1] / target_image_height) for pt in clipped]
        yolo_line = f"{{cid}} " + " ".join([f"{{pt[0]:.6f}} {{pt[1]:.6f}}" for pt in norm])
        updated_yolo_lines.append(yolo_line)
        yolo_lines = updated_yolo_lines

    
    # --- Save the updated YOLO lines ---
    output_txt_path = "{output_lab_dir}/{base_name}_({i})_seg!!!.txt"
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
    

    
    # Run the Python code for this image
    
    reticulate::py_run_string(py_code)
    
    # Return output name for logging
    return(output_name)
    
  }
  
  
#   for (i in seq_along(source_txt_list)){
#   seg_augment_image(i)
# }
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
# 
# file.remove(list.files(img_dir_train, full.names = T)[grepl("seg", list.files(img_dir_train, full.names = T))])
# file.remove(list.files(lab_dir_train, full.names = T)[grepl("seg", list.files(lab_dir_train, full.names = T))])
# 
# # source_txt_list <- sample(list.files(lab_dir_train, pattern = "Red squirrel"), size = 4)
# # 
# segmented_aug(source_txt_list = selected_files_train,
#               empty_img_list = empty_path,
#               #Where should the augmented images be stored?
#               output_img_dir = img_dir_train,
#               output_lab_dir = lab_dir_train,
#               #How can the cropped objects be flipped? Options are "horizontal", "vertical" and "None"
#               mirror_options = c("horizontal","None"),
#               #What's the maximal angle at which the cropped object can be rotated?
#               angle = 30,
#               #Set the relative range in which the cropped objects can be pasted.
#               ##Keep in mind that it's better to paste objects in realistic positions. 
#               range_limits = list("None", "None", "None", 0.55), #Order is x_min, x_max, y_min, y_max. Write "None" for no limits at that position
#               black_band_width = 35, #How thick is the black band above and under the image? #in pixels
#               obj_prop = 0.5, #What's the minimal proportion of an object that has to be visible?
#               print_polygon = "False" #Either "True" or "False"
# )


# # Folder containing the files
# file_paths <- list.files(file.path(train_pic_path,"labels", "test"), full.names = TRUE, pattern = "\\.txt$") # Change pattern if needed