
#     - - - - - DEEP LEARNING FUNCTIONS - - - - -

################################################################################

# This script comes as Supplementary material for : 
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# Function to copy and rename previously tagged images of the target class
  # this function uses the data contained in the .csv database to copy the defined number of images for each class (total_images_per_class) 
    # to a selected folder (img_tr_dir is the default value here)
  # The function balances among color and black/white images based on the values of sunset and sunrise provided 
    # In case there are enough pictures, the function randomly selects half color and half black/white images. When one of the two
    # groups (color or black/white) has less than half the defined number of images, it takes all the images from the group with less images, 
    # and randomly select the remaining ones from the other group .The copies are renamed based on the class_com_names and a progressive 
    # number is added

copy_and_rename_images <- function(class_data, class_name, class_com_name, dest_dir, total_images, sunset, sunrise) {
  # Split the class_name into multiple class names if it contains "|"
  split_class_names <- unlist(strsplit(class_name, " \\| "))
  
  # Initialize variables to collect data for all split class names
  all_class_data_d <- data.frame()
  all_class_data_n <- data.frame()
  
  # Loop through each split class_name
  for (split_class in split_class_names) {
    # Filter rows where class matches the given split_class and only a single class was detected
    class_data_filtered <- class_data %>%
      filter(class == split_class & class2 == "")
    
    # Divide the data into color and black/white images
    class_data_d <- class_data_filtered[class_data_filtered$Time <= sunset & class_data_filtered$Time >= sunrise, ]
    class_data_n <- class_data_filtered[class_data_filtered$Time > sunset | class_data_filtered$Time < sunrise, ]
    
    # Combine color and black/white data for all split class_names
    all_class_data_d <- rbind(all_class_data_d, class_data_d)
    all_class_data_n <- rbind(all_class_data_n, class_data_n)
  }
  
  # Calculate the counts of color and black/white images for all split class_names
  count_d <- nrow(all_class_data_d)
  count_n <- nrow(all_class_data_n)
  
  # Determine how many images to take from each dataset (col and b/w)
  if (min(count_d, count_n) >= total_images / 2) {
    # If the minimum value among count_d and count_n is >= half total_images for a given class,
    # select half from a datasets and half from the other one
    class_image_d <- sample(all_class_data_d$Address, total_images / 2)
    class_image_n <- sample(all_class_data_n$Address, total_images / 2)
  } else {
    # If the minimum value among count_d and count_n is < half total_images for a given class,
    # select all the images from the dataset with the minimum count and the remaining ones from the other dataset
    if (count_d <= count_n) {
      class_image_d <- all_class_data_d$Address
      class_image_n <- sample(all_class_data_n$Address, total_images - count_d)
    } else {
      class_image_d <- sample(all_class_data_d$Address, total_images - count_n)
      class_image_n <- all_class_data_n$Address
    }
  }
  
  # Combine daytime and nighttime images
  class_image <- c(class_image_d, class_image_n)
  
  # Shuffle the combined images
  class_image <- sample(class_image)
  
  # Initialize a counter for the progressive number
  existing_files <- list.files(dest_dir, full.names = TRUE)
  
  # Find the index of the current class name in the original class_names vector
  class_index <- which(class_names == class_name)
  
  # Use the corresponding common name from class_com_names
  common_name <- class_com_names[class_index]
  
  #Set starting progressive number
  progressive_number <- ifelse(length(existing_files[str_detect(existing_files, common_name)]) == 0, 1,
                               length(existing_files[str_detect(existing_files, common_name)]) + 1)
  
  #Initialize data frame to keep trace of training image origin
  Training_key <- data.frame(Training_name = c(), Original_name = c())
  
  
  # Loop through each image path and copy to the destination directory
  for (image_path in class_image) {
    if (file.exists(image_path)) {
      # Extract the file name from the image path
      file_name <- basename(image_path)
      
      file_extension <- tolower(tools::file_ext(image_path))
      
      # Find the index of the current class name in the original class_names vector
      class_index <- which(class_names == class_name)
      
      # Use the corresponding common name from class_com_names
      common_name <- class_com_names[class_index]
      
      # Construct the destination file path with progressive number
      destination_path <- file.path(dest_dir, paste0(common_name, " (", progressive_number, ")", ".", file_extension))
      
      Training_key[progressive_number, c("Training_name", "Original_name")] <- c(destination_path, image_path)
      
      
      # Copy the image to the destination directory
      file.copy(image_path, destination_path)
      
      cat("Copied:", image_path, "to", destination_path, "\n")
      
      # Increment the progressive number
      progressive_number <- progressive_number + 1
    } else {
      cat("File not found:", image_path, "\n")
    }
  }
  return(na.omit(Training_key))
}



copy_and_rename_images_no_split <- function(class_data, class_name, class_com_name, dest_dir, total_images) {
  # Split the class_name into multiple class names if it contains "|"
  #split_class_names <- unlist(strsplit(class_name, " \\| "))
  
  # Initialize variables to collect data for all split class names
  # all_class_data <- data.frame()
  # 
  # # # Initialize variables to collect data for all split class names
  # # all_class_data_d <- data.frame()
  # # all_class_data_n <- data.frame()
  # 
  # # Loop through each split class_name
  # for (split_class in split_class_names) {
  #   # Filter rows where class matches the given split_class and only a single class was detected
  #   class_data_filtered <- class_data %>%
  #     filter(class == split_class & class2 == "")
  #   
  #   all_class_data <- rbind(all_class_data, class_data_filtered)
  # }
  unique_class_data = class_data %>% filter(class %in% class_name)
  
  # Calculate the counts of images for all split class_names
  count_i <- nrow(unique_class_data)
  
  # If the value of count_i is < the total_images required for a given class,
  # select all the images
  if (count_i <= total_images) {
    class_image <- unique_class_data$file
  } else {
    class_image <- sample(unique_class_data$file, total_images)
  }
  
  
  
  # Shuffle the combined images
  class_image <- sample(class_image)
  
  # Initialize a counter for the progressive number
  existing_files <- list.files(dest_dir, full.names = TRUE)
  
  # Find the index of the current class name in the original class_names vector
  class_index <- which(class_names == class_name)
  
  # Use the corresponding common name from class_com_names
  common_name <- class_com_names[class_index]
  
  #Set starting progressive number
  progressive_number <- ifelse(length(existing_files[str_detect(existing_files, common_name)]) == 0, 1,
                               length(existing_files[str_detect(existing_files, common_name)]) + 1)
  
  #Initialize data frame to keep trace of training image origin
  Training_key <- data.frame(Training_name = c(), Original_name = c())
  
  
  # Loop through each image path and copy to the destination directory
  for (image_path in class_image) {
    if (file.exists(image_path)) {
      # Extract the file name from the image path
      file_name <- basename(image_path)
      
      file_extension <- tolower(tools::file_ext(image_path))
      
      # Find the index of the current class name in the original class_names vector
      class_index <- which(class_names == class_name)
      
      # Use the corresponding common name from class_com_names
      common_name <- class_com_names[class_index]
      
      # Construct the destination file path with progressive number
      destination_path <- file.path(dest_dir, paste0(common_name, " (", progressive_number, ")", ".", file_extension))
      
      Training_key[progressive_number, c("Training_name", "Original_name")] <- c(destination_path, image_path)
      
      # Copy the image to the destination directory
      file.copy(image_path, destination_path)
      
      cat("Copied:", image_path, "to", destination_path, "\n")
      
      # Increment the progressive number
      progressive_number <- progressive_number + 1
    } else {
      cat("File not found:", image_path, "\n")
    }
  }
  
  return(na.omit(Training_key))
}



#Function to determine the number of images of each target class in a selected folder  
 # this function simply lists all the files in a given directory and counts the ones adhering to a given pattern (the abbreviations of class 
   # common names, class_com_names, in this case)

get_image_number <- function(dest_dir, class_com_names) {
  # List all the files in the selected folder
  existing_files <- list.files(dest_dir, full.names = TRUE)
  
  # Define the pattern for the class names and progressive number
  pattern <- paste0(class_com_names)
  
  # Filter the existing files based on the desired pattern
  existing_files <- existing_files[str_detect(existing_files, pattern)]
  
  # Find the maximum N value
  last_n_used <- length(existing_files)
  return(last_n_used)
}


get_class_multi <- function(file_list, class_names){
  
  classes <- lapply(file_list, function(.){stringr::str_count(., class_names)})
  
  df <- data.frame(classes) %>% rowSums() %>% t() %>% t() %>% as.data.frame() %>% mutate(class = class_names) %>%
    rename(n = "V1")
}
#Get the number of images per class in a given folder. 

get_class_number <- function(txt_file_dir, class_com_names){
  
  df <- as.data.frame(list.files(txt_file_dir))
  colnames(df) <- c("file")
  
  #Get the class name
  ###Get class function comes from Main function
  df$class <- lapply(df$file, get_class, class_com_names= class_com_names) %>% unlist()
  
  df$class <- lapply(df$file, get_class, class_com_names= class_com_names) %>% unlist()
  
  
  folder_name = strsplit(txt_file_dir, "/"[[1]]) %>% unlist() %>% last()
  
  #Count the number of occurence per class
  
  class_table <- df %>%
    group_by(class) %>%
    summarise(n = n()) %>% 
    as.data.frame() %>%
    filter(class != "classes.txt") 
  
  colnames(class_table) = c("class", folder_name)
  return(class_table)
  
  
}




# Function to convert the coordinates of the bounding boxes obtained from the MegaDetector model (in xmin, ymin, width, height) in a format
  # compatible with YOLO model training (xcenter, ycenter, width, height). 
  # Specifically, the function calculates xcenter and ycenter.
calculate_yolo_coordinates <- function(row) {
  x_center <- row$bbox_1 + (row$bbox_3/ 2)  # x_center = (xmin + xmax) / 2
  y_center <- row$bbox_2 + (row$bbox_4/ 2) # y_center = (ymin + ymax) / 2
  return(paste(x_center, y_center, collapse = " "))
}



# Function to create the text files (labels) for each image, containing the YOLO-compatible coordinates of the bounding boxes for each subject 
  # and the numeric values associated to the class contained based on image name and data.yaml file 

create_text_file <- function(image_name) {
  # Create a data frame for the current image
  image_data <- labels_def[labels_def$images.file == image_name, ]
  file_name <- tools::file_path_sans_ext(basename(image_name))
  
  # Define the text file name based on the image name
  txt_file_name <- paste0(file_name, ".txt")
  
  # Open the text file for writing
  txt_file <- file(txt_file_name, "w")
  
  # Write the category and bbox values to the text file
  for (i in 1:nrow(image_data)) {
    cat(image_data$category[i], 
        image_data$x_center[i], 
        image_data$y_center[i], 
        image_data$bbox_3[i], 
        image_data$bbox_4[i], 
        sep = " ", 
        file = txt_file)
    cat("\n", file = txt_file)  # Add a newline
  }
  
  # Close the text file
  close(txt_file)
  
  cat("Created text file:", txt_file_name, "\n")
}


# Function to perform image augmentation on the training pictures for the class with less than the chosen num_images
  # this function selects the class/categories having less than the chosen num_images. Then, it applies a transformation selected 
  # by the user. When less than half the num_images are available for a given class/category, the transformation is performed on all the images;
  # otherwise, it is applied to randomly selected images until the num_images is reached. 
  # Augmented images posses a suffix to identify the transformation used. 

perform_augmentation <- function(data, image_dir, numbers, transformation, dest_dir, suffix) {
  selected_images <- character(0)
  
  for (i in seq_along(data$class)) {
    class <- data$class[i]
    total <- num_images
    threshold <- total / 2
    image_files <- list.files(image_dir, full.names = TRUE)
    
    # Use grepl for case-insensitive comparison
    class_match <- grepl(class, image_files, ignore.case = TRUE)
    
    if (numbers[i] < threshold) {
      selected_images <- c(selected_images, image_files[class_match])
    } else {
      N <- total - numbers[i]
      random_selection <- sample(image_files[class_match], N)
      selected_images <- c(selected_images, random_selection)
    }
  }
  
  for (file in selected_images) {
    img <- image_read(file)
    img_transformed <- transformation(img)
    
    file_name <- tools::file_path_sans_ext(basename(file))
    destination_file <- file.path(dest_dir, paste0(file_name, suffix, ".png"))
    
    image_write(img_transformed, path = destination_file)
  }
}



# move_random_images_and_text: this function moves images and their corresponding label file from their original folders to other ones, 
  # and allows to move different number of images for different class/categories (including Background)

move_random_images_and_text <- function(image_folder, text_folder, output_image_folder, output_text_folder, categories, num_images_per_category) {
  
  # List all image files in the image folder
  image_files <- list.files(image_folder, pattern = "*.jpg", full.names = TRUE)
  
  # Create a list to store selected image and text file pairs for each category
  selected_pairs <- list()
  
  # Iterate through each animal category
  for (category in categories) {
    # Filter image files for the current category
    animal_image_files <- basename(image_files)[str_detect(basename(image_files), paste0("^", category))]
    
    # Randomly select num_images_per_category images for the current category
    selected_images <- sample(animal_image_files, num_images_per_category[category])
    
    # Copy selected images to the output folder
    for (image_file in selected_images) {
      file.rename(file.path(image_folder, image_file), file.path(output_image_folder, image_file))
    }
    
    # Copy corresponding text files
    for (image_file in selected_images) {
      base_name <- tools::file_path_sans_ext(basename(image_file))
      text_file <- file.path(text_folder, paste0(base_name, ".txt"))
      if (file.exists(text_file)) {
        file.rename(text_file, file.path(output_text_folder, basename(text_file)))
        selected_pairs[[base_name]] <- c(image_file, text_file)
      }
    }
  }
  
  # Return a list of selected image and text file pairs for each category
  return(selected_pairs)
}



# process_detect_folder: the labels generated in inference tasks contain coordinates for the bounding boxes of all the objects identified, 
  # that are sorted in decreasing order of confidence. The function creates a dataframe with file name, file path, class id (the one with the 
  # highest confidence level), the confidence level for the class identified, class2 id and class3 id (the second and third class identified,
  # if any, again based on the confidence level of the predictions). It is rare to have more than 3 different class in a picture
  # When more than one individual of the same class is present, they are just skipped
  # In our workflow each image is attributed to the class identified with the highest confidence level


process_detect_folder <- function(detect_folder,categories) {
  # Get the site name from the folder name
  site_name <- detect_folder
  
  # Create a list of file paths for the "*.txt" files in the labels subfolder
  label_files <- list.files(file.path(detect_folder), pattern = "\\.txt$", full.names = TRUE)
  
  # Process each label file
  for (label_file in label_files) {
    # Read all lines from the label file
    lines <- readLines(label_file)
    
    # Initialize empty vectors to store unique values
    unique_categories <- c()
    unique_conf <- c()
    
    # Iterate through each line and extract the first value (class id)
    for (line in lines) {
      fields <- strsplit(line, " ")[[1]]
      numeric_category <- as.numeric(fields[1])
      unique_categories <- unique(c(unique_categories, numeric_category))
      numeric_conf <- as.numeric(fields[6])
      unique_conf <- unique(c(unique_conf, numeric_conf))
    }
    
    # Convert the numeric categories to text using the mapping
    text_categories <- categories[unique_categories + 1]  # +1 because R uses 1-based indexing
    
    # Extract the filename and remove the ".txt" extension
    filename <- basename(label_file)
    filename_no_ext <- str_remove(filename, "\\.txt")
    
    # Create a data frame with the extracted information
    data <- data.frame(
      RelativePath = site_name,
      File = paste0(filename_no_ext, ".JPG"),
      class = text_categories[1],
      class2 = ifelse(length(text_categories) >= 2, text_categories[2], NA),
      class3 = ifelse(length(text_categories) >= 3, text_categories[3], NA),
      Conf_Level= max(unique_conf)
    )
    
    # Append the data to the result data frame
    inference_df <<- bind_rows(inference_df, data)
  }
}



#extract_datetime_parallel: this function extracts the timestamp from pictures metadata (date and time when the pictures were taken)

extract_datetime_parallel <- function(file) {
  library(exiftoolr)
  exif_data <- exif_read(file)
  
  if (!is.null(exif_data) && "DateTimeOriginal" %in% names(exif_data)) {
    datetime_original <- exif_data$DateTimeOriginal
    return(data.frame(File = basename(file), Address = file, DateTime = datetime_original))
  }
  
  return(NULL)
}

#Function to extract the class related to a file
# get_class <- function(file_path){
#   
#   strsplit(file_path, "/"[[1]]) %>% unlist() %>% last() %>%
#     strsplit(" \\("[[1]]) %>% unlist() %>% first() %>%
#     strsplit("_"[[1]]) %>% unlist() %>% first()
#     
# }

get_class <- function(file_path, class_com_names){
  
  
  class_com_names[sapply(class_com_names, function(x)
    grepl(x, file_path, fixed = TRUE)
  )]
  
  
}


#Function to get a .csv file with file names and which classes it contains
# metadata_detail <- function(file_list, class_names){
#   
#   classes <- lapply(file_list, function(.){stringr::str_count(., class_names)})
#   
#   
#   class_list <- lapply(classes, function(.) class_names[which(. ==1)])
#   
#   for(i in c(1:length(file_list))){
#     
#     if(i ==1){
#       df <- data.frame(file  = file_list[i], class = class_list[[i]])
#       
#     }else{
#       df_temp <-  data.frame(file  = file_list[i], class = class_list[[i]])
#       df <- rbind(df_temp,df)
#       
#     }
#     
#     
#   }
#   
#   return(df)
#   
#   
# }


# Parallel setup
# library(future.apply)
# library(progressr)        # optional, for progress bar

# Pick a sensible plan (adjust workers as you like)

# Optional: progress bar
metadata_detail <- function(txt_files, class_names){
  progressr::handlers("txtprogressbar")
  future::plan(future::multisession, workers = max(1, future::availableCores() - 6))
  
  
progressr::with_progress({
  p <- progressr::progressor(along = txt_files)
  
  df_list <- future.apply::future_lapply(seq_along(txt_files), function(i) {
    
    file <- txt_files[i]
    #print(basename(file))
    
    
    # Read lines safely (empty file -> 0 rows)
    lines <- tryCatch(readLines(file, warn = FALSE, encoding = "UTF-8"),
                      error = function(e) character(0))
    if (length(lines)==0) {
      p(sprintf("empty: %s", basename(file)))
      return(data.frame(file = file, line = 0, class = "Background", class_id = NA))
      next
    }
    
    # Grab first token (class id) from each line
    first_tokens <- vapply(strsplit(lines, " ", fixed = TRUE),
                           function(x) x[[1]], character(1))
    
    # Convert to numeric/integer if needed (keeps as character if not numeric)
    ids <- type.convert(first_tokens, as.is = TRUE) +1
    
    # Map ids -> names via match (faster than which)
    idx <- class_names[ids]

    p(sprintf("parsed: %s (%d lines)", basename(file), length(lines)))
    
    data.frame(
      file  = file,
      line  = seq_along(lines),
      class = idx,
      class_id = ids-1,
      stringsAsFactors = FALSE
    )
  })
})

data.table::rbindlist(df_list, fill = TRUE) %>% as.data.frame()

}

# 
# meta_df <- metadata_detail(txt_files = list.files(lab_tr_dir, full.names = T),
#                            class_names = remaining)




##Sample the given number of images per class
####metadata could be produced by the metadata_detail function
sample_multiclass = function(file_list, need_vector, class_names,
                             resample = FALSE, meta_data = NULL,
                             metadata_csv_path = NULL){
  
  #meta_data = metadata_detail(file_list, class_names)
  
  if(is.null(meta_data)){
  meta_data = read.csv(metadata_csv_path)
  }
  
  meta_data <- meta_data[which(meta_data$file %in% file_list),]
  
  img_counts <- meta_data %>%
    filter(file %in% file_list) %>%
    count(file, class, name = "n") %>%          # count per image×class
    tidyr::pivot_wider(names_from = class,                #  one row per image
                       values_from = n,
                       values_fill = 0)
  
  set.seed(1)                       # reproducible tie-breaks
  needs_left  <- need_vector   # counts we still need
  names(needs_left) <- class_names
  needs_left <- needs_left[!is.na(needs_left)]
  
  chosen      <- character()        # file_IDs picked so far
  pool        <- img_counts         # images we can still pick
  
  while (any(needs_left > 0) && nrow(pool) > 0) {
    
    # how much each remaining image helps
    gains <- pool  %>%
      select(all_of(names(needs_left))) %>%
      as.matrix() %>%
      sweep(2, needs_left, pmin) %>%       # truncate at remaining need
      rowSums()
    
    best <- which.max(gains)                      # first image with biggest gain
    if (gains[best] == 0) break                   # no image can help any more
    
    chosen <- c(chosen, pool$file[best])
    needs_left <- pmax(0, needs_left -
                         as.numeric(pool[best, names(needs_left)]))
    names(needs_left) <- class_names
    
    pool <- pool[-best, ]                         # remove from pool
  }
  
  if(resample == T){
    
    while(any(needs_left >0)){
      
      
      pool        <- img_counts         # images we can still pick
      
      while (any(needs_left > 0) && nrow(pool) > 0) {
        
        # how much each remaining image helps
        gains <- pool  %>%
          select(all_of(names(needs_left))) %>%
          as.matrix() %>%
          sweep(2, needs_left, pmin) %>%       # truncate at remaining need
          rowSums()
        
        best <- which.max(gains)                      # image with biggest gain
        if (gains[best] == 0) break                   # no image can help any more
        
        chosen <- c(chosen, pool$file[best])
        needs_left <- pmax(0, needs_left -
                             as.numeric(pool[best, names(needs_left)]))
        names(needs_left) <- class_names
        
        pool <- pool[-best, ]                         # remove from pool
      }
    }  
    
  }
  
  needs_left             # should be all 0 if succeeded
  return(chosen)                 # vector of selected image names
}




find_aug_file <- function(txt_file_dir = NULL, class_table, n_img_per_class, min_prop_aug,
                          remove_if_contains, resample_path = FALSE, metadata_csv_path = NULL,
                          meta_data = NULL){
  
  future::plan('multisession')
  
  # List all text files in the directory
  files <- list.files(txt_file_dir, full.names = TRUE)
  
  if(is.null(meta_data)){
    
    meta_data <- read.csv(metadata_csv_path)
  }
  
  # If remove_if_contains is provided, build a regex pattern and filter out matching files.
  if (!is.null(remove_if_contains) && length(remove_if_contains) > 0) {
    pattern <- paste(remove_if_contains, collapse = "|")
    files <- files[ !grepl(pattern, basename(files)) ]
  }
  
  #Also remove the classes from the class tables
  
  class_table <- class_table[which(!class_table$class %in% remove_if_contains),]
  
  #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")
  get_ids <- function(row, class_names){
    class_names[row[1]]
    
  }
  
  process_file_aug <- function(file, class_names = class_table$class) {
    
    base_name <- tools::file_path_sans_ext(basename(file))
    
    # Read polygon data efficiently
    polygon_data <- data.table::fread(file, header = FALSE, sep = " ")
    
    
    if(nrow(polygon_data)>0){ #Test wheter the image is empty
      
      # Store the class id from the first element
      
      class_id <- polygon_data$V1[1]
      coords <- polygon_data[1, -1, with = FALSE]  # Retain as data.table for speed
      
      if (ncol(coords) > 4) {  # Ensure enough coordinates for segmentation
        coords_matrix <- matrix(as.numeric(coords), ncol = 2, byrow = TRUE)
        polygon_coords <- data.frame(x = coords_matrix[, 1], y = coords_matrix[, 2])
        
        return(file)
      }
    }
    
    return(NULL)
    
  }
  
  
  
  
  # Apply the processing function to all files in parallel
  aug_paths <- future_lapply(files, process_file_aug)
  aug_paths <- unlist(aug_paths)  # Unlist results
  
  #aug_paths <- unlist(Map(process_file_aug, file = files, 
  #                       MoreArgs = list(x_buffer = x_buffer, y_buffer = y_buffer))) %>% unname()
  aug_paths <- aug_paths[!is.null(aug_paths)]  # Remove NULLs
  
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
  
  class_table$n_aug <- ifelse(class_table$n_aug < min_prop_aug*n_img_per_class, 
                            min_prop_aug*n_img_per_class, class_table$n_aug)
  
  
  #Select the files for augmentation
  selected_files <- sample_multiclass(file_list = aug_paths,
                                      class_names = class_table$class,
                                      need_vector = class_table$n_aug,
                                      meta_data = meta_data,
                                      resample = resample_path)
  
  
  return(selected_files)
}

find_img_from_txt <- function(txt_file, img_paths){
  
  base_name <- gsub("txt","",basename(txt_file))
  
  
  img_paths[grepl(base_name, img_paths, fixed = TRUE) & !grepl(".txt", img_paths)] %>% unique()
  
  
}

find_txt_from_img <- function(img_file, txt_paths){
  
  base_name <- gsub("jpg","",basename(img_file))
  
  
  txt_paths[grepl(base_name, txt_paths, fixed = TRUE)] %>% unique()
  
  
}

# txt_file_dir = lab_dir_train
# n_img_per_class = img_train
# method_prop = 0.3 #How much of the augmentation should be carried by this method?
# metadata_csv_file = metadata_csv



get_class_table_metadata <- function(txt_file_dir=NULL, n_img_per_class=0, method_prop=0, metadata_csv_path = NULL, 
                                meta_data = NULL, 
                                file_list = NULL){
  
  if(!is.null(metadata_csv_path)){
  meta_data = read.csv(metadata_csv_path)
  }

  if(is.null(file_list)){
  file_list <- list.files(txt_file_dir, full.names = T)
  }
  
  meta_data$base_name <- basename(meta_data$file)
  
  train_data <- meta_data[which(meta_data$base_name %in% basename(file_list)),]
  
  
  
  
  class_table <- train_data %>%
    group_by(class) %>%
    summarise(n = n()) %>% 
    as.data.frame() %>%
    filter(class != "classes.txt") %>%
    mutate(prop_aug = n_img_per_class/n, #We need x times more pictures
           n_aug = ceiling((n_img_per_class - n)* method_prop )) #We need x additional pictures. These will be gathered by segmented augmentation
  
  
  return(class_table)
}



get_class_table_recalc <- function(txt_file_dir=NULL, n_img_per_class=0, method_prop=0, class_names, 
                                file_list = NULL){
  
  if(is.null(file_list)){
    
    file_list <- list.files(txt_file_dir, full.names = T)
  }
  
  meta_data = metadata_detail(file_list, class_names)
  
  meta_data$base_name <- basename(meta_data$file)
  
  train_data <- meta_data[which(meta_data$base_name %in% basename(file_list)),]
  
  
  
  
  class_table <- train_data %>%
    group_by(class) %>%
    summarise(n = n()) %>% 
    as.data.frame() %>%
    filter(class != "classes.txt") %>%
    mutate(prop_aug = n_img_per_class/n, #We need x times more pictures
           n_aug = ceiling((n_img_per_class - n)* method_prop )) #We need x additional pictures. These will be gathered by segmented augmentation
  
  
  return(class_table)
}


###Segmentation functions
polygon_in_buffer <- function(row, min_area, x_buffer, y_buffer) {
  # Store the class id from the first element
  class_id <- row[1]
  # Convert the remaining elements to numeric and remove NA values (from fill = TRUE)
  coords <- as.numeric(row[-1])
  valid_coords <- coords[!is.na(coords)]
  
  # Ensure there are enough valid coordinates (and an even number for complete x,y pairs)
  if (length(valid_coords) < 4 || length(valid_coords) %% 2 != 0) return(FALSE)
  
  # Convert valid coordinates into a matrix with two columns (x and y)
  coords_matrix <- matrix(valid_coords, ncol = 2, byrow = TRUE)
  
  # Compute the polygon area using the Shoelace formula
  # This wraps around by appending the first point to the end of the sequence
  x <- coords_matrix[, 1]
  y <- coords_matrix[, 2]
  
  if(!is.null(min_area)){
    area <- abs(sum(x * c(y[-1], y[1]) - y * c(x[-1], x[1]))) / 2
    
    # Reject the file if the polygon area is smaller than the given threshold
    if (area < min_area) return(FALSE)
  }
  
  # Check if all x and y coordinates are within the given buffer limits
  in_x <- all(between(x, x_buffer, 1 - x_buffer))
  in_y <- all(between(y, y_buffer, 1 - y_buffer))
  
  return(in_x && in_y)
}

get_ids <- function(row, class_names){
  class_names[row[1]]
  
}

process_file_seg <- function(file, x_buffer, y_buffer, min_area, class_names, buffer_exempt) {
  
  base_name <- tools::file_path_sans_ext(basename(file))
  
  # Read polygon data efficiently
  polygon_data <- data.table::fread(file, header = FALSE, sep = " ",fill = T)
  
  print(base_name)
  
  row = unlist(polygon_data[1,])
  
  #Skip if the image is empty (no polygon data)
  
  if(!is.null(row)){
    
    class_ids <- apply(polygon_data, 1, get_ids, class_names) 
    
    # Store the class id from the first element
    
    # Apply the check to every row (each polygon)
    within_buffer <- apply(polygon_data, 1, polygon_in_buffer, min_area = min_area, 
                           x_buffer = x_buffer, y_buffer = y_buffer)
    
    
    # Check if the animal is fully visible
    if (!FALSE %in% within_buffer |
        any(class_ids %in% buffer_exempt)
    ) {
      return(file)
    }
  }
  return(NULL)
  
}


# List all .txt files in the folder and find those where the animal is fully visible
#By visible I mean between the x and y relative buffer

find_segmentation_file <- function(txt_file_dir = NULL, class_table, n_img_per_class, x_buffer, y_buffer, min_prop_seg, buffer_exempt, remove_if_contains, min_area = NULL, resample = FALSE,
                                   metadata_csv_path = NULL, meta_data = NULL
){
  
  future::plan('multisession')
  
  # List all text files in the directory
  files <- list.files(txt_file_dir, full.names = TRUE)
  
  if(is.null(meta_data)){
    meta_data <- read.csv(metadata_csv_path)
  }
  
  # If remove_if_contains is provided, build a regex pattern and filter out matching files.
  if (!is.null(remove_if_contains) && length(remove_if_contains) > 0) {
    pattern <- paste(remove_if_contains, collapse = "|")
    files <- files[ !grepl(pattern, basename(files)) ]
  }
  
  #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")
  
  
  # Apply the processing function to all files in parallel
  seg_paths <- future_lapply(files, process_file_seg, x_buffer = x_buffer, 
                             y_buffer = y_buffer, min_area = min_area, 
                             class_names= class_table$class, 
                             buffer_exempt = buffer_exempt)
  seg_paths <- unlist(seg_paths)  # Unlist results
  
  #seg_paths <- unlist(Map(process_file_seg, file = files, 
  #                       MoreArgs = list(x_buffer = x_buffer, y_buffer = y_buffer))) %>% unname()
  seg_paths <- seg_paths[!is.null(seg_paths)]  # Remove NULLs
  
  #How many images are available for each class?
  
  # seg_table <-  sapply(seg_paths,get_class) %>% 
  #   table()
  
  seg_table <- get_class_table_metadata(file_list = seg_paths, meta_data = meta_data) %>% select(class, n)
  
  colnames(seg_table) <- c("class", "Count")       
  
  #Join the number of augmented images needed
  seg_table <- seg_table %>% left_join(class_table[,c("class", "n_aug")])
  
  #If there's no need for segmented augmentation,
  #still make sure that 10% of each class has segmented pictures
  #to avoid that segmented features are too associated to a given class.
  #Otherwise, if there's more that 10% needed, keep n_aug as is
  
  seg_table$n_aug <- ifelse(seg_table$n_aug < min_prop_seg*n_img_per_class, 
                            min_prop_seg*n_img_per_class, seg_table$n_aug)
  
  
  #Select the files for augmentation
  selected_files <- sample_multiclass(seg_paths,class_names = seg_table$class,
                                      need_vector = seg_table$n_aug, resample = TRUE, 
                                      meta_data = meta_data)
  
  return(selected_files)
}

# reviewed_files <- list.files(man_review_folder, full.names = T, pattern = ".txt", recursive = T)
# 
# #md_class_id <- metadata_detail(txt_files = reviewed_files, class_names = classes)
# 
# #Here we have all class_ids as 1 for different classes, we need to reclass according to the class in the filename
# ###That works because we only have one class per file
# img_paths <- list.files(man_review_folder, full.names = T, recursive = T)
# 
# txt_files <- reviewed_files
# img_files <- img_paths
# 
# class_names = classes
reclass_from_filename <- function(txt_files, img_files, class_names, trash_path){
  
  for(file in txt_files){
    
    lines <- readLines(file)

    # Ensure file is not empty, if so move image to empty folder
    if (identical(lines, character(0))) {
      # warning(paste("File is empty:", file))

      empty_img_name <- find_img_from_txt(file, img_paths = img_paths) %>% unique()
      empty_img_name <- empty_img_name[which(!grepl(".txt", empty_img_name))]

      img_new_name <- file.path(trash_path, basename(empty_img_name)) %>% unique()
      
      file_new_name <- file.path(trash_path, basename(file))

      if(identical(empty_img_name, character(0))){
        file.rename(file, file_new_name)
        print(glue::glue("No image for {basename(file)}, moved to {trash_path}"))
        next
      } else if(file.rename(file,file_new_name)){
        
        file.rename(empty_img_name, img_new_name)
        
        print(glue::glue("Moved {basename(empty_img_name)} to {trash_path}"))
      }
      # file.remove(file)
      
    }else{

    #If file is not empty, find class and assign to each line
    #Get the class from the file name
    
    
    patterns <- class_names |>
      str_replace_all(" ", "[- ]")   # "Bog lemming" → "Bog[- ]lemming"
    
    class_id <-which(str_detect(file, regex(patterns, ignore_case = TRUE)))-1
    
    if(identical(numeric(0), class_id)){
      
      empty_img_name <- find_img_from_txt(file, img_paths = img_paths) %>% unique()
      empty_img_name <- empty_img_name[which(!grepl(".txt", empty_img_name))]
      
      img_new_name <- file.path(trash_path, basename(empty_img_name)) %>% unique()
      
      file_new_name <- file.path(trash_path, basename(file))
      
        if(file.rename(file,file_new_name)){
          print(glue::glue("No class found, moved {basename(file)} to {trash_path}"))
        }
        
      if(!identical(character(0), empty_img_name)){
        file.rename(empty_img_name,img_new_name)
        print(glue::glue("No class found, moved {basename(empty_img_name)} to {trash_path}"))
      }
      next
      }
      
      
  
    
    for(l in c(1:length(lines))){
      
      # Split the first line into elements (class_id x_center y_center width height)
      elements <- strsplit(lines[l], " ")[[1]]
      
      # Change the class_id (first element)
      elements[1] <- as.character(class_id)
      
      # Reconstruct the modified line
      lines[l] <- paste(elements, collapse = " ")
    }
    
    
    all_lines <- paste(lines, collapse = "\n")
    # Write back to the file
    writeLines(all_lines, file, sep = "")
    
    print(paste("Updated class ID in", file))
    
    }
  }
}





