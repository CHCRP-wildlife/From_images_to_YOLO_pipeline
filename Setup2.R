
library(reticulate)
source("Path_setup.R")

# Specify the name of the virtual environment and the Python version to be used
# Name of the virtual environment
python_version <- "3.8"      # Python version (adjust as needed)

# Create the virtual environment
venv_path <- megadet_env #From Path_setup.R

# Check if the virtual environment already exists
if (!dir.exists(venv_path)) {
  message("Creating virtual environment: ", venv_name)
  virtualenv_create(envname = venv_path, python = python_version)  # Create virtualenv with specified Python version
} else {
  message("Virtual environment already exists: ", venv_name)
}

use_python(paste0(venv_path, "/Scripts/python.exe"), required = T) # to set to the correct python 



# Activate the virtual environment
use_virtualenv(venv_path, required = TRUE)

# Install dependencies manually (from the environment-detector.yml file)
environment_md_yaml <- "C:/git/MegaDetector/envs/environment-detector.yml"

# Check if the environment-detector.yml file exists and parse it
if (file.exists(environment_md_yaml)) {
  library(yaml)
  yaml_content <- yaml.load_file(environment_md_yaml)
  
  # Extract the list of dependencies from the YAML file
  dependencies <- yaml_content$dependencies
  
  # Filter out any conda-specific dependencies (i.e., ones with "conda-forge::" or "python=")
  pip_dependencies <- dependencies[!grepl(("conda|python=|mkl="), dependencies)]  # Pip-friendly dependencies
  pip_dependencies <- gsub("=", "==", pip_dependencies)  # Ensure versioning uses '=='
  pip_dependencies <- gsub("pytorch::", "", pip_dependencies)  # Ensure versioning uses '=='
    pip_dependencies <- gsub("opencv==4.5.5", "opencv-python>=4.8.0", pip_dependencies) 
   pip_dependencies <- gsub("pytorch", "torch", pip_dependencies)  # Ensure versioning uses '=='
# Ensure versioning uses '=='


  # Install the pip dependencies
  message("Installing dependencies from environment-detector.yml...")
  virtualenv_install(envname = venv_path, packages = pip_dependencies)
} else {
  message("No environment-detector.yml file found.")
}


py_install(packages=c("torch", "torchvision", "numpy", "tqdm"),envname = venv_path,method="virtualenv",pip=T,channel=c("python","nvidia"),
            pip_options = "--index-url https://download.pytorch.org/whl/cu121")
# Confirm the setup
py_config()

# Download the MegaDetector model if it doesn't exist
md_path <- md_path  # Save the model in the current working directory

dir.create(md_path)

py_code <- sprintf("
import os
import urllib.request

# Download URL
model_url = 'https://github.com/agentmorris/MegaDetector/releases/download/v5.0/md_v5a.0.0.pt'

# Output path
output_path = os.path.join('%s', 'md_v5a.0.0.pt')

# Download if the model doesn't exist
if not os.path.exists(output_path):
    print('Downloading MegaDetector model...')
    urllib.request.urlretrieve(model_url, output_path)
    print('Model downloaded at:', output_path)
else:
    print('Model already exists at:', output_path)
", md_path)

py_run_string(py_code)

print("Megadetector setup complete!")


