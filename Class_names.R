##This files serves to harmonize species names (as found in the annotation file) and abbreviations throughout the script
###It's very important to keep the same order between both

source("Path_setup.R")
#Open the annotation .csv file to have a vector of species name


class_names <- c("Red-backed vole", "Sorex", "Ermine", "Marten", "Peromyscus")
                 

#Create a corresponding vector with 
#shorter or more user friendly names. They all need to be different.
class_com_names <- c("Red-backed vole", "Sorex", "Ermine", "Marten", "Peromyscus")


class_names


