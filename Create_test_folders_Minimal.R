library(dplyr)

#Where do you want your pictures to be saved?
new_folder = "C:/Users/david/Documents/Minimal_set"
dir.create(new_folder)

#Exemple de fichier .csv, where is image information
annotations <- read.csv("~/GitHub/Doctorat/Boitier-Camera/Etiquetage_manuel/Progression/Annotations_small_mammal_2025.csv")

#Remove videos and keep only JPG files
annotations <- annotations %>% filter(grepl(".JPG", File))

ann_sp <- annotations %>% 
              filter(RootFolder == "kenauk", grepl("2024", RelativePath)) %>%
              filter(sp %in% c("Red-backed vole", "Sorex", "Ermine", "Marten", "Peromyscus")) %>%
              group_by(sp) %>% 
              slice_sample(n = 10 ) %>% #How many pictures per class do we want?
              ungroup()

#Here we are selecting some empty pictures. Can be useful for model training
ann_empty <- annotations %>% 
  filter(RootFolder == "kenauk", grepl("2024", RelativePath)) %>%
    filter(is.na(sp)) %>% slice_sample(n = round(nrow(ann_sp)*0.1))


#Remove species with too few instances (like 2-3 pictures is really not a lot)
#ann_sp <- ann_sp %>% filter(!Species %in% c("COLE", "GYFA") )

#Combine the selected pictures (empty and with animals)
ann <- rbind(ann_sp, ann_empty)




#Okay, here I'm creating a clean "address" so I can find where the pictures in the .csv are
#In this exemple, "new_folder" is the new folder where I want my images to be copied
#While file.path(ann$RootFolder, ann$RelativePath, ann$File), and add$address, is the actual location of the images
#on the computer or hard-drive

ann$address <- file.path(ann$RootFolder, ann$RelativePath, ann$File) #CHANGE THIS
ann$address <- gsub("\\\\", "/", ann$address) #AND ALSO PROBABLY THIS so that it fits actual image locations
ann$address <- gsub(" ", "", ann$address) #AND ALSO PROBABLY THIS so that it fits actual image locations

ann$address <- file.path(new_folder, "raw_images", ann$address)

ann$real_add <- gsub(file.path(new_folder, "raw_images"), "D:/images_renamed_myproject", ann$address)

ann$address <- gsub(" ", "_", ann$address)


ann$dir <-dirname(ann$address)

#Here we are creating the "arborescence" of folders in the receiving folder
lapply(ann$dir, FUN = dir.create, recursive = T) #FALSE only because redundant folder creation, not a problem

#Test to see if pictures are properly copied, should return TRUE
#file.copy(ann$real_add[1], ann$address[1])

#Now get the pictures in
table(file.copy(ann$real_add, ann$address)) #Has to be all true

#Change the .csv so that the remaining columns are "file", "class", and "nb_obj"
data <- ann %>% rename("file"="address", "class"="sp", "nb_obj"="count") %>% select(file, class, nb_obj)

#Remove leading path
data$file <- gsub(paste0(new_folder,"/"), "", data$file)

data$class <- ifelse(data$class == "", NA, data$class)

write.csv(data, file.path(new_folder, "class_map.csv"))

no_na <- data %>% filter(!is.na(class))

#Create class key
class_key <- data.frame(class = unique(no_na$class), class_id = c(0:(length(unique(no_na$class))-1)))

write.csv(class_key, file.path(new_folder, "class_key.csv"))



# 
# data <- read.csv("F:/CC_test/class_map.csv")
# 
# data$file <- gsub("CC_test/", "", data$file)
# 
# data$file <- file.path("raw_images", data$file)


setwd(new_folder)

# Create a tar archive that contains only those subfolders
tar(paste0(new_folder,".tar"),compression = "gzip")

# 
# 
