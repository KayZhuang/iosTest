import subprocess
import sys
import time

def start_appium(port=4723, wda_port=8100):
    print(f"[Appium] Starting Appium server at port {port} (WDA port {wda_port})")

    cmd = [
        "appium",
        "-p", str(port),
        "--allow-insecure", "chromedriver_autodownload",
        "--default-capabilities",
        f'{{"wdaLocalPort": {wda_port}}}'
    ]

    process = subprocess.Popen(cmd, stdout=sys.stdout, stderr=sys.stderr)
    time.sleep(3)  # 等待 Appium 服务启动

    print("[Appium] Appium server started.")
    return process


if __name__ == "__main__":
    start_appium()
