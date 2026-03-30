source("Path_setup.R")
source("Class_names.R")
source("Main_functions_class.R")

#Remove unidentified classes from the dataset

del_img <- list.files(file.path(train_pic_path, "images", "train"), pattern = "unidentified", full.names = T)
del_txt <- list.files(file.path(train_pic_path, "labels", "train"), pattern = "unidentified", full.names = T)

dir.create(file.path(train_pic_path, "removed_classes"))

img_new_dir <- gsub("images/train", "removed_classes", del_img)
lab_new_dir <- gsub("labels/train", "removed_classes", del_txt)

for(i in c(1:length(del_img))){

  if(file.rename(del_img[i], img_new_dir[i])){
    
    print(glue::glue("Moved {img_new_dir[i]}"))
    
  }
  
}

for(i in c(1:length(del_txt))){
  
  if(file.rename(del_txt[i], lab_new_dir[i])){
    
    print(glue::glue("Moved {lab_new_dir[i]}"))
    
  }
  
}

