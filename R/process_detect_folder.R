# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# process_detect_folder: the labels generated in inference tasks contain coordinates for the bounding boxes of all the objects identified,
# that are sorted in decreasing order of confidence. The function creates a dataframe with file name, file path, class id (the one with the
# highest confidence level), the confidence level for the class identified, class2 id and class3 id (the second and third class identified,
# if any, again based on the confidence level of the predictions). It is rare to have more than 3 different class in a picture
# When more than one individual of the same class is present, they are just skipped
# In our workflow each image is attributed to the class identified with the highest confidence level

process_detect_folder <- function(detect_folder, categories) {
  # Get the site name from the folder name
  site_name <- detect_folder

  # Create a list of file paths for the "*.txt" files in the labels subfolder
  label_files <- list.files(
    file.path(detect_folder),
    pattern = "\\.txt$",
    full.names = TRUE
  )

  # Process each label file
  for (label_file in label_files) {
    # Read all lines from the label file
    lines <- readLines(label_file)

    # Initialize empty vectors to store unique values
    unique_categories <- c()
    unique_conf <- c()

    # Iterate through each line and extract the first value (class id)
    for (line in lines) {
      fields <- strsplit(line, " ")[[1]]
      numeric_category <- as.numeric(fields[1])
      unique_categories <- unique(c(unique_categories, numeric_category))
      numeric_conf <- as.numeric(fields[6])
      unique_conf <- unique(c(unique_conf, numeric_conf))
    }

    # Convert the numeric categories to text using the mapping
    text_categories <- categories[unique_categories + 1] # +1 because R uses 1-based indexing

    # Extract the filename and remove the ".txt" extension
    filename <- basename(label_file)
    filename_no_ext <- str_remove(filename, "\\.txt")

    # Create a data frame with the extracted information
    data <- data.frame(
      RelativePath = site_name,
      File = paste0(filename_no_ext, ".JPG"),
      class = text_categories[1],
      class2 = ifelse(length(text_categories) >= 2, text_categories[2], NA),
      class3 = ifelse(length(text_categories) >= 3, text_categories[3], NA),
      Conf_Level = max(unique_conf)
    )

    # Append the data to the result data frame
    inference_df <<- bind_rows(inference_df, data)
  }
}
