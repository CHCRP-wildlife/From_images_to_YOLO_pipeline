##Find files for filterping augmentation
library(future.apply)
library(reticulate)
library(progressr)
library(parallel)


reticulate::use_virtualenv(virtualenv= py_venv_path)


blurring_aug <- function(source_txt_list, output_img_dir, output_lab_dir, blur_level){
  
  reticulate::use_virtualenv(virtualenv= py_venv_path)
  
  dir.create(output_img_dir, showWarnings = FALSE)
  dir.create(output_lab_dir, showWarnings = FALSE)
  
  get_image_from_txt <- function(txt_file, extension){
    gsub("txt", extension, gsub("labels", "images", txt_file))
  }
  
  # Loop through all .txt file paths
  blur_aug_fun = function(i){
    
    source_txt <- source_txt_list[i]
    
    # Get the corresponding image from txt file
    source_img <- get_image_from_txt(source_txt, "jpg")
    
    base_name <- tools::file_path_sans_ext(basename(source_txt))
    output_name <- paste0(output_img_dir, "/", base_name, "_bl!!!_", blur_level, "_(", i, ").jpg")
    new_base_name <- basename(output_name)
    
    # Save an additional txt file that has the same coordinates as the original one
    file.copy(source_txt, paste0(output_lab_dir, "/", base_name, "_bl!!!_", blur_level, "_(", i, ").txt"))
    
    py_code = glue::glue('
import cv2

# === PARAMETERS ===
blur_ksize = int({max(1, 2 * (blur_level / 2) + 1)})  # Ensure kernel size is odd

# === PATHS ===
source_image_path = "{source_img}"

# === READ IMAGE ===
src_image = cv2.imread(source_image_path)

if src_image is None:
    print("Original image not found:", source_image_path, "- skipping iteration.")
else:
    
    # Apply Gaussian Blur
    blurred_image = cv2.GaussianBlur(src_image, (blur_ksize, blur_ksize), 0)
    
    cv2.imwrite("{output_name}", blurred_image)
    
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
      blur_aug_fun(i)
    }, future.seed = TRUE)
  })
  
  
}