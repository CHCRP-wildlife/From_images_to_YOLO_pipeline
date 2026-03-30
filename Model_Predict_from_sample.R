################################################################################
################################################################################


#      - - - - - STAGES 8: OBJECT-CLASSIFIER TESTING - - - - -


################################################################################
################################################################################


#IMPORTANT: make sure addresses at which images and models are stored do not contain spaces, otherwise the training script will not work
#IMPORTANT: make sure that the model names themselves do not contain spaces, otherwise the training script will not work
#IMPORTANT: Running model training for the first time requires internet connection to download the basic architecture model (yolov8n.pt and yolov8m.pt in this case)

# Load the functions file
# source(".../Supplementary 1 - Main_functions.R")
library(here)
setwd(here())
source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)
library(reticulate)
library(stringr)
library(utils)
# Load the working environment
#### train_env_path comes from Path_setup.R
reticulate::use_python(paste0(train_env_path,"/Scripts/python.exe"),required=T)

# Activate the working environment for YOLOv11
reticulate::use_virtualenv(train_env_path, required = TRUE)


#Get the directory that will store the runs results
yolov11_dir <- run_dir

py_run_string(paste("import os; os.chdir('", yolov11_dir, "')", sep = ""))
# Use reticulate to set the environment variable
py_run_string(sprintf("import os; os.environ['KMP_DUPLICATE_LIB_OK'] = 'TRUE'"))

# 
# sample_pic =  sample(list.files("C:/Users/david/Documents/Training_val_images_sm/images/train", full.names = T), size =100, replace = F)
# 
# dir.create(file.path(train_pic_path, "fun"))
# 
# file.copy(from = sample_pic, to = file.path(train_pic_path, "fun"))
# 
# for(file in list.files(file.path(train_pic_path, "fun"), full.names = T)){
#   
#   new_name = gsub(" ", "_", file)
#   
#   file.rename(file, new_name)
#   
#   
# }

# Specify the directory in which the inference images are stored 
inference_path <- file.path(train_pic_path, "images", "test")
# Use list.dirs() to list the sub-folders (recursive = TRUE)
subfolder_inf_names <- list.dirs(inference_path, full.names = FALSE, recursive = TRUE)
subfolder_inf_names <- subfolder_inf_names[-1] #remove the first name (usually empty value)

command_pred <- list()


#Find latest training
train <- list.files(paste0(yolov11_dir,"/runs/segment"))  

train2 <- train[(stringr::str_detect(train, "train"))]



# Iterate through sub-folder names and create corresponding 'yolo predict' commands

for (subfolder in subfolder_inf_names) {
  command <- paste(
    "yolo predict",
  #  glue::glue("model={run_dir}/runs/segment/{train2[length(train2)]}/weights/best.pt"),     # this argument defines the path to the model to use for inference
    glue::glue("model=C:/Users/david/Documents/Train_sm/Model_training_20_workers/training/Run_full_seg/Train_sm/Training_results/runs/segment/train/weights/best.pt"
),
    paste0("source=", inference_path,"/", subfolder), # this argument defines the directory and sub-folders containing the images
    "device=0",                      # For non-NVIDIA users working on CPU, use device=cpu
    "conf=0.3",                      # confidence threshold for detection (confidence threshold to accept a classification)
    "save=True",                     # whether or not to save a copy of the picture with the bounding boxes
    "save_txt=True",                 # whether or not to save the results of the process in a text file
    "save_conf=True",                # whether or not to save the confidence level of the model guesses
    "imgsz=1280",                    # image size for the inference task should match the image size for the trained model
#    "agnostic_nms=True",
#    "visualize = True",
#    "show = True",
    "project=runs/segment",
    paste0("name=",subfolder),
    sep = " "
  )
  
  # Replace backslashes with forward slashes in the source argument
  command <- gsub("\\\\", "/", command)
  
  command_pred <- c(command_pred, list(command))
}

# Print the list of 'yolo predict' commands (should have forward slashes)
print(command_pred)


# Process the images with the custom model

for (i in 1:length(command_pred)){
  system(command_pred[[i]])
}


###TO PREDICT IN ONE FOLDER DIRECTLY

command6 <- glue::glue("yolo predict model=C:/Users/david/Documents/Train_sm/Model_training_20_workers_batch_9_to_12/training/Run_full_seg/Train_sm/Training_results/runs/segment/train/weights/best.pt source={file.path(train_pic_path, 'images', 'test')} device=0 conf=0.6 save=True save_txt=True save_conf=True imgsz=640")

system(command6)



###TO PREDICT ONE PICTURE

command6 <- glue::glue("yolo track model=C:/Users/david/Documents/20_worker_batch_6_7000_pic_640/training/Run_full_seg/Train_sm/Training_results/runs/segment/train/weights/best.pt source=F:/all_pictures/raw_images_myproject/alert/AL01/2025/101RECNX/RCNX0640.JPG device=0 conf=0.5 save=True save_txt=True save_conf=True imgsz=1280")

system(command6)

