
library(dplyr)
library(sf)
library(doParallel)

tmp_dir <- Sys.getenv("SLURM_TMPDIR")

tail_func_path <- Sys.getenv("tail_func")

source(tail_func_path)

sf::sf_use_s2(FALSE)

#for cameras that are further away
thresh_vec_old <- c("Sorex"=10, "Blarina"= 10, "Peromyscus"=15, "Red-backed vole"=15, "Ermine"=25, "Chipmunk"=35, "Meadow vole"=15, "Bog lemming"=15, "Least weasel"=20, "Brown lemming" = 15, "Dicrostonyx lemming" = 15)

#for closer cams
thresh_vec_new<- c("Sorex"=15, "Blarina"= 15 ,"Peromyscus"=15, "Red-backed vole"=15, "Ermine"=25, "Chipmunk"=35, "Meadow vole"=15, "Bog lemming"=15, "Least weasel"=20, "Brown lemming" = 15, "Dicrostonyx lemming" = 15)


site = Sys.getenv("SUB_NAME")

box_version = Sys.getenv("BOX_VERSION")

cat("Site is\n");  print(site)


if(box_version == "1"){thresh_vec = thresh_vec_old}else{
                            thresh_vec = thresh_vec_new}

prediction_file = Sys.getenv("OUTPUT_CSV")
pred_path = Sys.getenv("predict_folder")

prediction_path_csv <- file.path(tmp_dir, pred_path, prediction_file)
  
df = read.csv(prediction_path_csv)


str(df)

df$photo_id <- as.character(df$photo_id)

#df = read.csv("~/predictions_alert_2025/prediction/output/alert_2025_predictions.csv")



#measure_bod_tail_fun <- function(site, folder_name, suffix = "", output_folder, which_thresh_vec){

###1- Load data, create cam_id and arrange timestamp
#df <- read.csv(file.path(train_pic_path,folder_name, paste0(site, "_predictions.csv")))

get_location_after_site <- function(path, site) {
  parts <- strsplit(as.character(path), "/")[[1]]
  idx <- which(tolower(parts) == tolower(site))[1]
  
  # if 'site' not found or is last element, return NA
  if (length(idx) == 0 || idx == length(parts)) {
    return(NA_character_)
  }
  
  parts[idx + 1]  # e.g. "AL01"
}

if(all(grepl(site, df$SourceFile))){
dfs <- df %>% mutate(site = site, time = as.POSIXct(DateTimeOriginal, format = "%Y:%m:%d %H:%M:%S"), 
                     location = lapply(SourceFile, get_location_after_site, site = site) %>% unlist()) 

dfs$cam_id <- dfs$location
}else{
  
  dfs <- df %>% mutate(time = as.POSIXct(DateTimeOriginal, format = "%Y:%m:%d %H:%M:%S")
                       ) 
  
}




print(unique(dfs$class))
print(names(thresh_vec)) 
#dfs <- dfs %>% slice_sample(n = 1000)

## ── 0. Pick up the core count you asked SLURM for ────────────────
# ncores <- Sys.getenv("SLURM_CPUS_PER_TASK") 
# registerDoParallel(cores = ncores)
# print(ncores)
# getDoParWorkers()


## ── 1. Objects that the workers need ─────────────────────────────
class_vec  <- dfs$class
coords_vec <- dfs$coordinates

cat("Unique classes in file\n");  print(unique(dfs$class))
cat("Threshold vector names\n");  print(names(thresh_vec))
table(dfs$class %in% names(thresh_vec))

registerDoParallel(cores = detectCores()/3)
# ── 2. Parallel loop ─────────────────────────────────────────────
results <- foreach(i = seq_along(class_vec), .packages = c("sf", "centerline", "dplyr"),
                   .export = c("tail_func", "string_to_polygon", "thresh_vec", ".extract_nums", ".tail_na")
                   ) %dopar% {

  tail_func(
    class       = class_vec[i],
    coordinates = coords_vec[i],
    thresh_vec  = thresh_vec
  )
}



## ── 3. Same post-processing as before ────────────────────────────
results_df <- do.call(rbind, lapply(results, \(x) as.data.frame(t(x))))
colnames(results_df) <- c("tail_length","body_length","angle",
                          "x1_body","y1_body","x2_body","y2_body",
                          "x1_tail","y1_tail","x2_tail","y2_tail")

dfs_tail <- cbind(dfs, results_df)



write.csv(dfs_tail, file.path(tmp_dir, pred_path, paste0("tail_",prediction_file)))













