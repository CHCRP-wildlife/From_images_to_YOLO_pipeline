# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# txt_file_dir = lab_dir_train
# n_img_per_class = img_train
# method_prop = 0.3 #How much of the augmentation should be carried by this method?
# metadata_csv_file = metadata_csv

get_class_table_metadata <- function(
  txt_file_dir = NULL,
  n_img_per_class = 0,
  method_prop = 0,
  metadata_csv_path = NULL,
  meta_data = NULL,
  file_list = NULL
) {
  if (!is.null(metadata_csv_path)) {
    meta_data = read.csv(metadata_csv_path)
  }

  if (is.null(file_list)) {
    file_list <- list.files(txt_file_dir, full.names = T)
  }

  meta_data$base_name <- basename(meta_data$file)

  train_data <- meta_data[which(meta_data$base_name %in% basename(file_list)), ]

  class_table <- train_data %>%
    group_by(class) %>%
    summarise(n = n()) %>%
    as.data.frame() %>%
    filter(class != "classes.txt") %>%
    mutate(
      prop_aug = n_img_per_class / n, #We need x times more pictures
      n_aug = ceiling((n_img_per_class - n) * method_prop)
    ) #We need x additional pictures. These will be gathered by segmented augmentation

  return(class_table)
}
