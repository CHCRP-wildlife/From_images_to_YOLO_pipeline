source("Path_setup.R")
source(path_func)

library(dplyr)

#Make sure all pictures have a corresponding .txt

list_imgs <-   c(list.files(file.path(train_pic_path, "images", "train"), full.names = T),
                             list.files(file.path(train_pic_path, "images", "val"), full.names = T),
                             list.files(file.path(train_pic_path, "images", "test"), full.names = T),
                 list.files(file.path(train_pic_path, "images", "test_site"), full.names = T))



list_labels <-   c(list.files(file.path(train_pic_path, "labels", "train"), full.names = T),
                 list.files(file.path(train_pic_path, "labels", "val"), full.names = T),
                 list.files(file.path(train_pic_path, "labels", "test"), full.names = T),
                 list.files(file.path(train_pic_path, "labels", "test_site"), full.names = T))


img_corr <- vector("list", length = length(list_imgs))

for(i in c(1:length(list_imgs))){
  
  img <- list_imgs[i]
  
  if(identical(character(0),find_txt_from_img(img_file = img, txt_paths = list_labels))){
    img_corr[i] <- FALSE
  }else{
    img_corr[i] <- TRUE
  }
  
}


table(unlist(img_corr))

df <- data.frame(file = list_imgs, corr = unlist(img_corr))

#Move images without correspondance to _trash


df_false <- df %>% filter(corr == FALSE)


for(file in df_false$file){
  
  
  base_name <- basename(file)
  
  new_name <- file.path(train_pic_path, "_trash", base_name)
  
  if(file.rename(from = file, to = new_name)){
    
    print(glue::glue("{file} to _trash"))
  }
  
  
  
  
}



####D




source("Path_setup.R")
source(path_func)

library(dplyr)

#Make sure all txt have a corresponding pictures

list_imgs <-   c(list.files(file.path(train_pic_path, "images", "train"), full.names = T),
                 list.files(file.path(train_pic_path, "images", "val"), full.names = T),
                 list.files(file.path(train_pic_path, "images", "test"), full.names = T),
                 list.files(file.path(train_pic_path, "images", "test_site"), full.names = T))



list_labels <-   c(list.files(file.path(train_pic_path, "labels", "train"), full.names = T),
                   list.files(file.path(train_pic_path, "labels", "val"), full.names = T),
                   list.files(file.path(train_pic_path, "labels", "test"), full.names = T),
                   list.files(file.path(train_pic_path, "labels", "test_site"), full.names = T))


txt_corr <- vector("list", length = length(list_labels))

for(i in c(1:length(list_labels))){
  
  txt <- list_labels[i]
  
  if(identical(character(0),find_img_from_txt(txt_file = txt, img_paths = list_imgs))){
    txt_corr[i] <- FALSE
  }else{
    txt_corr[i] <- TRUE
  }
  
}


table(unlist(txt_corr))

df <- data.frame(file = list_labels, corr = unlist(txt_corr))

#Move images without correspondance to _trash


df_false <- df %>% filter(corr == FALSE)


for(file in df_false$file){
  
  
  base_name <- basename(file)
  
  new_name <- file.path(train_pic_path, "_trash", base_name)
  
  if(file.rename(from = file, to = new_name)){
    
    print(glue::glue("{file} to _trash"))
  }
  
  
  
  
}
