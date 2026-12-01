# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

# Function to convert the coordinates of the bounding boxes obtained from the MegaDetector model (in xmin, ymin, width, height) in a format
# compatible with YOLO model training (xcenter, ycenter, width, height).
# Specifically, the function calculates xcenter and ycenter.
calculate_yolo_coordinates <- function(row) {
  x_center <- row$bbox_1 + (row$bbox_3 / 2) # x_center = (xmin + xmax) / 2
  y_center <- row$bbox_2 + (row$bbox_4 / 2) # y_center = (ymin + ymax) / 2
  return(paste(x_center, y_center, collapse = " "))
}
