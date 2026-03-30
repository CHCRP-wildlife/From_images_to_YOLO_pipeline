

#            - - - - - STAGE 2: DATA PREPARATION - - - - - -



# Model training requires:
# 1) a set of camera trap images stored in a directory (potentially with many subfolders)
# 2) a .csv file containing image annotations at the class level for at least a part of the images from point 1
# The .csv must have at least 5 columns:
# 2.2: Address, in character format. Full path to the location of each picture in their storing folder
# 2.3: PhotoType, in character format. Whether each picture was empty (Blank), contained an animal (Animal) or something unidentified (Unidentifiable)
# 2.4: class, in character format. The latin name of the class in each picture, empty cell when nothing is found
# 2.5: Time, in character format. The time at which each picture was taken in "%H:%M:%OS"
# 2.6: class2, in charcater format. The latin name of a second class found in the pictures, if any, or an empty cell when no class other than the first is found

source("Path_setup.R")
source("Class_names.R")
source("Training_parameters.R")

library(dplyr)
library(fs) 
library(tools)
library(stringr)

# Load the functions for image elaboration, stored in the Main_functions.R file

source(path_func)

# Read the .csv file with annotations for previously tagged images

data <- read.csv(annotation)


write.csv(data, file.path(train_pic_path, "Image_metadata_prepared.csv"))


#Filter out classes that are not within the selected classes in "Class_names.R"
###and that have more than one individual
class_data <- data %>% filter(class %in% class_names)

empty_data <- data %>% filter(is.na(class)|class == ""|class == "Background"|class == "empty") 

  
# Create a directory to store pictures and labels for model training

# The directory must have the following structure:
 
# .../images/train
#        .../val
# .../labels/train
#        .../val

# Create the main directory 
dataset_dir <- train_pic_path  #Full path to the location you want to store the images for model training
dir.create(dataset_dir, showWarnings = FALSE)

# Create the sub-folders
img_tr_dir <- file.path(dataset_dir, "images", "train")
img_val_dir <- file.path(dataset_dir, "images", "val")
img_test_dir <- file.path(dataset_dir, "images", "test")



lab_tr_dir <- file.path(dataset_dir, "labels", "train")
lab_val_dir <- file.path(dataset_dir, "labels", "val")
lab_test_dir <- file.path(dataset_dir, "labels", "test")


dir.create(img_tr_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(img_val_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(lab_tr_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(lab_val_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(lab_test_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(img_test_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(empty_img_path, recursive = TRUE, showWarnings = FALSE)



#Delete pictures in folders in they already exists
# 
# file.remove(list.files(img_tr_dir, full.names = TRUE))
# file.remove(list.files(img_val_dir, full.names = TRUE))
# file.remove(list.files(img_test_dir, full.names = TRUE))
# 
# file.remove(list.files(lab_tr_dir, full.names = TRUE))
# file.remove(list.files(lab_val_dir, full.names = TRUE))
# file.remove(list.files(lab_test_dir, full.names = TRUE))
# 

# Create a .yaml file named data.yaml containing the paths to image training and validation sub-folders and the abbreviations of the common names for the target class/categories 
# The order of the abbreviations of common names MUST MATCH the class_com_names vector above

# Create a directory to store all the model runs and the data.yaml file
 #full path to the location you want to use
dir.create(run_dir,recursive=T)

# Define the content of the data.yaml file as follows:
# Example: in our case study we trained a custom class classifier targeting 19 categories in total, including humans and motor vehicles. 
# 14 categories referred to single wildlife class and 3 other referred to broader categories including more then one class (i.e., mart_pol for Martes martes, Martes foina and Mustela putorius; goat_sh for Capra hircus and Ovis aries; cat for Felis silvestris and F. s. catus)

#Create the common name - class number equivalence vector from the class_com_name object

names_section <- paste0("  ", seq_along(class_com_names) - 1, ": ", class_com_names)


cat_sp_key <- data.frame(class_id = seq_along(class_com_names) - 1, class = class_com_names)

saveRDS(cat_sp_key, file.path(train_pic_path, "cat_sp_key.RDS"))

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

# Write the file
writeLines(data.content, data_file_path)



# Copy a user-defined number of previously tagged images 
#to perform training and validation
source("Training_parameters.R")
source("Class_names.R")
source("Path_setup.R")
source(path_func)


# DEFINE THE NUMBER OF IMAGES PER class
# This number will include both the training and the validation images
# Example: in our case study we selected 1250 images per class and divided 
#them in a training set of 1,000 images 
#and a validation set of (approx.) 250 images

# Define the number of images per class to collect
num_images <- img_p_class

# Process the previously tagged images and select the number of images 
#to copy for each target class/category:
# That number corresponds to num_images when enough pics are available,
#otherwise all the images are included


total_images_per_class <- c()
  

rm("Training_key_all")
rm("Training_key")


for (i in seq_along(class_names)) {
  class_name <- class_names[i]
  split_class_names <- unlist(strsplit(class_name, " \\| "))  # Split the class name if it contains "|"
  total_images_per_class[i] <- sum(
    sapply(split_class_names, function(split_name) {
      length(class_data$class[class_data$class == split_name])
    })
  )
  # Copy the selected num_images when more than that are available, copy all the available ones otherwise
  total_images_per_class[i] <- ifelse(total_images_per_class[i] >= num_images, num_images, total_images_per_class[i])   
}

# Loop through each class and proceed to copy and rename the pictures based on the class contained

# copy_and_rename_images: this function uses the data contained in the .csv database to copy the defined number of images for each class (total_images_per_class) to a selected folder (img_tr_dir is the default value here)
# The function balances among color and black/white images based on the values of sunset and sunrise provided 
# In case there are enough pictures, the function randomly selects half color and half black/white images. When one of the two groups (color or black/white) has less than half the defined number of images, it takes all the images from the group with less images, and randomly select the remaining ones from the other group
# The copies are renamed based on the class_com_names and a progressive number is added

# set sunset and sunrise here (average sunset and sunrise times for a given study area usually represent reliable proxies for the switch between color and black/white pictures for commonly used Passive Infrared sensor camera traps)

# class_data$class2 <- ""

#class_data$file = file.path(pic_path, class_data$file)

for (i in 1:length(class_names)) {
  class_name <- class_names[i]
  class_com_name <- class_com_names[i]
  total_images <- total_images_per_class[i]

  if (total_images > 0) {
    cat("Processing images for class:", class_name, "\n")

    # Call the function for the current class
    ##the split_col object comes from "Training_parameters.R" and defines wheter we are balancing the training dataset between color and black and white pictures

      
      if(!exists("Training_key_all")){
        Training_key_all <- data.frame(Training_name = c(), Original_name = c())
      }
      
    Training_key <- copy_and_rename_images_no_split(class_data, class_name, class_com_name, img_tr_dir, total_images) 
    
    Training_key_all <- rbind(Training_key, Training_key_all)
    write.csv(Training_key_all, file = paste0(train_pic_path, "/Training_key.csv"))
        
    cat("Finished processing images for class:", class_name, "\n")
  } else {
    cat("Skipping class:", class_name, " (No images requested)\n")
  }
}


#Now move empty images in the empty image folder
token = 1
for(file in empty_data$file){
  
  extension = file_ext(file)
  new_name = file.path(empty_img_path, paste0("Background (", token,").", extension))
  
  if(file.copy(file, new_name)){
    
    print(paste("Copied", basename(file), "to", basename(new_name) ))
    
  }
  
  token = token + 1
  
}




