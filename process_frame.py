import os, time
import os
from ultralytics import YOLO


YOLO_PATH = "yolov8n.pt"
SRC, DEST = "./frame.jpg", "./output.jpg"


original = YOLO(YOLO_PATH)
def process_image(src,dest):
    IMAGE_PATH = src
    tmp = dest + ".tmp.jpg"
    res = original.predict(IMAGE_PATH, conf=0.25)
    res[0].save(filename=tmp)
    os.replace(tmp, dest)

last_mtime = 0

while True:
    try:
        mtime = os.path.getmtime(SRC)
        if mtime == last_mtime:
            time.sleep(1/30.)
            continue
        process_image(SRC, DEST)
        last_mtime = mtime
    except Exception as e:
        print("error:", e)
        time.sleep(0.1)
