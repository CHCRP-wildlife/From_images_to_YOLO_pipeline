##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~##
## Extracting metadata and renaming of camera trap images - Modified & Parallelized
##   - Processes a main folder containing many localities.
##   - Automatically processes each (locality, site, year) combination.
##   - Skips processing if renamed images already exist.
##   - Parallelizes processing using future.apply
##
## Author: Modified by David Bolduc
## Date: 2025-03-06
##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~##

# Load required libraries
library(dplyr)      # for data handling
library(exifr)      # for extracting EXIF metadata from images
library(stringr)    # for string operations
library(progressr)   # for parallel processing
library(future.apply)
library(parallel)
#source("Path_setup.R")


pic_path <- "F:/all_pictures/raw_images_myproject"

## SET UP -- directories -------------
in.dir <- file.path(dirname(pic_path),"raw_images_myproject")        # Main folder containing localities
out.dir <- file.path(dirname(pic_path),"images_renamed_myproject")      # Where renamed images will be saved
meta.dir <- file.path(dirname(pic_path),"metadata")                     # Where metadata files will be saved

dir.create(out.dir)
dir.create(meta.dir)


# Define the metadata tags to extract
tags <- c("FileName", "Make", "Model", "DateTimeOriginal", "TriggerMode", "Sequence", "EventNumber",
          "AmbientTemperature", "SerialNumber", "Contrast", "Brightness", "Sharpness", "Saturation", "BatteryVoltage")

## Build list of tasks -------------------------------------------------------
# For each locality (subfolder in in.dir), for each site (subfolder in locality),
# and for each year (subfolder in site), add a task.

## Build list of tasks -------------------------------------------------------
# For each locality (subfolder in in.dir), for each site (subfolder in locality),
# and for each year (subfolder in site), add a task.

#To reduce workload, you can subset tasks
rm("subset_by")
subset_by <- c("alert", "2025")

tasks <- list()

localities <- dir(in.dir)
for (loc in localities) {
  loc_path <- file.path(in.dir, loc)
  if (!dir.exists(loc_path)) next
  sites <- dir(loc_path)
  for (site in sites) {
    site_path <- file.path(loc_path, site)
    if (!dir.exists(site_path)) next
    years <- dir(site_path)
    for (yr in years) {
      yr_path <- file.path(site_path, yr)
      if (!dir.exists(yr_path)) next
      tasks[[length(tasks) + 1]] <- list(locality = loc, site = site, year = yr)
    }
  }
}

#Subset to the desired sites and years
if(exists("subset_by")){
is_subset <- sapply(subset_by, function(x) grepl(x, tasks))
is_subset <- apply(is_subset, MARGIN = 1, FUN = all)
tasks <- tasks[which(is_subset)]
}

## Define processing function for one task ----------------------------------
process_site_year <- function(task) {
  loc  <- task$locality
  site <- task$site
  yr   <- task$year
  
  raw_folder <- file.path(in.dir, loc, site, yr)
  out_folder <- file.path(out.dir, loc, site, yr)
  meta_folder <- file.path(meta.dir, loc, yr)
  
  # Skip processing if output folder exists and already contains the same number of renamed JPEGs
  if (dir.exists(out_folder)) {
    existing_files <- list.files(out_folder, pattern = "JPG", ignore.case = TRUE, recursive = T)
    to_process_files <- list.files(raw_folder, pattern = "JPG", ignore.case = TRUE, recursive = T)
    
    if (length(existing_files) == length(to_process_files)) {
      message(sprintf("Skipping %s/%s/%s - already processed.", loc, site, yr))
      return(NULL)
    }
  } else {
    dir.create(out_folder, recursive = TRUE, showWarnings = FALSE)
  }
  
  if (!dir.exists(meta_folder)) {
    dir.create(meta_folder, recursive = TRUE, showWarnings = FALSE)
  }
  
  # Recursively list all JPEG files in raw_folder (search in all nested subdirectories)
  full_paths <- list.files(raw_folder, pattern = "JPG", ignore.case = TRUE, recursive = TRUE, full.names = TRUE)
  if (length(full_paths) == 0) {
    message(sprintf("No images found in %s/%s/%s", loc, site, yr))
    return(NULL)
  }
  
  # Extract EXIF metadata from the found images
  info <- tryCatch(
    read_exif(full_paths, tags = tags),
    error = function(e) NULL
  )
  if (is.null(info)) {
    message(sprintf("Failed to read EXIF for %s/%s/%s", loc, site, yr))
    return(NULL)
  }
  
  message(sprintf("Processing %s/%s/%s at %s", loc, site, yr, Sys.time()))
  
  # Create new filenames based on the site and DateTimeOriginal (using only the date part)
  base_names <- paste(site, gsub(":", "-", sub(" .*", "", info$DateTimeOriginal)), sep = "_")
  new_filenames <- base_names
  unique_bases <- unique(base_names)
  for (base in unique_bases) {
    idx <- which(base_names == base)
    n <- length(idx)
    numbers <- sprintf("%04d", seq(1, n))  # Create 4-digit sequential numbers
    new_filenames[idx] <- paste0(base, "_", numbers, ".JPG")
  }
  
  # Copy files to the output folder with the new filenames
  file.copy(from = full_paths, to = file.path(out_folder, new_filenames), overwrite = FALSE)
  
  # Save metadata with the new filenames added
  meta_file <- file.path(meta_folder, paste0("metadata_", site, "_", yr, ".txt"))
  info$NewFileName <- new_filenames
  write.table(info, file = meta_file, row.names = FALSE, sep = "\t")
  
  message(sprintf("Finished processing %s/%s/%s at %s", loc, site, yr, Sys.time()))
  return(NULL)
}

## Run tasks in parallel with a progress bar -------------------------------
# Set up a future plan using multisession (suitable for Windows and Unix-like systems)
plan(multisession, workers = max(1, parallel::detectCores() - 3))

# Set up a progress handler (text-based progress bar)
handlers("txtprogressbar")

# Run the tasks using future_lapply with a progress bar from progressr
with_progress({
  p <- progressor(steps = length(tasks))
  future_lapply(tasks, function(task) {
    p()         # update progress for each task
    process_site_year(task)
  })
})
