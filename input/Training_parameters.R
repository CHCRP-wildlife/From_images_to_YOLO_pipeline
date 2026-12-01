#In this file we will define the training parameters, such as
#the number of images per species used for training and for validation,
#the type of model

#How many images per species should go in training?
##Have a look at how many are available
#source("Path_setup.R")
# df <- read.csv(annotation)
# table(df$sp)

#How would you like to split your training pictures between training, validation and test?
##Original pictures will be split according to this vector.
##Training and validation images will augmented before spliting.

split_vec <- c(0.8, 0.1, 0.1)

#What's the number of original images of a given class that should go into training + val + test combined?
img_p_class <- 600

#And how many images should actually go in training
#this number should be >= to img_p_class * split_vec[1]
#and the additional images will come from data augmentation

img_train <- 450

###DATA AUGMENTATION PARAMETERS

#How much of the augmentation should be done by all theses methods?
#The way it's encoded is a bit complicated, but the first method (flip)
#will here do 1/4 of the TOTAL number of images to be augmented, let's say 25 out of a 100.
#Then filtering will do 1/3 of what's left (100-25 =75, 75 * 1/3 = 25).
#Then filtering will do 1/2 of what's left (75-25 =50, 50 * 1/2 = 25).

####Flip augmentation
prop_flip = 1 / 4
min_prop_flip = 0

####Filter augmentation
prop_filt = 1 / 3
min_prop_filt = 0

####Blur augmentation
prop_blur = 1 / 2
min_prop_blur = 0

####Segmented augmentation
prop_seg = 1
min_prop_seg = 0

#What SAM model would you like to use?
#SAM_model = "sam2.1_b.pt"

#At what confidence threshold should Megadetector return images?
###Higher confidence will return less detections, and a lower might return more false positives
md_conf <- "0.35"

#How many empty or background pictures should be included in training?
##Aim for about 10% of total images
img_background <- 0.15


##############   MODEL TRAINING PARAMETERS

#What yolo model do you want to use?
model <- "yolo26m-pose.pt"

#For how many epochs?
epochs <- 3 #This can be increased to ~ 100 once your confident about your database

#How many pictures per batch should be considered?
##Setting it to -1 finds what's optimal for your machine
batch <- -1

#How many workers (dataloader)
workers <- 0 #0 set automatically a reasonable number

#What's the image size? Larger images will be reduced to this size during training
imgsz <- 640
