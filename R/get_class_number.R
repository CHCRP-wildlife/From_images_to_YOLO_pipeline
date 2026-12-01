# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

#Get the number of images per class in a given folder.

get_class_number <- function(txt_file_dir, class_com_names) {
  df <- as.data.frame(list.files(txt_file_dir))
  colnames(df) <- c("file")

  #Get the class name
  ###Get class function comes from Main function
  df$class <- lapply(df$file, get_class, class_com_names = class_com_names) %>%
    unlist()

  df$class <- lapply(df$file, get_class, class_com_names = class_com_names) %>%
    unlist()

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
