#Create an Image_prepared_metadata.csv file
#Where each line is an instance

source("Path_setup.R")
library(dplyr)
library(jsonlite)

lab_dir <- file.path(train_pic_path, "labels", "train")

txt_files <- list.files(lab_dir, full.names = T, recursive = T)

json_data <- jsonlite::fromJSON(annotation_json)

class_og_name <- json_data$categories

#class_og_name$id <- c(0:(nrow(class_og_name)-1))

df_list <- vector("list", length = length(txt_files))

for(file in txt_files){
  
  lines <- readLines(file)
  
  classes <-  lapply(lines, function(.){strsplit(.,split = " ") %>% unlist() %>% .[1]
  } )  
  
  # 2) build the data-frame
  df_list[[which(file == txt_files)]] <- data.frame(
    file = file,
    line = seq_along(lines),
    class = class_og_name[which(class_og_name$id == classes), "name"]
  )
  
  }
  
meta_df <- do.call("rbind", df_list)

write.csv(meta_df, file.path(train_pic_path, "Image_prepared_metadata.csv"))
