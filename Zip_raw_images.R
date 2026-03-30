main_path <- "F:/all_pictures/images_renamed_myproject"
site <- "bylot"
year <- "2025"
library(dplyr)

img_list <- list.files(file.path(main_path, site ), full.names = T) %>% file.path(year)

# Create a tar archive that contains only those subfolders
tar(file.path(main_path,paste0(site,"_",year,".tar")), files = img_list,compression = "gzip")
