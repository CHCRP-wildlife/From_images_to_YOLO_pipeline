# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# Function to perform image augmentation on the training pictures for the class with less than the chosen num_images
# this function selects the class/categories having less than the chosen num_images. Then, it applies a transformation selected
# by the user. When less than half the num_images are available for a given class/category, the transformation is performed on all the images;
# otherwise, it is applied to randomly selected images until the num_images is reached.
# Augmented images posses a suffix to identify the transformation used.

perform_augmentation <- function(
  data,
  image_dir,
  numbers,
  transformation,
  dest_dir,
  suffix
) {
  selected_images <- character(0)

  for (i in seq_along(data$class)) {
    class <- data$class[i]
    total <- num_images
    threshold <- total / 2
    image_files <- list.files(image_dir, full.names = TRUE)

    # Use grepl for case-insensitive comparison
    class_match <- grepl(class, image_files, ignore.case = TRUE)

    if (numbers[i] < threshold) {
      selected_images <- c(selected_images, image_files[class_match])
    } else {
      N <- total - numbers[i]
      random_selection <- sample(image_files[class_match], N)
      selected_images <- c(selected_images, random_selection)
    }
  }

  for (file in selected_images) {
    img <- image_read(file)
    img_transformed <- transformation(img)

    file_name <- tools::file_path_sans_ext(basename(file))
    destination_file <- file.path(dest_dir, paste0(file_name, suffix, ".png"))

    image_write(img_transformed, path = destination_file)
  }
}
