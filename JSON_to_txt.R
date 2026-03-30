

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

library(jsonlite)
library(dplyr)

json_data <- jsonlite::fromJSON(annotation_json)

#Create a .csv of annotations

pics <- json_data$images
labs <- json_data$annotations


class_per_image = labs %>%
                    group_by(image_id) %>%
                    reframe(nb_class = length(unique(category_id)))

pl <- pics %>% left_join(labs[, c("image_id", "sequence_level_annotation", "category_id", "bbox")], by = c("id"="image_id"))

#These are the pictures that have been loaded
#all_pics <- list.files(pic_path, recursive = T)

#pl$file_name <- gsub("public/lao/", "", pl$file_name)

#pl <- pl %>% filter(file_name %in% all_pics)

library(ggplot2)

ggplot(data = json_data$categories, aes(x = name, y = log(count))) +
  geom_col() +
  geom_hline(yintercept = log(1000)) +
  geom_hline(yintercept = log(100))


c_names <- json_data$categories[, c("id", "name")]

pl <- pl %>% left_join(c_names, c("category_id" = "id"))

pl <- pl %>% filter(grepl("public", file_name))

#Sample 10 pictures per class
sel_list <- vector(mode = "list", length = length(c_names$name))
for(class in c_names$name){
  
  ln <- which(c_names$name == class)
  
  sub_pl <- pl %>% filter(name == class)
  
 # if(ct[which(ct$class ==c), "train"] > img_train){
    
    sel_list[[ln]] <- slice_sample(sub_pl, n = 1000, replace = FALSE)
  
}

sub_1000 <- do.call("rbind", sel_list)

#Create urls file

sub_1000$urls <- paste0("https://lilawildlife.blob.core.windows.net/lila-wildlife/swg-camera-traps/", sub_1000$file_name)
sub_1000$long_file_name <- paste0("swg-camera-traps/", sub_1000$file_name)

writeLines(sub_1000$urls, file.path(train_pic_path, "urls.txt"))
writeLines(sub_1000$long_file_name, file.path(train_pic_path, "relpaths.txt"))

#Remove already downloaded files

# downloaded <- list.files(file.path("F:/swg-camera-traps/lila-wildlife/"), recursive = T, full.names = T)
# 
# down <- gsub("F:/swg-camera-traps/lila-wildlife/","", downloaded)
# 
# lfn <- sub_1000 %>% filter(!long_file_name %in% down)



#Create new name for images

for(class in c_names$name){
  
  counter <- 1
  
  files <- sub_1000[which(sub_1000$name == class), "file_name"] %>% unique()
  
  for(file in files){
    
    sub_1000[which(sub_1000$file_name ==file), "new_name"] <- paste0(sub_1000[which(sub_1000$file_name ==file), "name"], "_",
                                                                     sub_1000[which(sub_1000$file_name ==file), "location"],"_(", counter, ")")
    
    counter <- counter + 1
  }
}

count_names <- sub_1000 %>%
                group_by(new_name) %>%
                reframe(count = n())

count_names <- sub_1000 %>%
  group_by(file_name) %>%
  reframe(count = n())

#Convert bbox coordinates to yolo

line <- sub_1000[which(sub_1000$name != "empty"),]
line <- line[1,]
line$bbox

library(dplyr)
library(purrr)

coco_to_yolo <- function(bbox, width, height){
  # bbox should be numeric vector: [x_min, y_min, width, height]
  x <- bbox[1]
  y <- bbox[2]
  w <- bbox[3]
  h <- bbox[4]
  
  # convert COCO (top-left x,y,w,h) → YOLO (x_center, y_center, w, h), normalized
  x_center <- (x + w / 2) / width
  y_center <- (y + h / 2) / height
  w_norm <- w / width
  h_norm <- h / height
  
  return(c(x_center, y_center, w_norm, h_norm))
}

sub_yolo <- sub_1000 %>%
  mutate(yolo_bbox = pmap(list(bbox, width, height), coco_to_yolo))

#Select only classes that are present at 5 sites or more

class_site <- sub_yolo %>%
  group_by(name) %>%
  mutate(country = ifelse(grepl("lao", file_name), "lao", "vietnam")) %>%
  reframe(nb_site = length(unique(location)),
          nb_country = length(unique(country))) %>%
  filter(nb_site >=5)

sub_yolo_site = sub_yolo %>% filter(name %in% class_site$name)


# #ONLY MOVE PICTURES THAT HAVE BEEN DOWNLOADED
# 
# loaded <- list.files(pic_path, full.names = T, recursive = T)
# loaded <- gsub("F:/swg-camera-traps/lila-wildlife/", "", loaded)
# 
# sub_load <- sub_yolo_site[which(sub_yolo_site$long_file_name %in% loaded),]



#Migrate the selected picture in training folders.
train_folder <- file.path(train_pic_path, "images", "train")
dir.create(train_folder, recursive = T)

#Change filenames
#sub_yolo$file_name <- gsub("public/lao/", "", sub_yolo$file_name)

for(i in c(1:nrow(sub_yolo_site))){
  
  original_path <- file.path(pic_path, sub_yolo_site[i, "file_name"])
  
  new_name <- file.path(train_folder, paste0(sub_yolo_site[i, "new_name"], ".jpg") )
  
  if(file.copy(original_path, new_name)){
    
    print(glue::glue("Created {new_name}"))
  }
  
  
}

#Move empty pictures 

empty_dir <- file.path(train_pic_path, "images", "empty")
dir.create(empty_dir)

empty_imgs <- list.files(train_folder, pattern = "empty")

for(file in empty_imgs){
  
  original_path <- file.path(train_folder, file)
  
  new_name <- file.path(empty_dir, file )
  
  if(file.rename(original_path, new_name)){
    
    print(glue::glue("Created {new_name}"))
  }
  
  
}




#Create new .txt files
txt_dir <- file.path(train_pic_path, "labels", "train")
dir.create(txt_dir, recursive = T)


for(file in sub_yolo_site$new_name){
  
  class <- sub_yolo_site[which(sub_yolo_site$new_name == file), "category_id"]
  
  bbox <- sub_yolo_site[which(sub_yolo_site$new_name == file), "yolo_bbox"]
  
  lines <- vector("list", length = length(class))
  
  if(!identical(numeric(0), bbox[[1]])){
  for(l in c(1:length(bbox))){
    
    elements <- vector("numeric", length = 5)
    
    # Split the first line into elements (class_id x_center y_center width height)
    elements[2:5] <- bbox[l][[1]]
    
    # Change the class_id (first element)
    elements[1] <- as.character(class[l])
    
    # Reconstruct the modified line
    lines[l] <- paste(elements, collapse = " ")
    
  }
  }else{
    
    lines <- ""
    
  }
  
  new_txt <- file.path(txt_dir, paste0(file,".txt"))
  
  # Write back to the file
  writeLines(unlist(lines), new_txt)
  
  print(paste("Created txt file in", new_txt))
  
  
}



 
########################height###############################



source("Class_names.R")
library(dplyr)
source(path_func)

# Define the folder in which the labels for the training images will be stored within the dataset directory
dataset_dir <- train_pic_path
lab_tr_dir <- file.path(dataset_dir, "labels", "train")

setwd(lab_tr_dir)

# #install.packages(c("jsonlite","tidyr","purrr"))
 library(jsonlite)
 library(dplyr)
 library(tidyr)
 library(purrr)
 library(stringr)

# Parse the JSON data
#json_data <- fromJSON("C:/Users/.../yolo_train.json")
json_data <- jsonlite::fromJSON(paste0(run_dir,"/yolo_train.json"))  #choose the yolo_train.json file from stage 3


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

#Copy the images which have no bbox in another folder to annotate manually 

###Extract file names of bbox-less images

bbl_list <- json_data$images %>% mutate(unlist = (sapply(detections, unlist))) %>% filter(sapply(unlist, is.null)) %>% mutate(image_path = paste0(train_dir, "/", file)) %>% select(image_path)


# Loop through each image path and copy to the destination directory
  for (image_path in bbl_list$image_path) {
    if (file.exists(image_path)) {
      # Extract the file name from the image path
      file_name <- basename(image_path)
      
     
      # Construct the destination file path with progressive number
      destination_path <- file.path(manual_bbox_dir, file_name)
      
      # Copy the image to the destination directory
      file.copy(image_path, destination_path)
      
    #  cat("Copied:", image_path, "to", destination_path, "\n")
      
    } else {
     # cat("File not found:", image_path, "\n")
    }
  }


# Filter the dataset retaining only the images.file and the images.detections columns
json_df <- as.data.frame(json_data)
labels_df <- json_df %>%
  select(images.file,images.detections)

# Extract images.file and bbox attributes
labels_extracted <- labels_df %>%
  transmute(images.file, bbox = map(images.detections, pluck, "bbox"))

# Unnest bbox to separate the list into rows
labels_unnested <- labels_extracted %>%
  unnest(cols = bbox)

# Separate the bbox column into four numeric columns and remove "c(" and ")"
labels_separated <- labels_unnested %>%
  separate(bbox, into = c("bbox_1", "bbox_2", "bbox_3", "bbox_4"), sep = ", ", convert = TRUE) %>%
  mutate(
    bbox_1 = gsub("^c\\(", "", bbox_1),
    bbox_4 = gsub("\\)$", "", bbox_4)
  )

# Convert the new columns to numeric format
labels_separated$bbox_1 <- as.numeric(labels_separated$bbox_1)
labels_separated$bbox_4 <- as.numeric(labels_separated$bbox_4)

# Create a new column based on class common names (in the same order as in the data.yaml file) 
# The code associates the name of the image with the corresponding numeric value

labels_class <- labels_separated %>%
  mutate(
    # Create a column with the class common name numerical category
    category = sapply(images.file, function(file) {
      match <- which(str_detect(file, class_com_names))
      if (length(match) > 0) match[1] - 1 else NA_integer_
    })
  )

# Reorder the columns from the labels_class dataframe
labels_def <- labels_class[, c(1,6,2:5)]

# calculate_yolo_coordinates: convert the Megadetector coordinates (in xmin, ymin, width, height)
# to yolo-compatible ones (in x_center, y_center, width, height)

# Create an empty vector to store YOLOv8-compatible coordinates
yolo_coordinates <- character(0)

# Iterate the function to calculate xcenter and ycenter for all the bounding boxes in all images
for (i in 1:nrow(labels_def)) {
  row <- labels_def[i, ]
  yolo_coord <- calculate_yolo_coordinates(row)
  yolo_coordinates <- c(yolo_coordinates, yolo_coord)
}

# Add the YOLOv8-compatible coordinates as a new column
labels_def$yolo_format <- yolo_coordinates

# Use the separate function to split x_center and y_center into separate columns
labels_def <- labels_def %>%
  separate(yolo_format, into = c("x_center", "y_center"), sep = " ")


# Split the data frame by unique image names
unique_images <- unique(labels_df$images.file)

# create_text_file: function to create the text files (labels) for each image, containing the YOLO-compatible coordinates of the bounding boxes for each subject and the numeric values associated to the class contained based on image name and data.yaml file 
# The labels are stored in the labels/train folder (working directory)

lapply(unique_images, create_text_file)


# Remove the images in which the MegaDetector model did not find anything and their corresponding labels


library(tools)

# Define the folder containing the training images in the dataset directory
dataset_dir <- train_pic_path
img_tr_dir <- file.path(dataset_dir, "images", "train")

# List all the image files in the directory
image_files <- list.files(img_tr_dir, pattern = "\\.jpg$", full.names = TRUE)


# Iterate through the image files
for (image_file in image_files) {
  # Extract the image file name (without extension)
  image_name <- tools::file_path_sans_ext(basename(image_file))
  
  # Construct the corresponding text file path
  text_file <- file.path(lab_tr_dir, paste0(image_name, ".txt"))
  
  # Check if the text file exists
  if (file.exists(text_file)) {
    # Read the content of the text file
    text_content <- readLines(text_file)
    
    # Check if the text contains "NA NA NA NA NA"   #all components (class, x_center, y_center, width, height are NA)
    if ("NA NA NA NA NA" %in% text_content) {
      # Delete the image file
      file.remove(image_file)
      
      # Delete the text file
      file.remove(text_file)
      
      cat("Deleted:", image_file, "and", text_file, "\n")
    }
  }
}


# Count the number of images remaining for each class after removing the ones in which MegaDetector did not find subjects

train_images_N <- data.frame(class= class_com_names,
                                  Numbers=unlist(lapply(class_com_names, get_image_number, dest_dir = img_tr_dir)))

sum(train_images_N$Numbers)
