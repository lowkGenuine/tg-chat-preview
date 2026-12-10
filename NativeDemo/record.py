#!/usr/bin/env python3
"""Drive the stock Telegram screens and record their transition."""

import argparse
import json
from pathlib import Path
import signal
import subprocess
import time

from PIL import Image, ImageChops, ImageStat

BUNDLE = "org.telegram.NotificationPreviewHarness"


def wait_for(predicate, description, timeout=30):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.1)
    raise RuntimeError(f"Timed out waiting for {description}")


def content_difference(first, second):
    with Image.open(first) as left, Image.open(second) as right:
        w, h = left.size
        box = (round(0.08 * w), round(0.22 * h), round(0.89 * w), round(0.80 * h))
        diff = ImageChops.difference(left.convert("RGB").crop(box), right.convert("RGB").crop(box))
        return round(sum(ImageStat.Stat(diff).mean) / 3, 3)


def record(simulator, app, output):
    def simctl(*args, capture=False):
        result = subprocess.run(["xcrun", "simctl", *args], check=True, text=True, capture_output=capture)
        return result.stdout.strip() if capture else None

    def axe(*args):
        subprocess.run(["axe", *args, "--udid", simulator], check=True, timeout=25)

    def screenshot(name):
        path = output / f"{name}.png"
        simctl("io", simulator, "screenshot", str(path))
        return path

    simctl("install", simulator, str(app))
    temporary = Path(simctl("get_app_container", simulator, BUNDLE, "data", capture=True)) / "tmp"
    with (output / "app-console.log").open("w", encoding="utf-8") as console:
        application = subprocess.Popen(
            ["xcrun", "simctl", "launch", "--console", simulator, BUNDLE,
             "-AppleLanguages", "(en)", "-AppleLocale", "en_US"],
            stdout=console, stderr=subprocess.STDOUT,
        )

        def app_ready():
            if application.poll() is not None:
                raise RuntimeError(f"The simulator app exited before loading the channel (status {application.returncode}).")
            return (temporary / "ready").is_file()

        try:
            wait_for(app_ready, "Telegram's channel history to load", timeout=90)
            record_scene(simctl, axe, screenshot, simulator, temporary, output)
        finally:
            subprocess.run(["xcrun", "simctl", "terminate", simulator, BUNDLE], check=False)
            try:
                application.wait(timeout=10)
            except subprocess.TimeoutExpired:
                application.terminate()
                application.wait(timeout=10)


def record_scene(simctl, axe, screenshot, simulator, temporary, output):
    simctl("status_bar", simulator, "override", "--time", "9:41", "--batteryLevel", "100")
    video = output / "notification-long-press.mp4"
    log_path = output / "recorder.log"
    timings = {}
    with log_path.open("w", encoding="utf-8") as log:
        process = subprocess.Popen(
            ["xcrun", "simctl", "io", simulator, "recordVideo", "--codec=h264", "--force", str(video)],
            stdout=log, stderr=subprocess.STDOUT,
        )
        try:
            wait_for(lambda: "Recording started" in log_path.read_text(encoding="utf-8"), "screen recorder")
            start = time.monotonic()
            time.sleep(0.7)
            initial = screenshot("01-channel")
            for _ in range(2):
                axe("swipe", "--start-x", "204", "--start-y", "672", "--end-x", "204", "--end-y", "488")
                time.sleep(0.75)
            before = screenshot("02-channel-after-scroll")

            (temporary / "incoming-message").touch()
            wait_for((temporary / "banner").is_file, "Telegram's foreground notification")
            time.sleep(0.95)
            banner = screenshot("03-banner")
            timings["hold"] = round(time.monotonic() - start, 3)
            axe("touch", "-x", "200", "-y", "105", "--down", "--up", "--delay", "0.68")
            wait_for((temporary / "preview").is_file, "the native notification gesture")
            wait_for((temporary / "preview-shown").is_file, "Telegram's context controller to appear")
            time.sleep(0.60)
            preview = screenshot("04-preview")
            time.sleep(2.4)

            timings["dismiss"] = round(time.monotonic() - start, 3)
            axe("tap", "-x", "12", "-y", "820")
            wait_for((temporary / "same-screen").is_file, "dismissal on the original channel controller")
            time.sleep(0.9)
            after = screenshot("05-dismissed")
            simctl("status_bar", simulator, "override", "--time", "9:42")
            time.sleep(0.4)
            timings["scroll_difference"] = content_difference(initial, before)
            timings["preview_difference"] = content_difference(banner, preview)
            timings["restored_difference"] = content_difference(before, after)
            if timings["scroll_difference"] < 2:
                raise RuntimeError("The recorder did not observe a change in the channel's scroll position.")
            if timings["preview_difference"] < 2:
                raise RuntimeError("The preview did not visibly cover the channel.")
            if timings["restored_difference"] > 4:
                raise RuntimeError("The channel content after dismissal differs from its original scrolled position.")
        finally:
            if process.poll() is None:
                process.send_signal(signal.SIGINT)
                process.wait(timeout=20)
            simctl("status_bar", simulator, "clear")
            (output / "verification.json").write_text(json.dumps(timings, indent=2) + "\n", encoding="utf-8")
    subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=codec_name,width,height", str(video)],
        check=True,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--simulator", required=True)
    parser.add_argument("--app", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    record(args.simulator, args.app, args.output)
