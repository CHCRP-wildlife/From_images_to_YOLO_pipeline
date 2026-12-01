# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

#Function to extract the class related to a file
# get_class <- function(file_path){
#
#   strsplit(file_path, "/"[[1]]) %>% unlist() %>% last() %>%
#     strsplit(" \\("[[1]]) %>% unlist() %>% first() %>%
#     strsplit("_"[[1]]) %>% unlist() %>% first()
#
# }

get_class <- function(file_path, class_com_names) {
  class_com_names[sapply(class_com_names, function(x) {
    grepl(x, file_path, fixed = TRUE)
  })]
}
