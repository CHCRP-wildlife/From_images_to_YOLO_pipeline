#Hello! Welcome to this pipeline, which hopefully will helps you
#bring your object-detection or instance segmentation YOLO model to life.

#Before we get started, make sure you have installed :
### 1- Python
### 2- ExifTool (for image metadata) https://exiftool.org/
### 3- 

#And also make sure you have filled these R scripts with your own paths, 
#classes and training parameters
#1-"Path_setup.R" = Where all paths leading to your pictures, manual annotations, and software installation
#2-"Class_names.R" = A small file where you can list all the classes you're interested in
#3-"Training_parameters.R" = Where you can set the parameters ruling dataset construction and model training

# library(remotes)
# 
# install_version("xfun", version = "0.55", "http://cran.us.r-project.org")
# install.packages("tarchetypes")
#As well as these packages
# install.packages(c("targets", "tibble", "rmarkdown", "reticulate", "rstudioapi",
# "dplyr", "fs", "stringr", "tools", "jsonlite", "purrr", "tidyr",
# "magick", "utils", "doParallel", "exiftoolr", "here", "EBImage",
# "ggimage", "ggplot2", "imager", "yaml", "future.apply", "progressr",
# "data.table", "glue"))


library(targets)
library(tarchetypes)


# Set target options:
suppressPackageStartupMessages({
tar_option_set(
  packages = c("targets", "tibble", "rmarkdown", "reticulate", "rstudioapi", 
                 "dplyr", "fs", "stringr", "tools", "jsonlite", "purrr", "tidyr", 
                 "magick", "utils", "doParallel", "exiftoolr", "here", "EBImage", 
                 "ggimage", "ggplot2", "imager", "yaml", "future.apply", "progressr",
               "data.table", "glue"))}) # Packages that your targets need for their tasks.

# Run the R scripts in the R/ folder with your custom functions:
tar_source(c("Path_setup.R", "Class_names.R", "Training_parameters.R", "Main_functions_class.R"))
# tar_source("other_functions.R") # Source other scripts as needed.

#Below is the list of targets. Each target is a different step within the pipeline.
#You can see the pipeline progression by running "tar_visnetwork(targets_only = T)"

# Replace the target list below with your own:
list(
  tar_target(
    #Here we are creating the "Dependency" folder. This folder is tricking targets
    #into thinking that steps are accomplished or not depending on the presence 
    #of certain text files within that folder. If you want to redo a target,
    #just go within that folder and delete the appropriate text file.
    name = Dependency_folder,
    command = {
      dir.create("Dependency")
      writeLines("Made dependency folder", "Dependency/dependency.txt")
      "Dependency/dependency.txt"},
    format = "file"
  ),
  tar_target(
    
    name = Setup_1, #Install python and download repositories to run Megadetector
    command = {
      tar_read(Dependency_folder)
      system(paste("Rscript -e \"source('Setup1.R')
                           'Python installed!'\""))
      writeLines("Installed Python and downloaded MD-related repo", "Dependency/Python_inst.txt")
      "Dependency/Python_inst.txt"},
    format = "file"
  )
,
  # tar_target(
  #   name = Setup_2, #Install megadetector and create virtual environment
  #   command = {
  #     tar_read(Setup_1)
  #     system(paste("Rscript -e \"source('Setup2.R')\""))
  #     message('Megadetector installed!')
  #     writeLines(paste0("Background images added!",
  #                       "@", Sys.time()), "Dependency/background.txt")
  #     writeLines("Installed Megadetector and its virtual environment", "Dependency/MD_inst.txt")
  #     "Dependency/MD_inst.txt"},
  #   format = "file"
  # ),
  # tar_target(
  #   name = Setup_3, #Setup Yolov11 environment
  #   command = {
  #     tar_read(Setup_2)
  #     system(paste("Rscript -e \"source('Setup3.R')'\""))
  #     message('Yolov11environment installed!')
  #     writeLines("Installed Ultralytics and YOLOv11", "Dependency/YOLOv11_inst.txt")
  #     "Dependency/YOLOv11_inst.txt"},
  #   format = "file"
  # ),
  tar_target(
    name = Annotation,
    command = annotation,
    format = "file"
  ),
  tar_target(
    name = Stage_2_Data_Preparation, 
    command = {
      tar_read(Setup_1)
      tar_read(Annotation)
      delete_previous = FALSE #Should we delete files in train-val-test directories?
      run = TRUE
      if(run == TRUE){
      message('Selecting pictures for training')
      system(paste("Rscript -e \"source('Stage 2 - Data preparation.R')\""))
      message('Selection completed, see above')
      }
      writeLines("Data prepared!", "Dependency/data_prepared.txt")
      "Dependency/data_prepared.txt"},
    format = "file"
  ),
 tar_target(
   name = Stage_3_Image_Tagging,
   command = {
     tar_read(Stage_2_Data_Preparation)
     run = TRUE
     if(run == TRUE){
     message('Starting Megadetector')
     system(sprintf("Rscript -e \"source('%s')\"", here("Stage 3 - Image Tagging.R")))
     message('Megadetector ran on training pictures')
     }
     writeLines("Megadetector!", "Dependency/megadet.txt")
     "Dependency/megadet.txt"},
   format = "file"
 ),
tar_target(
  name = Stage_4_Label_generation, 
  command = {
    tar_read(Stage_3_Image_Tagging)
    run = TRUE
    if(run == TRUE){
    message('Converting Megadetector .json file to .txt labes')
    system(paste("Rscript -e \"source('Stage 4 - Label generation.R')\""))
    
    message('Labels generated')
    }
    writeLines("Labels!", "Dependency/labels_generated.txt")
    "Dependency/labels_generated.txt"
  },
  format = "file"
),
tar_target(
  name = Ask_User_Question,
  command = {
    tar_read(Stage_4_Label_generation)
    #Do you want to continue with the pipeline or manually correct the training set?
    run = FALSE #Set to false to avoid being asked again
    if(run == TRUE){
    tar_read(Stage_4_Label_generation)
       stop("Stopping pipeline, waiting for manual corrections") 
    }
    
    }
  ,
  format = "file"
),


# tar_target(
#   name = SAM_setup,
#   command = {
#     message("Setting up SAM environment")
#     system(sprintf("Rscript -e \"source('%s')\"", here("Setup_SAM2_environment.R")))
#     writeLines("SAM environment set up!", "Dependency/SAM_setup_done.txt")
#     "Dependency/SAM_setup_done.txt"
#   },
#   format = "file"
# ),
tar_target(
  name = Crop_animals,
  command = {
    tar_read(Ask_User_Question)
    #read.table(SAM_setup)
    read.table(Stage_4_Label_generation)
    run = TRUE #Turn to false if you don't want image segmentation on you pictures
    if(run == TRUE){
    source('SAM2_crop_function.R')
    source("Path_setup.R")
    dir.create(SAM_model_path)
    SAM2_crop(label_dir = paste0(train_pic_path, "/labels/train"),
              image_dir = paste0(train_pic_path, "/images/train"),
      # label_dir = file.path("C:/Users/David/Documents/CC_test_output/output/labels", "train"),
      # image_dir = file.path("C:/Users/David/Documents/CC_test_output/output/images", "train"),
              threshold_area = 10000, #This parameter applies more image treatment 
              #on small animals to increase chances of detecting the tail
              show_mask = FALSE, #Do you want masks to be printed in a folder?
              SAM_model_path = "sam2.1_b.pt",
              venv_path = py_venv_path
    )
    }
    writeLines(paste0("SAM2 cropping is done!",
                      "@", Sys.time()), "Dependency/SAM2_crop_done.txt")
    "Dependency/SAM2_crop_done.txt"
  },
  format = "file"

),
tar_target(
  name = Polygon_view,
  command = {
    read.table(Crop_animals)

    run = TRUE #Turn to FALSE if you don't want to see the resulting polygon
    if(run == TRUE){
      future::plan('multisession')
      source('Polygon_Viewer.R')
    polygon_view(
      #Insert the path to the polygons
      paste0(train_pic_path, "/labels/train"),
      #Insert path to the images
      paste0(train_pic_path, "/images/train"),
      #Insert the path to where you'd like to see the resulting plots
      paste0(train_pic_path, "/plots")
    )
      }
    writeLines(paste0("SAM2 plots are out!",
                      "@", Sys.time()), "Dependency/SAM2_plot_done.txt")
    "Dependency/SAM2_plot_done.txt"
  },
  format = "file"

),
# tar_target(
#   name = Filter_out_small,
#   command = {
#     run = TRUE
#     if(run == TRUE){
#     tar_read(Crop_animals)
#     source("Filter_on_area.R")
#     source(path_func)
#     #find all files whose polygon is too small to be relevant
#     small_pol <- filter_on_area(txt_file_dir = file.path(train_pic_path, "labels", "train"),
#                                 source_img_dir = file.path(train_pic_path, "images", "train"),
#                                 condition = "smaller_than",
#                                 min_area = 10000)
#     if(length(small_pol)>0){
#     
#     #Verify
#     df <- as.data.frame(small_pol)
#     colnames(df) <- c("file")
#     
#     #Get the class name
#     ###Get class function comes from Main function
#     df$class <- lapply(df$file, get_class) %>% unlist()
#     
#     
#     
#     
#     #Count the number of occurence per class
#     
#     class_table <- df %>%
#       group_by(class) %>%
#       summarise(n = n()) %>% 
#       as.data.frame() %>%
#       filter(class != "classes.txt") 
#     
#     #Move these images and .txt to trash
# 
#     lapply(small_pol, move_file_to, 
#            source_img_dir = file.path(train_pic_path, "images", "train"),
#            destination_dir = file.path(train_pic_path, "trash"))
#     }
#     }
#     writeLines(paste0("Filtered out small polygons!",
#                       "@", Sys.time()), "Dependency/Filtered_small_pol.txt")
#     "Dependency/Filtered_small_pol.txt"
#     
#   },
#   format = "file"
#   
# ),
tar_target(
  name = Manual_integration,
  command = {
    run = FALSE
    tar_read(Filter_out_small)
    tar_read(Crop_animals)
    
    message("Integration manual annotations")
    if(run == TRUE){
      system(sprintf("Rscript -e \"source('%s')\"", here("Manual_reintegration.R")))
      system(sprintf("Rscript -e \"source('%s')\"", here("Reclass.R")))
    }
    writeLines("Manually corrected images are in!", "Dependency/Manual_integration.txt")
    "Dependency/Manual_integration.txt"
    
  },
  format = "file"
),
tar_target(
  name = Remove_black_bands,
  command = {
    run = TRUE
    tar_read(Manual_integration)
    tar_read(Crop_animals)
    
    message("Removing black bands")
    if(run == TRUE){
      source("Remove_black_bands.R")
      source("Path_setup.R")
      txt_list <- list.files(file.path(train_pic_path, "labels", "train"), full.names = T)
      cut_black_bands(source_txt_list = txt_list, black_band_width = 35, print_polygon = "False")
     
     
    }
    writeLines("Black bands were removed!", "Dependency/Black_bands.txt")
    "Dependency/Black_bands.txt"
    
  },
  format = "file"
),


tar_target(
  name = Clear_augmentation,
  command = {
    tar_read(Remove_black_bands)
    source("Segmented_augmentation_blend.R")
    source("Training_parameters.R")
    source("Blur_augmentation.R")
    #Define training image and labels directory
    img_tr_dir <- file.path(train_pic_path, "images", "train")
    lab_tr_dir <- file.path(train_pic_path, "labels", "train")
    
    all_files = c(list.files(file.path(train_pic_path, "images", "train"), full.names = T),
                  list.files(file.path(train_pic_path, "images", "val"), full.names = T),
                  list.files(file.path(train_pic_path, "images", "test"), full.names = T),
                  list.files(file.path(train_pic_path, "labels", "train"), full.names = T),
                  list.files(file.path(train_pic_path, "labels", "val"), full.names = T),
                  list.files(file.path(train_pic_path, "labels", "test"), full.names = T)
    )
    
    file.remove(all_files[grepl("Background", all_files)])
    
    #Remove files previously augmented
    #Remove files previously augmented
    file.remove(list.files(img_tr_dir, full.names = T)[grepl("!!!", list.files(img_tr_dir, full.names = T), fixed = T)])
    file.remove(list.files(lab_tr_dir, full.names = T)[grepl("!!!", list.files(lab_tr_dir, full.names = T), fixed = T)])
    
    # #Remove files previously augmented
    # file.remove(list.files(img_tr_dir, full.names = T)[grepl("_ho", list.files(img_tr_dir, full.names = T))])
    # file.remove(list.files(lab_tr_dir, full.names = T)[grepl("_ho", list.files(lab_tr_dir, full.names = T))])
    # 
    # #Remove files previously augmented
    # file.remove(list.files(img_tr_dir, full.names = T)[grepl("_filt", list.files(img_tr_dir, full.names = T))])
    # file.remove(list.files(lab_tr_dir, full.names = T)[grepl("_filt", list.files(lab_tr_dir, full.names = T))])
    # 
    # file.remove(list.files(img_tr_dir, full.names = T)[grepl("_bl", list.files(img_tr_dir, full.names = T))])
    # file.remove(list.files(lab_tr_dir, full.names = T)[grepl("_bl", list.files(lab_tr_dir, full.names = T))])
    
    writeLines(paste0("Cleaned augmentation",
                      "@", Sys.time()), "Dependency/Cleaned_augmentation.txt")
    "Dependency/Cleaned_augmentation.txt"
    
    
  },
  format = "file"
),

# tar_target(
#   name = Set_sites_aside,
#   command = {
#     tar_read(Clear_augmentation)
#     run = TRUE
#     if(run == TRUE){
#     #tar_read(Stage_4_Label_generation)
#     system(sprintf("Rscript -e \"source('%s')\"", here("Sample_by_site.R")))
#     message("Training images and labels from selected sites were set aside")
#     }
#     writeLines(paste0("Transfered to test_site!",
#                       "@", Sys.time()), "Dependency/Test_site.txt")
#     "Dependency/Test_site.txt"
#   },
#   format = "file"
# ),

tar_target(
  name = Train_to_test_transfer,
  command = {
    tar_read(Clear_augmentation)
    #tar_read(Set_sites_aside)
    
    run = TRUE
    if(run == TRUE){
      #tar_read(Stage_4_Label_generation)
      system(sprintf("Rscript -e \"source('%s')\"", here("Stage 5 - Split_Train_to_test.R")))
      message("Training images and labels transfered to testing folders")
    }
    writeLines(paste0("Transfered to test!",
                      "@", Sys.time()), "Dependency/Test_split.txt")
    "Dependency/Test_split.txt"
  },
  format = "file"
),

tar_target(
  name = Train_to_val_transfer,
  command = {
    tar_read(Train_to_test_transfer)
   


    run = TRUE
    if(run == TRUE){
      source(path_func)
      source("Training_parameters.R")
    system(sprintf("Rscript -e \"source('%s')\"", here("Split_Train_to_val.R")))
    message("Training images and labels transfered to validation folders")
    }
    #Count the number of images per class per folder
    class_names <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))$class
    
    summary_numbers <-  get_class_multi(list.files(file.path(train_pic_path, "labels", "train")), class_names) %>%
                      rename("train"= "n") %>%
       left_join(get_class_multi(list.files(file.path(train_pic_path, "labels", "val")), class_names)) %>%
                    rename("val"= "n") %>%
       left_join(get_class_multi(list.files(file.path(train_pic_path, "labels", "test")), class_names)) %>%
                    rename("test" = "n")
                              print(summary_numbers)
    
    write.csv(summary_numbers, file.path(train_pic_path, paste0("Training_numbers_raw_",img_train,".csv")))
    
    writeLines(paste0("Transfered to validation!",
                      "@", Sys.time()), "Dependency/Val_split.txt")
    "Dependency/Val_split.txt"
  },
  format = "file"
),

tar_target(
  name = Top_dataset,
  command = {
    run = TRUE
    tar_read(Train_to_val_transfer)
    if(run == TRUE){
    system(sprintf("Rscript -e \"source('%s')\"", here("Dataset_topper.R")))
    }
    writeLines(paste0("Topped dataset to training limit",
                      "@", Sys.time()), "Dependency/Top_dataset.txt")
    "Dependency/Top_dataset.txt"
    
  },
  format = "file"
  
),

tar_target(
  name = Segmented_augmentation,
  command = {
    tar_read(Top_dataset)
    #Define training image and labels directory
    source("Path_setup.R")
    library(reticulate)
    use_virtualenv(virtualenv = py_venv_path, required = T)
    py_config()
    
    source("Segmented_augmentation_blend.R")
    source(path_func)
    source("Training_parameters.R")
    source("Class_names.R")
    ####AUGMENT TRAINING

    class_names <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))$class

    img_dir_train <- paste0(train_pic_path,"/images/train")
    lab_dir_train <- paste0(train_pic_path,"/labels/train")
    #Remove files previously augmented
    file.remove(list.files(img_dir_train, full.names = T)[grepl("_seg!!!", list.files(img_dir_train, full.names = T), fixed = T)])
    file.remove(list.files(lab_dir_train, full.names = T)[grepl("_seg!!!", list.files(lab_dir_train, full.names = T))])
    
    #How many images do we need in training for each class?
    #Create a table with the number of images available per class
    class_table_train <- get_class_table_metadata(lab_dir_train, img_train,
                                   method_prop = prop_seg, #How much of the augmentation should be carried by this method?
                                   metadata_csv_path = metadata_csv
                                   )
    #Select the images that will serve for segmented augmentation
    selected_files_train <- find_segmentation_file(txt_file_dir = lab_dir_train, #The path to the .txt files
                                             class_table = class_table_train, #The class table previously generated
                                             n_img_per_class = img_train, #The desired number of images per class
                                             x_buffer = 0.015, #To be selected for segmentation, objects must be further than x_buffer and y_buffer from the image margin
                                             y_buffer = 0.015,
                                             min_prop_seg = min_prop_seg,#The minimal amount of images that are to be augmented by segmentation even if the class contains enough pictures
                                             #Vector of classes for which the limits to pasting do not apply
                                             buffer_exempt = NULL, 
                                             remove_if_contains = "Background", 
                                             min_area = 0.0035,
                                             metadata_csv_path = metadata_csv)
    #Select the empty background on which to paste the cropped objects
    {empty_path <- list.files(empty_img_path, full.names = T)
            }
    
    #Perform segmented augmentation
    #source("Segmented_augmentation_blend.R")
    if(length(empty_path)!=0){
    segmented_aug(source_txt_list = selected_files_train,
                  empty_img_list = empty_path,
                  #Where should the augmented images be stored?
                  output_img_dir = img_dir_train,
                  output_lab_dir = lab_dir_train,
                  #How can the cropped objects be flipped? Options are "horizontal", "vertical" and "None"
                  mirror_options = c("horizontal","None"),
                  #What's the maximal angle at which the cropped object can be rotated?
                  angle = 30,
                  #Set the relative range in which the cropped objects can be pasted.
                  ##Keep in mind that it's better to paste objects in realistic positions. 
                  range_limits = list("None", "None", "None", 0.65), #Order is x_min, x_max, y_min, y_max. Write "None" for no limits at that position
                  black_band_width = 35, #How thick is the black band above and under the image? #in pixels
                  obj_prop = 0.5, #What's the minimal proportion of an object that has to be visible?
                  print_polygon = "False" #Either "True" or "False"
                  )
    }else{
      print("[WARNING] No empty images available to serve as background, skipping copy-paste augmentation")
    }

    
   message("Segmented augmentation completed")
    
    writeLines(paste0("Segmented augmentation donce!",
                      "@", Sys.time()), "Dependency/Seg_aug.txt")
    "Dependency/Seg_aug.txt"
    
  },
  format = "file"
),
tar_target(
  name = Flip_augmentation,
  command = {
    tar_read(Segmented_augmentation)
    #tar_read(Train_to_test_transfer)
    source("Segmented_augmentation_blend.R")
    source("Training_parameters.R")
    source("Flip_augmentation.R")
    source(path_func)
    class_names <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))$class
    
    #Define training image and labels directory
    img_tr_dir <- file.path(train_pic_path, "images", "train")
    lab_tr_dir <- file.path(train_pic_path, "labels", "train")
    
    #Remove files previously augmented
    file.remove(list.files(img_tr_dir, full.names = T)[grepl("_ho!!!", list.files(img_tr_dir, full.names = T), fixed = T)])
    file.remove(list.files(lab_tr_dir, full.names = T)[grepl("_ho!!!", list.files(lab_tr_dir, full.names = T), fixed = T)])
    
    
    
    #How many images do we need in training for each class?
    ##Recalculate metadata with the newly added segmented augmentation
    meta_temp <- metadata_detail(txt_files = list.files(lab_tr_dir, full.names = T),
                                 class_names = class_names)
    
    #Create a table with the number of images available per class
    class_table_train <- get_class_table_metadata(lab_tr_dir, img_train,
                                             method_prop = prop_flip, #How much of the augmentation should be carried by this method?
                                             meta_data = meta_temp) 
    #Double the number of images by flipping
    selected_files_train <- find_aug_file(txt_file_dir = lab_tr_dir,
                       class_table = class_table_train,
                       n_img_per_class = img_train,
                       min_prop_aug = min_prop_flip,
                       remove_if_contains = "Background",
                       meta_data = meta_temp)
    
    flipping_aug(source_txt_list = selected_files_train,
                 output_img_dir = img_tr_dir,
                 output_lab_dir = lab_tr_dir,
                 #How can the cropped objects be flipped? Options are "horizontal", "vertical" and "None"
                 mirror_options = c("horizontal"),
                 print_polygon = "False"
                 )
   
    
    message("Mirror augmentation completed")
    
    writeLines(paste0("Mirror augmentation donce!",
                      "@", Sys.time()), "Dependency/Mir_aug.txt")
    "Dependency/Mir_aug.txt"
    
    },
    format = "file"),
tar_target(
  name = Filter_augmentation,
  command = {
              tar_read(Flip_augmentation)
              tar_read(Segmented_augmentation)
              source("Segmented_augmentation_blend.R")
              source("Training_parameters.R")
              source("Filter_augmentation.R")
              source(path_func)
              
              class_names <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))$class
              
              #Define training image and labels directory
              img_tr_dir <- file.path(train_pic_path, "images", "train")
              lab_tr_dir <- file.path(train_pic_path, "labels", "train")
              
              #Remove files previously augmented
              file.remove(list.files(img_tr_dir, full.names = T)[grepl("_filt!!!", list.files(img_tr_dir, full.names = T), fixed = T)])
              file.remove(list.files(lab_tr_dir, full.names = T)[grepl("_filt!!!", list.files(lab_tr_dir, full.names = T), fixed = T)])
              
              
              #How many images do we need in training for each class?
              ##Recalculate metadata with the newly added segmented augmentation
              meta_temp <- metadata_detail(txt_files = list.files(lab_tr_dir, full.names = T),
                                           class_names = class_names)
              
              #Create a table with the number of images available per class
              class_table_train <- get_class_table_metadata(lab_tr_dir, img_train,
                                                            method_prop = prop_filt, #How much of the augmentation should be carried by this method?
                                                            meta_data = meta_temp)
              #Double the number of images by flipping
              selected_files_train <- find_aug_file(txt_file_dir = lab_tr_dir,
                                                    class_table = class_table_train,
                                                    n_img_per_class = img_train,
                                                    min_prop_aug = min_prop_filt,
                                                    remove_if_contains = "Background",
                                                    meta_data = meta_temp)

              filtering_aug(source_txt_list = selected_files_train,
                           output_img_dir = img_tr_dir,
                           output_lab_dir = lab_tr_dir,
                           #How can the cropped objects be flipped? Options are "horizontal", "vertical" and "None"
                           filter_color = c("white"),
                           filter_opacity = 0.3
              )
              
              # #VALIDATION
              # #Define training image and labels directory
              # img_val_dir <- file.path(train_pic_path, "images", "val")
              # lab_val_dir <- file.path(train_pic_path, "labels", "val")
              # 
              # #Remove files previously augmented
              # file.remove(list.files(img_val_dir, full.names = T)[grepl("_filt", list.files(img_val_dir, full.names = T))])
              # file.remove(list.files(lab_val_dir, full.names = T)[grepl("_filt", list.files(lab_val_dir, full.names = T))])
              # 
              # 
              # #How many images do we need in training for each class?
              # n_img_per_class <- img_train/(split_vec[1]+split_vec[2])*split_vec[2] #Comes from training parameters.R
              # #Create a table with the number of images available per class
              # class_table <- get_class_table(lab_val_dir, n_img_per_class,
              #                                method_prop = 0.5
              # )
              # #Select the files on which to apply augmentation
              # selected_files_val <- find_filter_file(txt_file_dir = lab_val_dir,
              #                                    class_table = class_table,
              #                                    n_img_per_class = n_img_per_class,
              #                                    min_prop_filter = 0.05,
              #                                    remove_if_contains = "Background")
              # source("Filter_augmentation.R")
              # 
              # filtering_aug(source_txt_list = selected_files_val,
              #               output_img_dir = img_val_dir,
              #               output_lab_dir = lab_val_dir,
              #               #How can the cropped objects be flipped? Options are "horizontal", "vertical" and "None"
              #               filter_color = c("white"),
              #               filter_opacity = 0.3
              # )

              
  message("Filtered augmentation completed")
  
  writeLines(paste0("Filtered augmentation donce!",
                    "@", Sys.time()), "Dependency/Fil_aug.txt")
  "Dependency/Fil_aug.txt"
  
  },
format = "file"),

tar_target(
  name = Blur_augmentation,
  command = {
    tar_read(Filter_augmentation)
    tar_read(Segmented_augmentation)
    source("Segmented_augmentation_blend.R")
    source("Training_parameters.R")
    source("Blur_augmentation.R")
    source(path_func)
    class_names <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))$class
    
    #Define training image and labels directory
    img_tr_dir <- file.path(train_pic_path, "images", "train")
    lab_tr_dir <- file.path(train_pic_path, "labels", "train")
    
    #Remove files previously augmented
    file.remove(list.files(img_tr_dir, full.names = T)[grepl("_bl!!!", list.files(img_tr_dir, full.names = T), fixed = T)])
    file.remove(list.files(lab_tr_dir, full.names = T)[grepl("_bl!!!", list.files(lab_tr_dir, full.names = T), fixed = T)])
    
    
    
    #How many images do we need in training for each class?
    ##Recalculate metadata with the newly added segmented augmentation
    meta_temp <- metadata_detail(txt_files = list.files(lab_tr_dir, full.names = T),
                                 class_names = class_names)
    
    #Create a table with the number of images available per class
    class_table_train <- get_class_table_metadata(lab_tr_dir, img_train,
                                                  method_prop = prop_blur, #How much of the augmentation should be carried by this method?
                                                  meta_data = meta_temp)
    #Double the number of images by flipping
    selected_files_train <- find_aug_file(txt_file_dir = lab_tr_dir,
                                          class_table = class_table_train,
                                          n_img_per_class = img_train,
                                          min_prop_aug = min_prop_blur,
                                          remove_if_contains = "Background",
                                          meta_data = meta_temp)
    
    blurring_aug(source_txt_list = selected_files_train,
                  output_img_dir = img_tr_dir,
                  output_lab_dir = lab_tr_dir,
                 #Define the level of blur
                  blur_level = 24
    )
    
    # ##VALIDATION
    # #Define training image and labels directory
    # img_val_dir <- file.path(train_pic_path, "images", "val")
    # lab_val_dir <- file.path(train_pic_path, "labels", "val")
    # 
    # #Remove files previously augmented
    # file.remove(list.files(img_val_dir, full.names = T)[grepl("_bl", list.files(img_val_dir, full.names = T))])
    # file.remove(list.files(lab_val_dir, full.names = T)[grepl("_bl", list.files(lab_val_dir, full.names = T))])
    # 
    # 
    # 
    # #How many images do we need in training for each class?
    # n_img_per_class <- img_train/(split_vec[1]+split_vec[2])*split_vec[2] #Comes from training parameters.R
    # #Create a table with the number of images available per class
    # class_table <- get_class_table(lab_val_dir, n_img_per_class,
    #                                method_prop = 1
    # )
    # #Select the files on which to apply augmentation
    # selected_files_val <- find_blur_file(txt_file_dir = lab_val_dir,
    #                                  class_table = class_table,
    #                                  n_img_per_class = n_img_per_class,
    #                                  min_prop_blur = 0.05, #At least X percent of images in a class will received this augmentation
    #                                  remove_if_contains = "Background")
    # 
    # blurring_aug(source_txt_list = selected_files_val,
    #              output_img_dir = img_val_dir,
    #              output_lab_dir = lab_val_dir,
    #              #Define the level of blur
    #              blur_level = 24
    # )
    
    message("Blurring augmentation completed")
    
    writeLines(paste0("Blurring augmentation donce!",
                      "@", Sys.time()), "Dependency/Blur_aug.txt")
    "Dependency/Blur_aug.txt"
    
  },
  format = "file"),


tar_target(
  name = Add_background_imgs,
  command = {
    source("Training_parameters.R")
    source("Path_setup.R")

   # tar_read(Train_to_val_transfer)
    tar_read(Blur_augmentation)
    #Remove previous background images
    all_files = c(list.files(file.path(train_pic_path, "images", "train"), full.names = T),
                  list.files(file.path(train_pic_path, "images", "val"), full.names = T),
                  list.files(file.path(train_pic_path, "images", "test"), full.names = T),
                  list.files(file.path(train_pic_path, "labels", "train"), full.names = T),
                  list.files(file.path(train_pic_path, "labels", "val"), full.names = T),
                  list.files(file.path(train_pic_path, "labels", "test"), full.names = T)
                  
                  
    )
    
    file.remove(all_files[grepl("Background", all_files)])
    
    
    system(sprintf("Rscript -e \"source('%s')\"", here("Background_site.R")))
    message("Background images and labels transfered to train, val and test")
    
    source(path_func)
    library(progressr)
    library(future.apply)
    #Count the number of images per class per folder
    
    class_names <- readRDS(file.path(train_pic_path, "cat_sp_key.RDS"))$class
    
    

    summary_numbers <- get_class_table_recalc(txt_file_dir = file.path(train_pic_path, "labels", "train"), 
                                              n_img_per_class = img_train,
                                           method_prop = 0, class_names = class_names) %>% select(class, n) %>% rename("train" = "n") %>%
      left_join(get_class_table_recalc(file.path(train_pic_path, "labels", "val"), img_train,
                                    method_prop = 0,  class_names = class_names)) %>% select(class, n, train) %>% rename("val" = "n") %>%
      left_join(get_class_table_recalc(file.path(train_pic_path, "labels", "test"), img_train,
                                    method_prop = 0, class_names = class_names)) %>% select(class, n, train, val) %>% rename("test" = "n")
    
    
    
    print(summary_numbers)
    write.csv(summary_numbers, file.path(train_pic_path, paste0("Training_numbers_full_",img_train,".csv")))
    
    
    writeLines(paste0("Background images added!",
                      "@", Sys.time()), "Dependency/background.txt")
    "Dependency/background.txt"
  },
  format = "file"
),

tar_target(
  name = Rename_if_long,
  command = {
    tar_read(Add_background_imgs)
    source("Path_setup.R")
    #Which subfolder do we need in out .tar file?
    system(sprintf("Rscript -e \"source('%s')\"", here("rename_for_tar.R")))
    
    
    writeLines(paste0("Renamed for .tar!",
                      "@", Sys.time()), "Dependency/rename_for_tar.txt")
    "Dependency/Rename_for_tar.txt"
  },
  format = "file"
),

tar_target(
  name = Create_tar_file,
  command = {
    tar_read(Rename_if_long)
    run = FALSE
    if(run){
    source("Path_setup.R")
    source("Training_parameters.R")
    #Which subfolder do we need in out .tar file?
   
    withr::with_dir(dirname(train_pic_path),{
    # Define the subfolders you want to include
    subfolders <- c(file.path( basename(train_pic_path), "images", "train"), 
                    file.path( basename(train_pic_path),"images", "val"), 
                    file.path( basename(train_pic_path),"images", "test"), 
                    file.path( basename(train_pic_path),"labels", "train"), 
                    file.path( basename(train_pic_path),"labels", "val"), 
                    file.path( basename(train_pic_path),"labels", "test"), 

                    
                    file.path( basename(train_pic_path),"Training_results", "data.yaml"))
    
    # Create a tar archive that contains only those subfolders
    tar(file.path(train_pic_path,paste0(train_pic_path,img_train,".tar")), files = subfolders,compression = "gzip")
    })
    }
    writeLines(paste0("Created .tar!",
                      "@", Sys.time()), "Dependency/tar_file.txt")
    "Dependency/tar_file.txt"
  },
  format = "file"
),

tar_target(
  name = Train_YOLO_model,
  command = {
    tar_read(Add_background_imgs)
    
    source("Path_setup.R")
    #Which subfolder do we need in out .tar file?
    system(sprintf("Rscript -e \"source('%s')\"", here("Model_training.R")))
    
    writeLines(paste0("Trained your model!",
                      "@", Sys.time()), "Dependency/Model_training.txt")
    "Dependency/Model_training.txt"
  },
  format = "file"
),

tar_target(
  name = Test_YOLO_model,
  command = {
    tar_read(Train_YOLO_model)
    
    source("Path_setup.R")
    #Which subfolder do we need in out .tar file?
    system(sprintf("Rscript -e \"source('%s')\"", here("Model_Test.R")))
    
    writeLines(paste0("Tested your model!",
                      "@", Sys.time()), "Dependency/Model_test.txt")
    "Dependency/Model_test.txt"
  },
  format = "file"
)


)


