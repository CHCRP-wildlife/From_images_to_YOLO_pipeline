# Deep Learning functions -------------------------------------------------

# This script comes as Supplementary material for :
# An ecologist-friendly R workflow for expediting class-level classification of camera trap images

#
# meta_df <- metadata_detail(txt_files = list.files(lab_tr_dir, full.names = T),
#                            class_names = remaining)

##Sample the given number of images per class
####metadata could be produced by the metadata_detail function
sample_multiclass = function(
  file_list,
  need_vector,
  class_names,
  resample = FALSE,
  meta_data = NULL,
  metadata_csv_path = NULL
) {
  #meta_data = metadata_detail(file_list, class_names)

  if (is.null(meta_data)) {
    meta_data = read.csv(metadata_csv_path)
  }

  #meta_data <- meta_data[which(meta_data$file %in% file_list),]

  img_counts <- meta_data %>%
    #filter(file %in% file_list) %>%
    count(file, class, name = "n") %>% # count per image×class
    tidyr::pivot_wider(
      names_from = class, #  one row per image
      values_from = n,
      values_fill = 0
    )

  set.seed(1) # reproducible tie-breaks
  needs_left <- need_vector # counts we still need
  names(needs_left) <- class_names
  needs_left <- needs_left[!is.na(needs_left)]

  chosen <- character() # file_IDs picked so far
  pool <- img_counts # images we can still pick

  while (any(needs_left > 0) && nrow(pool) > 0) {
    # how much each remaining image helps
    gains <- pool %>%
      select(all_of(names(needs_left))) %>%
      as.matrix() %>%
      sweep(2, needs_left, pmin) %>% # truncate at remaining need
      rowSums()

    best <- which.max(gains) # first image with biggest gain
    if (gains[best] == 0) {
      break
    } # no image can help any more

    chosen <- c(chosen, pool$file[best])
    needs_left <- pmax(
      0,
      needs_left -
        as.numeric(pool[best, names(needs_left)])
    )
    names(needs_left) <- class_names

    pool <- pool[-best, ] # remove from pool
  }

  if (resample == T) {
    while (any(needs_left > 0)) {
      pool <- img_counts # images we can still pick

      while (any(needs_left > 0) && nrow(pool) > 0) {
        # how much each remaining image helps
        gains <- pool %>%
          select(all_of(names(needs_left))) %>%
          as.matrix() %>%
          sweep(2, needs_left, pmin) %>% # truncate at remaining need
          rowSums()

        best <- which.max(gains) # image with biggest gain
        if (gains[best] == 0) {
          break
        } # no image can help any more

        chosen <- c(chosen, pool$file[best])
        needs_left <- pmax(
          0,
          needs_left -
            as.numeric(pool[best, names(needs_left)])
        )
        names(needs_left) <- class_names

        pool <- pool[-best, ] # remove from pool
      }
    }
  }

  needs_left # should be all 0 if succeeded
  return(chosen) # vector of selected image names
}
