<a id="readme-top"></a>

<p align="center">
  <img src="banner/Git_graph.png" alt="Pipeline banner" width="900">
</p>

<h1 align="center">From Images to YOLO Pipeline</h1>

<p align="center">
  A pipeline to speed up YOLO object detection and instance segmentation model training for wildlife images.
</p>

<p align="center">
  Built to reduce manual annotation effort by combining <strong>MegaDetector</strong>, <strong>SAM2</strong>, and an R-based workflow.
</p>

---

## About the project

There are many ways to process wildlife images and train YOLO models. This repository proposes a reproducible pipeline designed to minimize manual labor and help users obtain satisfactory YOLO models more quickly.

The workflow speeds up dataset preparation by relying on:

- **Timelapse** to rapidly annotate images
- **MegaDetector** to detect animals
- **SAM2** to segment detected objects
- a common feature of many wildlife image datasets: **there is often only one class per picture**

The pipeline is designed to remain accessible to users working primarily in **R**, while still taking advantage of Python tools in the background when needed.

---

## Getting started

To use this R-based pipeline, you first need a dataset indicating:

- which class is present in each image
- how many instances of that class are present

This can be done easily with [Timelapse](https://timelapse.ucalgary.ca/), which I strongly recommend.
I also encourage you to use [StreamDeck](https://www.elgato.com/ca/en/s/stream-deck-mobile) on your phone, which you can link to the Quickpaste menu of Timelapse. It turns your phone in a handheld controller with 15 icons, each one triggering a different actions (next picture, assign class X, etc.) and makes annotating ~ 2x faster. 

If you use another software or app, that is also fine. As long as you have a `.csv` file indicating:

- the image path
- the class present in the image
- ideally the number of objects in the image

then you should be able to use this pipeline.

---

## Prerequisites

Before running the pipeline, make sure you have:

1. **A GPU**  
   AI-related computations are much faster with a graphical processing unit.

2. **The appropriate GPU driver**  
   For NVIDIA GPUs: [NVIDIA Drivers](https://www.nvidia.com/en-us/drivers/)

3. **Git**  
   [Install Git](https://git-scm.com/install/)

4. **R**  
   [Download R](https://cran.r-project.org/bin/windows/base/)

5. **RStudio**  
   [Download RStudio](https://posit.co/download/rstudio-desktop/)

6. **VS Code** *(optional, but useful if you want to inspect or edit Python scripts)*  
   [Download VS Code](https://code.visualstudio.com/download)

---

## Initial database

You will need:

1. A `.csv` file called **`class_map.csv`** containing:
   - file path
   - class
   - number of objects

2. A `.csv` file called **`class_key.csv`** containing:
   - class names
   - their corresponding numeric IDs (`>= 0`)

3. A folder containing all your pictures

A helper script to build the folder structure as well as the `class_map.csv` and `class_key.csv` files is available here:

[Create_initial_database.R](Create_initial_database.R)

A minimal example to start the pipeline is available here:

[Minimal_set.zip](Minimal_set.zip)

---

## Usage

Once your dataset is ready, open the project in **R**.

Three files require your attention before running the pipeline:

1. **`Path_setup.R`**  
   Define the paths used downstream (image locations, virtual environment name, output folders, etc.)

2. **`Training_parameters.R`**  
   Set your training parameters

3. **`Class_names.R`**  
   Replicate the information contained in `class_key.csv`

Once this is done, the rest of the workflow is handled through **`_targets.R`**.

Load the `{targets}` package and run:

```r
tar_make()
