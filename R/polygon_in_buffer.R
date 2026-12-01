# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

###Segmentation functions
polygon_in_buffer <- function(row, min_area, x_buffer, y_buffer) {
  # Store the class id from the first element
  class_id <- row[1]
  # Convert the remaining elements to numeric and remove NA values (from fill = TRUE)
  coords <- as.numeric(row[-1])
  valid_coords <- coords[!is.na(coords)]

  # Ensure there are enough valid coordinates (and an even number for complete x,y pairs)
  if (length(valid_coords) < 4 || length(valid_coords) %% 2 != 0) {
    return(FALSE)
  }

  # Convert valid coordinates into a matrix with two columns (x and y)
  coords_matrix <- matrix(valid_coords, ncol = 2, byrow = TRUE)

  # Compute the polygon area using the Shoelace formula
  # This wraps around by appending the first point to the end of the sequence
  x <- coords_matrix[, 1]
  y <- coords_matrix[, 2]

  if (!is.null(min_area)) {
    area <- abs(sum(x * c(y[-1], y[1]) - y * c(x[-1], x[1]))) / 2

    # Reject the file if the polygon area is smaller than the given threshold
    if (area < min_area) return(FALSE)
  }

  # Check if all x and y coordinates are within the given buffer limits
  in_x <- all(between(x, x_buffer, 1 - x_buffer))
  in_y <- all(between(y, y_buffer, 1 - y_buffer))

  return(in_x && in_y)
}
