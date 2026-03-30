#Rename images while on CC from raw files in different folders

#Read the .csv file and create new, unique names
TMP <- Sys.getenv("SLURM_TMPDIR", unset = tempdir())
in_root <- file.path(TMP, "input")  # where you untarred
csv_path <- file.path(in_root, "class_map.csv")

if (!file.exists(csv_path)) stop("Missing CSV: ", csv_path)


data <- read.csv(csv_path)

#class-less images are considered background
data$class <- ifelse(is.na(data$class), "Background", data$class)

#for every class, generate a new name

data$new_name <- NA

for(c in unique(data$class)){
  
  data[which(data$class == c), "new_name"] <- paste0(c, "_(",
                                                     c(1:nrow(data[which(data$class == c),])),
                                                     ")")
}



#Now move files from their backwood folders to a neat training folder
dir.create(file.path("images", "train"), recursive = T)

data$new_path <- file.path(in_root, "images", "train", paste0(data$new_name, ".JPG"))

file.copy(from = file.path(in_root,data$file), data$new_path)

#class-less images are considered background
data$class <- ifelse(is.na(data$class), "Background", data$class)

#for every class, generate a new name

data$new_name <- NA

for(c in unique(data$class)){
  
  data[which(data$class == c), "new_name"] <- paste0(c, "_(",
                                                     c(1:nrow(data[which(data$class == c),])),
                                                     ")")
}



#Now move files from their backwood folders to a neat training folder
dir.create(file.path("images", "train"), recursive = T)

data$new_path <- file.path(in_root, "images", "train", paste0(data$new_name, ".JPG"))

file.copy(from = file.path(in_root,data$file), data$new_path)

#Save the the class_map

class_map_2 <- data %>% select(new_path, class) %>% rename("file" = "new_path")

write.csv(class_map_2, file.path(in_root, "class_map.csv"))
