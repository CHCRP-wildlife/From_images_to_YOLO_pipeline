##Ajust the class of all .txt files
source("Path_setup.R")
source("Class_names.R")
source(path_func)

library(dplyr)


#Remove undesired images and files

lab_dir <- file.path(train_pic_path, "labels", "train")

meta <- read.csv(file.path(train_pic_path, "Image_prepared_metadata.csv"))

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

#Which classes remain in the dataset?

remain_class <- meta %>% filter(file %in% file_list) %>% select(class) %>% unique()

# remain_class <- rbind(remain_class, data.frame(class = "asiactic_black_bear")) %>%
#   reorder(class)

remain_class <- remain_class[order(remain_class[,'class']), ] 

#This should be pasted in Class_names.R
dput(remain_class)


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
  
  for(l in c(1:length(lines))){
    
    #What's the class of this line?
    
    class <- meta[which(meta$file == file & meta$line == l), "class"]
    
    if(identical(class, character(0))) {
      
      move_to_trash <- gsub("train", "_trash",file)
      
      if(file.rename(file, move_to_trash)){
        print(glue::glue("File not in metadata, moved {file} to _trash folder"))
      }
      
     
    }else{
    
    id <- which(remain_class== class) -1
    
    
    # Split the first line into elements (class_id x_center y_center width height)
    elements <- strsplit(lines[l], " ")[[1]]
    
    # Change the class_id (first element)
    elements[1] <- as.character(id)
    
    # Reconstruct the modified line
    lines[l] <- paste(elements, collapse = " ")
    }
  }
  
  all_lines <- paste(lines, collapse = "\n")
  # Write back to the file
  writeLines(all_lines, file, sep = "")
  
  print(paste("Updated class ID in", file))
  
  
}



#Overwrite the .yaml file

new_class <- remain_class

names_section <- paste0("  ", seq_along(new_class) - 1, ": ", new_class)


cat_sp_key <- data.frame(class_id = seq_along(new_class) - 1, class = new_class)

saveRDS(cat_sp_key, file.path(train_pic_path,"cat_sp_key.RDS"))

data.content <- c(
  "# Ultralytics YOLO custom training data.yaml file",
  "",
  "# Train/val sets",
  paste0("path: ", noquote(train_pic_path)), 
  "train: images/train                        # train images (relative to 'path')",
  "val: images/val                            # validation images (relative to 'path')",
  "",
  "# Classes (list of the abbreviatons of common names for the class/categories we want the model to detect and identify)",
  "names:",
  names_section
)
# File path
data_file_path <- paste0(run_dir,"/","data.yaml")

dir.create(dirname(data_file_path))

# Write the file
writeLines(data.content, data_file_path)

#Rewrite metadata

file_list = list.files(lab_dir, full.names = T)

meta_new <- metadata_detail(file_list, new_class)

write.csv(meta_new, file.path(train_pic_path, "Image_prepared_metadata.csv"))

