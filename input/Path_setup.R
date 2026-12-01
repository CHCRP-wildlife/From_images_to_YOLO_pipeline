# create virtual env in RProject
reticulate::virtualenv_create(envname = "./.venv")
# add path to .Renviron

# training environment
train_env_path <- "./.venv/yolov_KP_env"

# paths
# photo location
pic_path <- "photos"

# training paths
keypoint_path <- "Keypoint_training/20260824_keypoints_lists.txt"
supervisely_meta <- "Keypoint_training/meta.json"
supervisely_ann <- "Keypoint_training/dataset_2026-06-02/ann"
supervisely_img <- "Keypoint_training/dataset_2026-06-02/img"

# training info
annotation <- "Minimal_set/class_map.csv"
class_key_path <- "Minimal_set/class_key.csv"

# training and validation images
train_pic_path <- "Keypoint_training/Images"
metadata_csv <- "Keypoint_training/Images/Image_prepared_metadata.csv"
empty_img_path <- "Keypoint_training/Images/empty"

# revised_img_path <- file.path()

# outputs
md_dir <- "Training_results/megadetector_results"
md_path <- "Training_results/megadetector_results/model"
SAM_model_path <- "Training_results/SAM"
pred_path <- "Training_results/Model_predictions"

raw_pic_path <- "Minimal_set/raw_images"
