library(dplyr)
library(tools)

md <- read.csv("~/Train_vietnam/Image_prepared_metadata.csv")

#Add site as a column

md$site <- str_extract(md$file, "loc_\\d+")

#Set filename as basename
md$file <- basename(md$file)

write.csv(md, "~/Train_vietnam/site_key.csv")
