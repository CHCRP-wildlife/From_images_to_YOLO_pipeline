
#Get the path related information from the "Path setup" files
source("Path_setup.R")


# Install and load the reticulate package if not already installed
if (!requireNamespace("reticulate", quietly = TRUE)) {
  install.packages("reticulate")
}

library(reticulate)

#Create a directory on the hard drive to store virtual environments
dir.create(paste0("C:/Users/", username,"/venvs"), recursive = TRUE)

# Set the path for the virtual environment
venv_path <- paste0("C:/Users/", username,"/venvs/",python_reticulate_env) # You can customize this path

# Install Python using reticulate and create a virtual environment
#reticulate::install_python(version = "3.9.12")
reticulate::install_python(version = "3.11.5")

#reticulate::virtualenv_remove(envname = venv_path)

reticulate::virtualenv_create(envname = venv_path, version = "3.11.5")

# Use the virtual environment
reticulate::use_virtualenv(venv_path, required = TRUE)

# Verify the Python installation
py_config()

print("Python installed")


virtualenv_install(
  envname = venv_path,
  packages = c("torch==2.8.0", "torchvision==0.23.0"),
  pip_options = c("--index-url", "https://download.pytorch.org/whl/cu126")
)

py_install(c("numpy", "yolov5", "PytorchWildlife", "setuptools<81"), envname = venv_path, pip = TRUE)
#py_install(c("setuptools<81"), envname = venv_path, pip = TRUE)
py_install(c("lightning"), envname = venv_path, pip = TRUE)
py_install(c("omegaconf"), envname = venv_path, pip = TRUE)
py_install(c("rich"), envname = venv_path, pip = TRUE)
py_install(c("ultralytics"), envname = venv_path, pip = TRUE)
py_install(c("exifread"), envname = venv_path, pip = TRUE)
py_install(c("lap"), envname = venv_path, pip = TRUE)

py_install(c("opencv-python<=4.11"), envname = venv_path, pip = TRUE)
py_install("pyarrow", pip = TRUE)
py_install("pandas", pip = TRUE)


py_install(c("scikit-image"), envname = venv_path, pip = TRUE)
system("pip install --force pillow")



py_run_string("import sys; print(sys.executable)")
py_run_string("import torch; print(torch.__version__)")
py_run_string("import torchvision; print(torchvision.__version__)")

py_run_string("import yolov5")
py_run_string("from PytorchWildlife.models import detection as pw")

py_run_string("import skimage")
py_run_string("import PIL")






