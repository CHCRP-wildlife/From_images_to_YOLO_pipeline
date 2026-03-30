#Get background pictures and split them into train-val-test
library(dplyr)
library(tools)
source("Path_setup.R")
source("Training_parameters.R")


#Create a folder with all empty labels and images
blank_img_dir <- paste0(train_pic_path, "/images/blank")
dir.create(blank_img_dir)

blank_lab_dir <- paste0(train_pic_path, "/labels/blank")
dir.create(blank_lab_dir)

#Get all background images
# bck_img <- read.csv("Image_metadata_prepared.csv") %>% filter(Empty == T) %>%
#   mutate(month = lubridate::month(DateTime))

bck_img <- list.files(empty_img_path, full.names = T)



#How many blank images do we need? Should be between 0-10% of each folder (train-val-test)
## img_background obect is defined in "Training_parameters.R"

n_test = length(list.files(paste0(train_pic_path,"/images/test"))) *img_background

n_test_site = length(list.files(paste0(train_pic_path,"/images/test_site"))) *img_background


n_train = length(list.files(paste0(train_pic_path,"/images/train"))) *img_background

n_val = length(list.files(paste0(train_pic_path,"/images/val"))) *img_background

#Are there enough empty pictures? If not, split empty pictures proportionally
required = ceiling(n_test + n_train + n_val + n_test_site)


if( required > length(bck_img) ){
  
  
  split_vector = c(
    floor(n_train/required * length(bck_img)),
    floor(n_val/required * length(bck_img)),
    floor(n_test/required * length(bck_img)))
    
  
  
  message(glue::glue("Not enough empty pictures to reach demand, will send
          {split_vector[1]} in training, 
          {split_vector[2]} in validation,
          {split_vector[3]} in test") )
  
 
}else{
 
#Otherwise get the numbers of empty images you need 
  split_vector = c(
    floor(n_train),
    floor(n_val),
    floor(n_test)  )
  

  message(glue::glue("Enough empty pictures to reach demand, will send
          {split_vector[1]} in training, 
          {split_vector[2]} in validation and
          {split_vector[3]} in test") )
  
}

#1  Select the background images, 
#2  Move them to a temporary directory,
#3  Rename them, 
#4  Create an associated empty .txt  
#5  and split them between the train_val_test 

#1 Select the background images
# allocate_samples <- function(n, total_samples) {
#   groups <- length(n)
#   base <- floor(total_samples / groups)
#   # Start by allocating at most what each group can provide
#   allocation <- pmin(base, n)
#   rem <- total_samples - sum(allocation)
#   
#   # Distribute remaining samples to groups that haven't reached their max
#   while(rem > 0) {
#     allocation_updated <- FALSE
#     for(i in seq_along(n)) {
#       if(rem > 0 && allocation[i] < n[i]) {
#         allocation[i] <- allocation[i] + 1
#         rem <- rem - 1
#         allocation_updated <- TRUE
#       }
#     }
#     if(!allocation_updated) break  # break if no group can take more
#   }
#   allocation
# }
# 
# rm("all_samples")
#   # Suppose X is the total number of rows you want
#   X <- sum(split_vector)
# 
#     
#     # Compute counts per group and allocate sample sizes
#     group_allocations <- bck_img %>%
#      group_by(month, RelativePath, class) %>%
#       summarise(n = n(), .groups = "drop") %>%
#       mutate(samples = allocate_samples(n, X))
#     
#     # Now, join back to your original data and sample from each group
#     final_sample <- bck_img %>%
#       inner_join(group_allocations, by = c("month", "RelativePath", "class")) %>%
#       group_by(month, RelativePath, class) %>%  
#       group_modify(~ slice_sample(.x, n = unique(.x$samples))) %>%
#       ungroup() %>% select(Address, class)
#     



#empty_list = final_sample$Address

empty_list <- sample(bck_img, size = sum(split_vector), replace = FALSE)

#2 Move them to a temporary directory
####Create directory
empty_img_dir = file.path(train_pic_path, "images", "empty")
dir.create(empty_img_dir)
####And an associated label directory
empty_lab_dir = file.path(train_pic_path, "labels", "empty")
dir.create(empty_lab_dir)

progressive_number = 0
#3 Copy to directory and rename
for( file in empty_list){
  
  class_name = "Background"
  
  base_name = basename(file)
  
  progressive_number = ifelse(progressive_number == 0, 1, progressive_number + 1)
  
  extension = tolower(tools::file_ext(file))
  
  destination = paste0(empty_img_dir,"/", class_name," (", progressive_number,").", extension)
  
  
  if(file.copy(file, destination, overwrite = T)){
    
    print(glue::glue("Copied {base_name} to {empty_img_dir}"))
  }else{
    message(glue::glue("Failed to copy {base_name} to {empty_img_dir}"))
    
  }
  
}


#4  Create an associated empty .txt 

###Get the file list in the new directory

files_list = list.files(empty_img_dir)

for(file in files_list){
  
extension = tolower(tools::file_ext(file))
  
base_name = basename(file_path_sans_ext(file)) 
new_name = gsub(paste0(".", extension), "", base_name) %>% paste0(".txt")

new_file = file.path(empty_lab_dir, new_name)

if(file.create(new_file)){
  print(glue::glue("Created {new_file}"))
}else{
  message(glue::glue("Failed to create {new_file}"))
}

}


#Move the empty files to their final destination folder

txt_files = list.files(empty_lab_dir, full.names = T)

img_files = list.files(empty_img_dir)

#Shuffle files
txt_files = sample(txt_files, size = length(txt_files), replace = F)

#Remove background files previously copied



all_files = c(list.files(file.path(train_pic_path, "images", "train"), full.names = T),
            list.files(file.path(train_pic_path, "images", "val"), full.names = T),
            list.files(file.path(train_pic_path, "images", "test"), full.names = T),
            list.files(file.path(train_pic_path, "labels", "train"), full.names = T),
            list.files(file.path(train_pic_path, "labels", "val"), full.names = T),
            list.files(file.path(train_pic_path, "labels", "test"), full.names = T)
            
            )

file.remove(all_files[grepl("Background", all_files)])


for(i in c(1:length(txt_files))){
  
  file = txt_files[i]
  #Select destination folder
  folder = ifelse(between(i, 1, split_vector[1]), "train",
                  ifelse(between(i, split_vector[1]+1, split_vector[1]+ split_vector[2]), "val",
                         ifelse(between(i, 
                                        split_vector[1]+ split_vector[2]+1, 
                                        split_vector[1]+ split_vector[2]+split_vector[3]+1),
                         "test", "test_site")))
  
  
  ##Copy txt file
  base_name = basename(file)
  
  destination = file.path(train_pic_path, "labels", folder, base_name)
  
  if(file.copy(file, destination)){
    print(glue::glue("Copied {base_name} to {destination}"))
  }else{
    message(glue::glue("Failed to copy {base_name} to {destination}"))
  }
  
  ##Copy corresponding img file
  
  base_name = gsub( ".txt", ".jpg", base_name)
  
  destination = file.path(train_pic_path, "images", folder, base_name)
  
  file = file.path(empty_img_dir, base_name)
  
  if(file.copy(file, destination)){
    print(glue::glue("Copied {base_name} to {destination}"))
  }else{
    message(glue::glue("Failed to copy {base_name} to {destination}"))
  }
  
}

#Delete empty images directories
# 
# unlink(empty_img_dir, recursive = T)
# unlink(empty_lab_dir, recursive = T)
