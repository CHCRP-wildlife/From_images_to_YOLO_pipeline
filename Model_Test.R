################################################################################
################################################################################


#      - - - - - STAGES 8: OBJECT-CLASSIFIER TESTING - - - - -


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

# # Load the functions file
# # source(".../Supplementary 1 - Main_functions.R")
# library(here)
# setwd(here())
source("Path_setup.R")
source("Training_parameters.R")
source("Class_names.R")
source(path_func)
library(reticulate)
library(stringr)
library(dplyr)

#Find latest training


model <- list.files(file.path(train_pic_path), recursive = T, pattern = "best.pt", full.names = T) %>%last()

confidence <- 0.8

# Load the working environment
#### train_env_path comes from Path_setup.R
reticulate::use_python(paste0(py_venv_path,"/Scripts/python.exe"),required=T)

# Activate the working environment for YOLOv11
reticulate::use_virtualenv(py_venv_path, required = TRUE)
py_config()
#Get the directory that will store the runs results
yolov11_dir <- run_dir

#Indicates to the model how to handle the pictures
##Where are the labels, the images, and what are the different classes
source_of_data <- paste0(yolov11_dir,"/","data.yaml") #This file was created in Stage 2 - Data Preparation.R

py_run_string(paste("import os; os.chdir('", yolov11_dir, "')", sep = ""))
# Use reticulate to set the environment variable
py_run_string(sprintf("import os; os.environ['KMP_DUPLICATE_LIB_OK'] = 'TRUE'"))


#Make another .yaml file to indicate where test files are

names_section <- paste0("  ", seq_along(class_com_names) - 1, ": ", class_com_names)

data.content <- c(
  "# Ultralytics YOLO custom training data.yaml file",
  "",
  "# Train/val sets",
  paste0("path: ", noquote(train_pic_path)), 
  "train: images/train                        # train images (relative to 'path')",
  "val: images/test                            # validation images (relative to 'path')",
  "",
  "# Classes (list of the abbreviatons of common names for the class/categories we want the model to detect and identify)",
  "names:",
  names_section
)
# File path
data_file_path <- paste0(run_dir,"/","test_data.yaml")

# Write the file
writeLines(data.content, data_file_path)


source_of_data <- paste0(yolov11_dir,"/","test_data.yaml")

py_run_string(paste("import os; os.chdir('", yolov11_dir, "')", sep = ""))
# Use reticulate to set the environment variable
py_run_string(sprintf("import os; os.environ['KMP_DUPLICATE_LIB_OK'] = 'TRUE'"))

#update the ultralytics package
# py_install("pyarrow", pip = TRUE)


command5 <- paste0("yolo segment val data=test_data.yaml conf = ",confidence,", model=",model)


#command5 <- paste0("yolo segment val data=test_data.yaml conf = 0.6 model=",train_pic_path,"/Best_model_no_nest.pt")
#system(command5)


yaml <- file.path(yolov11_dir, "test_data.yaml")

#File path of the output .csv file
csv_name = paste0(substr(Sys.time(),1,19), "_Test_results.csv") %>% 
  gsub(":", "-",.) %>%
  gsub(" ", "_",.)
csv_results = file.path(yolov11_dir, csv_name)

py_code <- glue::glue("
from ultralytics import YOLO


model = YOLO('{model}')
result = model.val(data='{yaml}', plots=True, conf = {confidence})
df = model.metrics.to_df()
df.write_csv('{csv_results}')
                      ")


result <- py_run_string(py_code)

#write.csv(as.data.frame(py$result_df), file = paste0(gsub(".pt","",  basename(model)),".csv"))



