# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

#Function to determine the number of images of each target class in a selected folder
# this function simply lists all the files in a given directory and counts the ones adhering to a given pattern (the abbreviations of class
# common names, class_com_names, in this case)

get_image_number <- function(dest_dir, class_com_names) {
  # List all the files in the selected folder
  existing_files <- list.files(dest_dir, full.names = TRUE)

  # Define the pattern for the class names and progressive number
  pattern <- paste0(class_com_names)

  # Filter the existing files based on the desired pattern
  existing_files <- existing_files[str_detect(existing_files, pattern)]

  # Find the maximum N value
  last_n_used <- length(existing_files)
  return(last_n_used)
}
