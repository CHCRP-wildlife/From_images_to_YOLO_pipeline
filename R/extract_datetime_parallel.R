# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

#extract_datetime_parallel: this function extracts the timestamp from pictures metadata (date and time when the pictures were taken)

extract_datetime_parallel <- function(file) {
  library(exiftoolr)
  exif_data <- exif_read(file)

  if (!is.null(exif_data) && "DateTimeOriginal" %in% names(exif_data)) {
    datetime_original <- exif_data$DateTimeOriginal
    return(data.frame(
      File = basename(file),
      Address = file,
      DateTime = datetime_original
    ))
  }

  return(NULL)
}
