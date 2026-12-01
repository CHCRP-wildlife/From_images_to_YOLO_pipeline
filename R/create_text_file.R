# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# Function to create the text files (labels) for each image, containing the YOLO-compatible coordinates of the bounding boxes for each subject
# and the numeric values associated to the class contained based on image name and data.yaml file

create_text_file <- function(image_name) {
  # Create a data frame for the current image
  image_data <- labels_def[labels_def$images.file == image_name, ]
  file_name <- tools::file_path_sans_ext(basename(image_name))

  # Define the text file name based on the image name
  txt_file_name <- paste0(file_name, ".txt")

  # Open the text file for writing
  txt_file <- file(txt_file_name, "w")

  # Write the category and bbox values to the text file
  for (i in 1:nrow(image_data)) {
    cat(
      image_data$category[i],
      image_data$x_center[i],
      image_data$y_center[i],
      image_data$bbox_3[i],
      image_data$bbox_4[i],
      sep = " ",
      file = txt_file
    )
    cat("\n", file = txt_file) # Add a newline
  }

  # Close the text file
  close(txt_file)

  cat("Created text file:", txt_file_name, "\n")
}
