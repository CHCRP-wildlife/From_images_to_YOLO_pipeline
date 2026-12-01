# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

process_file_seg <- function(
  file,
  x_buffer,
  y_buffer,
  min_area,
  class_names,
  buffer_exempt
) {
  base_name <- tools::file_path_sans_ext(basename(file))

  # Read polygon data efficiently
  polygon_data <- data.table::fread(file, header = FALSE, sep = " ", fill = T)

  print(base_name)

  row = unlist(polygon_data[1, ])

  #Skip if the image is empty (no polygon data)

  if (!is.null(row)) {
    class_ids <- apply(polygon_data, 1, get_ids, class_names)

    # Store the class id from the first element

    # Apply the check to every row (each polygon)
    within_buffer <- apply(
      polygon_data,
      1,
      polygon_in_buffer,
      min_area = min_area,
      x_buffer = x_buffer,
      y_buffer = y_buffer
    )

    # Check if the animal is fully visible
    if (
      !FALSE %in% within_buffer |
        any(class_ids %in% buffer_exempt)
    ) {
      return(file)
    }
  }
  return(NULL)
}
