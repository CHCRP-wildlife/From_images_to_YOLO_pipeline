

library(dplyr)
library(data.table)
library(future.apply)
library(tools)
library(parallel)
library(progressr)


TMP <- Sys.getenv("SLURM_TMPDIR")
out_root <- file.path(TMP, "output")  # where you'll save results

#Where are the functions
functions = Sys.getenv("FUNCTIONS")

#Where are the test images?
img_dir = Sys.getenv("IMAGES_DIR")
lab_dir = Sys.getenv("LABELS_DIR")
select_dir = Sys.getenv("SELECTED_IMGS")

#Where's the model?
model_path = Sys.getenv("MODEL_FULL_PATH")

#Where's the class information
class_info = file.path(Sys.getenv("YOLO_DIR"), "class_key.csv")

#Where should the test results go?
output_dir = Sys.getenv("OUTDIR")


img_per_class=Sys.getenv("NB_IMAGES") %>% as.integer()




PROJECT <- Sys.getenv("PROJECT")
GITHUB <- Sys.getenv("GITHUB")
PY_VENV <- file.path(Sys.getenv("SAM_VENV"), "bin", "python")

source(functions)


#Get the metadata for files in test
#####Which files remain in training?
file_list_test = list.files(lab_dir, full.names = T)
#####Which classes do we have?
classes <- read.csv(class_info)$class

print(paste0("Here are the classes :",classes))

####Get metadata
md_train <- metadata_detail(txt_files = file_list_test, class_names = classes)



class_table_train <- get_class_table_metadata(lab_dir, img_per_class,
                                              method_prop = 1, #How much of the augmentation should be carried by this method?
                                              meta_data = md_train
)

class_table_train$n_aug <- img_per_class

print(class_table_train)

#Select the images that will serve for segmented augmentation
selected_files_train <- find_aug_file(txt_file_dir = lab_dir,
                                      class_table = class_table_train,
                                      n_img_per_class = img_per_class,
                                      min_prop_aug = 0,
                                      remove_if_contains = "Background",
                                      meta_data = md_train)

#Also select a few empty images
empty_img_list = list.files(img_dir, pattern = "Background", full.names = T)

empty_sample = sample(empty_img_list, size = ifelse(img_per_class < length(empty_img_list), img_per_class,
                                                    length(empty_img_list)),
                      replace = F)


#Copy the selected files in a new folder
sel_folder = Sys.getenv("SELECTED_IMGS")

img_paths = list.files(img_dir, full.names = T)

for(file in selected_files_train){
  
  img_file = find_img_from_txt(file, img_paths)
  
  
  new_name = file.path(sel_folder, basename(img_file))
  
  if(file.copy(img_file, new_name)){
    print(paste0("[OK] ", basename(img_file)))
  }else{
    print(paste0("[FAILED] ", basename(img_file)))
  }
  
}

for(file in empty_sample){
  
  img_file = file
  
  new_name = file.path(sel_folder, basename(img_file))
  
  file.copy(img_file, new_name)
  
}
