library(reticulate)
SAM2_crop = function(label_dir, image_dir, threshold_area, show_mask, SAM_model_path){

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
from skimage.morphology import binary_closing, disk, remove_small_holes, remove_small_objects
import numpy as np
import cv2
import matplotlib.pyplot as plt  # Added for plotting

# === 🟢 Preprocessing Functions ===
def enhance_contrast(image, bounding_boxes, threshold_area):
    # Calculate the area of the bounding boxes and apply contrast enhancement if it's larger than threshold_area
    for box in bounding_boxes:
        x_min, y_min, x_max, y_max = box
        bbox_area = (x_max - x_min) * (y_max - y_min)  # Calculate area of the bounding box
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
    


def draw_masks_on_image(base_img, masks, alpha=0.45, fixed_color=None):
    # 
    #           Draw a list of binary masks on base_img.
    #           If fixed_color=(R,G,B) is given, all masks use that color.
    #           Otherwise uses a small palette.
              
    out = base_img.copy()
    palette = [
        (255,   0,   0),
        (  0, 255,   0),
        (  0,   0, 255),
        (255, 255,   0),
        (255,   0, 255),
        (  0, 255, 255),
        (255, 128,   0),
        (128,   0, 255),
    ]
    for idx, mask in enumerate(masks):
        if mask is None:
            continue
        binary = (mask > 0).astype(np.uint8)
        color = fixed_color if fixed_color is not None else palette[idx % len(palette)]

        colour_layer = np.zeros_like(out)
        for c in range(3):
            colour_layer[:, :, c] = color[c] * binary

        out = np.where(binary[:, :, None] == 1,
                       (alpha * colour_layer + (1 - alpha) * out).astype(np.uint8),
                       out)
    return out



def thin_bridge_components(mask01, bbox, thickness_px=1, max_bridges=3, max_gap_frac=0.1):
              
              # Connects separate components inside <bbox> with thin straight bridges
              # *only if* the closest distance between components <= max_gap_frac * bbox_diag.
              # mask01: uint8 0/1
              
    x1, y1, x2, y2 = bbox
    m = (mask01 > 0).astype(np.uint8)

    # limit to bbox
    roi = np.zeros_like(m, dtype=np.uint8)
    roi[y1:y2, x1:x2] = 1
    m &= roi

    h, w = m.shape
    bb_diag = float(((x2 - x1)**2 + (y2 - y1)**2) ** 0.5)
    max_gap_px = max(1.0, max_gap_frac * bb_diag)

    out = m.copy()
    for _ in range(max_bridges):
        num, lab = cv2.connectedComponents(out)
        if num <= 2:
            break

        # external contour for each component
        cnts = []
        for k in range(1, num):
            comp = (lab == k).astype(np.uint8)
            cnt, _ = cv2.findContours(comp, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
            if not cnt:
                continue
            cnts.append(max(cnt, key=cv2.contourArea))
        if len(cnts) <= 1:
            break

        # find closest pair
        best_pair = None
        best_d2 = 1e18
        best_pts = None
        for i in range(len(cnts)):
            A = cnts[i].reshape(-1, 2).astype(np.int32)
            for j in range(i+1, len(cnts)):
                B = cnts[j].reshape(-1, 2).astype(np.int32)
                # all-pairs squared distances (vectorized)
                d2 = ((A[:, None, :] - B[None, :, :])**2).sum(-1)
                idx = np.argmin(d2)
                d2min = float(d2.flat[idx])
                if d2min < best_d2:
                    ai = idx // B.shape[0]
                    bj = idx %  B.shape[0]
                    best_d2 = d2min
                    best_pair = (i, j)
                    best_pts = (tuple(A[ai]), tuple(B[bj]))

        if best_pair is None or best_pts is None:
            break

        d = best_d2 ** 0.5
        if d > max_gap_px:
            # too far: do not bridge; stop trying
            break

        # draw a very thin bridge ONLY between those two points
        bridge = np.zeros_like(out, dtype=np.uint8)
        cv2.line(bridge, best_pts[0], best_pts[1], 1, thickness=max(1, int(thickness_px)))
        out = ((out > 0) | (bridge > 0)).astype(np.uint8)

    return out


def fill_holes(mask, hole_frac=0.10):
              # 
              # Fill interior holes in the foreground up to a fraction of the image area.
              # hole_frac = 0.01 fills holes smaller than 1% of the image (tune per dataset).
              # 
    m = (mask > 0).astype(bool)
    H, W = m.shape
    area_thr = max(1, int(hole_frac * H * W))
    filled = remove_small_holes(m, area_threshold=area_thr)
    return filled.astype(np.uint8)
    
def remove_tiny_components(mask, bbox, min_comp_frac=0.0005):
    # min_comp_frac ~ fraction of the bbox area; tune 1e-4 to 2e-3
    x1, y1, x2, y2 = bbox
    bb_area = max(1, (x2 - x1) * (y2 - y1))
    min_size = max(5, int(min_comp_frac * bb_area))
    cleaned = remove_small_objects(mask.astype(bool), min_size=min_size)
    return cleaned.astype(np.uint8)

def add_legend_overlay(img, items, margin=12):
    # 
    #           Draw a small legend on the top-left of an RGB image.
    #           
    #           items: list of (label, (R,G,B)) tuples, e.g.
    #           [('RAW', (0,255,255)), ('CLEANED', (255,0,255))]
    #         
    out = img.copy()
    h, w = out.shape[:2]
    font = cv2.FONT_HERSHEY_SIMPLEX

    # scale text and swatch size with image size
    scale = max(0.5, min(1.2, min(h, w) / 800.0))
    thickness = max(1, int(2 * scale))
    swatch = max(10, int(16 * scale))
    line_h = max(20, int(28 * scale))

    x = margin
    y = margin + line_h

    # compute widest text for background box
    widths = []
    for label, _ in items:
        (tw, th), _ = cv2.getTextSize(label, font, scale, thickness)
        widths.append(tw + swatch + 10 + 2 * margin)
    bg_w = max(widths) if widths else 150
    bg_h = margin + len(items) * line_h + margin

    # translucent background
    overlay = out.copy()
    cv2.rectangle(overlay, (0, 0), (bg_w, bg_h), (0, 0, 0), -1)
    alpha = 0.35
    out = cv2.addWeighted(overlay, alpha, out, 1 - alpha, 0)

    # draw each item (color square + text)
    for label, color in items:
        # color swatch
        cv2.rectangle(out, (x, y - swatch + 2), (x + swatch, y + 2), color, -1)
        # text
        cv2.putText(out, label, (x + swatch + 10, y),
                    font, scale, (255, 255, 255), thickness, cv2.LINE_AA)
        y += line_h

    return out



def count_components(mask01):
    # mask01: 0/1 uint8
    num, lab = cv2.connectedComponents(mask01.astype(np.uint8))
    return num - 1, lab  # components excluding background

def downsample_contour(contour, step=4):
    # contour: (N,1,2) or (N,2)
    c = contour.reshape(-1, 2)
    if step > 1 and c.shape[0] > step:
        c = c[::step]
    return c

def closest_points_between(contourA, contourB, sample_step=4):
    A = downsample_contour(contourA, sample_step).astype(np.int32)
    B = downsample_contour(contourB, sample_step).astype(np.int32)
    # vectorized pairwise distances
    d2 = ((A[:, None, :] - B[None, :, :])**2).sum(-1)
    idx = np.argmin(d2)
    ai = idx // B.shape[0]
    bj = idx %  B.shape[0]
    return tuple(A[ai]), tuple(B[bj]), float(d2[ai, bj]**0.5)

def bridge_components_fast(mask01, bbox, thickness_px=1, max_bridges=6,
                           sample_step=4, max_gap_px=None):
    
              # Connect disjoint components inside bbox by straight, thin bridges between closest contours.
              # - mask01: uint8 0/1 (full image size)
              # - bbox: (x1,y1,x2,y2) in pixels
              # - max_gap_px: if set, only bridge when closest distance <= this
              # Returns a new 0/1 mask.
              
    x1, y1, x2, y2 = bbox
    m = (mask01 > 0).astype(np.uint8)

    # limit to bbox ROI to avoid merging neighbors
    roi = np.zeros_like(m, dtype=np.uint8)
    roi[y1:y2, x1:x2] = 1
    m &= roi

    out = m.copy()
    for _ in range(max_bridges):
        n, lab = cv2.connectedComponents(out)
        if n <= 2:
            break  # 0=bg, 1=one component → done

        # get one exterior contour per component
        contours = []
        for k in range(1, n):
            comp = (lab == k).astype(np.uint8)
            cnts, _ = cv2.findContours(comp, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
            if cnts:
                contours.append(max(cnts, key=cv2.contourArea))
        if len(contours) <= 1:
            break

        # find global closest pair (fast via downsampling)
        best = None
        best_d = 1e18
        best_pts = None
        for i in range(len(contours)):
            for j in range(i+1, len(contours)):
                pA, pB, d = closest_points_between(contours[i], contours[j], sample_step)
                if d < best_d:
                    best_d = d
                    best = (i, j)
                    best_pts = (pA, pB)

        if best is None or best_pts is None:
            break

        if max_gap_px is not None and best_d > max_gap_px:
            # too far; stop bridging
            break

        # draw a 1–2 px bridge only between those two closest points
        # bridge = np.zeros_like(out, dtype=np.uint8)
        cv2.line(out, best_pts[0], best_pts[1], 1, thickness=max(2, int(thickness_px)))
        out = (out > 0).astype(np.uint8)

    return out
    
def tiny_smooth(mask01):
    m = (mask01 > 0).astype(np.uint8) * 255
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3,3))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, k, iterations=1)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, k, iterations=1)
    return (m > 0).astype(np.uint8)

# === 🟢 Traitement des Images ==============================

def process_image(image_path, bounding_boxes, model,
                  output_dir, bounding_boxes_original,
                  threshold_area, show_mask):

    image = cv2.imread(image_path)
    if image is None:
        print(f'[WARN] cannot read {image_path}')
        return
    image = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
    
    if threshold_area > 0:
        image = preprocess_image(image, bounding_boxes, threshold_area)

    base_filename     = os.path.splitext(os.path.basename(image_path))[0]
    polygon_filename  = os.path.join(output_dir, f'{base_filename}.txt')


    polygon_lines = []
    
    if show_mask:
        masked_output_dir = os.path.join(os.path.dirname(output_dir), 'masked_images')
        os.makedirs(masked_output_dir, exist_ok=True)
        raw_masks_all   = []
        clean_masks_all = []
        image_with_bboxes = overlay_bounding_boxes_on_image(image.copy(), bounding_boxes)



    # --- helper to shrink ROI so overlapping bboxes don't touch
    def shrink_bbox(b, frac=0.02, img_shape=None):
        x1, y1, x2, y2 = b
        if img_shape is None:
            ih, iw = image.shape[:2]
        else:
            ih, iw = img_shape[:2]
        dx = int((x2 - x1) * frac)
        dy = int((y2 - y1) * frac)
        return (max(0, x1+dx), max(0, y1+dy),
                min(iw-1, x2-dx), min(ih-1, y2-dy))

    for box_idx, bbox in enumerate(bounding_boxes):
        # 1) run SAM ONLY for this bbox → avoids cross-joining
        try:
            result = model.predict(source=image, bboxes=[bbox], verbose=False)[0]
        except Exception as e:
            print(f'[WARN] SAM predict failed on {base_filename} bbox#{box_idx}: {e}')
            continue
        if getattr(result, 'masks', None) is None or getattr(result.masks, 'data', None) is None:
            continue

        # 2) build RAW union for this bbox
        stack = []
        for m in result.masks.data:
            mask_np = m.squeeze().cpu().numpy()
            stack.append((mask_np > 0.5).astype(np.uint8))
        if not stack:
            continue
        raw_union = np.clip(np.sum(stack, axis=0), 0, 1).astype(np.uint8)

        # 3) clip to a slightly-shrunk ROI to avoid touching neighbors
        x1, y1, x2, y2 = shrink_bbox(bbox, frac=0.001, img_shape=image.shape)
        roi = np.zeros_like(raw_union, dtype=np.uint8)
        roi[y1:y2, x1:x2] = 1
        raw_union &= roi

        if show_mask:
            raw_masks_all.append(raw_union)
      

        
        # 1) Count components; only bridge if >1 (i.e., single animal split)
        
                # 3) (Optional) prune tiny specks relative to bbox area
        cleaned = remove_tiny_components(raw_union, bbox=(x1, y1, x2, y2), min_comp_frac=0.005)
        
        #Bridge with coarse sampling; if single component, it exits fast
        bb_diag = ((x2 - x1)**2 + (y2 - y1)**2) ** 0.5
        bridged = bridge_components_fast(
            cleaned, bbox=(x1, y1, x2, y2),
            thickness_px=5,          # thinner & cheaper than 10
            max_bridges=10,           # cap work
            sample_step=1,           # coarser sampling = fewer pairwise dists
            max_gap_px=0.9 * bb_diag
        )

  
        filled  = fill_holes(bridged, hole_frac=0.1)

        if show_mask:
            clean_masks_all.append(filled)
        
        # Export polygons (unchanged)
        class_id = int(bounding_boxes_original[box_idx][0])
        num, lab = cv2.connectedComponents(filled.astype(np.uint8))
        for k in range(1, num):
            comp = (lab == k).astype(np.uint8)
            poly_coords = mask_to_polygon_coordinates(comp, image.shape)
            if len(poly_coords) >= 6:
                polygon_lines.append(f'{class_id} ' + ' '.join(map(str, poly_coords)))


    # 6) write polygons to disk (replaces old file)
    if polygon_lines:
        with open(polygon_filename, 'w') as f:
            f.write('\\n'.join(polygon_lines))
    else:
        print(f'[INFO] no polygons produced for {base_filename}')

    # 7) single combined overlay with RAW + CLEANED + legend
    if show_mask and (raw_masks_all or clean_masks_all):
        overlay_both = image_with_bboxes.copy()

        # draw raw (cyan), then cleaned (magenta)
        if raw_masks_all:
            overlay_both = draw_masks_on_image(overlay_both, raw_masks_all,
                                               alpha=0.35, fixed_color=(0, 255, 255))
        if clean_masks_all:
            overlay_both = draw_masks_on_image(overlay_both, clean_masks_all,
                                               alpha=0.45, fixed_color=(255, 0, 255))

        overlay_both = add_legend_overlay(
            overlay_both,
            items=[('RAW (SAM)', (0, 255, 255)), ('CLEANED', (255, 0, 255))]
        )
        overlay_path = os.path.join(masked_output_dir, f'{base_filename}_RAW_CLEANED.jpg')
        cv2.imwrite(overlay_path, cv2.cvtColor(overlay_both, cv2.COLOR_RGB2BGR))




def get_class(bounding_box_original):
    return [int(bbox[0]) for bbox in bounding_box_original]

# def mask_to_polygon_coordinates(mask, image_shape):
#     polygons = sv.mask_to_polygons(mask)
#     height, width = image_shape[:2]
#     flat_poly_coords = []
#     for poly in polygons:
#         for x, y in poly:
#             flat_poly_coords.extend([x / width, y / height])
#     return flat_poly_coords

def mask_to_polygon_coordinates(mask, image_shape):
    # 
    #           Robustly turn a binary mask (0/1 or 0/255) into a flat list of
    #           normalized polygon coordinates [x1/W, y1/H, x2/W, y2/H, ...].
    #           Works with supervision's outputs whether they are cv2-style arrays
    # (N×1×2 or N×2) or shapely Polygons.
    
    h, w = image_shape[:2]
    # Ensure mask is uint8 0/255 for supervision
    m = (mask > 0).astype(np.uint8) * 255

    polygons = sv.mask_to_polygons(m)

    flat = []
    for poly in polygons:
        # Case A: shapely polygon
        if hasattr(poly, 'exterior'):
            coords = np.asarray(poly.exterior.coords, dtype=float)

        else:
            # Case B: numpy array (cv2 contour or plain Nx2)
            arr = np.asarray(poly, dtype=float)
            if arr.ndim == 3 and arr.shape[1] == 1 and arr.shape[2] == 2:
                # cv2 contour shape (N,1,2) -> (N,2)
                coords = arr.reshape(-1, 2)
            elif arr.ndim == 2 and arr.shape[1] == 2:
                coords = arr
            else:
                # Unknown shape; skip safely
                continue

        # Append normalized coords
        for x, y in coords:
            flat.extend([float(x) / w, float(y) / h])

    return flat



def main(label_dir, image_dir, threshold_area, show_mask):
    output_dir = os.path.join(label_dir)
    os.makedirs(output_dir, exist_ok=True)

    model_path = SAM_model_path  # Update with SAM 2 model path
    device = 'cuda' if torch.cuda.is_available() else 'cpu'
    print(f'Using device: {device}')

    model = SAM(model_path)
    model.to(device)
    print('SAM 2 model loaded.')

    for filename in tqdm(os.listdir(label_dir)):
        if filename.endswith('.txt'):
            txt_path = os.path.join(label_dir, filename)
            with open(txt_path, 'r') as f:
              lines = f.readlines()
        
            # Skip file if it is empty
            if not lines:
                print(f'{filename} is empty. Skipping.')
                continue
            
            #bounding_boxes = [list(map(float, line.strip().split())) for line in lines]
            # Replace this:
            # bounding_boxes = [list(map(float, line.strip().split())) for line in lines]
            
            nonblank = [ln.strip() for ln in lines if ln.strip()]
            if any(len(ln.split()) > 5 for ln in nonblank):
                print(f'{filename} already processed.')
                continue
            
            # With this:
            clean_rows = []
            bad = False
            for lineno, line in enumerate(lines, 1):
                s = line.strip()
                if not s:                # skip blank/whitespace-only lines
                    continue
                parts = s.split()
                if len(parts) != 5:      # must be 'cls x y w h'
                    #print(f'[WARN] {filename}:{lineno} expected 5 values, got {len(parts)} -> {parts}')
                    bad = True
                    break
                try:
                    vals = list(map(float, parts))
                except ValueError:
                    #print(f'[WARN] {filename}:{lineno} non-numeric values -> {parts}')
                    bad = True
                    break
                clean_rows.append(vals)
            
            if not clean_rows:
                #print(f'[INFO] {filename} has no valid bbox rows. Skipping.')
                continue
            
            if bad:
                #print(f'[INFO] {filename} malformed. Skipping.')
                continue
            
            bounding_boxes = clean_rows

      
                
            # Skip files with more than 5 values per line
            if any(len(box) > 5 for box in bounding_boxes):
                print(f'{filename} already processed.')
                continue

                
            image_name = os.path.splitext(filename)[0] + '.jpg'
            image_path = os.path.join(image_dir, image_name)
            if os.path.exists(image_path):
                image = cv2.imread(image_path)
                bounding_boxes_pixels = convert_to_pixel_coordinates(bounding_boxes, image.shape)
                process_image(image_path, bounding_boxes_pixels, model, output_dir, bounding_boxes, threshold_area, show_mask)
            else:
                print(f'Image not found for {filename}')
    
                # 🗑️ Move the orphan label file to _trash
                trash_dir = os.path.join(os.path.dirname(label_dir), '_trash')
                os.makedirs(trash_dir, exist_ok=True)
                try:
                    os.replace(txt_path, os.path.join(trash_dir, filename))
                except OSError as e:
                    print(f'[WARN] Could not move {filename} to trash: {e}')
           
    
                    

")


if(file.exists(paste0(label_dir, "_bbox"))){
  

  if(length(list.files(paste0(label_dir, "_bbox"))) == 0){
    
    unlink(paste0(label_dir, "_bbox"), recursive = T)
  }
  
}


if(!file.exists(paste0(label_dir, "_bbox"))){

dir.create(paste0(label_dir, "_bbox"))
  
file.copy(label_dir, paste0(label_dir, "_bbox"), recursive = T)
  
}

#copy all .txt file in this backup before processing with the 

# Call Python's main_single_image() with show_mask = TRUE and threshold_area
py_run_string(sprintf("
label_dir = '%s'
image_dir = '%s'
threshold_area = %d
show_mask = %d
SAM_model_path = '%s'

main(label_dir, image_dir, threshold_area, show_mask)
              ", label_dir, image_dir, threshold_area, show_mask, SAM_model_path))



}
