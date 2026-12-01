# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

#Function to get a .csv file with file names and which classes it contains
# metadata_detail <- function(file_list, class_names){
#
#   classes <- lapply(file_list, function(.){stringr::str_count(., class_names)})
#
#
#   class_list <- lapply(classes, function(.) class_names[which(. ==1)])
#
#   for(i in c(1:length(file_list))){
#
#     if(i ==1){
#       df <- data.frame(file  = file_list[i], class = class_list[[i]])
#
#     }else{
#       df_temp <-  data.frame(file  = file_list[i], class = class_list[[i]])
#       df <- rbind(df_temp,df)
#
#     }
#
#
#   }
#
#   return(df)
#
#
# }

# Parallel setup
# library(future.apply)
# library(progressr)        # optional, for progress bar

# Pick a sensible plan (adjust workers as you like)

# Optional: progress bar
metadata_detail <- function(txt_files, class_names) {
  progressr::handlers("txtprogressbar")
  future::plan(
    future::multisession,
    workers = max(1, future::availableCores() - 6)
  )

  progressr::with_progress({
    p <- progressr::progressor(along = txt_files)

    df_list <- future.apply::future_lapply(seq_along(txt_files), function(i) {
      file <- txt_files[i]
      #print(basename(file))

      # Read lines safely (empty file -> 0 rows)
      lines <- tryCatch(
        readLines(file, warn = FALSE, encoding = "UTF-8"),
        error = function(e) character(0)
      )
      if (length(lines) == 0) {
        p(sprintf("empty: %s", basename(file)))
        return(data.frame(
          file = file,
          line = 0,
          class = "Background",
          class_id = NA
        ))
        next
      }

      # Grab first token (class id) from each line
      first_tokens <- vapply(
        strsplit(lines, " ", fixed = TRUE),
        function(x) x[[1]],
        character(1)
      )

      # Convert to numeric/integer if needed (keeps as character if not numeric)
      ids <- type.convert(first_tokens, as.is = TRUE) + 1

      # Map ids -> names via match (faster than which)
      idx <- class_names[ids]

      p(sprintf("parsed: %s (%d lines)", basename(file), length(lines)))

      data.frame(
        file = file,
        line = seq_along(lines),
        class = idx,
        class_id = ids - 1,
        stringsAsFactors = FALSE
      )
    })
  })

  data.table::rbindlist(df_list, fill = TRUE) %>% as.data.frame()
}
