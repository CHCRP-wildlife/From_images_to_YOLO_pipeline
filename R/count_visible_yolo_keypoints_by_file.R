# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

##Count the number of visible keypoints per file
count_visible_yolo_keypoints_by_file <- function(
  txt_files,
  keypoint_indices,
  expected_n_keypoints = NULL,
  visible_value = 2
) {
  keypoint_indices <- as.integer(keypoint_indices)

  results <- vector("list", length(txt_files))

  for (f in seq_along(txt_files)) {
    txt_file <- txt_files[f]

    if (!file.exists(txt_file)) {
      warning("File not found: ", txt_file)
      next
    }

    lines <- readLines(txt_file, warn = FALSE)
    lines <- lines[nzchar(trimws(lines))]

    n_visible <- 0

    for (i in seq_along(lines)) {
      values <- strsplit(trimws(lines[i]), "\\s+")[[1]]

      n_extra <- length(values) - 5

      if (n_extra < 0 || n_extra %% 3 != 0) {
        warning(
          "Unexpected YOLO pose format in ",
          txt_file,
          ", line ",
          i
        )
        next
      }

      n_keypoints <- n_extra / 3

      if (
        !is.null(expected_n_keypoints) &&
          n_keypoints != expected_n_keypoints
      ) {
        stop(
          "Expected ",
          expected_n_keypoints,
          " keypoints but found ",
          n_keypoints,
          " in ",
          txt_file,
          ", line ",
          i
        )
      }

      if (
        any(
          keypoint_indices < 0 |
            keypoint_indices >= n_keypoints
        )
      ) {
        stop(
          "Invalid keypoint index in ",
          txt_file
        )
      }

      for (kp in keypoint_indices) {
        # Visibility field for 0-based YOLO keypoint kp
        visibility_position <- 8 + 3 * kp

        visibility <- as.numeric(
          values[visibility_position]
        )

        if (
          !is.na(visibility) &&
            visibility == visible_value
        ) {
          n_visible <- n_visible + 1
        }
      }
    }

    results[[f]] <- data.frame(
      file = basename(txt_file),
      n_visible = n_visible
    )
  }

  dplyr::bind_rows(results)
}
