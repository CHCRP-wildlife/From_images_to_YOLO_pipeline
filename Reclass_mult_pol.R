##Ajust the class of all .txt files
source("Path_setup.R")
source("Class_names.R")
source(path_func)

library(dplyr)


#Remove undesired images and files

img_dir <- file.path(train_pic_path, "mult_po", "train")
lab_dir <- file.path(train_pic_path, "mult_pol_checked")

file.remove(list.files(img_dir, full.names = T)[sapply(list.files(img_dir, full.names = T), function(x) any(grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))])
file.remove(list.files(lab_dir, full.names = T)[sapply(list.files(lab_dir, full.names = T), function(x) any(grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))])

#Open .txt file and replace the class number

for(file in list.files(lab_dir, full.names = T)){
  
  class <- get_class(file)
  
  class_id = which(class_com_names == class) -1
  
  lines <- readLines(file)
  
  # Ensure file is not empty
  if (length(lines) == 0) {
    warning(paste("File is empty:", file))
    file.remove(file)
  }
  
  # Split the first line into elements (class_id x_center y_center width height)
  elements <- strsplit(lines[1], " ")[[1]]
  
  # Change the class_id (first element)
  elements[1] <- as.character(class_id)
  
  # Reconstruct the modified line
  lines[1] <- paste(elements, collapse = " ")
  
  # Write back to the file
  writeLines(lines, file)
  
  print(paste("Updated class ID in", file))
  
}

