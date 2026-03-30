

#            - - - - - STAGE 5: Fill test folder with non-augmented images - - - - - -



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
img_test_dir <- file.path(train_pic_path, "images", "test")
img_test_site_dir <- file.path(train_pic_path, "images", "test_site")


lab_tr_dir <- file.path(train_pic_path, "labels", "train")
lab_test_dir <- file.path(train_pic_path, "labels", "test")
lab_test_site_dir <- file.path(train_pic_path, "labels", "test_site")


dir.create(lab_test_dir)
dir.create(img_test_dir)

#If there's already images in testing folders, move them back to training
move_all_files <- function(source_dir, destination_dir) {
  # Get the list of all files in the source directory
  files_list <- list.files(source_dir, full.names = TRUE, recursive = TRUE)
  
  # Move each file to the destination directory
  lapply(files_list, function(file) {
    destination_file <- file.path(destination_dir, basename(file))
    
    if (file.rename(file, destination_file)) {
      cat(paste("Moved", file, " back to", destination_file, "\n"))
    } else {
      cat(paste("Failed to move", file, "\n"))
    }
  })
}

move_all_files(img_test_dir, img_tr_dir)
move_all_files(lab_test_dir, lab_tr_dir)

#move_all_files(img_test_site_dir, img_tr_dir)
#move_all_files(lab_test_site_dir, lab_tr_dir)


lab_top_dir <- file.path(train_pic_path, "labels", "topped")

move_all_files(lab_top_dir, lab_tr_dir)

img_top_dir <- file.path(train_pic_path, "images", "topped")

move_all_files(img_top_dir, img_tr_dir)




#Get the number of files for each classes in the labels training folder



source("Main_functions_class.R")
source("Class_names.R")


files <- list.files(file.path(train_pic_path, "labels", "train"), full.names = T)
md <- metadata_detail(files, class_names = class_com_names)

write.csv(md, file.path(train_pic_path, "Image_prepared_metadata.csv"))


meta_data = read.csv(metadata_csv)

file_list <- list.files(file.path(train_pic_path, "labels", "train"), full.names = T)


remaining <- readRDS(file.path(train_pic_path,"cat_sp_key.RDS"))$class


class_table <- meta_data %>%
  group_by(class) %>%
  filter(file %in% file_list) %>%
  summarise(n = n()) %>% 
  as.data.frame() %>%
  filter(class %in% remaining)

#save it for latter use
dir.create("Tables")

saveRDS(class_table, "Tables/Pic_per_class.RDS")


#sp_table

#How many of each class should go in test set?

class_table$test <- ceiling(class_table$n * split_vec[3])



#Sample the given number of image path per class



img_counts <- meta_data %>%
  filter(class %in% remaining) %>%
  filter(file %in% file_list) %>%
  count(file, class, name = "n") %>%          # count per image × class
  tidyr::pivot_wider(names_from = class,                # → one row per image
                     values_from = n,
                     values_fill = 0)

set.seed(1)                       # reproducible tie-breaks
needs_left  <- class_table$test   # counts we still need
names(needs_left) <- class_table$class
chosen      <- character()        # file_IDs picked so far
pool        <- img_counts         # images we can still pick

while (any(needs_left > 0) && nrow(pool) > 0) {
  
  # how much each remaining image helps
  gains <- pool  %>%
    select(all_of(names(needs_left))) %>%
    as.matrix() %>%
    sweep(2, needs_left, pmin) %>%       # truncate at remaining need
    rowSums()
  
  best <- sample(which(gains>=1), size = 1)                     # image with biggest gain
  if (which.max(gains) == 0) break                   # no image can help any more
  
  chosen <- c(chosen, pool$file[best])
  needs_left <- pmax(0, needs_left -
                       as.numeric(pool[best, names(needs_left)]))
  names(needs_left) <- class_table$class
  
  pool <- pool[-best, ]                         # remove from pool
}

needs_left             # should be all 0 if succeeded
chosen                  # vector of selected image names
length(chosen)          # how many images you need



# Move the pictures to the testing folder
###Get the list of pictures paths
source_images <- list.files(img_tr_dir, full.names = T)


# Move each file from the training folder to the test one
for (file in chosen) {
  
  base_name_txt <- basename(file)
  
  source_file <- file.path(lab_tr_dir, base_name_txt)
  destination_file <- file.path(lab_test_dir, base_name_txt)
  
  #Do the same for pictures
  
  base_name <- gsub(".txt", "",  base_name_txt)
  
  source_image <- source_images[gsub(".jpg", "",  basename(source_images)) == base_name]
  
  #Continue only if there's both an image and a .txt file
  
  if(!identical(source_image, character(0))){
    
    source_image_base <- strsplit(source_image, "/"[[1]]) %>% unlist() %>% last()
    
    destination_img_path <- file.path(img_test_dir, source_image_base)
    
    # Use file.rename to move the file
    if (file.rename(source_image, destination_img_path)) {
      cat(paste("Moved", source_image, "to", destination_img_path, "\n"))
    } else {
      cat(paste("Failed to move", source_image, "\n"))
    }
    
    # Use file.rename to move the file
    if (file.rename(source_file, destination_file)) {
      cat(paste("Moved", file, "to", destination_file, "\n"))
    } else {
      cat(paste("Failed to move", file, "\n"))
    }
    
  }
}