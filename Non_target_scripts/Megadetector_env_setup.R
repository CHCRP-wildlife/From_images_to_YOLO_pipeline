##Setup virtual environment for Pytorch Wildlife
source("Path_setup.R")
library(reticulate)

# Create virtual environment using reticulate
reticulate::virtualenv_create(envname = megadet_env, version = "3.10", required = T)

reticulate::use_virtualenv(virtualenv= megadet_env, required = T)


reticulate::use_python(paste0(megadet_env,"/Scripts/python.exe"), required = T)

py_install(packages=c("torch"),envname = megadet_env,method="virtualenv",pip=T,channel=c("python","nvidia"),
           pip_options = "--index-url https://download.pytorch.org/whl/cu121")

py_install("PytorchWildlife", envname = megadet_env)



