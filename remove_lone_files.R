

source("Path_setup.R")
source("Class_names.R")
source("Training_parameters.R")
source(path_func)


# Load packages
# install.packages(c("dplyr","fs","tools","stringr"))
library(dplyr)
library(fs) 
library(tools)
library(stringr)

# Get the name of the sub-folders
img_tr_dir <- file.path(train_pic_path, "images", "train")

lab_tr_dir <- file.path(train_pic_path, "labels", "train")


# Move the pictures to the valdation folder
###Get the list of pictures paths
path_pictures <- list.files(img_tr_dir, full.names = T)

file_list <- list.files(lab_tr_dir, full.names = T)

length(file_list)
length(path_pictures)

trash_folder = file.path(train_pic_path, "trash")

dir.create(trash_folder)

# Move each files to trash if there's no corresponding image
for (file in file_list) {
  
  source_file <- file
  
  #Check if there's a corresponding image
  base_name <-  file_path_sans_ext(source_file) %>% basename()
  
  print(paste0("Checked ", base_name))
  
  source_image <- path_pictures[grepl(paste0(base_name, ".jpg"), path_pictures, fixed = TRUE)]
  
  #If no image is found, move the txt file to a trash folder
  if(identical(source_image, character(0))){
    
    destination_file <- file.path(trash_folder, paste0(base_name, ".txt"))
    
    # Use file.rename to move the file
    if (file.rename(source_file, destination_file)) {
      cat(paste("Moved", file, "to", destination_file, "\n"))
    } else {
      cat(paste("Failed to move text", file, "\n"))
    }
    
  }
  
}

#Move image to trash if there's no corresponding .txt
path_pictures <- list.files(img_tr_dir, full.names = T)

file_list <- list.files(lab_tr_dir, full.names = T)

length(file_list)
length(path_pictures)



for (img in path_pictures) {
  
  source_img <- img
  
  #Check if there's a corresponding image
  base_name <-  file_path_sans_ext(source_img) %>% basename()
  
  print(paste0("Checked ", base_name))
  
  source_txt <- file_list[grepl(paste0(base_name, ".txt"), file_list, fixed = TRUE)]
  
  #If no image is found, move the txt file to a trash folder
  if(identical(source_txt, character(0))){
    
    destination_file <- file.path(trash_folder, paste0(base_name, ".jpg"))
    
    # Use file.rename to move the file
    if (file.rename(source_img, destination_file)) {
      cat(paste("Moved", img, "to", destination_file, "\n"))
    } else {
      cat(paste("Failed to move text", file, "\n"))
    }
    
  }
  
}

