source("Class_names.R")

man_dir <- "C:/Users/david/Documents/Training_val_images_sm/Manual_checked"

img_dir <- file.path(man_dir, "images")
lab_dir <- file.path(man_dir, "labels")

img_list <- list.files(img_dir)

test <- img_list[1]

library(stringr)
library(dplyr)

dest_lab_dir = "C:/Users/david/Documents/Training_val_images_sm/labels/train"
dest_img_dir = "C:/Users/david/Documents/Training_val_images_sm/images/train"

file.remove(list.files(dest_img_dir, full.names = T)[grepl("_man", list.files(dest_img_dir, full.names = T))])
file.remove(list.files(dest_lab_dir, full.names = T)[grepl("_man", list.files(dest_lab_dir, full.names = T))])


#Select only pictures which have a corresponding class
all_files <- list.files(img_dir)

filtered_files <- all_files[sapply(all_files, function(x) any(!grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))]


for(test in filtered_files){

file_no_ext <- tools::file_path_sans_ext(test)

file_name <- str_split(test,"_") %>% first() %>% first()

#Replace - by " " in file name
file_name <- gsub("-", " ", file_name)

#Except if the original name had a "-"
if(grepl("Red backed", file_name)){
  file_name = gsub("Red backed","Red-backed", file_name)
  
}

#Get the name of the class
class <-  class_com_names[sapply(class_com_names, function(x) grepl(x, file_name, ignore.case = TRUE))]

#Get the file number
numb <- gsub(class, "", file_name) %>% str_split(pattern = " ") 
numb <- numb[[1]][2]

#Reconstruct original file name
og <- paste0(class," (", numb,")")

#New name image
img_new_file <- paste0(og, "_man.jpg")
img_new_file_path <- file.path("C:/Users/david/Documents/Training_val_images_sm/images/train",img_new_file)


#New name txt
txt_new_file <- paste0(og, "_man.txt")
txt_new_file_path <- file.path("C:/Users/david/Documents/Training_val_images_sm/labels/train",txt_new_file)


#Copy images
img_origin <- file.path(img_dir, test)

if(file.copy(from = img_origin, to = img_new_file_path, overwrite = TRUE)){
  print(paste0("Copied ", img_new_file))
}else{
  print(paste0("Failed to copy ", img_new_file))}

#Copy txt files
txt_origin <- file.path(lab_dir, paste0(file_no_ext, ".txt"))


if(file.copy(from = txt_origin, to = txt_new_file_path, overwrite = TRUE)){
  print(paste0("Copied ", txt_new_file))
}else{
  print(paste0("Failed to copy ", txt_new_file))}
}
