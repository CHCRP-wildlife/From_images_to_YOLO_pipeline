library(reticulate)
# Load reticulate

username <- read.table(text = getwd(), sep = "/", as.is = TRUE)[3]

labelimg_env <- paste0("C:/Users/",username,"/venvs/","labelImg")

# Activate the environment for subsequent use in R
use_virtualenv(virtualenv = labelimg_env, required = TRUE)

py_run_string("import labelImg")


py_run_string("
import os
os.system('labelImg')
")
