source("Path_setup.R")
source("Class_names.R")

# Get the name of the sub-folders
img_tr_dir <- file.path(train_pic_path, "images", "train")


lab_tr_dir <- file.path(train_pic_path, "labels", "train")

#Which classes do we want to keep

classes_remove <- c(
  "Sorex", "Least weasel", "Ermine", "Marten", "Red-backed vole", 
  "Eastern chipmunk", "Peromyscus", "Red squirrel", "Blarina", 
  "Fisher", "Flying squirrel", "Nest")


#If there's already images in validations folders, move them back to training
remove_some_files <- function(source_dir, remove_classes) {
  
  remove_classes_col <- paste(remove_classes, collapse = "|")
  # Get the list of all files in the source directory
  file_list <- list.files(source_dir, full.names = TRUE, recursive = TRUE)
  sub_list <- file_list[grepl(remove_classes_col, file_list)]
  
  # Move each file to the destination directory
  lapply(sub_list, function(file) {

    if (file.remove(file)) {
      cat(paste("Removed", file, "\n"))
    } else {
      cat(paste("Failed to remove ", file, "\n"))
    }
  })
}

remove_some_files(img_tr_dir, classes_remove)
remove_some_files(lab_tr_dir, classes_remove)
