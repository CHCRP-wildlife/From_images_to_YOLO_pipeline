# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# move_random_images_and_text: this function moves images and their corresponding label file from their original folders to other ones,
# and allows to move different number of images for different class/categories (including Background)

move_random_images_and_text <- function(
  image_folder,
  text_folder,
  output_image_folder,
  output_text_folder,
  categories,
  num_images_per_category
) {
  # List all image files in the image folder
  image_files <- list.files(image_folder, pattern = "*.jpg", full.names = TRUE)

  # Create a list to store selected image and text file pairs for each category
  selected_pairs <- list()

  # Iterate through each animal category
  for (category in categories) {
    # Filter image files for the current category
    animal_image_files <- basename(image_files)[str_detect(
      basename(image_files),
      paste0("^", category)
    )]

    # Randomly select num_images_per_category images for the current category
    selected_images <- sample(
      animal_image_files,
      num_images_per_category[category]
    )

    # Copy selected images to the output folder
    for (image_file in selected_images) {
      file.rename(
        file.path(image_folder, image_file),
        file.path(output_image_folder, image_file)
      )
    }

    # Copy corresponding text files
    for (image_file in selected_images) {
      base_name <- tools::file_path_sans_ext(basename(image_file))
      text_file <- file.path(text_folder, paste0(base_name, ".txt"))
      if (file.exists(text_file)) {
        file.rename(
          text_file,
          file.path(output_text_folder, basename(text_file))
        )
        selected_pairs[[base_name]] <- c(image_file, text_file)
      }
    }
  }

  # Return a list of selected image and text file pairs for each category
  return(selected_pairs)
}
