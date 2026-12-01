# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

find_aug_file_KP <- function(
  txt_file_dir = NULL,
  class_table,
  n_img_per_class,
  min_prop_aug,
  remove_if_contains,
  resample_path = FALSE,
  metadata_csv_path = NULL,
  meta_data = NULL
) {
  #future::plan('multisession')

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

  #Also remove the classes from the class tables

  class_table <- class_table[
    which(!class_table$class %in% remove_if_contains),
  ]

  # #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")
  # get_ids <- function(row, class_names){
  #   class_names[row[1]]
  #
  # }
  #
  # process_file_aug <- function(file, class_names = class_table$class) {
  #
  #   base_name <- tools::file_path_sans_ext(basename(file))
  #
  #   # Read polygon data efficiently
  #   polygon_data <- data.table::fread(file, header = FALSE, sep = " ")
  #
  #
  #   if(nrow(polygon_data)>0){ #Test wheter the image is empty
  #
  #     # Store the class id from the first element
  #
  #     class_id <- polygon_data$V1[1]
  #     coords <- polygon_data[1, -1, with = FALSE]  # Retain as data.table for speed
  #
  #     if (ncol(coords) > 4) {  # Ensure enough coordinates for segmentation
  #       coords_matrix <- matrix(as.numeric(coords), ncol = 2, byrow = TRUE)
  #       polygon_coords <- data.frame(x = coords_matrix[, 1], y = coords_matrix[, 2])
  #
  #       return(file)
  #     }
  #   }
  #
  #   return(NULL)
  #
  # }
  #
  #
  #
  #
  # # Apply the processing function to all files in parallel
  # aug_paths <- future_lapply(files, process_file_aug)
  # aug_paths <- unlist(aug_paths)  # Unlist results
  #
  # #aug_paths <- unlist(Map(process_file_aug, file = files,
  # #                       MoreArgs = list(x_buffer = x_buffer, y_buffer = y_buffer))) %>% unname()
  # aug_paths <- aug_paths[!is.null(aug_paths)]  # Remove NULLs
  #
  #How many images are available for each class?

  # aug_table <-  sapply(aug_paths,get_class) %>%
  #   table()

  # aug_table <- get_class_multi(file_list = aug_paths,
  #                              class_names = class_table$class)
  #
  # colnames(aug_table) <- c("Count", "class")
  #
  # #Join the number of augmented images needed
  # aug_table <- aug_table %>% left_join(class_table[,c("class", "n_aug")])

  #If there's no need for segmented augmentation,
  #still make sure that 10% of each class has segmented pictures
  #to avoid that segmented features are too associated to a given class.
  #Otherwise, if there's more that 10% needed, keep n_aug as is

  class_table$n_aug <- ifelse(
    class_table$n_aug < min_prop_aug * n_img_per_class,
    min_prop_aug * n_img_per_class,
    class_table$n_aug
  ) %>%
    ceiling()

  #  meta_data$class <- paste(meta_data$class, meta_data$eyes)

  #Select the files for augmentation
  selected_files <- sample_multiclass(
    file_list = meta_data$txt,
    class_names = class_table$class,
    need_vector = class_table$n_aug,
    meta_data = meta_data,
    resample = T
  )

  return(selected_files)
}
