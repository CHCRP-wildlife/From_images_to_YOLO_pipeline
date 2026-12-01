# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

get_class_table_recalc <- function(
  txt_file_dir = NULL,
  n_img_per_class = 0,
  method_prop = 0,
  class_names,
  file_list = NULL
) {
  if (is.null(file_list)) {
    file_list <- list.files(txt_file_dir, full.names = T)
  }

  meta_data = metadata_detail(file_list, class_names)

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
