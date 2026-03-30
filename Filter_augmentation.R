##Find files for filtering augmentation



reticulate::use_virtualenv(virtualenv= py_venv_path)


filtering_aug <- function(source_txt_list, output_img_dir, output_lab_dir, filter_opacity, filter_color){
  
  reticulate::use_virtualenv(virtualenv= py_venv_path)
  
  dir.create(output_img_dir)
  dir.create(output_lab_dir)
  
  #
  get_image_from_txt <- function(txt_file, extension){
    gsub("txt", extension, gsub("labels", "images", txt_file))
  }
  
  # Loop through all .txt file paths
  filter_aug_fun = function(i){
    source_txt <- source_txt_list[i]
    
    fil_col <- sample(filter_color, size = 1)
    
    fil_op <- sample(filter_opacity, size = 1)
    
    fil_col_name <- substr(fil_col, 1,3)
    
    # Get the corresponding image from txt file
    source_img <- get_image_from_txt(source_txt, "jpg")
    
    base_name <- tools::file_path_sans_ext(basename(source_txt))
    output_name <- paste0(output_img_dir, "/", base_name,"_(",i, ")_filt!!!_",fil_col_name,".jpg")
    new_base_name <- basename(output_name)
    
    #Save an additional txt file that has the same coordinates as the original one
    file.copy(source_txt, paste0(output_lab_dir, "/", base_name,"_(",i, ")_filt!!!_",fil_col_name,".txt"))
    
    
    
    py_code = glue::glue('

import cv2
import numpy as np
import matplotlib.colors as mcolors
    # === PARAMETERS ===
    
color_name = "{fil_col}"  # Input color as a name
opacity = {fil_op}  # Adjust between 0 (transparent) and 1 (fully opaque)

# Convert color name to RGB and then to BGR for OpenCV
rgb_color = mcolors.to_rgb(color_name)  # Returns values between 0 and 1


bgr_color = tuple(int(c * 255) for c in reversed(rgb_color))  # Convert to 0-255 BGR

      # === PATHS ===
source_image_path = "{source_img}"
file_path = "{source_txt}"

      # === READ IMAGE AND POLYGON ===
src_image = cv2.imread(source_image_path)

if src_image is None:
    print("Original image not found:", source_image_path, "- skipping iteration.")
else:
    # Create a solid color overlay (same size as the image)
    overlay = np.full_like(src_image, bgr_color, dtype=np.uint8)
    
    # Blend the overlay with the original image
    filter_src_image = cv2.addWeighted(overlay, opacity, src_image, 1 - opacity, 0)
    
    cv2.imwrite("{output_name}", filter_src_image)
    
    print("Created new image", "{new_base_name}")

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
      filter_aug_fun(i)
    }, future.seed = TRUE)
  })
  
  
}