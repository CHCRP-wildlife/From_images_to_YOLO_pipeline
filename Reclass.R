##Ajust the class of all .txt files
source("Path_setup.R")
source("Class_names.R")
source(path_func)

library(dplyr)


#Remove undesired images and files

img_dir <- file.path(train_pic_path, "images", "train")
lab_dir <- file.path(train_pic_path, "labels", "train")

#file.remove(list.files(img_dir, full.names = T)[sapply(list.files(img_dir, full.names = T), function(x) any(grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))])
#file.remove(list.files(lab_dir, full.names = T)[sapply(list.files(lab_dir, full.names = T), function(x) any(grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))])

#Open .txt file and replace the class number

file_list = list.files(lab_dir, full.names = T, pattern = "_man")
#file_list = file_list[grepl("man2",file_list)]


for(file in file_list){
  
  class <- get_class(file)
  
  class_id = which(class_com_names == class) -1
  
  lines <- readLines(file)
  
  # Ensure file is not empty
  if (length(lines) == 0) {
    warning(paste("File is empty:", file))
    file.remove(file)
  }
  
  for(l in c(1:length(lines))){
  # Split the first line into elements (class_id x_center y_center width height)
  elements <- strsplit(lines[l], " ")[[1]]
  
  # Change the class_id (first element)
  elements[1] <- as.character(class_id)
  
  # Reconstruct the modified line
  lines[l] <- paste(elements, collapse = " ")
  
  }
  
  # Write back to the file
  writeLines(lines, file)
  
  print(paste("Updated class ID in", file))
  
  
}

