source("Path_setup.R")
source("Class_names.R")
source("Main_functions_class.R")
source("Training_parameters.R")
library(dplyr)

del <- list.files(file.path(train_pic_path, "images", "train"))
del_txt <- list.files(file.path(train_pic_path, "labels", "train"), full.names = T)
del_img <- list.files(file.path(train_pic_path, "images", "train"), full.names = T)



del_img_folder <- file.path(train_pic_path, "images", "topped")
del_lab_folder <- file.path(train_pic_path, "labels", "topped")

dir.create(del_img_folder, recursive = T)
dir.create(del_lab_folder, recursive = T)




ct <- get_class_table_csv(file.path(train_pic_path, "labels", "train"), img_train, method_prop = 1, 
                                                   metadata_csv_file = metadata_csv,
                          file_list = del_txt
                          
)



#Sample 75% of pictures per class. These will be deleted (moved in the del_topped folder)
del_list <- vector(mode = "list", length = length(ct$class))
for(c in ct$class){
  
ln <- which(ct$class == c)

all_txt = list.files(file.path(train_pic_path, "labels", "train"), pattern= c, full.names = T)

if(ct[which(ct$class ==c), "n"] > img_train){

del_list[[ln]] <- sample(all_txt, 
                         size = ct[which(ct$class ==c), "n"]-img_train,
                                    replace = FALSE)
}
}


del_list_flat <- unlist(del_list)

del_list_img <- gsub(".txt", ".JPG", del_list_flat)

lab_folder <- file.path(train_pic_path, "labels", "train")
img_folder <- file.path(train_pic_path, "images", "train")


for(file in del_list_flat){
  
  base_name_lab <- basename(file)
  
  new_name_lab <- file.path(del_lab_folder, base_name_lab)
  
  img_file <- find_img_from_txt(file, img_paths = del_img)
  
  base_name_img <- basename(img_file)
  
  new_name_img <- file.path(del_img_folder, base_name_img)
  
  if(file.rename(file, new_name_lab) & file.rename(img_file, new_name_img)){
    print(glue::glue("Moved {base_name_lab} to {basename(del_lab_folder)}"))
  }
  
  
}
  
  
  
  
  
  
  
  
  
  

