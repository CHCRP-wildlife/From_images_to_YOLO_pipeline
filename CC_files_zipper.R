
images_path <- "F:/all_pictures/images_renamed_myproject/bylot"

documents <- "C:/Users/David/Documents"

setwd(images_path)
# Define the subfolders you want to include
subfolders <- c(list.files(images_path, full.names = T))

subfolders <- c(list.files(subfolders, full.names = T, pattern = "2025"))

# Create a tar archive that contains only those subfolders
tar(file.path(documents,paste0("Bylot_2025",".tar")), files = subfolders,
    compression = "gzip")
