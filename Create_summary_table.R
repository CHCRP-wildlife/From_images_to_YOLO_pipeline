library(dplyr)



TMP <- Sys.getenv("SLURM_TMPDIR")
out_root <- file.path(TMP, "output")  # where you'll save results
in_root <- file.path(TMP, "input")  


PROJECT <- Sys.getenv("PROJECT")
GITHUB <- Sys.getenv("GITHUB")

source(file.path(PROJECT, GITHUB, "Main_functions_class.R"))
print("Sourced Main Functions")

#source("Main_functions_class.R")
#out_root <- "output"
#Get the class of every bounding box in the dataset
#For which we need :
################### All txt files

class_key <- readRDS(file.path(out_root, "cat_sp_key.RDS"))
class_names <- class_key$class




summary_numbers <- get_class_table_recalc(txt_file_dir = file.path(out_root, "labels", "train"), class_names = class_names) %>% select(class, n) %>% rename("train" = "n") %>%
  left_join(get_class_table_recalc(file.path(out_root, "labels", "val"),  class_names = class_names)) %>% select(class, n, train) %>% rename("val" = "n") %>%
  left_join(get_class_table_recalc(file.path(out_root, "labels", "test"), class_names = class_names)) %>% select(class, n, train, val) %>% rename("test" = "n")



print(summary_numbers)

write.csv(summary_numbers, file.path(out_root, "Training_numbers_full.csv"))
