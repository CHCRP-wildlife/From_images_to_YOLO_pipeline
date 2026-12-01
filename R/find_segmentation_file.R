# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# List all .txt files in the folder and find those where the animal is fully visible
#By visible I mean between the x and y relative buffer

find_segmentation_file <- function(
  txt_file_dir = NULL,
  class_table,
  n_img_per_class,
  x_buffer,
  y_buffer,
  min_prop_seg,
  buffer_exempt,
  remove_if_contains,
  min_area = NULL,
  resample = FALSE,
  metadata_csv_path = NULL,
  meta_data = NULL
) {
  future::plan('multisession')

  # List all text files in the directory
  files <- list.files(txt_file_dir, full.names = TRUE)

  if (is.null(meta_data)) {
    meta_data <- read.csv(metadata_csv_path)
  }

  # If remove_if_contains is provided, build a regex pattern and filter out matching files.
  if (!is.null(remove_if_contains) && length(remove_if_contains) > 0) {
    pattern <- paste(remove_if_contains, collapse = "|")
    files <- files[!grepl(pattern, basename(files))]
  }

  #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")

  # Apply the processing function to all files in parallel
  seg_paths <- future_lapply(
    files,
    process_file_seg,
    x_buffer = x_buffer,
    y_buffer = y_buffer,
    min_area = min_area,
    class_names = class_table$class,
    buffer_exempt = buffer_exempt
  )
  seg_paths <- unlist(seg_paths) # Unlist results

  #seg_paths <- unlist(Map(process_file_seg, file = files,
  #                       MoreArgs = list(x_buffer = x_buffer, y_buffer = y_buffer))) %>% unname()
  seg_paths <- seg_paths[!is.null(seg_paths)] # Remove NULLs

  #How many images are available for each class?

  # seg_table <-  sapply(seg_paths,get_class) %>%
  #   table()

  seg_table <- get_class_table_metadata(
    file_list = seg_paths,
    meta_data = meta_data
  ) %>%
    select(class, n)

  colnames(seg_table) <- c("class", "Count")

  #Join the number of augmented images needed
  seg_table <- seg_table %>% left_join(class_table[, c("class", "n_aug")])

  #If there's no need for segmented augmentation,
  #still make sure that 10% of each class has segmented pictures
  #to avoid that segmented features are too associated to a given class.
  #Otherwise, if there's more that 10% needed, keep n_aug as is

  seg_table$n_aug <- ifelse(
    seg_table$n_aug < min_prop_seg * n_img_per_class,
    min_prop_seg * n_img_per_class,
    seg_table$n_aug
  )

  #Select the files for augmentation
  selected_files <- sample_multiclass(
    seg_paths,
    class_names = seg_table$class,
    need_vector = seg_table$n_aug,
    resample = TRUE,
    meta_data = meta_data
  )

  return(selected_files)
}
