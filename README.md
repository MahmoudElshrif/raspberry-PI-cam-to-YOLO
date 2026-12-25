# Camera to YOLO

View live YOLO object detection from a network video stream or a USB camera in a web browser.

## Contents

- [How it works](#how-it-works)
- [Requirements](#requirements)
- [Setup](#setup)
- [Quick start](#quick-start)
- [Part 1: capture (`ffmpeg_cam.sh`)](#part-1-capture-ffmpeg_camsh)
- [Part 2: detection (`process_frame.py`)](#part-2-detection-process_framepy)
- [Part 3: web server (`start_http.sh`)](#part-3-web-server-start_httpsh)
- [Complete walkthrough](#complete-walkthrough)
- [Troubleshooting](#troubleshooting)

## How it works

The project has three independent parts that share image files in one folder.

```
camera ──> ffmpeg_cam.sh ──> frame.jpg ──> process_frame.py ──> output.jpg ──> start_http.sh + index.html ──> browser
```

| Part | File | Responsibility | Reads | Writes |
|---|---|---|---|---|
| Capture | `ffmpeg_cam.sh` | Fetch frames from the video source | camera | `frame.jpg` |
| Detection | `process_frame.py` | Run YOLO on each new frame and draw the results | `frame.jpg` | `output.jpg` |
| Viewing | `start_http.sh`, `index.html` | Serve the annotated image to a browser | `output.jpg` | nothing |

Only the capture script talks to the camera, so changing the video source needs no change to the other two parts.

## Requirements

- Linux (USB capture uses V4L2)
- Bash
- FFmpeg
- Python 3 with `venv` and `pip` (a version supported by Ultralytics)
- The `ultralytics` Python package
- Internet access for installation and the first model download
- A video source: a network stream URL (such as any HTTP video source) or a USB camera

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
python process_frame.py
```

**Terminal 3: web server**

```bash
./start_http.sh
```

Open `http://localhost:8000` on the same machine, or `http://<computer ip>:8000` from another device on the network. The script prints the network address to open when it starts.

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

`process_frame.py` reads `frame.jpg`. If you use `-o`, change `SRC` in `process_frame.py` to match.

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

### Example: Android phone as an IP camera

This is one possible HTTP source. An Android phone isn't required.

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

## Part 2: detection (`process_frame.py`)

With the virtual environment active:

```bash
python process_frame.py
```

The script watches `frame.jpg`, runs detection whenever it changes, and saves the annotated image to `output.jpg`. It writes a temporary file first and then renames it, so the browser doesn't read a half-written image.

Settings are at the top of the script and in the `predict` call:

| Setting | Meaning | Default |
|---|---|---|
| `YOLO_PATH` | Model file | `yolov8n.pt` |
| `SRC` | Input image | `./frame.jpg` |
| `DEST` | Annotated image | `./output.jpg` |
| `conf` | Minimum detection confidence | `0.25` |

To use a different model, change `YOLO_PATH` in `process_frame.py` to another model supported by Ultralytics, such as `yolo11n.pt`, or to the path of your own trained weights. Official models are downloaded on first use. In each family, `n` models are the smallest and fastest, while larger ones such as `s` or `m` are usually more accurate but slower.

If detection is slower than capture, intermediate frames are skipped.

## Part 3: web server (`start_http.sh`)

```
./start_http.sh [-p port]
```

| Option | Meaning | Default |
|---|---|---|
| `-p` | Port to listen on | `8000` |
| `-h` | Show help | |

`index.html` reloads `output.jpg` continuously. If you change `DEST` in `process_frame.py`, update the filename in `index.html` too.

> **Security:** the server listens on all network interfaces, has no password and serves every file in the project folder. Use it only on a network you trust.

## Complete walkthrough

This example uses the following values. Replace them with your own.

| Item | Example value |
|---|---|
| Project folder | `~/camera-to-yolo` |
| Model | `yolov8n.pt` |
| Phone IP address | `192.168.100.43` |
| Computer IP address | `192.168.100.10` |

The phone, the computer running the project and the viewing PC must be on the same network.

### 1. Install everything (first time only)

On Debian or Ubuntu, with the project files already in `~/camera-to-yolo`:

```bash
sudo apt update
sudo apt install ffmpeg python3 python3-venv python3-pip wget
cd ~/camera-to-yolo
python3 -m venv .venv
source .venv/bin/activate
pip install ultralytics
chmod +x ffmpeg_cam.sh start_http.sh
```

### 2. Get the model (first time only)

Download the model into the project folder, next to `process_frame.py`:

```bash
cd ~/camera-to-yolo
wget https://github.com/ultralytics/assets/releases/download/v8.3.0/yolov8n.pt
```

### 3. Point the Python file at the model

Open `process_frame.py` (for example with `nano process_frame.py`) and check this line near the top:

```python
YOLO_PATH = "yolov8n.pt"
```

For a different model, put its file in the same folder and change the name here, for example `YOLO_PATH = "best.pt"` for your own trained weights.

### 4. Set up IP Webcam on the phone

1. Install **IP Webcam** from the Play Store and open it.
2. Scroll all the way to the bottom of the menu and tap **Start server**.
3. Read the address at the bottom of the screen, for example `http://192.168.100.43:8080`.
4. Add `/video` to get the stream URL: `http://192.168.100.43:8080/video`.

Leave the app open and streaming.

### 5. Start capture (terminal 1)

```bash
cd ~/camera-to-yolo
./ffmpeg_cam.sh http://192.168.100.43:8080/video
```

It normally prints nothing while working. A `frame.jpg` file appears in the folder.

### 6. Start detection (terminal 2)

```bash
cd ~/camera-to-yolo
source .venv/bin/activate
python process_frame.py
```

Detection results scroll by, and `output.jpg` appears in the folder.

### 7. Start the web server (terminal 3)

```bash
cd ~/camera-to-yolo
./start_http.sh
```

It prints the address to use:

```
Open the viewer at: http://192.168.100.10:8000
```

### 8. View from another PC

On the other PC, open a web browser and go to `http://192.168.100.10:8000`. You should see the live video with detection boxes.

If the page doesn't load and the computer running the project uses the `ufw` firewall, allow the port on that computer:

```bash
sudo ufw allow 8000/tcp
```

To stop, press `Ctrl+C` in each of the three terminals.

## Troubleshooting

| Problem | What to check |
|---|---|
| `error:` messages mentioning `frame.jpg` | Start the capture script and confirm the file appears. |
| Capture cannot connect | Open the camera URL in a browser and check that both devices are on the same network. |
| Black page in the browser | Confirm `output.jpg` exists and `process_frame.py` is running. |
| Image is frozen | Check the capture and detection terminals. Old image files stay on disk after a script stops. |
| `No module named ultralytics` | Activate `.venv`, then run `pip install ultralytics`. |
| Port already in use | Run `./start_http.sh -p 9000`. |
