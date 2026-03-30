
library(future.apply)
library(exifr)

filter_on_area <- function(txt_file_dir, source_img_dir, condition, min_area = NULL){
  
  future::plan('multisession')
  
  # List all text files in the directory
  files <- list.files(txt_file_dir, full.names = TRUE)
  
  img_list <- list.files(source_img_dir, full.names = T)
  
  #file = file.path(train_pic_path, "labels", "train", "Bog lemming (1)_mult.txt")
  
  process_file_seg <- function(file, condition, min_area, img_list) {
    
    base_name <- tools::file_path_sans_ext(basename(file))
    
    img_file <- img_list[grepl(paste0(base_name,"."), img_list, fixed = T )]
    
    
    if (length(img_file) == 0) {
      warning(paste("No corresponding image file found for", file))
      return(NULL)
    }
    
    exif_data <- exifr::read_exif(img_file[1], tags = c("ImageWidth", "ImageHeight"))
    w <- exif_data$ImageWidth[1]
    h <- exif_data$ImageHeight[1]
    
    if (is.null(w) || is.null(h) || is.na(w) || is.na(h)) {
      warning(paste("Failed to get image dimensions for", img_file[1]))
      return(NULL)
    }
    
    # Read polygon data efficiently
    polygon_data <- data.table::fread(file, header = FALSE, sep = " ",fill = T)
    
   # print(base_name)
    
    row = unlist(polygon_data[1,])
    
    polygon_in_area <- function(row, condition, min_area, w ,h) {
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
      x <- coords_matrix[, 1] * w
      y <- coords_matrix[, 2] * h
      
      if(!is.null(min_area)){
        area <- abs(sum(x * c(y[-1], y[1]) - y * c(x[-1], x[1]))) / 2
        
      if(condition == "smaller_than"){  
        # Reject the file if the polygon area is smaller than the given threshold
        if (area <= min_area){return(TRUE)}else{return(FALSE)}
      }
        
      if(condition == "bigger_than"){  
          # Reject the file if the polygon area is smaller than the given threshold
          if (area >= min_area){return(TRUE)}else{return(FALSE)}
        }
      }
      
    }
    
    # Apply the check to every row (each polygon)
    within_area <- apply(polygon_data, 1, polygon_in_area, condition = condition, min_area = min_area, w = w, h = h)
    
    
    # Check if the animal is fully visible
    if (!FALSE %in% within_area 
    ) {
      return(file)
      print(paste0("Filtered ", base_name))
    }
    
    return(NULL)
    
  }
  
  
  
  # Apply the processing function to all files in parallel
  seg_paths <- future_lapply(files, process_file_seg, condition = condition, min_area = min_area, img_list = img_list)
  seg_paths <- unlist(seg_paths)  # Unlist results
  
  
    
  
  
  return(seg_paths)
  
}


####Move the files to trash function

move_file_to <- function(source_file, source_img_dir, destination_dir){
  
  file_no_ext <- tools::file_path_sans_ext(source_file)
  
  file_name <- basename(source_file)
  
  file_name_no_ext <- tools::file_path_sans_ext(file_name)
  
  
  
  #Img file
  img_list <- list.files(source_img_dir, full.names = T)
  img_file <- img_list[grepl(paste0(file_name_no_ext,"."), img_list, fixed = T )]
  
  new_file_name = file.path(destination_dir, file_name)
  new_img_name = file.path(destination_dir, basename(img_file))
  

    
    if(file.rename(from = source_file, to = new_file_name)){
      print(paste0("Moved ", source_file," to ", new_file_name))
    }else{
      print(paste0("Failed to move ", source_file," to ", new_file_name))}
  
  
  if(!identical(img_file, character(0))){
  if(file.rename(from = img_file, to = new_img_name)){
    print(paste0("Moved ", img_file, " to ", new_img_name ))
  }else{
    print(paste0("Failed to move ", img_file, " to ", new_img_name))}
  }
  
  
}
