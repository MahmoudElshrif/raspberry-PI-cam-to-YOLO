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

# the IPv4 address of the interface used to reach other networks (sends no traffic)
ip=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p')
# no default route: fall back to the first IPv4 address
[ -n "$ip" ] || ip=$(hostname -I | tr ' ' '\n' | grep -m1 -F .)

if [ -n "$ip" ]; then
    echo "Open the viewer at: http://$ip:$port"
else
    echo "No network address found. On this computer, open http://localhost:$port"
fi
source .venv/bin/activate
python -m http.server "$port" --bind 0.0.0.0
