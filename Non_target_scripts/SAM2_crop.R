##Crop the animals in your training folder
source("Path_setup.R")
library(reticulate)
reticulate::use_virtualenv(virtualenv = SAM_env)


#Define the function to run the SAM
py_run_string("
import os
import torch
import cv2
from tqdm import tqdm
from ultralytics import SAM  # Import SAM 2
import numpy as np
import supervision as sv
from skimage.measure import label, regionprops
from skimage.morphology import binary_closing, disk, remove_small_holes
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
            clahe = cv2.createCLAHE(clipLimit=100.0, tileGridSize=(16,16))
            cl = clahe.apply(l)
            enhanced_image = cv2.merge((cl, a, b))
            image = cv2.cvtColor(enhanced_image, cv2.COLOR_LAB2RGB)
    return image
    
def normalize_brightness(image):
    #Normalise la luminosité pour réduire les écarts
    gray = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY)
    normalized = cv2.equalizeHist(gray)
    return cv2.cvtColor(normalized, cv2.COLOR_GRAY2RGB)

def sharpen_image(image):
    #Renforce les contours de l'image
    kernel = np.array([[0, -1, 0],
                       [-1, 5, -1],
                       [0, -1, 0]])
    return cv2.filter2D(image, -1, kernel)

def preprocess_image(image, bounding_boxes, threshold_area):
    # Apply contrast enhancement based on bounding box size condition
    image = enhance_contrast(image, bounding_boxes, threshold_area)
    image = normalize_brightness(image)
    image = sharpen_image(image)
    return image


# === 🟢 Ajustement des Bounding Boxes ===
def add_padding(box, image_shape, padding=0.05):
    #Ajoute un padding autour des bounding boxes pour plus de contexte
    x_min, y_min, x_max, y_max = box
    height, width = image_shape[:2]
    dx = int(padding * (x_max - x_min))
    dy = int(padding * (y_max - y_min))
    return [
        max(0, x_min - dx),
        max(0, y_min - dy),
        min(width, x_max + dx),
        min(height, y_max + dy)
    ]

def convert_to_pixel_coordinates(bounding_boxes, image_shape):
    #Convertit les bounding boxes en coordonnées pixels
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

# === 🟢 Draw Bounding Boxes Function ===
def overlay_bounding_boxes_on_image(image, bounding_boxes):
    for box in bounding_boxes:
        x_min, y_min, x_max, y_max = box
        cv2.rectangle(image, (x_min, y_min), (x_max, y_max), (0, 255, 0), 2)  # Green box
    return image
    

# === 🟢 Mask Overlay Function ===
def overlay_mask_on_image(image, mask):
    # Step 1: Ensure binary mask
    mask = (mask > 0).astype(np.uint8) * 255

    # Step 2: Apply colored overlay
    red_overlay = np.zeros_like(image)
    red_overlay[:, :, 0] = 255  # Red color for the mask

    alpha = 0.5  # Transparency level
    mask_3d = np.stack([mask] * 3, axis=-1)  # Convert mask to 3-channel

    # Step 3: Blend where the mask is active
    overlay = np.where(mask_3d == 255, (alpha * red_overlay + (1 - alpha) * image).astype(np.uint8), image)

    return overlay


# === 🟢 Select Largest Connected Region ===
def select_largest_region(mask):
    labeled_mask = label(mask)
    regions = regionprops(labeled_mask)

    if not regions:
        return np.zeros_like(mask, dtype=np.uint8)

    largest_region = max(regions, key=lambda region: region.area)
    largest_region_mask = np.zeros_like(mask, dtype=np.uint8)
    largest_region_mask[labeled_mask == largest_region.label] = 255

    # === ✅ Fill All Holes Using Flood-Fill ===
    filled_mask = largest_region_mask.copy()
    h, w = filled_mask.shape
    mask_floodfill = np.zeros((h + 2, w + 2), np.uint8)  # Padding required by floodFill

    # Flood-fill from (0,0) to fill background
    cv2.floodFill(filled_mask, mask_floodfill, (0, 0), 255)

    # Invert flood-filled image to get holes
    inverted_filled = cv2.bitwise_not(filled_mask)

    # Combine original mask with inverted flood-fill to fill the holes
    final_mask = largest_region_mask | inverted_filled

    return final_mask

# === 🟢 Traitement des Images ===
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
                
                # Select the largest connected region
                largest_mask = select_largest_region(mask_np)

                polygon_coords = mask_to_polygon_coordinates(largest_mask, image.shape)
                class_id = get_class(bounding_box_original)[i]

                # Save polygon coordinates
                polygon_filename = os.path.join(output_dir, f'{base_filename}.txt')
                with open(polygon_filename, 'w') as f:
                    f.write(f'{class_id} ' + ' '.join(map(str, polygon_coords)) + '\\n')

                # === ✅ Save Image with Mask Overlay ===
                if show_mask:
                    overlay = overlay_mask_on_image(image_with_bboxes, largest_mask)
                    overlay_filename = os.path.join(masked_output_dir, f'{base_filename}_masked.jpg')
                   
                    # Ensure the file is removed before writing (optional)
                    if os.path.exists(overlay_filename):
                      os.remove(overlay_filename)
                      
                    cv2.imwrite(overlay_filename, cv2.cvtColor(overlay, cv2.COLOR_RGB2BGR))

# # === 🟢 Traitement des Images ===
# def process_image(image_path, bounding_boxes, model, output_dir, bounding_box_original, threshold_area, show_mask):
#     image = cv2.imread(image_path)
#     image = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
# 
#     # Preprocess image with conditional contrast adjustment
#     image = preprocess_image(image, bounding_boxes, threshold_area)
# 
#     results = model.predict(source=image, bboxes=bounding_boxes)
#     base_filename = os.path.splitext(os.path.basename(image_path))[0]
# 
#     masked_output_dir = os.path.join(output_dir, 'masked_images')
#     os.makedirs(masked_output_dir, exist_ok=True)
# 
# 
#     # Overlay bounding boxes first
#     image_with_bboxes = overlay_bounding_boxes_on_image(image.copy(), bounding_boxes)
# 
#     for result in results:
#         if result.masks is not None:
#             for i, mask_data in enumerate(result.masks.data):
#                 mask_np = mask_data.squeeze().cpu().numpy()
#                 
#                 polygon_coords = mask_to_polygon_coordinates(mask_np, image.shape)
#                 class_id = get_class(bounding_box_original)[i]
# 
#                 # Save polygon coordinates
#                 polygon_filename = os.path.join(output_dir, f'{base_filename}.txt')
#                 with open(polygon_filename, 'w') as f:
#                     f.write(f'{class_id} ' + ' '.join(map(str, polygon_coords)) + '\\n')
# 
#                 # === ✅ Save Image with Mask Overlay ===
#                 if show_mask:
#                     overlay = overlay_mask_on_image(image_with_bboxes, mask_np)
#                     overlay_filename = os.path.join(masked_output_dir, f'{base_filename}_masked.jpg')
#                     cv2.imwrite(overlay_filename, cv2.cvtColor(overlay, cv2.COLOR_RGB2BGR))


def get_class(bounding_box_original):
    return [int(bbox[0]) for bbox in bounding_box_original]

def mask_to_polygon_coordinates(mask, image_shape):
    polygons = sv.mask_to_polygons(mask)
    height, width = image_shape[:2]
    flat_poly_coords = []
    for poly in polygons:
        for x, y in poly:
            flat_poly_coords.extend([x / width, y / height])
    return flat_poly_coords


def main(label_dir, image_dir, threshold_area, show_mask):
    output_dir = os.path.join(os.path.dirname(label_dir), 'polygons')
    os.makedirs(output_dir, exist_ok=True)

    model_path = 'sam2.1_l.pt'  # Update with SAM 2 model path
    device = 'cuda' if torch.cuda.is_available() else 'cpu'
    print(f'Using device: {device}')

    model = SAM(model_path)
    model.to(device)
    print('SAM 2 model loaded.')

    for filename in tqdm(os.listdir(label_dir)):
        if filename.endswith('.txt'):
            txt_path = os.path.join(label_dir, filename)
            with open(txt_path, 'r') as f:
                bounding_boxes = [list(map(float, line.strip().split())) for line in f.readlines()]

            image_name = os.path.splitext(filename)[0] + '.jpg'
            image_path = os.path.join(image_dir, image_name)
            if os.path.exists(image_path):
                image = cv2.imread(image_path)
                bounding_boxes_pixels = convert_to_pixel_coordinates(bounding_boxes, image.shape)
                process_image(image_path, bounding_boxes_pixels, model, output_dir, bounding_boxes, threshold_area, show_mask)
            else:
                print(f'Image not found for {filename}')

")

#Set the directories and run it

library(reticulate)

label_dir <- paste0(train_pic_path, "/labels/train")
image_dir <- paste0(train_pic_path, "/images/train")
threshold_area <- 100000  # Define the threshold area for the bounding box

# Call Python's main_single_image() with show_mask = TRUE and threshold_area
py_run_string(sprintf("
label_dir = '%s'
image_dir = '%s'
threshold_area = %d
main(label_dir, image_dir, threshold_area, show_mask=True)
              ", label_dir, image_dir, threshold_area))

