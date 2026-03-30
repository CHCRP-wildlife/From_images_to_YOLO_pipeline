# Load required packages
library(magick)
library(future.apply)
library(exifr)
library(dplyr)

source("Path_setup.R")
source("Class_names.R")

# Set up parallel processing; use multisession for cross-platform compatibility
plan(multisession, workers = 10)

# Define the directories or file paths for your two image lists.
# Here, we're using list.files to read jpg images from two directories.
compared_path <- file.path(train_pic_path, "manually_adjusted_raw", "mult")
up_list_paths <- list.files(path = compared_path,  full.names = TRUE)
train_list_paths <- list.files(path = file.path(train_pic_path, "images", "train"), full.names = TRUE)
rm("all_meta")
for(class in class_com_names){

  
sub_up_list <- up_list_paths[grepl(class, up_list_paths)]

if(!identical(sub_up_list, character(0))){
  
#See if there's any images from this class that has been updated
sub_train_list <- train_list_paths[grepl(class, train_list_paths)]


# Extract metadata for images in both lists (only FileSize and SourceFile)
meta_list1 <- read_exif(sub_up_list, tags = c("SourceFile", "Filesize", "DateTimeOriginal")) 

meta_list2 <- read_exif(sub_train_list, tags = c("SourceFile", "Filesize", "DateTimeOriginal")) %>% unique()

# Perform a left join on FileSize to attach matching images from list2 to list1.
# Note: If multiple images in list2 have the same file size, this will create duplicate rows.
joined_meta <- left_join(meta_list1, meta_list2, by = c("FileSize", "DateTimeOriginal"), suffix = c("_updated", "_original"))

if(!exists("all_meta")){
  
  all_meta <- joined_meta 
  
}else{
all_meta <- rbind(all_meta, joined_meta)

}
}
}

#Create permanent training key
key <- read.csv(file.path(train_pic_path, "Training_key.csv"))
key$Training_name <- basename(key$Training_name)

#Get the name of the files that were updated
moved_files <- data.frame(Training_name = basename(all_meta$SourceFile_original), Ancient_name = basename(all_meta$SourceFile_updated))

moved_files <- moved_files %>% left_join(key) %>% select(!Ancient_name) %>% na.omit()

write.csv(moved_files, file = file.path(compared_path, "Adjust_training_key.csv"))

