#!/bin/bash

# Script to convert MP3 files to M4A with album art preservation
# and move converted files to an output directory

# Check if FFmpeg is installed
if ! command -v ffmpeg &> /dev/null; then
    echo "Error: FFmpeg is not installed. Please install it first."
    exit 1
fi

# Create output directory if it doesn't exist
output_dir="m4a_output"
mkdir -p "$output_dir"

# Convert all MP3 files in the current directory
for file in *.mp3; do
    # Check if there are any MP3 files
    if [ ! -f "$file" ]; then
        echo "No MP3 files found in the current directory."
        exit 0
    fi
    
    # Get the base filename without extension
    filename="${file%.mp3}"
    output_file="${filename}.m4a"
    output_path="$output_dir/$output_file"
    
    # Check if the M4A file already exists in the output directory
    if [ -f "$output_path" ]; then
        echo "Skipping $file: $output_path already exists"
        continue
    fi
    
    echo "Converting $file to $output_file..."
    
    # Convert with explicit stream mapping, suppressing non-fatal errors
    ffmpeg -i "$file" -c:a aac -b:a 320k -c:v copy -map_metadata 0 -map 0:a -map 0:v? -movflags +faststart "$output_file" 2>/dev/null
    
    # Check if conversion was successful
    if [ $? -eq 0 ]; then
        echo "Successfully converted $file to $output_file"
        # Move the converted file to the output directory
        mv "$output_file" "$output_dir/"
        echo "Moved $output_file to $output_dir/"
    else
        echo "Error converting $file (this is a fatal error, not just a warning)"
        # Remove the empty output file if conversion failed
        if [ -f "$output_file" ] && [ ! -s "$output_file" ]; then
            rm "$output_file"
            echo "Removed empty output file: $output_file"
        fi
    fi
done

echo "Conversion process completed! All files are in the '$output_dir' directory."
