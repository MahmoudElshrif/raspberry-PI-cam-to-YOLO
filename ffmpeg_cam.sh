#!/bin/bash

fps=25
output="frame.jpg"

usage() {
    echo "Usage: $0 [-f fps] [-o output_file] <video_url|device>"
    echo "  -f  frames per second (default: 25)"
    echo "  -o  output image file (default: frame.jpg)"
    echo "Example: $0 -f 10 -o cam.jpg http://192.168.100.43:8080/video"
    echo "Example: $0 /dev/video0"
}

while getopts ":f:o:h" opt; do
    case "$opt" in
        f) fps="$OPTARG" ;;
        o) output="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) echo "Option -$OPTARG requires a value" >&2; usage >&2; exit 1 ;;
        \?) echo "Unknown option: -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

if [ $# -ne 1 ] || [ -z "$1" ]; then
    usage >&2
    exit 1
fi

# USB cameras (/dev/video*) need the v4l2 input format
input_opts=()
if [[ "$1" == /dev/video* ]]; then
    input_opts=(-f v4l2)
fi

ffmpeg -loglevel error \
  -fflags nobuffer -flags low_delay -probesize 32 -analyzeduration 0 \
  "${input_opts[@]}" -i "$1" \
  -vf "fps=$fps,scale=960:-1" -q:v 8 \
  -update 1 -atomic_writing 1 -y "$output"