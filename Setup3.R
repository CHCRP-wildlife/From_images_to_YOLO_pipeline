
# The use of YOLOv8 requires:

# 1) Installing ulralytics dependencies (done within the Workflow)

# 2) Installing the appropriate CUDA toolkit if using NVIDIA GPUs to accelerate the process
# We provide an example to install CUDA 12.1 Toolkit on a Windows 11 machine

#    This can be done manually from the NVIDIA website (https://developer.nvidia.com/cuda-toolkit)
#    Currently YOLOv8 and PyTorch support only up to CUDA Toolkit 12.1 but the latest version is 12.6. Thus:
#    Press the Download Now button, then in the Resources section go to Archive of Previous CUDA Releases
#    Select CUDA Toolkit 12.1.0 (February 2023) and then proceed with the download by selecting the Operating System/Architecture/Version/Install Type

# 3) Download pytorch build for the appropriate CUDA toolkit 
#    see the code for each CUDA Toolkit version from here: https://pytorch.org/get-started/locally/ 
#    or from https://pytorch.org, Learn/Get Started in the Start Locally section
#    For our example, select: PyTorch Build= Stable, Your OS, Package= Pip, Language= Python, Compute Platform= CUDA 12.1
#    The bottom part will give a "Run this Command" line that will look like this: 
#    "pip3 install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121"
#    The --index-url address is the one we will use in one of the following commands


library(reticulate)
source("Path_setup.R")


# Tell the pc which version of Python to use and create the YOLOv8 working environment
#reticulate::use_python(paste0("C:/Users/",username,"/venvs/",python_reticulate_env, "/Scripts/python.exe"), required = TRUE)


# Create virtual environment using reticulate
reticulate::virtualenv_create(envname = paste0("C:/Users/",username,"/venvs/",train_env),
                              version = "3.9.12")


# A manual check of the effective creation of the "yolov8train" environment can be done by: 
length(list.files(paste0("C:/Users/",username,"/venvs/",train_env),all.files=T)) 


# The "r-reticulate" environment is not required to run the script. Ignore related errors

# "Poetry" is not required to run the script. Ignore related errors

#Possible errors in the conda_create(envname="yolov8train", python_version="3.9.12"):

# In case of Error: Error creating conda environment [exit code 1]
# and many lines saying: 

# "An HTTP error occurred when trying to retrieve this URL. 
#  HTTP errors are often intermittent, and a simple retry will get you on your way."

# Just run again the function which gave the error

#```{r install packages, include = FALSE}

# Now switch to the Python version in the environment created above and use it to activate the environment and install the required packages in it
reticulate::use_python(paste0(train_env_path,"/Scripts/python.exe"), required = TRUE)

#conda_location <- Sys.which("conda") 

reticulate::use_virtualenv(train_env_path, required = TRUE)

#use_condaenv(train_env, conda = conda_location)

# Install the Ultralytics package in the environment
py_install("ultralytics",envname = train_env_path)

# The portion below (lines 199-213) will likely return errors to non-NVIDIA users, 
# however the workflow will still work on a CPU-base by setting device=cpu during model procedures (see Stages 8 and 9)

# Modify the --index-url argument according to the CUDA Toolkit and PyTorch versions in use (see point 3 above)
py_install(packages=c("torch", "torchvision", "torchaudio"),envname = train_env_path, method="virtualenv",pip=T,channel=c("python","nvidia"),
           pip_options = "--index-url https://download.pytorch.org/whl/cu121")  



py_install("opencv-python",pip=T)

print("Yolov11 environment setup complete!")

