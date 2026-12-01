# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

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
reclass_from_filename <- function(
  txt_files,
  img_files,
  class_names,
  trash_path
) {
  for (file in txt_files) {
    lines <- readLines(file)

    # Ensure file is not empty, if so move image to empty folder
    if (identical(lines, character(0))) {
      # warning(paste("File is empty:", file))

      empty_img_name <- find_img_from_txt(file, img_paths = img_paths) %>%
        unique()
      empty_img_name <- empty_img_name[which(!grepl(".txt", empty_img_name))]

      img_new_name <- file.path(trash_path, basename(empty_img_name)) %>%
        unique()

      file_new_name <- file.path(trash_path, basename(file))

      if (identical(empty_img_name, character(0))) {
        file.rename(file, file_new_name)
        print(glue::glue(
          "No image for {basename(file)}, moved to {trash_path}"
        ))
        next
      } else if (file.rename(file, file_new_name)) {
        file.rename(empty_img_name, img_new_name)

        print(glue::glue("Moved {basename(empty_img_name)} to {trash_path}"))
      }
      # file.remove(file)
    } else {
      #If file is not empty, find class and assign to each line
      #Get the class from the file name

      patterns <- class_names |>
        str_replace_all(" ", "[- ]") # "Bog lemming" → "Bog[- ]lemming"

      class_id <- which(str_detect(file, regex(patterns, ignore_case = TRUE))) -
        1

      if (identical(numeric(0), class_id)) {
        empty_img_name <- find_img_from_txt(file, img_paths = img_paths) %>%
          unique()
        empty_img_name <- empty_img_name[which(!grepl(".txt", empty_img_name))]

        img_new_name <- file.path(trash_path, basename(empty_img_name)) %>%
          unique()

        file_new_name <- file.path(trash_path, basename(file))

        if (file.rename(file, file_new_name)) {
          print(glue::glue(
            "No class found, moved {basename(file)} to {trash_path}"
          ))
        }

        if (!identical(character(0), empty_img_name)) {
          file.rename(empty_img_name, img_new_name)
          print(glue::glue(
            "No class found, moved {basename(empty_img_name)} to {trash_path}"
          ))
        }
        next
      }

      for (l in c(1:length(lines))) {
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
