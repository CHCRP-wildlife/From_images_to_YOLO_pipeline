# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

find_img_from_txt <- function(txt_file, img_paths) {
  base_name <- gsub("txt", "", basename(txt_file))

  img_paths[
    grepl(base_name, img_paths, fixed = TRUE) & !grepl(".txt", img_paths)
  ] %>%
    unique()
}
