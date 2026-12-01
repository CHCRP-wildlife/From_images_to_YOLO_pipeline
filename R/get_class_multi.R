# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

get_class_multi <- function(file_list, class_names) {
  classes <- lapply(file_list, function(.) {
    stringr::str_count(., class_names)
  })

  df <- data.frame(classes) %>%
    rowSums() %>%
    t() %>%
    t() %>%
    as.data.frame() %>%
    mutate(class = class_names) %>%
    rename(n = "V1")
}
