![image](https://github.com/DavidBolduc/From_images_to_YOLO_pipeline/banner/Git_graph.png)
<!-- Improved compatibility of back to top link: See: https://github.com/othneildrew/Best-README-Template/pull/73 -->
<a id="readme-top"></a>
<!--
*** Thanks for checking out the Best-README-Template. If you have a suggestion
*** that would make this better, please fork the repo and create a pull request
*** or simply open an issue with the tag "enhancement".
*** Don't forget to give the project a star!
*** Thanks again! Now go create something AMAZING! :D
-->



<!-- PROJECT LOGO -->
<br />
<div align="center">
  
  <h3 align="center">A pipeline to speed-up YOLO object-detection and instance-segmentation model training</h3>

  <p align="center">Hope it can be helpful!
    
</div>




<!-- ABOUT THE PROJECT -->
## About The Project

There is a great diversity of approach to handle wildlife images and train YOLO model. Here we propose a pipeline that minimises manual labor and allows user to rapidly obtain satisfactory YOLO models. This speeding-up is possible by relying on MegaDetector + SAM2 to detect and segment objects, and by taking advantage of a feature common to wildlife images : there's usually only one class per picture. 

<!-- GETTING STARTED -->
## Getting Started

To use the R-based pipeline, you must first build a dataset indicating which class is on every picture, and how many instances of this class are there. This can easily be done in Timelapse, which I warmly recommend [https://timelapse.ucalgary.ca/]. However, if you've been using other softwares or apps, all hope is not lost. As long as you have a .csv file indicating where the image is on your computer (the path), which class is on the image, and if possible how many instances of that class are there, you're good to go. 

### Prerequisites

There's a few things you need prior to running this pipeline
1. A graphical processing unit (GPU). That's computer hardware, and it makes AI-related calculation many times faster.
2. Your GPU associated driver [https://www.nvidia.com/en-us/drivers/]
3. Git [https://git-scm.com/install/]
4. VS code, if you want to work with Python [https://code.visualstudio.com/download]
5. R and R studio, which is where everything happens [https://cran.r-project.org/bin/windows/base/][https://posit.co/download/rstudio-desktop/]


<!-- USAGE EXAMPLES -->
## Usage

You can find here a minimal example of what is required to start the R pipeline [https://github.com/DavidBolduc/From_images_to_YOLO_pipeline/Minimal_set.zip].  
You need :
1. A .csv file (class_map.csv) with file path, class, and number of objects.
2. A .csv file (class_key.csv) with class names and their corresponding ID (a number >=0)
3. A folder containing all your pictures. Here's a helper script to build the folder and the class_map and class_key files [https://github.com/DavidBolduc/From_images_to_YOLO_pipeline/Create_initial_database.R].  

Once your dataset is complete, we can enter R. There are three files that require your attention :
1. Path_setup.R, where you must indicate differents paths that will be used downstream (e.g. image location, name of Python virtual environment, etc.)
2. Training_parameters.R, as the name indicates, you must set your training parameters here.
3. Class_names.R, you need to replicate the information given in class_key.csv  

Once that is complete, the rest of the pipeline is handled within the _target.R file. By loading the target package and running tar_make(), the pipeline should start. 




<!-- ROADMAP -->
## Roadmap

- [ ] Manually assign classes to pictures (in Timelapse)
- [ ] Install requirements
- [ ] Assemble database and create .csv files
- [ ] Fill in the 3 R files (Path_setup.R, Training_parameters.R, Class_names.R)
- [ ] Launch the pipeline within the _targets.R file



<p align="right">(<a href="#readme-top">back to top</a>)</p>



<!-- LICENSE -->
## License

Distributed under the Unlicense License. See `LICENSE.txt` for more information.

<p align="right">(<a href="#readme-top">back to top</a>)</p>



<!-- CONTACT -->
## Contact

Your Name - [@your_twitter](https://twitter.com/your_username) - email@example.com

Project Link: [https://github.com/your_username/repo_name](https://github.com/your_username/repo_name)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

