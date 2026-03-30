source("Path_setup.R")
source("Class_names.R")

train_key <- read.csv(file.path(train_pic_path,"Training_key.csv"))

#Copy and rename files 

copy_from_key = function(i){
  
  if(file.copy(from = train_key$Original_name[i], to = train_key$Training_name[i])){
    cat(paste("Copied", train_key$Original_name[i], " to ", train_key$Training_name[i], "\n"))
  }else{
    cat(paste("Failed to copy", train_key$Original_name[i], " to ", train_key$Training_name[i], "\n"))
    
  }
  
  
}

lapply(seq_len(nrow(train_key)), copy_from_key)

#Find files which were not copied

key_list <- list(train_key$Training_name)

img_list <- list.files(file.path(train_pic_path, "images", "train"))

diff <- setdiff(key_list, img_list)
