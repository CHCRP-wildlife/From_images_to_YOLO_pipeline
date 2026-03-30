count_yolo_classes <- function(directory, class_names, cores = 20) {
  # Load the future.apply package
  library(future.apply)
  
  # Set up the parallel future plan using multisession (works on all platforms)
  plan(multisession, workers = cores)
  
  # List all .txt files in the directory (full path)
  files <- list.files(directory, pattern = "\\.txt$", full.names = TRUE)
  
  # Define a function to process a single file:
  process_file <- function(file) {
    lines <- readLines(file)
    file_classes <- c()
    for (line in lines) {
      line <- trimws(line)
      if (nchar(line) > 0) {
        elements <- strsplit(line, "\\s+")[[1]]
        # Convert the first element to numeric (YOLO ids are 0-indexed)
        class_id <- as.numeric(elements[1])
        # Map the id to a class name (adjusting for R's 1-indexing)
        class_name <- class_names[class_id + 1]
        file_classes <- c(file_classes, class_name)
      }
    }
    return(file_classes)
  }
  
  # Process all files in parallel using future_lapply
  file_classes_list <- future_lapply(files, process_file)
  
  # Combine results from all files and count occurrences
  all_classes <- unlist(file_classes_list)
  class_table <- table(all_classes)
  
  return(class_table)
}


source("Class_names.R")

t_t <- count_yolo_classes(file.path(train_pic_path, "labels","train"), class_names = class_com_names)
# Example usage:
# Suppose your class names are stored in this vector:
# class_names <- c("person", "bicycle", "car", "motorbike", "aeroplane")
# And your YOLO .txt files are in the directory "yolo_data":
# print(count_yolo_classes("yolo_data", class_names, cores = 4))
