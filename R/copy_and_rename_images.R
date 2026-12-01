# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# Function to copy and rename previously tagged images of the target class
# this function uses the data contained in the .csv database to copy the defined number of images for each class (total_images_per_class)
# to a selected folder (img_tr_dir is the default value here)
# The function balances among color and black/white images based on the values of sunset and sunrise provided
# In case there are enough pictures, the function randomly selects half color and half black/white images. When one of the two
# groups (color or black/white) has less than half the defined number of images, it takes all the images from the group with less images,
# and randomly select the remaining ones from the other group .The copies are renamed based on the class_com_names and a progressive
# number is added

copy_and_rename_images <- function(
  class_data,
  class_name,
  class_com_name,
  dest_dir,
  total_images,
  sunset,
  sunrise
) {
  # Split the class_name into multiple class names if it contains "|"
  split_class_names <- unlist(strsplit(class_name, " \\| "))

  # Initialize variables to collect data for all split class names
  all_class_data_d <- data.frame()
  all_class_data_n <- data.frame()

  # Loop through each split class_name
  for (split_class in split_class_names) {
    # Filter rows where class matches the given split_class and only a single class was detected
    class_data_filtered <- class_data %>%
      filter(class == split_class & class2 == "")

    # Divide the data into color and black/white images
    class_data_d <- class_data_filtered[
      class_data_filtered$Time <= sunset & class_data_filtered$Time >= sunrise,
    ]
    class_data_n <- class_data_filtered[
      class_data_filtered$Time > sunset | class_data_filtered$Time < sunrise,
    ]

    # Combine color and black/white data for all split class_names
    all_class_data_d <- rbind(all_class_data_d, class_data_d)
    all_class_data_n <- rbind(all_class_data_n, class_data_n)
  }

  # Calculate the counts of color and black/white images for all split class_names
  count_d <- nrow(all_class_data_d)
  count_n <- nrow(all_class_data_n)

  # Determine how many images to take from each dataset (col and b/w)
  if (min(count_d, count_n) >= total_images / 2) {
    # If the minimum value among count_d and count_n is >= half total_images for a given class,
    # select half from a datasets and half from the other one
    class_image_d <- sample(all_class_data_d$Address, total_images / 2)
    class_image_n <- sample(all_class_data_n$Address, total_images / 2)
  } else {
    # If the minimum value among count_d and count_n is < half total_images for a given class,
    # select all the images from the dataset with the minimum count and the remaining ones from the other dataset
    if (count_d <= count_n) {
      class_image_d <- all_class_data_d$Address
      class_image_n <- sample(all_class_data_n$Address, total_images - count_d)
    } else {
      class_image_d <- sample(all_class_data_d$Address, total_images - count_n)
      class_image_n <- all_class_data_n$Address
    }
  }

  # Combine daytime and nighttime images
  class_image <- c(class_image_d, class_image_n)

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
