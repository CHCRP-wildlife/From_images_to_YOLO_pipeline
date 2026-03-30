################################################################################
################################################################################


#      - - - - - STAGES 8: OBJECT-CLASSIFIER TRAINING - - - - -


################################################################################
################################################################################


# The workflow is defined to perform training in two steps but it is possible to completely customize it
# (also see https://docs.ultralytics.com/yolov5/tutorials/tips_for_best_training_results/)

# The first step is a training at 640 pixels of resolution for 100 epochs 
# We suggest to start from a yolov8m (medium) model, as it results in better performances than the yolov8s (small), but maintains higher training speeds compared to larger models (l and xl)

# The second step is a re-training of the best model from step one at 1280 pixels of resolution for 50 epochs 

# We used the default hyperparameters and online augmentation settings (online augmentation is the one performed within model training)

#IMPORTANT: make sure addresses at which images and models are stored do not contain spaces, otherwise the training script will not work
#IMPORTANT: make sure that the model names themselves do not contain spaces, otherwise the training script will not work
#IMPORTANT: Running model training for the first time requires internet connection to download the basic architecture model (yolov8n.pt and yolov8m.pt in this case)

# Load the functions file
# source(".../Supplementary 1 - Main_functions.R")
#setwd(here())
source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)
library(reticulate)
# Load the working environment
#### train_env_path comes from Path_setup.R
reticulate::use_python(paste0(py_venv_path,"/Scripts/python.exe"),required=T)


# Activate the working environment for YOLOv11
reticulate::use_virtualenv(py_venv_path, required = TRUE)

#Get the directory that will store the runs results
#run_dir <- "C:/Users/david/Documents/Yolo_test/Training_results"
yolov11_dir <- run_dir

#Indicates to the model how to handle the pictures
##Where are the labels, the images, and what are the different classes
source_of_data <- paste0(yolov11_dir,"/","data.yaml") #This file was created in Stage 2 - Data Preparation.R


py_run_string(paste("import os; os.chdir('", yolov11_dir, "')", sep = ""))
# Use reticulate to set the environment variable
py_run_string(sprintf("import os; os.environ['KMP_DUPLICATE_LIB_OK'] = 'TRUE'"))

#update the ultralytics package
#py_install("ultralytics", pip = TRUE)

# First step of training: define the YOLO training command and run it
# At low resolution (640pxl) use batch size: -1 (adjusts it automatically)

# For non-NVIDIA users working on CPU, use device=cpu

#IMPORTANT: Running this for the first time requires internet connection to download the base architecture chosen 
command2 <- paste0("yolo train data=data.yaml model=",model, " epochs=", epochs," batch=", 6," workers=", workers," seed=123 device=0 imgsz=", imgsz)
system(command2)

