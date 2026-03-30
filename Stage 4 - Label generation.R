

################################################################################
################################################################################


#           - - - - - STAGE 4: LABELS GENERATION - - - - -


################################################################################
################################################################################


# The MegaDetector object detector model identifies objects in the images distinguishing them in three categories (humans, animals, vehicles), and When none of them is present it tags the image as empty. 
# The model produces a result file in .json format containing the coordinates of the bounding boxes for the subjects detected, the class to which they belong and the confidence level of the predictions

# The following code extracts the results of MegaDetector, assigns to each image the numeric values associated to the class contained based on the image name and data.yaml file
# Then, the coordinates of the bounding boxes are converted in a format suitable for YOLO models. 
# With all the above information, the code produces a text file (label) for each image to store the transformed coordinates along with the class numeric value
# Finally, images in which the MegaDetector model did not find anything are removed

# Load the functions file
# source(".../Supplementary 1 - Main_functions.R")
source("Path_setup.R")
source("Class_names.R")
library(dplyr)
source(path_func)


# Define the folder in which the labels for the training images will be stored within the dataset directory
dataset_dir <- train_pic_path
lab_tr_dir <- file.path(dataset_dir, "labels", "train")
img_tr_dir <- file.path(dataset_dir, "labels", "train")



 library(jsonlite)
 library(dplyr)
 library(tidyr)
 library(purrr)
 library(stringr)
library(data.table)
library(magick)

# Parse the JSON data
#Find the .json file
json_file = list.files(MD_dir, full.names = T, pattern = ".json") %>% file.info() %>%
  filter(!grepl("TIMELAPSE", rownames(.) )) %>% filter(mtime == max(mtime))



#json_data <- fromJSON("C:/Users/.../yolo_train.json")
json_data <- jsonlite::read_json(rownames(json_file))  #choose the yolo_train.json file from stage 3


class_key <- read.csv(class_key_path)

class_map <- read.csv(annotation) %>% left_join(class_key, by = "class") %>%
  mutate(Original_name =  file)

training_key <- read.csv(file.path(train_pic_path, "Training_key.csv")) %>% left_join(class_map)

class_img_list = training_key %>% mutate(file = Training_name) %>% 
  select(file, class_id, class, nb_obj)

#Training pictures directory
train_dir <- paste0(dataset_dir,"/images/train")

#Create a directory in which the images that require manual bounding boxes are stored

# # If the directory exists, remove its contents
# if (dir.exists(manual_bbox_dir)) {
#   unlink(manual_bbox_dir, recursive = TRUE)  # Deletes the directory and its contents
# }

manual_bbox_dir <- paste0(dataset_dir,"/images/manual")
dir.create(manual_bbox_dir)

manual_bbox_label_dir <- paste0(dataset_dir,"/labels/manual")
dir.create(manual_bbox_label_dir)



###################
#NEW
###################

json_to_dt <- function(det_list) {
  rbindlist(
    lapply(det_list, function(x) {
      # Skip if no detections
      if (length(x$bbox) == 0) return(data.table(
        file       = x$img_id,                 # same file repeated for each bbox
        category   = unlist(x$category),
        confidence = unlist(x$confidence),
        bbox_xmin       = NA,
        bbox_ymin       = NA,
        bbox_xmax      = NA,
        bbox_ymax     = NA
      ))
      
      # Turn list of bbox into a matrix: one row per detection, 4 cols
      bb <- t(vapply(x$bbox, unlist, numeric(4)))
      colnames(bb) <- c("bbox_xmin", "bbox_ymin", "bbox_xmax", "bbox_ymax")
      
      data.table(
        file       = x$img_id,                 # same file repeated for each bbox
        category   = unlist(x$category),
        confidence = unlist(x$confidence),
        bbox_xmin       = bb[, "bbox_xmin"],
        bbox_ymin       = bb[, "bbox_ymin"],
        bbox_xmax       = bb[, "bbox_xmax"],
        bbox_ymax       = bb[, "bbox_ymax"]
      )
    }),
    use.names = TRUE,
    fill = TRUE
  )
}

det_dt <- json_to_dt(json_data$annotations)

det_dt$file <- gsub("\\\\", "/",det_dt$file)


# Write to CSV
fwrite(det_dt, "detections.csv")



#Yolo labels are formated as relative coordinates,
#Megadetector provides absolute coordinates

#We'll need all image sizes

# det_dt is your detections table
img_files <- det_dt$file

get_img_size <- function(path) {
  info <- image_info(image_read(path))
  data.frame(
    file   = path,
    width  = info$width,
    height = info$height
  )
}

img_sizes <- map_dfr(img_files, get_img_size)

# Join sizes back to detections
setDT(img_sizes)
setDT(det_dt)
setDT(class_img_list)

det_dt <- det_dt[img_sizes, on = "file"]

det_dt[, `:=`(
  x_center = (bbox_xmin + (bbox_xmax-bbox_xmin)/2) / width,
  y_center = (bbox_ymin + (bbox_ymax-bbox_ymin)/2) / height,
  bbox_w    = (bbox_xmax-bbox_xmin) / width,
  bbox_h    = (bbox_ymax-bbox_ymin) / height
)]





det_class <- det_dt[class_img_list[, c("file", "class_id", "nb_obj", "class")], on = "file"]

#Create a .txt files in yolo format
create_text_file <- function(image_name, dt, label_dir) {
  # Create a data frame for the current image
  image_data <- dt[dt$file == image_name, ]
  file_name <- tools::file_path_sans_ext(basename(image_name))
  
  # Define the text file name based on the image name
  txt_file_name <- file.path(label_dir, paste0(file_name, ".txt"))
  
  # Open the text file for writing
  txt_file <- file(txt_file_name, "w")
  
  # Write the category and bbox values to the text file
  for (i in 1:nrow(image_data)) {
    cat(image_data$class_id[i], 
        image_data$x_center[i], 
        image_data$y_center[i], 
        image_data$bbox_w[i], 
        image_data$bbox_h[i], 
        sep = " ", 
        file = txt_file)
    cat("\n", file = txt_file)  # Add a newline
  }
  
  # Close the text file
  close(txt_file)
  
  cat("Created text file:", txt_file_name, "\n")
}

library(tools)

#Create only .txt files for images that have detections
#Should also ensure that the nb of objects detected by MD matches the manual annotations

det_class <- det_class %>% group_by(file) %>% mutate(MD_obj = n())



to_yolo_df <- det_class %>%  filter(!is.na(x_center) & MD_obj == nb_obj) %>% select(file) %>% unique() %>% as.vector()


lapply(to_yolo_df$file, create_text_file, dt = det_class, label_dir = lab_tr_dir)

#Images that were not properly interpreted by MD should be moved to a manual review folder
to_manual_df <- det_class %>% filter(class != "Background") %>% filter(is.na(x_center)|MD_obj != nb_obj) %>% select(file) %>% unique() %>% as.vector()

for(file in to_manual_df$file){
  
  base_name <- basename(file)
  
  new_name <- file.path(manual_bbox_dir, base_name)
  
  if(file.rename(file, new_name)){
    
    print(paste0(base_name, " moved to manual review"))
  }
  
  
  
}


#If there are any images in a manual review folder, move them to training (both labels and images)


if(!identical(revised_img_path, character(0))){
  print("MANUAL is TRUE")
  #Get all .txt files from the manual review folder
  
  man_fold <- revised_img_path
  
  txt_files <- list.files(man_fold, recursive = T, pattern = ".txt", full.names = T)
  
  #With some software like Roboflow, the image extension is included within the image name, also for the .txt file
  #So we need to be extra cautious when selecting image files
  imgs_all <- list.files(
    man_fold,
    recursive  = TRUE,
    full.names = TRUE
  )
  
  ext <- tolower(tools::file_ext(imgs_all))
  imgs <- imgs_all[ext %in% c("jpg", "jpeg", "png", "JPG", "JPEG", "PNG")]
  
  #Move .txt files
  for(file in txt_files){
    
    base_name <- tools::file_path_sans_ext(file) %>% basename()
    
    new_name <- file.path(lab_tr_dir, paste0(base_name, "_man.", tools::file_ext(file)))
    
    if(file.copy(from = file, to = new_name)){
      print(paste0("Copied ", base_name, " to ",lab_tr_dir))
    }
    
    
  }
  
  #Move images
  for(file in imgs){
    
    base_name <- tools::file_path_sans_ext(file) %>% basename()
    
    new_name <- file.path(img_tr_dir, paste0(base_name, "_man.", tools::file_ext(file)))
    
    if(file.copy(from = file, to = new_name)){
      print(paste0("Copied ", base_name, " to ", img_tr_dir))
    }
    
  }
  
}














############################
#NEW
############




# Count the number of images remaining for each class after removing the ones in which MegaDetector did not find subjects

train_images_N <- data.frame(class= class_com_names,
                                  Numbers=unlist(lapply(class_com_names, get_image_number, dest_dir = img_tr_dir)))

print(train_images_N)

