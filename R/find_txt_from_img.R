# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

find_txt_from_img <- function(img_file, txt_paths) {
  base_name <- gsub("jpg", "", basename(img_file))

  txt_paths[grepl(base_name, txt_paths, fixed = TRUE)] %>% unique()
}
