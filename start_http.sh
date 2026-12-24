#!/bin/bash

port=8000

usage() {
    echo "Usage: $0 [-p port]"
    echo "  -p  port to listen on (default: 8000)"
}

while getopts ":p:h" opt; do
    case "$opt" in
        p) port="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) echo "Option -$OPTARG requires a value" >&2; usage >&2; exit 1 ;;
        \?) echo "Unknown option: -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

if [ $# -ne 0 ]; then
    usage >&2
    exit 1
fi

hostname -I
source .venv/bin/activate
python -m http.server "$port" --bind 0.0.0.0