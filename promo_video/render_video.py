#!/usr/bin/env python3
"""
Parallel Deterministic Three.js -> Playwright -> FFmpeg 60-second 720p 24fps MP4 renderer.
Usage:
  python3 -u render_video.py --preview   # Renders 8 hero act keyframes in ~4s for visual QA + speed benchmark
  python3 -u render_video.py             # Renders full 1440 frames (60.00s @ 24fps) across 4 parallel Chrome workers + master_audio.wav -> MP4
"""
import argparse
import functools
import http.server
import multiprocessing
import os
import subprocess
import threading
import time
from playwright.sync_api import sync_playwright

ROOT_DIR = "/home/antigravity/AnesthesiaSimulator3D"
PROMO_DIR = os.path.join(ROOT_DIR, "promo_video")
PREVIEW_DIR = os.path.join(PROMO_DIR, "previews")
CHUNK_DIR = os.path.join(PROMO_DIR, "chunks")
AUDIO_WAV = os.path.join(PROMO_DIR, "master_audio.wav")
OUT_MP4 = os.path.join(PROMO_DIR, "Anestezi_Simulatoru_3D_Tanitim_60s.mp4")

FPS = 24
TOTAL_FRAMES = 60 * FPS  # 1440 exact frames = 60.00 seconds cinema 24fps
NUM_WORKERS = 4


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


def start_server():
    handler = functools.partial(QuietHandler, directory=ROOT_DIR)
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    port = httpd.server_address[1]
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    return httpd, port


def launch_browser(p):
    return p.chromium.launch(
        executable_path="/usr/bin/google-chrome",
        headless=True,
        args=[
            "--use-gl=angle",
            "--use-angle=swiftshader",
            "--enable-webgl",
            "--ignore-gpu-blocklist",
            "--no-sandbox",
            "--disable-dev-shm-usage",
        ],
    )


def render_chunk(worker_args):
    worker_id, url, start_frame, end_frame, chunk_mp4 = worker_args
    t0 = time.time()
    with sync_playwright() as p:
        browser = launch_browser(p)
        page = browser.new_page(viewport={"width": 1280, "height": 720}, device_scale_factor=1)
        page.goto(url, wait_until="domcontentloaded", timeout=90000)
        page.wait_for_function("() => window.TRAILER_READY === true || !!window.TRAILER_ERROR", timeout=90000)
        err = page.evaluate("() => window.TRAILER_ERROR || null")
        if err:
            raise RuntimeError(f"[W{worker_id}] Three.js init error: {err}")

        tmp_mp4 = chunk_mp4 + ".tmp.mp4"
        ffmpeg_cmd = [
            "ffmpeg", "-y", "-loglevel", "error",
            "-f", "image2pipe", "-vcodec", "mjpeg", "-framerate", str(FPS), "-i", "-",
            "-c:v", "libx264", "-preset", "fast", "-crf", "17", "-pix_fmt", "yuv420p",
            tmp_mp4,
        ]
        proc = subprocess.Popen(ffmpeg_cmd, stdin=subprocess.PIPE)
        total = end_frame - start_frame
        t_ren = time.time()
        try:
            for idx, f_idx in enumerate(range(start_frame, end_frame)):
                ts = f_idx / float(FPS)
                page.evaluate("(t) => window.setTrailerTime(t)", ts)
                jpg = page.screenshot(type="jpeg", quality=92)
                proc.stdin.write(jpg)
                if (idx + 1) % 60 == 0 or idx == total - 1:
                    el = time.time() - t_ren
                    rate = (idx + 1) / max(el, 0.01)
                    eta = (total - (idx + 1)) / max(rate, 0.01)
                    print(f"[C{worker_id:02d}] {idx+1:3d}/{total} (t={ts:5.1f}s) | {rate:4.2f} fps | ETA {eta:5.1f}s", flush=True)
        finally:
            proc.stdin.close()
            rc = proc.wait()
        browser.close()
        if rc != 0:
            raise RuntimeError(f"[C{worker_id:02d}] ffmpeg failed with {rc}")
        os.replace(tmp_mp4, chunk_mp4)
    print(f"[C{worker_id:02d}] Chunk done in {time.time() - t0:.1f}s -> {chunk_mp4}", flush=True)
    return chunk_mp4


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", action="store_true")
    args = parser.parse_args()

    httpd, port = start_server()
    url = f"http://127.0.0.1:{port}/promo_video/index.html"
    print(f"Serving Three.js promo studio at {url}", flush=True)

    if args.preview:
        os.makedirs(PREVIEW_DIR, exist_ok=True)
        with sync_playwright() as p:
            browser = launch_browser(p)
            page = browser.new_page(viewport={"width": 1280, "height": 720}, device_scale_factor=1)
            page.on("pageerror", lambda err: print(f"[PAGEERROR] {err}", flush=True))
            t0 = time.time()
            page.goto(url, wait_until="domcontentloaded")
            page.wait_for_function("() => window.TRAILER_READY === true || !!window.TRAILER_ERROR", timeout=60000)
            print(f"All 17 GLBs loaded in {time.time() - t0:.2f}s!", flush=True)
            shots = [
                ("act1_open.png", 4.1),
                ("act2_stool.png", 10.6),
                ("act3_or_cases.png", 19.2),
                ("act4_airway.png", 28.4),
                ("act5_spine.png", 37.6),
                ("act6_usg.png", 46.2),
                ("act7_monitor.png", 52.0),
                ("act8_finale.png", 57.0),
            ]
            t_bench = time.time()
            for fname, ts in shots:
                page.evaluate("(t) => window.setTrailerTime(t)", ts)
                page.screenshot(path=os.path.join(PREVIEW_DIR, fname), type="jpeg", quality=92)
            dt = time.time() - t_bench
            per_f = dt / len(shots)
            print(f"8 JPEG keyframes rendered in {dt:.2f}s ({per_f:.3f}s/frame -> est. 4-worker 1440 frames in {per_f * TOTAL_FRAMES / NUM_WORKERS:.0f}s!)", flush=True)
            browser.close()
    else:
        os.makedirs(CHUNK_DIR, exist_ok=True)
        t_all = time.time()
        num_chunks = 12  # 5.00s (120 frames) per chunk -> balanced dynamic load across 4 workers!
        frames_per_chunk = TOTAL_FRAMES // num_chunks
        jobs = []
        chunk_paths = []
        for c_idx in range(num_chunks):
            s = c_idx * frames_per_chunk
            e = TOTAL_FRAMES if c_idx == num_chunks - 1 else (c_idx + 1) * frames_per_chunk
            c_path = os.path.join(CHUNK_DIR, f"chunk_{c_idx:02d}.mp4")
            chunk_paths.append(c_path)
            if os.path.exists(c_path) and os.path.getsize(c_path) > 50_000:
                print(f"[C{c_idx:02d}] Cached ({os.path.getsize(c_path)//1024} KB), skipping", flush=True)
            else:
                jobs.append((c_idx, url, s, e, c_path))

        if jobs:
            ctx = multiprocessing.get_context("spawn")
            with ctx.Pool(NUM_WORKERS) as pool:
                for _done in pool.imap_unordered(render_chunk, jobs):
                    pass

        concat_txt = os.path.join(CHUNK_DIR, "concat.txt")
        with open(concat_txt, "w", encoding="utf-8") as f:
            for c in chunk_paths:
                f.write(f"file '{c}'\n")

        # Mux video chunks + 60.00s stereo master audio into final faststart H.264 MP4!
        mux_cmd = [
            "ffmpeg", "-y", "-loglevel", "warning",
            "-f", "concat", "-safe", "0", "-i", concat_txt,
            "-i", AUDIO_WAV,
            "-c:v", "copy",
            "-c:a", "aac", "-b:a", "192k", "-ar", "48000",
            "-movflags", "+faststart",
            "-shortest",
            OUT_MP4,
        ]
        subprocess.run(mux_cmd, check=True)
        size_mb = os.path.getsize(OUT_MP4) / (1024 * 1024)
        print(f"=== FINAL 60s PROMO VIDEO READY: {OUT_MP4} ({size_mb:.2f} MB) in {time.time() - t_all:.1f}s! ===", flush=True)

    httpd.shutdown()


if __name__ == "__main__":
    main()
