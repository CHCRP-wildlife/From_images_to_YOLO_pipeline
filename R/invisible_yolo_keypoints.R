# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

invisible_yolo_keypoints <- function(
  txt_files,
  keypoint_indices,
  backup = FALSE,
  expected_n_keypoints = NULL
) {
  for (txt_file in txt_files) {
    if (!file.exists(txt_file)) {
      warning("File not found: ", txt_file)
      next
    }

    lines <- readLines(txt_file, warn = FALSE)

    new_lines <- vapply(
      seq_along(lines),
      function(i) {
        line <- lines[i]

        # Preserve empty lines
        if (!nzchar(trimws(line))) {
          return(line)
        }

        values <- strsplit(trimws(line), "\\s+")[[1]]

        # YOLO pose:
        # class + x_center + y_center + width + height
        # followed by x y visibility for each keypoint
        n_extra <- length(values) - 5

        if (n_extra < 0 || n_extra %% 3 != 0) {
          warning(
            "Unexpected YOLO pose format in ",
            txt_file,
            ", line ",
            i,
            " (",
            length(values),
            " fields)"
          )
          return(line)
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
            txt_file,
            ". File contains ",
            n_keypoints,
            " keypoints indexed 0-",
            n_keypoints - 1
          )
        }

        # R is 1-based:
        # YOLO keypoint 0 occupies fields 6:8
        # YOLO keypoint 1 occupies fields 9:11, etc.
        for (kp in keypoint_indices) {
          start <- 6 + 3 * kp

          if (values[start + 2] != 0) {
            values[start + 2] <- c("1") #Keep coordinates, make invisible
          }
        }

        paste(values, collapse = " ")
      },
      FUN.VALUE = character(1)
    )

    # Optional backup
    if (backup) {
      backup_file <- paste0(txt_file, ".bak")

      if (!file.exists(backup_file)) {
        file.copy(txt_file, backup_file)
      }
    }

    writeLines(new_lines, txt_file)

    message("Modified: ", txt_file)
  }
}
