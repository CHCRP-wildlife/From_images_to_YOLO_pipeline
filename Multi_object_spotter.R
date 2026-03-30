#Find files with multiple instances

source("Path_setup.R")

library(jsonlite)
library(dplyr)


#Go through bounding boxes, 

bbox_files <- list.files(file.path(train_pic_path, "labels", "train_bbox"), full.names = T, recursive = T)

#Create a mid foldder
dir.create(file.path(train_pic_path, "labels", "mult"))

for(file in bbox_files){
  
  lines <- readLines(file)
  
  if(length(lines)>1){
    
    new_name = file.path(train_pic_path, "labels", "mult", basename(file))
    
    if(file.copy(file, new_name)){
      
      print(glue::glue("Copied {new_name}"))
      
    }
    
    
    
    
  }
  
  
  
}
