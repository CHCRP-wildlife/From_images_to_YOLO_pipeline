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
from segment_anything import sam_model_registry, SamPredictor
import numpy as np
import supervision as sv

def convert_to_pixel_coordinates(bounding_boxes, image_shape):
    
    height, width = image_shape[:2]
    pixel_boxes = []
    for bbox in bounding_boxes:
        # Ignore the class (cls) and process only the coordinates
        x, y, w, h = map(float, bbox[1:])
        x_min = int((x - (w / 2))*width)
        y_min = int((y - (h / 2))* height)
        x_max = int((x + (w / 2))* width)
        y_max = int((y + (h / 2))* height)
       
        pixel_boxes.append([x_min, y_min, x_max, y_max])
    return pixel_boxes
    
def get_class(bounding_box_original):
    # Assuming bounding_box_original is a list like [class, x_center, y_center, width, height]
    classes = []
    for bbox in bounding_box_original:
        class_id = int(bbox[0])  # Class is assumed to be the first value in the bbox
        classes.append(class_id)
        #print(class_id)  # Print class to check it
    return classes


def mask_to_polygon_coordinates(mask, image_shape):
    # Convert mask to polygon using supervision's method
    polygons = sv.mask_to_polygons(mask)  # This returns a list of polygon coordinates
    
    # Flatten the list of polygons and scale coordinates to relative values
    height, width = image_shape[:2]
    flat_poly_coords = []
    for poly in polygons:
        for coord in poly:
            # Scale each coordinate to be relative to the image dimensions
            x, y = coord
            relative_x = x / width  # Normalize x-coordinate to range [0, 1]
            relative_y = y / height  # Normalize y-coordinate to range [0, 1]
            flat_poly_coords.append(relative_x)
            flat_poly_coords.append(relative_y)
    
    return flat_poly_coords


def process_image(image_path, bounding_boxes, predictor, output_dir, bounding_box_original):
    # Load the image
    image = cv2.imread(image_path)
    image = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)

    # Set the image in the predictor
    predictor.set_image(image)

    # Convert bounding boxes to tensor and move to the appropriate device
    input_boxes = torch.tensor(bounding_boxes, device=predictor.device)

    # Transform boxes and predict masks
    transformed_boxes = predictor.transform.apply_boxes_torch(input_boxes, image.shape[:2])
    masks, _, _ = predictor.predict_torch(
        point_coords=None,
        point_labels=None,
        boxes=transformed_boxes,
        multimask_output=False,
    )

    # Save masks and polygon coordinates
    base_filename = os.path.splitext(os.path.basename(image_path))[0]
    for i, mask in enumerate(masks):
        # Remove singleton dimensions if present
        mask_np = mask.squeeze().cpu().numpy()  # Remove channel dimension and move to CPU
        #mask_to_display = (mask_np * 255).astype('uint8')  # Scale to 0–255

        # Save the mask image
        #mask_filename = os.path.normpath(os.path.join(output_dir, f'{base_filename}_mask_{i}.png'))
        #cv2.imwrite(mask_filename, mask_to_display)

        # Convert mask to polygon coordinates
        polygon_coords = mask_to_polygon_coordinates(mask_np, image.shape)
        
        #Get the class id
        class_id = get_class(bounding_box_original)[i]
        
        # Save polygon coordinates to text file
        polygon_filename = os.path.join(output_dir, f'{base_filename}.txt')
        with open(polygon_filename, 'w') as f:
            # Write each polygon coordinate as a single line, space-separated (no [] or commas)
            f.write(f'{class_id} ' + ' '.join(map(str, polygon_coords)) + '\\n')

      

def main(label_dir, image_dir):
    # Define input and output directories

    output_dir = os.path.join(os.path.dirname(label_dir), 'polygons')
    os.makedirs(output_dir, exist_ok=True)

    # Load SAM model and move to device
    sam_checkpoint = 'sam_vit_h_4b8939.pth'  # Path to SAM checkpoint
    model_type = 'vit_h'
    device = 'cuda' if torch.cuda.is_available() else 'cpu'
    print(f'Using device: {device}')

    sam = sam_model_registry[model_type](checkpoint=sam_checkpoint)
    sam.to(device=device)  # Move the SAM model to GPU
    print('Model loaded and moved to device.')

    # Initialize SAM predictor
    predictor = SamPredictor(sam)

    # Process each bounding box file
    for filename in tqdm(os.listdir(label_dir)):
        if filename.endswith('.txt'):
            # Extract bounding boxes
            txt_path = os.path.join(label_dir, filename)
            with open(txt_path, 'r') as f:
                bounding_boxes = [list(map(float, line.strip().split())) for line in f.readlines()]
                #print(bounding_boxes)

            # Find corresponding image
            image_name = os.path.splitext(filename)[0] + '.jpg'
            image_path = os.path.join(image_dir, image_name)
            if os.path.exists(image_path):
                # Load the image to get dimensions
                image = cv2.imread(image_path)
                bounding_boxes_pixels = convert_to_pixel_coordinates(bounding_boxes, image.shape)
                
                # Process the image with pixel-based bounding boxes
                process_image(image_path, bounding_boxes_pixels, predictor, output_dir, bounding_boxes)
            else:
                print('Image not found for {}'.format(filename))

")

#Set the directories and run it

library(reticulate)

# Define directories dynamically
label_dir <- paste0(train_pic_path,"/labels/train")
image_dir <- paste0(train_pic_path,"/images/train")

# Pass directories to Python and call the main function
py_run_string(sprintf("
label_dir = '%s'
image_dir = '%s'
main(label_dir, image_dir)
", label_dir, image_dir))

