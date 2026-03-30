


################################################################################
################################################################################


#           - - - - - STAGE 3: AUTOMATIC IMAGE TAGGING - - - - -


################################################################################
################################################################################

# Run the MegaDetector object detector on the images selected in stage 2 (stored in img_tr_dir) to automatically generate bounding boxes around subjects

# We set the model detection threshold (i.e., the confidence level for accepting a classification) to 0.5 to reduce the rate of false positives, since bounding boxes are not manually checked

# The increase in false negatives poses a marginal problem because the pictures in which the MegaDetector does not detect anything are removed at the end of stage 4


source("Path_setup.R")
source("Training_parameters.R")
library(reticulate)
library(glue)

#Get the path to megadetector virtual env
# md_venv_path <- megadet_env #From Path_setup.R

#reticulate::use_python(python_path,required=T)

Sys.setenv(tgt_folder_path = file.path(train_pic_path, "images", "train"))
Sys.setenv(MD_SAVE_IMAGE = "TRUE")
Sys.setenv(MD_DIR = MD_dir)
dir.create(MD_dir)

reticulate::use_virtualenv(py_venv_path, required = TRUE)
py_config()
# 
# Sys.setenv(tgt_folder_path = file.path(train_pic_path, "images", "train"))
# Sys.setenv(MD_SAVE_IMAGE = "TRUE")
# Sys.setenv(MD_DIR = MD_dir)
# 
# 
# py$tgt_folder_path <- file.path(train_pic_path, "images", "train")
# py$MD_SAVE_IMAGE <- TRUE
# py$MD_DIR <- MD_dir

py_run_string('
import os
# Specifying the folder path containing multiple images for batch detection
tgt_folder_path = os.environ.get("tgt_folder_path")
MD_DIR = os.environ.get("MD_DIR")
save_images = os.environ.get("MD_SAVE_IMAGE", "FALSE").strip().lower() in (
    "1", "true", "t", "yes", "y", "on"
)
# Importing necessary basic libraries and modules

import numpy as np
from PIL import Image
import supervision as sv

# PyTorch imports 
import torch
from torch.utils.data import DataLoader

#%% 
# Importing the model, dataset, transformations and utility functions from PytorchWildlife
from PytorchWildlife.models import detection as pw_detection
from PytorchWildlife import utils as pw_utils

from PytorchWildlife.models import classification as pw_classification
from PytorchWildlife.data import transforms as pw_trans
from PytorchWildlife.data import datasets as pw_data 


#%% 
# Setting the device to use for computations ("cuda" indicates GPU)
DEVICE = "cuda" if torch.cuda.is_available() else "cpu"
print("Device used is ", DEVICE)

#%% 
# Initializing the MegaDetectorV6 model for image detection
# Valid versions are MDV6-yolov9-c, MDV6-yolov9-e, MDV6-yolov10-c, MDV6-yolov10-e or MDV6-rtdetr-c
detection_model = pw_detection.MegaDetectorV5(device=DEVICE, pretrained=True, version="a")
# %%
#%% Batch detection

""" Batch-detection """

# Performing batch detection on the images
det_results = detection_model.batch_image_detection(tgt_folder_path, batch_size=16)

if save_images:
  pw_utils.save_detection_images(det_results , os.path.join(MD_DIR,"batch_output"), tgt_folder_path, overwrite=True)

pw_utils.save_detection_timelapse_json(det_results,
                                      os.path.join(MD_DIR,"MDV5a_TIMELAPSE_FORMAT.json"), #The output path
                                           categories=detection_model.CLASS_NAMES,
                                           exclude_category_ids=[1,2],
                                           exclude_file_path=tgt_folder_path,
                                           info={"detector": "MegaDetectorV6"})



#%% Output to JSON results
# Saving the detection results in JSON format
pw_utils.save_detection_json(det_results,
                             os.path.join(MD_DIR,"MDV5a.json"), #The output path
                             categories=detection_model.CLASS_NAMES,
                             exclude_category_ids=[1,2] #0=animal, 1= person and 2 = vehicule
)

')
