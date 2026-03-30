install.packages("reticulate")
library(reticulate)

reticulate::install_python(version = "3.9.12")


labelimg_env <- paste0("C:/Users/",username,"/venvs/","labelImg")
# Specify the Python executable and create the conda environment
reticulate::virtualenv_create(envname = labelimg_env, python_version = "3.9")

# Install labelImg in the created virtual environment
py_install(envname = labelimg_env, packages = "labelImg", pip = TRUE)