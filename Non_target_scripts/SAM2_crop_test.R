# Crop the animals in your training folder
source("Path_setup.R")
library(reticulate)
reticulate::use_virtualenv(virtualenv = SAM_env)

# Python Integration
py_run_string("
import os
import torch
import cv2
from tqdm import tqdm
from ultralytics import SAM
import numpy as np
import supervision as sv
from skimage.measure import label, regionprops
import matplotlib.pyplot as plt  # Added for plotting


# === 🟢 Preprocessing Functions ===
def enhance_contrast(image, bounding_boxes, threshold_area):
    # Calculate the area of the bounding boxes and apply contrast enhancement if it's larger than threshold_area
    for box in bounding_boxes:
        x_min, y_min, x_max, y_max = box
        bbox_area = (x_max - x_min) * (y_max - y_min)  # Calculate area of the bounding box
        print(bbox_area)
        if bbox_area < threshold_area:  # Apply contrast enhancement only if area is larger than threshold
            lab = cv2.cvtColor(image, cv2.COLOR_RGB2LAB)
            l, a, b = cv2.split(lab)
            clahe = cv2.createCLAHE(clipLimit=100, tileGridSize=(32,32))
            cl = clahe.apply(l)
            enhanced_image = cv2.merge((cl, a, b))
            image = cv2.cvtColor(enhanced_image, cv2.COLOR_LAB2RGB)
    return image
    


def preprocess_image(image, bounding_boxes, threshold_area):
    # Apply contrast enhancement based on bounding box size condition
    image = enhance_contrast(image, bounding_boxes, threshold_area)
    image = normalize_brightness(image)
    image = sharpen_image(image)
    return image

def normalize_brightness(image):
    gray = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY)
    normalized = cv2.equalizeHist(gray)
    return cv2.cvtColor(normalized, cv2.COLOR_GRAY2RGB)

def sharpen_image(image):
    kernel = np.array([[0, -1, 0], [-1, 5, -1], [0, -1, 0]])
    return cv2.filter2D(image, -1, kernel)


def process_image(image_path, bounding_boxes, model, output_dir, bounding_box_original, threshold_area, show_mask):
    image = cv2.imread(image_path)
    image = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)

    # Preprocess image with conditional contrast adjustment
    image = preprocess_image(image, bounding_boxes, threshold_area)

    results = model.predict(source=image, bboxes=bounding_boxes)
    base_filename = os.path.splitext(os.path.basename(image_path))[0]

    masked_output_dir = os.path.join(output_dir, 'masked_images')
    os.makedirs(masked_output_dir, exist_ok=True)

    # Overlay bounding boxes first
    image_with_bboxes = overlay_bounding_boxes_on_image(image.copy(), bounding_boxes)

    for result in results:
        if result.masks is not None:
            for i, mask_data in enumerate(result.masks.data):
                mask_np = mask_data.squeeze().cpu().numpy()
                
                # Create a binary mask (True for object pixels, False for background)
                binary_mask = (mask_np > 0).astype(np.uint8)
                
                # Label the segments in the binary mask
                labeled_mask = label(binary_mask)
                

                # Find properties of the labeled regions
                regions = regionprops(labeled_mask)

                # Select the largest region by area
                largest_region = max(regions, key=lambda x: x.area)
                largest_mask = (labeled_mask == largest_region.label).astype(np.uint8)

                # Overlay the largest mask on the original image
                overlay = overlay_mask_on_image(image_with_bboxes, largest_mask)
                overlay_filename = os.path.join(masked_output_dir, f'{base_filename}_masked.jpg')
                cv2.imwrite(overlay_filename, cv2.cvtColor(overlay, cv2.COLOR_RGB2BGR))
                
                binary_mask_filename = os.path.join(masked_output_dir, f'{base_filename}_binary_mask.png')
                cv2.imwrite(binary_mask_filename, binary_mask * 255)  # Save as an image (0 or 255 values)
                
                binary_mask = (mask_np > 0).astype(np.uint8)  # If mask_np is continuous, this makes it binary

                # Save as a PNG image (0 or 255 values)
                binary_mask_filename = 'binary_mask.png'  # You can specify your desired filename and path
                cv2.imwrite(binary_mask_filename, binary_mask * 255)  # Multiply by 255 to save as a proper image

                # === 🟢 Plotting the Binary Mask ===
                plt.imshow(binary_mask, cmap='gray')  # Plot binary mask
                plt.title(f'Binary Mask for {base_filename}')
                plt.axis('off')  # Hide axis for better visualization
                plt.savefig(os.path.join(masked_output_dir, f'{base_filename}_binary_mask_plot.png'), bbox_inches='tight')  # Save the plot
                plt.close()  # Close the plot to avoid memory issues

                # Save the polygon coordinates of the largest segment
                polygon_coords = mask_to_polygon_coordinates(largest_mask, image.shape)
                polygon_filename = os.path.join(output_dir, f'{base_filename}.txt')
                with open(polygon_filename, 'w') as f:
                    f.write(' '.join(map(str, polygon_coords)) + '\\n')

# === 🟢 Bounding Box Conversion ===
def add_padding(box, image_shape, padding=0.05):
    x_min, y_min, x_max, y_max = box
    height, width = image_shape[:2]
    dx = int(padding * (x_max - x_min))
    dy = int(padding * (y_max - y_min))
    return [max(0, x_min - dx), max(0, y_min - dy),
            min(width, x_max + dx), min(height, y_max + dy)]

def convert_to_pixel_coordinates(bounding_boxes, image_shape):
    height, width = image_shape[:2]
    pixel_boxes = []
    for bbox in bounding_boxes:
        x, y, w, h = map(float, bbox[1:])
        x_min = int((x - (w / 2)) * width)
        y_min = int((y - (h / 2)) * height)
        x_max = int((x + (w / 2)) * width)
        y_max = int((y + (h / 2)) * height)
        pixel_boxes.append(add_padding([x_min, y_min, x_max, y_max], image_shape))
    return pixel_boxes


# === 🟢 Mask to Polygon ===
def mask_to_polygon_coordinates(mask, image_shape):
    polygons = sv.mask_to_polygons(mask)
    height, width = image_shape[:2]
    flat_poly_coords = []
    for poly in polygons:
        for x, y in poly:
            flat_poly_coords.extend([x / width, y / height])
    return flat_poly_coords

def get_class(bounding_box_original):
    return [int(bbox[0]) for bbox in bounding_box_original]


# === 🟢 Mask Overlay Function ===
def overlay_mask_on_image(image, mask):
    color_mask = np.zeros_like(image)
    color_mask[:, :, 0] = mask * 255  # Red channel for mask
    overlay = cv2.addWeighted(image, 0.7, color_mask, 0.3, 0)  # Blend
    return overlay


# === 🟢 Draw Bounding Boxes Function ===
def overlay_bounding_boxes_on_image(image, bounding_boxes):
    for box in bounding_boxes:
        x_min, y_min, x_max, y_max = box
        cv2.rectangle(image, (x_min, y_min), (x_max, y_max), (0, 255, 0), 2)  # Green box
    return image



# === 🟢 Main Function for Single Image with Conditional Contrast ===
def main_single_image(label_dir, image_dir, image_name, threshold_area, show_mask=True):
    output_dir = os.path.join(os.path.dirname(label_dir), 'polygons')
    os.makedirs(output_dir, exist_ok=True)

    model_path = 'sam2.1_l.pt'
    device = 'cuda' if torch.cuda.is_available() else 'cpu'
    print(f'Using device: {device}')

    model = SAM(model_path)
    model.to(device)
    print('SAM 2 model loaded.')

    # Load bounding boxes from the label file
    label_path = os.path.join(label_dir, image_name.replace('.jpg', '.txt'))
    with open(label_path, 'r') as f:
        bounding_boxes = [list(map(float, line.strip().split())) for line in f.readlines()]

    image_path = os.path.join(image_dir, image_name)
    if os.path.exists(image_path):
        image = cv2.imread(image_path)
        bounding_boxes_pixels = convert_to_pixel_coordinates(bounding_boxes, image.shape)
        process_single_image(image_path, bounding_boxes_pixels, model, output_dir, bounding_boxes, threshold_area, show_mask)
    else:
        print(f'Image not found: {image_name}')
        ")



# === 🟢 Run the Script for a Single Image from R ===
image_name <- "Fisher (1).jpg"  # Specify the image you want to process
label_dir <- paste0(train_pic_path, "/labels/train")
image_dir <- paste0(train_pic_path, "/images/train")
threshold_area <- 1500000 # Define the threshold area for the bounding box

# Call Python's main_single_image() with show_mask = TRUE and threshold_area
py_run_string(sprintf("
label_dir = '%s'
image_dir = '%s'
image_name = '%s'
threshold_area = %d
main_single_image(label_dir, image_dir, image_name, threshold_area, show_mask=True)
              ", label_dir, image_dir, image_name, threshold_area))

