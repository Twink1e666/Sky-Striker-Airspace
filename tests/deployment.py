"""Regenerate the two cut-ins and sound cues from the supplied 60 Hz recording.
Usage: python tests/deployment.py recording.mp4 (FFmpeg and NumPy).
"""
import subprocess
import sys
import wave
from pathlib import Path
import numpy as np

source = Path(sys.argv[1]).resolve(strict=True)
root = Path(__file__).resolve().parents[1]
art = root / "art" / "deploy"
sound = root / "score" / "actions"
for folder in (art, sound):
    folder.mkdir(parents=True, exist_ok=True)

# Keep only the action above the pointer and the nameplate. Mask the opponent HUD
# in the source files as well as feathering the corners at draw time.
for form, start in (("kagari", 45.67), ("shizuku", 67.29)):
    filters = ("crop=1392:576:168:90,drawbox=x=1138:y=0:w=254:h=116:c=black:t=fill,"
               "fps=27,scale=1152:480:flags=lanczos,tile=3x4")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", str(start), "-i", str(source),
                    "-an", "-vf", filters, "-frames:v", "3", "-fps_mode", "vfr",
                    "-c:v","libwebp","-quality","94", str(art / (form+"%d.webp"))],check=True)

rate = 48000
raw = subprocess.check_output(["ffmpeg", "-loglevel", "error", "-i", str(source),
    "-map", "0:a:0", "-ar", str(rate), "-ac", "2", "-f", "f32le", "-"])
track = np.frombuffer(raw, "<f4").reshape(-1, 2)

def suppress_music(samples):
    # Reduce sustained tonal content (especially choir) against the local
    # broadband energy. Reconstruct using the original phase and overlap-add.
    size, hop = 2048, 512
    win = np.hanning(size)
    padded = np.pad(samples, ((size,size),(0,0)))
    frames = np.lib.stride_tricks.sliding_window_view(padded, size, axis=0)[::hop]
    spec = np.fft.rfft(frames * win)
    mag = np.abs(spec).mean(axis=1)
    floor = np.median(np.lib.stride_tricks.sliding_window_view(
        np.pad(mag, ((0,0),(11,11)), mode="reflect"), 23, axis=1), axis=-1)
    tone = np.median(np.lib.stride_tricks.sliding_window_view(
        np.pad(mag, ((10,10),(0,0)), mode="reflect"), 21, axis=0), axis=-1)
    mask = (floor**2 + 1e-9) / (floor**2 + (1.15*tone)**2 + 1e-9)
    out = np.zeros_like(padded)
    for i, frame in enumerate(np.fft.irfft(spec * mask[:,None,:])):
        out[i*hop:i*hop+size] += (frame*win).T / 1.5
    return out[size:-size]

def cue(name, start, duration, offsets=(), clean=False, subtract=False):
    i = round(start * rate)
    n = round(duration * rate)
    samples = track[i:i+n].copy()
    # Repeated events aligned by cross-correlation in the original 48 kHz mix.
    for offset in offsets:
        copy = track[i+offset:i+offset+n]
        samples += -copy if subtract else copy
    if clean:
        samples = suppress_music(samples)
    samples -= samples.mean(axis=0)
    fade = min(n//3, round(rate*0.13))
    samples[:144] *= np.linspace(0,1,144)[:,None]
    samples[-fade:] *= np.linspace(1,0,fade)[:,None]
    samples *= min(0.91/np.max(np.abs(samples)), 0.15/np.std(samples))
    with wave.open(str(sound / (name+".wav")), "wb") as file:
        file.setparams((2,2,rate,n,"NONE",""))
        file.writeframes((samples*32767).astype("<i2").tobytes())

cue("kagari",45.60,1.54,clean=True)
cue("shizuku",67.22,1.54,(634183,1064403),clean=True)
cue("deploy",12.705,1.38)
cue("equip",15.225,0.57,(1588245,))
cue("select",6.626,0.27,(1518028,4389129,477031),clean=True)
cue("spell",110.72,0.48,(-513811,-3440640),clean=True)
cue("chain",100.385,0.72,(513811,),clean=True)
cue("rush",132.304,0.36,(-4937128,),subtract=True)
cue("impact",132.885,0.56,(-4937128,),subtract=True)
cue("scan",32.185,0.77,(4242007,),clean=True)
