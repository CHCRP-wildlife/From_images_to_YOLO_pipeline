source("Class_names.R")
source("Path_setup.R")

library(reticulate)

reticulate::use_virtualenv(virtualenv = SAM_env)

py_run_string('
import os
import cv2
import numpy as np
import random

def process_images(image_folder, txt_folder, output_folder, classes, sample_size = "all", quality=50):
    """
              Process images by overlaying polygons from associated .txt files.
              
              Parameters:
                - image_folder: Path to the folder containing images.
              - output_folder: Path to save processed images.
              - classes: List of class names to process.
              - quality: JPEG quality for output images (default: 50 for speed).
              """
    os.makedirs(output_folder, exist_ok=True)

    # Get only images that contain class names in their filename
    images = [
    f for f in os.listdir(image_folder) 
    if any(cls in f for cls in classes) and f.lower().endswith((".jpg", ".png"))
]
    if ((sample_size != "all") and (sample_size < len(images))):
      sample_size = int(sample_size)
      images = random.sample(images, sample_size)


    for image_name in images:
        image_path = os.path.join(image_folder, image_name)
        txt_path = os.path.join(txt_folder, os.path.splitext(image_name)[0] + ".txt")

        if not os.path.exists(txt_path):
            continue  # Skip if no corresponding text file

        # Load image
        image = cv2.imread(image_path, cv2.IMREAD_COLOR)
        if image is None:
            continue  # Skip unreadable images

        h, w = image.shape[:2]  # Get image dimensions

        # Read polygon coordinates from .txt file
        polygons = []
        with open(txt_path, "r") as file:
            for line in file:
                values = list(map(float, line.strip().split()))
                if len(values) < 3:  # Must contain at least class_id + 2 coordinates
                    continue

                class_id = int(values[0])  # First value is the class ID (not a coordinate)
                poly = values[1:]  # Remaining values are coordinates

                if len(poly) % 2 != 0:  # Ensure pairs of (x, y)
                    continue

                # Scale relative coordinates to image size
                abs_coords = [(int(poly[i] * w), int(poly[i + 1] * h)) for i in range(0, len(poly), 2)]
                polygons.append(np.array(abs_coords, dtype=np.int32))

        # Draw polygons on the image
        for points in polygons:
            # Draw the polygon outline
            cv2.polylines(image, [points], isClosed=True, color=(0, 255, 0), thickness=2)
            # Calculate the area of the polygon
            area = cv2.contourArea(points)
            # Compute the centroid of the polygon for text placement
            M = cv2.moments(points)
            if M["m00"] != 0:
                cx = int(M["m10"] / M["m00"])
                cy = int(M["m01"] / M["m00"])
            else:
                cx, cy = points[0]
            # Overlay the area value on the image near the centroid
            cv2.putText(image, f"Area: {int(area)}", (cx, cy), cv2.FONT_HERSHEY_SIMPLEX, 1, (255, 255, 0), thickness=2)


        # Save image with reduced quality
        output_path = os.path.join(output_folder, image_name)
        cv2.imwrite(output_path, image, [cv2.IMWRITE_JPEG_QUALITY, quality])
              ')
# Example usage in R (via reticulate):
img_dir = file.path(train_pic_path, "images", "train")
lab_dir = file.path(train_pic_path, "labels", "train")
output = file.path(train_pic_path, "polygons")
#unlink(output, recursive = T)
dir.create(output, recursive = T)


py$process_images(image_folder = img_dir, txt_folder = lab_dir, output_folder = output, classes = list("wild_pig"), sample_size = 200)
