
library(reticulate)

source("Path_setup.R")
reticulate::use_virtualenv(virtualenv = train_env_path)

# Define and run the updated Python function using reticulate
py_run_string("
import os
from PIL import Image
import piexif

def update_exif_orientation(main_dir, orientation=1):
    \"\"\"
    Updates the EXIF orientation tag for all JPEG images in the given directory and its subdirectories.
    
    Parameters:
      main_dir (str): Path to the main directory containing subdirectories with images.
      orientation (int): Orientation value to set (default is 1 = Normal).
    \"\"\"
    # Supported image extensions
    supported_extensions = ('.jpg', '.jpeg', '.JPG', '.JPEG')
    
    for root, dirs, files in os.walk(main_dir):
        for filename in files:
            if filename.endswith(supported_extensions):
                image_path = os.path.join(root, filename)
                try:
                    with Image.open(image_path) as img:
                        # Flip the image (for example)
                        flipped_img = img.transpose(Image.FLIP_TOP_BOTTOM)
                        
                        # Load existing EXIF data or create an empty dict if none
                        exif_data = flipped_img.info.get('exif', b'')
                        if exif_data:
                            exif_dict = piexif.load(exif_data)
                        else:
                            exif_dict = {\"0th\":{}, \"Exif\":{}, \"GPS\":{}, \"Interop\":{}, \"1st\":{}, \"thumbnail\":None}
                        
                        # Update the orientation tag
                        exif_dict['0th'][piexif.ImageIFD.Orientation] = orientation
                        exif_bytes = piexif.dump(exif_dict)
                        
                        # Save the flipped image with updated EXIF
                        flipped_img.save(image_path, exif=exif_bytes)
                    
                    print(f'Updated EXIF orientation for: {image_path}')
                except Exception as e:
                    print(f'Error processing {image_path}: {e}')
")

# Example usage: Provide the main directory that contains subdirectories with images
main_image_dir <- list.files("F:/all_pictures/images_renamed_myproject/salluit", pattern = "SBH", full.names = T)

for(dir in main_image_dir){
py_run_string(sprintf("
main_image_dir = '%s'
update_exif_orientation(main_image_dir)
", dir))
}


