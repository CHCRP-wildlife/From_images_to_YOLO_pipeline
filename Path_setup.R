#install.packages("here")
library(here)

#What is your user name? It's the name after "Users" in your file path, usually the third element of getwd()

username <- read.table(text = getwd(), sep = "/", as.is = TRUE)[3]

#Where is python? 
##Alternatively, where should python go if you download it from R?
python_reticulate_env <- "Pytorch_venv"

py_venv_path <- file.path("C:/Users", username,"venvs", python_reticulate_env)

python_path <- file.path(py_venv_path,"Scripts/python.exe")

#python_path <- paste0("C:/Users/", username,"/anaconda3/python.exe")


#How would you like to name the python environement in which to train your model?
train_env <- "yolov11train"

#Hence, the path to your training environment could be
train_env_path <- paste0("C:/Users/",username,"/venvs/",train_env)

#How would you like to name the environement in which object detection libraries will be stored?
det_env <- "megadetector"

megadet_env <- paste0("C:/Users/",username,"/venvs/",det_env)


#How would you like to name the environement in which image segmentation libraries will be stored?
seg_env <- "SAM"

SAM_env <- paste0("C:/Users/",username,"/venvs/",seg_env)


#Hence, the path to your training environment could be
label_env_path <- paste0("C:/Users/",username,"/venvs/Label")


#There's an R file containing many useful custom functions, 
#it should be in the same folder as the current file

path_func <- paste0(getwd(), "/Main_functions_class.R")

#Where are your pictures? Write here the path to the folder containing 
#all pictures, even if they are within subfolders. They can be in an external drive if necessary

pic_path <-paste0("C:/Users/", username,"/Documents/Minimal_set")

#Where is the .csv file containing the information related to the labeled pictures
#you will use during training?
##To work seamlessly, this file should have these columns
#### 1. class : Name of the species as they are specified in the "Class_name.R" file
#### 2. nb_obj : Date and time in the format Y-m-d H-M-S (e.g. 2025-01-27 14:45:32)
#### 3. file : From the pic_path above, the path to the picture if it's within subfolders. 
annotation <- paste0("C:/Users/", username,"/Documents/Minimal_set/class_map.csv")

class_key_path <- paste0("C:/Users/", username,"/Documents/Minimal_set/class_key.csv")

#Where would you like the training and validation images to go?
train_pic_path <- paste0("C:/Users/david/Documents/", "Train_minimal")

#Where will image metadata (classes per lines in txt files) will be stored?
metadata_csv <- file.path(train_pic_path, "Image_prepared_metadata.csv")

#Where will you store empty images?
empty_img_path <- file.path(train_pic_path, "images", "empty")

#If you have manually revised some images, where are they?
revised_img_path <- file.path()

#Where would you like to store the training output and the model runs?
run_dir <- file.path(train_pic_path, "Training_results")

#Where would you like to store the Megadetector outputs?
MD_dir <- file.path(train_pic_path, "MD_results")

#Where should the megadetector model go? Better not to store it within Github
md_path <- file.path(train_pic_path, "Megadetector")

#Where should the SAM model go? Preferentially not in Github
SAM_model_path <- file.path(train_pic_path, "SAM_model")

#Where should the model predictions go?
pred_path <- file.path(train_pic_path, "Model_predictions")


#Where are the pictures you'd like to predict on?
raw_pic_path <- pic_path <-paste0("C:/Users/", username,"/Documents/Minimal_set/raw_images")



