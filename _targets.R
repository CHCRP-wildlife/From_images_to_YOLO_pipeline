# Pipeline by David Bolduc  -----------------------------------------------
# edited by Bella Richmond

# System requirements  ----------------------------------------------------

# python: https://wiki.python.org/python/getting-started/BeginnersGuide/Download.html
# ExifTool: https://exiftool.org/install.html

# Targets: setup ----------------------------------------------------------

library(targets)
library(tarchetypes)

# Set target options:
suppressPackageStartupMessages({
  tar_option_set(
    format = "qs",
    packages = c(
      "targets",
      "tarchetypes",
      "tibble",
      "rmarkdown",
      "reticulate",
      "rstudioapi",
      "dplyr",
      "fs",
      "stringr",
      "tools",
      "jsonlite",
      "purrr",
      "tidyr",
      "magick",
      "utils",
      "doParallel",
      "exiftoolr",
      "here",
      "EBImage",
      "ggimage",
      "ggplot2",
      "imager",
      "yaml",
      "future.apply",
      "progressr",
      "data.table",
      "glue"
    )
  )
})

# source custom functions
tar_source('R/')

# Species -----------------------------------------------------------------

# TODO: ask David about these categories..
class_names <- c(
  "Red Fox",
  "American Marten",
  "Caribou",
  "Black Bear",
  "Arctic Fox",
  "Willow Ptarmigan",
  "Polar Bear",
  "Canada Goose",
  "Gray Wolf",
  "Snowshoe Hare",
  "Moose"
)

class_com_names <- c(
  "Red Fox",
  "American Marten",
  "Caribou",
  "Black Bear",
  "Arctic Fox",
  "Willow Ptarmigan",
  "Polar Bear",
  "Canada Goose",
  "Gray Wolf",
  "Snowshoe Hare",
  "Moose"
)

animal_sp = c(
  "Red Fox",
  "American Marten",
  "Caribou",
  "Black Bear",
  "Arctic Fox",
  "Willow Ptarmigan",
  "Polar Bear",
  "Canada Goose",
  "Gray Wolf",
  "Snowshoe Hare",
  "Moose"
)

rejected_sp = c("Willow Ptarmigan")


# File paths --------------------------------------------------------------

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


# Model parameters  -------------------------------------------------------
# split between training, validation, and test
split_vec <- c(0.8, 0.1, 0.1)

# number of original images of a given class that should go into training + val + test combined?
img_p_class <- 600

# number of images to go into training
# >= img_p_class * split_vec[1]
img_train <- 450

# data augmentation parameters
# flip will do 1/4 of TOTAL images to be augmented (e.g., 25/100)
# filtering will do 1/3 of what's left (e.g., 75 * 1/3 = 25)
# blur will do 1/2 of what's left (e.g., 50 * 1/2 = 25 )
# flip:
prop_flip = 1 / 4
min_prop_flip = 0

# filter:
prop_filt = 1 / 3
min_prop_filt = 0

# blur:
prop_blur = 1 / 2
min_prop_blur = 0

# segmented augmentation
prop_seg = 1
min_prop_seg = 0

# SAM model
#SAM_model = "sam2.1_b.pt"

# confidence threshold for Megadetector
# higher = more confident, less detections
md_conf <- "0.35"

# proportion of images to include that are "empty"
img_background <- 0.15

# YOLO model
model <- "yolo26m-pose.pt"

# epochs - to increase to ~100 when database is finalized
epochs <- 3

# pictures / batch (-1 sets to optimal)
batch <- -1

# dataloader workers
workers <- 0 #0 set automatically a reasonable number

# image size to reduce images to during training
imgsz <- 640


# Pipeline ----------------------------------------------------------------
c(
  tar_target(
    #Here we are creating the "Dependency" folder. This folder is tricking targets
    #into thinking that steps are accomplished or not depending on the presence
    #of certain text files within that folder. If you want to redo a target,
    #just go within that folder and delete the appropriate text file.
    dependency_folder,
    {
      dir.create("Dependency")
      writeLines("Made dependency folder", "Dependency/dependency.txt")
      "Dependency/dependency.txt"
    },
    format = "file"
  ),

  tar_target(
    python_md_setup, #Install python and download repositories to run Megadetector
    {
      system(paste(
        "Rscript -e \"source('Setup1.R')
                           'Python installed!'\""
      ))
      writeLines(
        "Installed Python and downloaded MD-related repo",
        "Dependency/Python_inst.txt"
      )
      "Dependency/Python_inst.txt"
    },
    format = "file"
  )
)
