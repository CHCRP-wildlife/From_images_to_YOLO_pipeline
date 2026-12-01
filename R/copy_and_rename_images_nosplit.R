# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

copy_and_rename_images_no_split <- function(
  class_data,
  class_name,
  class_com_name,
  dest_dir,
  total_images
) {
  # Split the class_name into multiple class names if it contains "|"
  #split_class_names <- unlist(strsplit(class_name, " \\| "))

  # Initialize variables to collect data for all split class names
  # all_class_data <- data.frame()
  #
  # # # Initialize variables to collect data for all split class names
  # # all_class_data_d <- data.frame()
  # # all_class_data_n <- data.frame()
  #
  # # Loop through each split class_name
  # for (split_class in split_class_names) {
  #   # Filter rows where class matches the given split_class and only a single class was detected
  #   class_data_filtered <- class_data %>%
  #     filter(class == split_class & class2 == "")
  #
  #   all_class_data <- rbind(all_class_data, class_data_filtered)
  # }
  unique_class_data = class_data %>% filter(class %in% class_name)

  # Calculate the counts of images for all split class_names
  count_i <- nrow(unique_class_data)

  # If the value of count_i is < the total_images required for a given class,
  # select all the images
  if (count_i <= total_images) {
    class_image <- unique_class_data$file
  } else {
    class_image <- sample(unique_class_data$file, total_images)
  }

  # Shuffle the combined images
  class_image <- sample(class_image)

  # Initialize a counter for the progressive number
  existing_files <- list.files(dest_dir, full.names = TRUE)

  # Find the index of the current class name in the original class_names vector
  class_index <- which(class_names == class_name)

  # Use the corresponding common name from class_com_names
  common_name <- class_com_names[class_index]

  #Set starting progressive number
  progressive_number <- ifelse(
    length(existing_files[str_detect(existing_files, common_name)]) == 0,
    1,
    length(existing_files[str_detect(existing_files, common_name)]) + 1
  )

  #Initialize data frame to keep trace of training image origin
  Training_key <- data.frame(Training_name = c(), Original_name = c())

  # Loop through each image path and copy to the destination directory
  for (image_path in class_image) {
    if (file.exists(image_path)) {
      # Extract the file name from the image path
      file_name <- basename(image_path)

      file_extension <- tolower(tools::file_ext(image_path))

      # Find the index of the current class name in the original class_names vector
      class_index <- which(class_names == class_name)

      # Use the corresponding common name from class_com_names
      common_name <- class_com_names[class_index]

      # Construct the destination file path with progressive number
      destination_path <- file.path(
        dest_dir,
        paste0(common_name, " (", progressive_number, ")", ".", file_extension)
      )

      Training_key[
        progressive_number,
        c("Training_name", "Original_name")
      ] <- c(destination_path, image_path)

      # Copy the image to the destination directory
      file.copy(image_path, destination_path)

      cat("Copied:", image_path, "to", destination_path, "\n")

      # Increment the progressive number
      progressive_number <- progressive_number + 1
    } else {
      cat("File not found:", image_path, "\n")
    }
  }

  return(na.omit(Training_key))
}
