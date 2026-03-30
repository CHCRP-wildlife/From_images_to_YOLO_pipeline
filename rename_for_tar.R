
#Rename files if the path is too long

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
img_val_dir <- file.path(train_pic_path, "images", "val")
img_test_dir <- file.path(train_pic_path, "images", "test")

lab_tr_dir <- file.path(train_pic_path, "labels", "train")
lab_val_dir <- file.path(train_pic_path, "labels", "val")
lab_test_dir <- file.path(train_pic_path, "labels", "test")

class_table <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))

#Create file_list of all labels

file_list = c(list.files(lab_tr_dir, full.names = T),
              list.files(lab_val_dir, full.names = T),
              list.files(lab_test_dir, full.names = T))

#Select only files with more that 95 characters
file_list = file_list[nchar(basename(file_list))>70]

if(!identical(file_list, character(0))){

max_file = file_list[nchar(file_list) == max(nchar(file_list))]


path_pictures = c(list.files(img_tr_dir, full.names = T),
              list.files(img_val_dir, full.names = T),
              list.files(img_test_dir, full.names = T))

#create a vector of letters

let_vec = c(letters)

classes <- lapply(file_list, get_class, class_com_names = class_table$class ) %>% unique() %>% unlist()

for(class_id in classes){

progressive_number <- 0

sub_list <- file_list[grepl(class_id, file_list, fixed = T)]

for (file in sub_list) {
  
  progressive_number <- progressive_number +1
  
  #Letter code
  
  #Sample letter sequence
  id = c(let_vec[ceiling(1+ floor(progressive_number/676))],
    let_vec[floor(1+ceiling(progressive_number - floor(progressive_number/676)*676)/26)],
    let_vec[ceiling(1+progressive_number - (26*floor(progressive_number/26)))])
  
  #Sucessively replace useless characters
  base_name = basename(file)
  
  
  new_name = base_name %>% gsub(r"{\s*\([^\)]+\)}","",.) %>% #Remove everything between ()
                      gsub("1|2|3|4|5|6|7|8|9|0", "",.) %>%
                      gsub("__", "_",.) %>%
                      gsub("_.", ".", ., fixed = TRUE) %>%
                      file_path_sans_ext()
  
  new_name = paste0(new_name, id[1], id[2], id[3])
  
  destination_file_txt <- file.path(dirname(file), paste0(new_name, ".txt"))
  

  
  #Check if there's a corresponding image
  basename <-  strsplit(base_name, ".txt"[[1]]) %>% unlist() %>% first()
  
  source_image <- path_pictures[grepl(paste0(basename, ".jpg"), path_pictures, fixed = TRUE)]
  
  if(!identical(source_image, character(0))){
    
    
    # Use file.rename to rename the file
    if (file.rename(file, destination_file_txt)) {
      cat(paste("Renamed ", file, " to ", destination_file_txt, "\n"))
    } else {
      cat(paste("Failed to rename text ", file, "\n"))
    }
    
    #Do the same for pictures
    
    destination_img_path <- file.path(dirname(source_image), paste0(new_name, ".jpg"))
    
    # Use file.rename to move the file
    if (file.rename(source_image, destination_img_path)) {
      cat(paste("Renamed ", source_image, " to ", destination_img_path, "\n"))
    } else {
      cat(paste("Failed to rename image ", source_image_base, "\n"))
    }
  }
  
}
}


file_list = c(list.files(lab_tr_dir, full.names = T),
              list.files(lab_val_dir, full.names = T),
              list.files(lab_test_dir, full.names = T))

table(duplicated(file_list))

}
