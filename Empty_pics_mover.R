##Get some empty images

class_data = read.csv("C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Etiquetage_manuel/Progression/Annotations_small_mammal.csv",,h=T,sep=",",stringsAsFactors = F)

other_data = read.csv("C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Etiquetage_manuel/ImageData_David.csv",h=T,sep=",",stringsAsFactors = F)

#Select a few empties 

empty1 = class_data %>% filter(empty == "true") %>% slice_sample(n = 60) %>% select(!X)

empty2 = empty1

unlink(file.path(pic_path, "Empty_pics"))
dir.create(file.path(pic_path, "Empty_pics"))

#Change empty1

empty1$RootFolder = "Etiquetage_manuel"

empty1$RelativePath = "Empty_pics"

all_data = rbind(empty1, other_data)

write.csv(all_data, "C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Etiquetage_manuel/Annotations.csv")

empty2$class <- empty2$sp

# Create the Time Column if needed

empty2$DateTime <- as.POSIXct(empty2$DateTime,"%Y-%m-%d %H:%M:%OS",tz="EST")

empty2$Time <- format(empty2$DateTime,format="%H:%M:%OS")

# Create the PhotoType Column if needed

empty2$PhotoType <- ifelse(empty2$class == "NA", "Blank", "Animal") 
# OR
#empty2$PhotoType <- ifelse(is.na(empty2$class), "Blank", "Animal") # based on the structure of users dataset

og_pic_path <- "C:/Users/david/Documents/GitHub/Doctorat/camera_trap_workflow-main/camera_trap_workflow-main/data/images_renamed_myproject"


# Create the Address Column if needed
# Image Address can be constructed if a RelativePath column is present, containing the name of the folder where each image is stored
empty2$Address <- paste0(og_pic_path,"/",empty2$RootFolder,"/", empty2$RelativePath,"/",empty2$File) # for an hd containing only image folders

#Correct the \ to / in subfolders
empty2$Address <- gsub("\\\\", "/", empty2$Address)

#Make sure there's no space
empty2$Address <- gsub(" ", "", empty2$Address)

library(tools)

for(add in empty2$Address){
  
  base_name <-  basename(add)
  
  new_name = file.path(pic_path, "Empty_pics", base_name)

file.copy(from = add, to = new_name)

}
