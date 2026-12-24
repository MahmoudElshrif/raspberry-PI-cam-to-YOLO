# Camera to YOLO

View live YOLOv8 object detection from an IP camera, an Android phone or a USB camera in a web browser.

## How it works

The project has three independent parts that share image files in one folder.

```
camera ──> ffmpeg_cam.sh ──> frame.jpg ──> yolo.py ──> output.jpg ──> start_http.sh + index.html ──> browser
```

| Part | File | Responsibility | Reads | Writes |
|---|---|---|---|---|
| Capture | `ffmpeg_cam.sh` | Fetch frames from the video source | camera | `frame.jpg` |
| Detection | `yolo.py` | Run YOLO on each new frame and draw the results | `frame.jpg` | `output.jpg` |
| Viewing | `start_http.sh`, `index.html` | Serve the annotated image to a browser | `output.jpg` | nothing |

Only the capture script talks to the camera, so changing the video source needs no change to the other two parts.

## Requirements

- Linux (USB capture uses V4L2)
- Bash
- FFmpeg
- Python 3 with `venv` and `pip` (a version supported by Ultralytics)
- The `ultralytics` Python package
- Internet access for installation and the first model download
- A video source: IP camera, Android phone or USB camera

## Setup

On Debian or Ubuntu:

```bash
sudo apt update
sudo apt install ffmpeg python3 python3-venv python3-pip
```

Then, in the project folder:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install ultralytics
chmod +x ffmpeg_cam.sh start_http.sh
```

The virtual environment must be named `.venv` and sit in the project folder, because `start_http.sh` activates it from there.

## Quick start

Open three terminals, all in the project folder.

**Terminal 1: capture**

```bash
./ffmpeg_cam.sh http://192.168.100.43:8080/video   # IP camera
# or
./ffmpeg_cam.sh /dev/video0                        # USB camera
```

**Terminal 2: detection**

```bash
source .venv/bin/activate
python yolo.py
```

**Terminal 3: web server**

```bash
./start_http.sh
```

Open `http://localhost:8000` on the same machine, or `http://<computer ip>:8000` from another device on the network. The script prints the computer's IP addresses when it starts.

Press `Ctrl+C` in each terminal to stop.

## Part 1: capture (`ffmpeg_cam.sh`)

```
./ffmpeg_cam.sh [-f fps] [-o output_file] <video_url|device>
```

| Option | Meaning | Default |
|---|---|---|
| `-f` | Frames saved per second | `25` |
| `-o` | Output image file | `frame.jpg` |
| `-h` | Show help | |

Options go before the source. Frames are scaled to 960 pixels wide, keeping the aspect ratio, and each one replaces the last.

`yolo.py` reads `frame.jpg`. If you use `-o`, change `SRC` in `yolo.py` to match.

### IP camera

Pass the camera's stream URL. The path and port depend on the camera.

```bash
./ffmpeg_cam.sh http://<camera ip>:<port>/<path>
```

### USB camera

```bash
ls /dev/video*                 # find the device
./ffmpeg_cam.sh /dev/video0
```

If you get "Permission denied", add yourself to the `video` group, then log out and back in:

```bash
sudo usermod -aG video $USER
```

### Android phone as an IP camera

1. Install the **IP Webcam** app from the Play Store.
2. Connect the phone and computer to the same Wi-Fi network.
3. Open the app and tap **Start server**.
4. Note the address shown on the phone's screen, usually on port `8080`.
5. Run the capture script with `/video` at the end:

```bash
./ffmpeg_cam.sh http://<phone ip>:<port>/video
```

For example:

```bash
./ffmpeg_cam.sh -f 15 http://192.168.100.43:8080/video
```

Keep the app streaming while you use it.

## Part 2: detection (`yolo.py`)

With the virtual environment active:

```bash
python yolo.py
```

The script watches `frame.jpg`, runs detection whenever it changes, and saves the annotated image to `output.jpg`. It writes a temporary file first and then renames it, so the browser doesn't read a half-written image.

Settings are at the top of the script and in the `predict` call:

| Setting | Meaning | Default |
|---|---|---|
| `YOLO_PATH` | Model file | `yolov8n.pt` |
| `SRC` | Input image | `./frame.jpg` |
| `DEST` | Annotated image | `./output.jpg` |
| `conf` | Minimum detection confidence | `0.25` |

`yolov8n.pt` is downloaded on the first run. It is the smallest and fastest YOLOv8 model. `yolov8s.pt` is usually more accurate but slower.

If detection is slower than capture, intermediate frames are skipped.

## Part 3: web server (`start_http.sh`)

```
./start_http.sh [-p port]
```

| Option | Meaning | Default |
|---|---|---|
| `-p` | Port to listen on | `8000` |
| `-h` | Show help | |

`index.html` reloads `output.jpg` continuously. If you change `DEST` in `yolo.py`, update the filename in `index.html` too.

> **Security:** the server listens on all network interfaces, has no password and serves every file in the project folder. Use it only on a network you trust.

## Troubleshooting

| Problem | What to check |
|---|---|
| `error:` messages mentioning `frame.jpg` | Start the capture script and confirm the file appears. |
| Capture cannot connect | Open the camera URL in a browser and check that both devices are on the same network. |
| Black page in the browser | Confirm `output.jpg` exists and `yolo.py` is running. |
| Image is frozen | Check the capture and detection terminals. Old image files stay on disk after a script stops. |
| `No module named ultralytics` | Activate `.venv`, then run `pip install ultralytics`. |
| Port already in use | Run `./start_http.sh -p 9000`. |
