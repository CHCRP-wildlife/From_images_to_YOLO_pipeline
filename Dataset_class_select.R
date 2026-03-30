source("Path_setup.R")
source("Class_names.R")
source("Main_functions_class.R")
source("Training_parameters.R")
library(dplyr)

del <- list.files(file.path(train_pic_path, "images", "train"))
del_txt <- list.files(file.path(train_pic_path, "labels", "train"))


ct <- get_class_number(file.path(train_pic_path, "labels", "train") )

#Sample 75% of pictures per class. These will be deleted.
del_list <- vector(mode = "list", length = length(ct$class))
for(c in ct$class){
  
ln <- which(ct$class == c)

all_txt = list.files(file.path(train_pic_path, "labels", "train"), pattern= c)

if(ct[which(ct$class ==c), "train"] < img_train){

del_list[[ln]] <- all_txt
}
}


del_list_flat <- unlist(del_list)

del_list_img <- gsub(".txt", ".JPG", del_list_flat)


file.remove(file.path(train_pic_path, "labels", "train", del_list_flat))
file.remove(file.path(train_pic_path, "images", "train", del_list_img))

