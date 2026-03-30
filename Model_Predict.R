################################################################################
################################################################################


#      - - - - - STAGES 9: Model predict - - - - -


################################################################################
################################################################################


#IMPORTANT: make sure addresses at which images and models are stored do not contain spaces, otherwise the training script will not work
#IMPORTANT: make sure that the model names themselves do not contain spaces, otherwise the training script will not work
#IMPORTANT: Running model training for the first time requires internet connection to download the basic architecture model (yolov8n.pt and yolov8m.pt in this case)

# Load the functions file

source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)
library(reticulate)
library(stringr)
library(utils)
library(dplyr)
# Load the working environment
#### train_env_path comes from Path_setup.R
reticulate::use_python(paste0(py_venv_path,"/Scripts/python.exe"),required=T)

# Activate the working environment for YOLOv11
reticulate::use_virtualenv(py_venv_path, required = TRUE)


#Get the directory that will store the prediction (alredy set up in Path_setup.R)
pred_path
dir.create(pred_path)

#At which threshold confidence would you like the model to return a detection?
conf = 0.8


py_run_string(paste("import os; os.chdir('", run_dir, "')", sep = ""))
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
inference_path <- raw_pic_path
  #file.path(train_pic_path, "images", "test")
# Use list.dirs() to list the sub-folders (recursive = TRUE)
subfolder_inf_names <- list.dirs(inference_path, full.names = TRUE, 
                                 recursive = T) 

subfolder_inf_names <- subfolder_inf_names[which(grepl("202", subfolder_inf_names))]
#subfolder_inf_names <- subfolder_inf_names[-1] #remove the first name (usually empty value)

#Create list of subfolder to receive the predictions
prediction_subfolder = gsub(inference_path, pred_path, subfolder_inf_names)
lapply(prediction_subfolder, dir.create, recursive = T)

command_pred <- list()


#Find latest training
model <- list.files(file.path(train_pic_path), recursive = T, pattern = "best.pt", full.names = T) %>%last()




# Iterate through sub-folder names and create corresponding 'yolo predict' commands

for (i in c(1:length(subfolder_inf_names))) {
  subfolder = subfolder_inf_names[i]
  command <- paste(
    "yolo track",
  #  glue::glue("model={run_dir}/runs/segment/{train2[length(train2)]}/weights/best.pt"),     # this argument defines the path to the model to use for inference
    glue::glue("model={model}"),
    paste0("source=", subfolder), # this argument defines the directory and sub-folders containing the images
    "device=0",                      # For non-NVIDIA users working on CPU, use device=cpu
    paste0("conf=", conf),                      # confidence threshold for detection (confidence threshold to accept a classification)
    "save=False",                     # whether or not to save a copy of the picture with the bounding boxes
    "save_txt=True",                 # whether or not to save the results of the process in a text file
    "save_conf=True",                # whether or not to save the confidence level of the model guesses
    "imgsz=640",                    # image size for the inference task should match the image size for the trained model
#    "agnostic_nms=True",
#    "visualize = True",
#    "show = True",
    paste0("project=", shQuote(prediction_subfolder[i])),
    #"name=predictions",
    #"exist_ok=True",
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

# 
# ###TO PREDICT IN ONE FOLDER DIRECTLY
# 
# command6 <- glue::glue("yolo predict model=C:/Users/david/Documents/Train_sm/Model_training_20_workers_batch_9_to_12/training/Run_full_seg/Train_sm/Training_results/runs/segment/train/weights/best.pt source={file.path(train_pic_path, 'images', 'test')} device=0 conf=0.6 save=True save_txt=True save_conf=True imgsz=1280")
# 
# system(command6)
# 
# 
# ###TO PREDICT IN ONE FILE DIRECTLY
# 
# command6 <- glue::glue("yolo track model=C:/Users/david/Documents/Train_sm/Model_training_20_workers_batch_12_large/training/Run_full_seg/Train_sm/Training_results/runs/segment/train/weights/best.pt source=C:/Users/david/Documents/GitHub/Doctorat/camera_trap_workflow-main/camera_trap_workflow-main/data/images_renamed_myproject/salluit/SBH10/2023/SBH10_2024-01-21_0134.JPG device=0 conf=0.01 save=True save_txt=True save_conf=True imgsz=1280")
# 
# system(command6)
# 
# #Try tracking
# 
# command6 <- glue::glue("yolo track model=C:/Users/david/Documents/Train_sm/Model_training_20_workers_batch_12_large/training/Run_full_seg/Train_sm/Training_results/runs/segment/train/weights/best.pt source=C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Analyses/Track_test device=0 conf=0.01 save=True save_txt=True save_conf=True imgsz=1280")
# 
# system(command6)
# 

