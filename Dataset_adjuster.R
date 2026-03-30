source("Path_setup.R")
source("Class_names.R")
source("Main_functions_class.R")
#Remove 75% of the dataset

del <- list.files(file.path(train_pic_path, "images", "train"))
del_txt <- list.files(file.path(train_pic_path, "labels", "train"))


ct <- get_class_multi(file_list = list.files(file.path(train_pic_path, "labels", "train")), class_names = class_com_names )

#Sample 75% of pictures per class. These will be deleted.
del_list <- vector(mode = "list", length = length(ct$class))
for(c in ct$class){
  
ln <- which(ct$class == c)

all_txt = list.files(file.path(train_pic_path, "labels", "train"), pattern= c)
  
del_list[[ln]] <- sample_multiclass(file_list = all_txt ,
                                    class_names = c,
                                    need_vector = ct[which(ct$class ==c), "train"]*0.50,
                                    resample = FALSE)
  
}


del_list_flat <- unlist(del_list)

del_list_img <- gsub(".txt", ".JPG", del_list_flat)


file.remove(file.path(train_pic_path, "labels", "train", del_list_flat))
file.remove(file.path(train_pic_path, "images", "train", del_list_img))

