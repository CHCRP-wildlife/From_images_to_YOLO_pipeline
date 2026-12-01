# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images
get_ids <- function(row, class_names) {
  class_names[row[1]]
}
