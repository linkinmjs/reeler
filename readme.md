cmd usado:

.\ffmpeg.exe -i output.avi -vf "scale=1080:1920,setsar=1,setdar=9/16" -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart final3.mp4
