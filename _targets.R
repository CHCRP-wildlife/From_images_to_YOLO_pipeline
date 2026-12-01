# Pipeline by David Bolduc  -----------------------------------------------
# edited by Bella Richmond

# System requirements  ----------------------------------------------------

# python: https://wiki.python.org/python/getting-started/BeginnersGuide/Download.html
# ExifTool: https://exiftool.org/install.html

# Packages ----------------------------------------------------------------

library(targets)

# Set target options:
suppressPackageStartupMessages({
  tar_option_set(
    packages = c(
      "targets",
      "tarchetypes",
      "tibble",
      "rmarkdown",
      "reticulate",
      "rstudioapi",
      "dplyr",
      "fs",
      "stringr",
      "tools",
      "jsonlite",
      "purrr",
      "tidyr",
      "magick",
      "utils",
      "doParallel",
      "exiftoolr",
      "here",
      "EBImage",
      "ggimage",
      "ggplot2",
      "imager",
      "yaml",
      "future.apply",
      "progressr",
      "data.table",
      "glue"
    )
  )
})

# Setup -------------------------------------------------------------------
# Animal names - need to ask David about these categories...

class_names <- c(
  "Red Fox",
  "American Marten",
  "Caribou",
  "Black Bear",
  "Arctic Fox",
  "Willow Ptarmigan",
  "Polar Bear",
  "Canada Goose",
  "Gray Wolf",
  "Snowshoe Hare",
  "Moose"
)

class_com_names <- c(
  "Red Fox",
  "American Marten",
  "Caribou",
  "Black Bear",
  "Arctic Fox",
  "Willow Ptarmigan",
  "Polar Bear",
  "Canada Goose",
  "Gray Wolf",
  "Snowshoe Hare",
  "Moose"
)

animal_sp = c(
  "Red Fox",
  "American Marten",
  "Caribou",
  "Black Bear",
  "Arctic Fox",
  "Willow Ptarmigan",
  "Polar Bear",
  "Canada Goose",
  "Gray Wolf",
  "Snowshoe Hare",
  "Moose"
)

rejected_sp = c("Willow Ptarmigan")

# source file paths and model parameters
tar_source('input/')

# source custom functions
tar_source('R/')


# Pipeline ----------------------------------------------------------------
c(
  tar_target(
    #Here we are creating the "Dependency" folder. This folder is tricking targets
    #into thinking that steps are accomplished or not depending on the presence
    #of certain text files within that folder. If you want to redo a target,
    #just go within that folder and delete the appropriate text file.
    Dependency_folder,
    {
      dir.create("Dependency")
      writeLines("Made dependency folder", "Dependency/dependency.txt")
      "Dependency/dependency.txt"
    },
    format = "file"
  )
)
