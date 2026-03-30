################################################################################
################################################################################


#      - - - - - STAGES X: FROM PICTURES TO .CSV - - - - -


################################################################################
################################################################################

# # List required R packages
# required_pkgs <- c("here", "reticulate", "stringr", "dplyr", "exifr", "glue")
# 
# # Install any packages that are not already installed
# new_pkgs <- required_pkgs[!(required_pkgs %in% installed.packages()[,"Package"])]
# if(length(new_pkgs)) {
#   install.packages(new_pkgs, repos = "https://cloud.r-project.org")
# }
# 
# # Load the packages
# lapply(required_pkgs, require, character.only = TRUE)

# Hard-coded paths for Compute Canada (modify these as needed)

tmp_dir <- Sys.getenv("SLURM_TMPDIR")
sub_name <- Sys.getenv("SUB_NAME")
output_csv <- Sys.getenv("OUTPUT_CSV")
picture_folder <- Sys.getenv("picture_folder")
inference_path = file.path(tmp_dir, picture_folder)
predict_path = Sys.getenv("predict_folder")
pred_path = file.path(tmp_dir, predict_path)

site = Sys.getenv("SUB_NAME")


#inference_path = "C:/Users/david/Documents/GitHub/Doctorat/camera_trap_workflow-main/camera_trap_workflow-main/data/images_renamed_myproject/bylot_zoo/CamZoo2"

setwd(tmp_dir)

library(stringr)
library(utils)
library(dplyr)
library(exifr)


csv_file <- file.path(pred_path, output_csv)




df <- read.csv(csv_file, stringsAsFactors = FALSE)

#Get the metadata from all pictures and join to the df

all_pics = list.files(inference_path, recursive = T, full.names = T)

all_pics = all_pics[grepl("\\.jpg$", all_pics, ignore.case = TRUE)]

# one_pic <- "F:/all_pictures/images_renamed_myproject/bylot/BY15/2025/BY15_2025-08-09_0021.JPG"
# a <- read_exif(one_pic)
# b <- read_exif(one_pic)


exif_data = read_exif(all_pics, tags = c("DateTimeOriginal","AmbientTemperature", "BatteryVoltage", "Sequence", "TriggerMode", "UserLabel", "Model", "ExifImageWidth", "ExifImageHeight"))

print(head(exif_data))

rel_path <- function(path, start) {
  path  <- normalizePath(path, winslash = "/", mustWork = FALSE)
  start <- normalizePath(start, winslash = "/", mustWork = FALSE)
  sub(paste0("^", gsub("([][{}()+*^$|\\\\?.])", "\\\\\\1", start), "/?"), "", path)
}

exif_data$photo_id = rel_path(exif_data$SourceFile, inference_path)
  #tools::file_path_sans_ext(basename(exif_data$SourceFile))



get_location_after_site <- function(path, site) {
  parts <- strsplit(as.character(path), "/")[[1]]
  idx <- which(tolower(parts) == tolower(site))[1]
  
  # if 'site' not found or is last element, return NA
  if (length(idx) == 0 || idx == length(parts)) {
    return(NA_character_)
  }
  
  parts[idx + 1]  # e.g. "AL01"
}


df2 <- left_join(exif_data, df)

write.csv(df2, file.path(pred_path, output_csv))

#Just a safegard in case site is not well defined
if(all(grepl(site, exif_data$SourceFile))){
  
  df2 <- left_join(exif_data, df) %>% 
  mutate(location = lapply(SourceFile, get_location_after_site, site = site) %>% unlist() )
   
  write.csv(df2, file.path(pred_path, output_csv))
}

