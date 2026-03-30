source("Path_setup.R")
source("Class_names.R")

# Get the name of the sub-folders


img_tr_dir <- file.path(train_pic_path, "images", "train")
img_save_dir <- file.path(train_pic_path, "images", "saved")
dir.create(img_save_dir)

lab_tr_dir <- file.path(train_pic_path, "labels", "train")
lab_save_dir <- file.path(train_pic_path, "labels", "saved")
dir.create(lab_save_dir)

#Which classes do we want to keep

classes_keep <- c(
  "Sorex", "Least weasel", "Ermine", "Marten", "Red-backed vole", 
  "Eastern chipmunk", "Peromyscus", "Red squirrel", "Blarina", 
  "Fisher", "Flying squirrel", "Nest")


file_list <- list.files(img_tr_dir, full.names = TRUE, recursive = TRUE)
sub_list <- file_list[sapply(file_list, function(x) any(classes_keep %in% x))]

#If there's already images in validations folders, move them back to training
move_some_files <- function(source_dir, destination_dir, move_classes) {
  
  move_classes_col <- paste(move_classes, collapse = "|")
  # Get the list of all files in the source directory
  file_list <- list.files(source_dir, full.names = TRUE, recursive = TRUE)
  sub_list <- file_list[grepl(move_classes_col, file_list)]
  
  # Move each file to the destination directory
  lapply(sub_list, function(file) {
    destination_file <- file.path(destination_dir, basename(file))
    
    if (file.rename(file, destination_file)) {
      cat(paste("Moved", file, " back to", destination_file, "\n"))
    } else {
      cat(paste("Failed to move", file, "\n"))
    }
  })
}

move_some_files(img_save_dir, img_tr_dir, classes_keep)
move_some_files(lab_save_dir, lab_tr_dir, classes_keep)
