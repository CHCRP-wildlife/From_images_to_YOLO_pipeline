source("Path_setup.R")
source(path_func)

library(dplyr)
library(sf)

old_pol_dir <- file.path(train_pic_path, "labels", "polygon_labels")
dir.create(old_pol_dir)

#Copy all files in the old_pol_dir folder
labels_polygons <- c(list.files(file.path(train_pic_path, "labels", "train"), full.names = T), 
                     list.files(file.path(train_pic_path, "labels", "val"), full.names = T),
                     list.files(file.path(train_pic_path, "labels", "test"), full.names = T),
                     list.files(file.path(train_pic_path, "labels", "test_site"), full.names = T),
                     list.files(file.path(train_pic_path, "labels", "topped"), full.names = T))


for(file in labels_polygons){
  
  new_name <- gsub(file.path(train_pic_path, "labels"), old_pol_dir, file)
  
  #Create directory if needed
  if(!file.exists(dirname(new_name))){
    dir.create(dirname(new_name), recursive = T)
  }
  
  file.copy(from = file, to = new_name, recursive = T)
  
}



########################
#Transform to bbox
########################
library(future.apply)

# txt_files: vector of .txt paths OR
# txt_file_dir: directory to search for .txts
# output_dir: where to write bbox labels (same filenames). If NULL, returns a list in memory.
polygon_to_bbox <- function(txt_files = NULL,
                            #txt_file_dir = NULL,
                            output_dir = NULL,
                            parallel = TRUE) {
  
  # # Get list of txt files
  # if (is.null(txt_files)) {
  #   if (is.null(txt_file_dir)) stop("Provide either txt_files or txt_file_dir.")
  #   txt_files <- list.files(txt_file_dir, pattern = "\\.txt$", full.names = TRUE)
  # }
  
  if (parallel) {
    future::plan("multisession")
    lapply_fun <- future_lapply
  } else {
    lapply_fun <- lapply
  }
  
  if (!is.null(output_dir)) {
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  }
  
  transform_one_file <- function(file) {
    lines <- readLines(file, warn = FALSE)
    if (!length(lines)) return(NULL)
    
    # For each line = one object
    yolo_lines <- lapply(lines, function(ln) {
      parts <- strsplit(ln, "\\s+")[[1]]
      parts <- parts[nzchar(parts)]  # drop empty strings
      
      # Need at least class + 2 points (4 coords)
      if (length(parts) < 1 + 4) return(NULL)
      
      cls <- suppressWarnings(as.integer(parts[1]))
      coords <- suppressWarnings(as.numeric(parts[-1]))
      if (anyNA(c(cls, coords))) return(NULL)
      if (length(coords) < 4 || length(coords) %% 2L == 1L) return(NULL)
      
      xs <- coords[c(TRUE, FALSE)]
      ys <- coords[c(FALSE, TRUE)]
      
      # If coords are in pixels, divide xs and ys by image width/height BEFORE this step.
      xmin <- min(xs); xmax <- max(xs)
      ymin <- min(ys); ymax <- max(ys)
      
      x_center <- (xmin + xmax) / 2
      y_center <- (ymin + ymax) / 2
      width    <- xmax - xmin
      height   <- ymax - ymin
      
      # Format with fixed digits, no scientific notation
      fmt <- function(x) format(x, digits = 7, scientific = FALSE, trim = TRUE)
      paste(cls, fmt(x_center), fmt(y_center), fmt(width), fmt(height))
    })
    
    yolo_lines <- Filter(Negate(is.null), yolo_lines)
    if (!length(yolo_lines)) return(NULL)
    # 
    # if (is.null(output_dir)) {
    #   # Return in-memory
    #   list(file = file, yolo = yolo_lines)
    # } else {
  
      writeLines(unlist(yolo_lines), file)
   # }
  }
  
  res <- lapply_fun(txt_files, transform_one_file)
  invisible(res)
}


polygon_to_bbox(txt_files = labels_polygons, parallel = T)
