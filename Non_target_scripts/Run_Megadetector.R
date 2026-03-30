library(reticulate)
source("Path_setup.R")

use_virtualenv(virtualenv = megadet_env)



py_run_string("

import os
import torch
from PytorchWildlife.models import detection as pw_detection
from PytorchWildlife import utils as pw_utils              
              
              
              ")

py_run_string("
              
              
# Setting the device to use for computations ('cuda' indicates GPU)
DEVICE = 'cuda' if torch.cuda.is_available() else 'cpu'
if DEVICE == 'cuda':
    torch.cuda.set_device(0)
    

# Initializing the MegaDetectorV6 model for image detection
# Valid versions are MDV6-yolov9-c, MDV6-yolov9-e, MDV6-yolov10-c, MDV6-yolov10-e or MDV6-rtdetr-c
#detection_model = pw_detection.MegaDetectorV6(device=DEVICE, pretrained=True, version='MDV6-yolov9-e')

# Uncomment the following line to use MegaDetectorV5 instead of MegaDetectorV6
detection_model = pw_detection.MegaDetectorV5(device=DEVICE, pretrained=True, version='a')            
              
              
              
              ")


py_run_string("
  
def run_megadetector(image_dir, output_dir, output_json_dir):
    
    results = detection_model.batch_image_detection(image_dir, batch_size = 8, det_conf_thres = 0.4)
    

    
    #pw_utils.save_detection_images(results, output_dir, overwrite = True)
    
    pw_utils.save_detection_json(results, output_json_dir,
                              categories=detection_model.CLASS_NAMES,
                              exclude_category_ids=[1,2], # Category IDs can be found in the definition of each model.
                              exclude_file_path=None)

              
              ")



image_dir <- paste0(train_pic_path, "/images/train")
output_dir <- paste0(train_pic_path, "/images/Megadetector")
output_json_dir <- paste0(run_dir,"/yolo_train.json")


py_run_string(sprintf("
image_dir = '%s'
output_dir = '%s'
output_json_dir = '%s'

run_megadetector(image_dir, output_dir, output_json_dir)
              ", image_dir, output_dir, output_json_dir))



