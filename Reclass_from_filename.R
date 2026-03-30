##Ajust the class of all .txt files
source("Path_setup.R")
source("Class_names.R")
source(path_func)

library(dplyr)
library(stringr)

#Remove undesired images and files

lab_dir <- file.path(train_pic_path, "labels", "train")

#meta <- read.csv(file.path(train_pic_path, "Image_prepared_metadata.csv"))

#Remove vagrant " " in class names
#meta$class <- gsub(" ", "", meta$class)


#file.remove(list.files(img_dir, full.names = T)[sapply(list.files(img_dir, full.names = T), function(x) any(grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))])
#file.remove(list.files(lab_dir, full.names = T)[sapply(list.files(lab_dir, full.names = T), function(x) any(grepl(paste(c("Insect", "Slug", "Unknown", "sp.", "Others"), collapse = "|"), x)))])

# 
# cfile <- list.files(img_dir, full.names = T, pattern = "chinese serow")
# 
# for(file in cfile){
#   
#   
#   new_name <- gsub("chinese serow", "chinese_serow", file)
#   
#   file.rename(file, new_name)
#   
#   
#   
# }




#Open .txt file and replace the class number

file_list = list.files(lab_dir, full.names = T)
#file_list = file_list[grepl("man2",file_list)]

cat_sp_key <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))

#Which classes remain in the dataset?



img_paths <- list.files(file.path(train_pic_path, "images", "train"), full.names = T, recursive=T)

for(file in file_list){
  
  lines <- readLines(file)
  
  # Ensure file is not empty, if so move image to empty folder
  if (identical(lines, character(0))) {
   # warning(paste("File is empty:", file))
       
    empty_img_name <- find_img_from_txt(file, img_paths = img_paths) %>% unique()
    
    img_new_name <- file.path(empty_img_path, basename(empty_img_name)) %>% unique()
    
    if(identical(empty_img_name, character(0))){
      file.remove(file)
      print(glue::glue("No image for {basename(file)}, deleted"))
      next
    } else if(file.rename(empty_img_name,img_new_name)){
      
      print(glue::glue("Moved {basename(empty_img_name)} with empty images"))
      
      
    }
   # file.remove(file)
    next
  }
  
  #If file is not empty, find class and assign to each line
  #Get the class from the file name
  
  class_id <- cat_sp_key$class_id[str_detect(file, pattern = cat_sp_key$class)]
  
  for(l in c(1:length(lines))){
    
    # Split the first line into elements (class_id x_center y_center width height)
    elements <- strsplit(lines[l], " ")[[1]]
    
    # Change the class_id (first element)
    elements[1] <- as.character(class_id)
    
    # Reconstruct the modified line
    lines[l] <- paste(elements, collapse = " ")
    }
  
  
  all_lines <- paste(lines, collapse = "\n")
  # Write back to the file
  writeLines(all_lines, file, sep = "")
  
  print(paste("Updated class ID in", file))
  
  }



#Rewrite metadata

file_list = list.files(lab_dir, full.names = T)

meta_new <- metadata_detail(file_list, cat_sp_key$class)

write.csv(meta_new, file.path(train_pic_path, "Image_prepared_metadata.csv"))

