library(ggplot2)
library(imager)
library(EBImage)
library(future.apply)
library(progressr)
library(EBImage)

# Function to overlay polygon on images in parallel
polygon_view <- function(txt_folder_path, image_path, output_folder_path) {
  # Ensure the output folder exists
  if (!dir.exists(output_folder_path)) {
    dir.create(output_folder_path, recursive = TRUE)
  }
  
  # List all .txt files in the folder
  txt_files <- list.files(txt_folder_path, pattern = "\\.txt$", full.names = TRUE)
  
  # Set up progress reporting
  handlers("progress") # Use global handlers for progress
  progressr::with_progress({
    p <- progressor(along = txt_files)
    
    # Process files in parallel
    future_lapply(txt_files, function(txt_file_path) {
      tryCatch({
        # Notify progress
        p(sprintf("Processing: %s", basename(txt_file_path)))
        
        # Extract the base name of the file (without extension)
        base_name <- tools::file_path_sans_ext(basename(txt_file_path))
        
        # Read the txt file containing the polygon coordinates
        polygon_data <- read.table(txt_file_path, sep = " ", header = FALSE)
        
        # Extract the class_id and coordinates
        class_id <- polygon_data$V1[1]  # The class_id is the first value
        coords <- polygon_data[1, -1]   # Remove the first column (class_id), leaving the coordinates
        
        # Convert the coordinates into a data frame with x and y columns
        coords_matrix <- matrix(coords, ncol = 2, byrow = TRUE)
        polygon_coords <- data.frame(x = unlist(coords_matrix[,1]), y = unlist(coords_matrix[, 2]))
        
        # Load the image with the same name as the txt file
        img_file_path <- paste0(image_path, "/", base_name, ".jpg")
        
        # Read the image
        img <- EBImage::readImage(img_file_path)[,,1]
        img_df <- as.data.frame(as.cimg(img))
        names(img_df) <- c("x", "y", "value")
        
        # Adjust to image dimensions
        polygon_coords$x <- polygon_coords$x * dim(img)[1]
        polygon_coords$y <- polygon_coords$y * dim(img)[2]
        
        # Create the plot with the overlayed polygon
        plot <- ggplot() +
          geom_raster(data = img_df, aes(x = x, y = y, fill = value)) +
          scale_fill_gradient(low = "black", high = "white") +
          geom_path(data = polygon_coords, aes(x = x, y = y), color = "skyblue", fill = NA) +
          theme_void() +
          scale_y_reverse() +
          ggtitle(paste("Polygon overlay for class_id:", class_id)) +
          theme(legend.position = "none")
        
        # Save the plot
        ggsave(filename = paste0(output_folder_path, "/", base_name, ".jpg"), plot = plot, dpi = 300)
      }, error = function(e) {
        message(paste("Error processing", txt_file_path, ":", e$message))
      })
    })
  })
}

# Set up parallelization plan
#future::plan('multisession')  # Use multiple R sessions for parallelization
# 
# 
# # Example usage
# txt_folder_path <- "C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Petroni2024_IS2/labels/polygons"
# image_path <- "C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Petroni2024_IS2/images/train"
# output_folder_path <- "C:/Users/david/Documents/GitHub/Doctorat/Boitier-Camera/Petroni2024_IS2/plots"
# overlay_polygon_on_images_parallel(txt_folder_path,image_path, output_folder_path)
