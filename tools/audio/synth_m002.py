#!/usr/bin/env python3
"""Dev tool (M002): builds the packaged template_ sounds for the headquarters
and town prototypes in assets/audio/. Most are synthesised here (placeholder
quality: ventilation, radio static, the signal, distant traffic, a car
passing, birds, crickets, a church bell, a train horn, a relay click); the
daytime nature bed is converted from the owner's SirensWentQuiet library
when a clone is given. Every one of them can be replaced by a file in
custom/audio/ (see docs/ASSETS.md). The game never runs this. Usage:

    python3 tools/audio/synth_m002.py [/path/to/sirenswentquiet]
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio")
SWQ = sys.argv[1] if len(sys.argv) > 1 else ""
rng = np.random.default_rng(1958)


def lowpass(x, cut):
    """One-pole low-pass, applied twice."""
    a = np.exp(-2.0 * np.pi * cut / SR)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
        x = y
    return x


def lp_fast(x, cut):
    # FFT brick-ish low-pass (fast for long buffers)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    X *= 1.0 / (1.0 + (f / cut) ** 4)
    return np.fft.irfft(X, len(x))


def bp_fast(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    X *= (1.0 / (1.0 + (lo / np.maximum(f, 1)) ** 4)) * (1.0 / (1.0 + (f / hi) ** 4))
    return np.fft.irfft(X, len(x))


def loopable(x, fade=1.0):
    """Crossfades the tail into the head so the buffer loops seamlessly."""
    n = int(fade * SR)
    head = x[:n].copy()
    tail = x[-n:].copy()
    t = np.linspace(0, 1, n)
    x = x[:-n].copy()
    x[:n] = head * t + tail * (1 - t)
    return x


def norm(x, peak=0.7):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def env(n, a, r):
    e = np.ones(n)
    na = int(a * SR)
    nr = int(r * SR)
    if na:
        e[:na] = np.linspace(0, 1, na)
    if nr:
        e[-nr:] = np.linspace(1, 0, nr) ** 2
    return e


def write(logical, x, quality=4):
    d, name = os.path.split(logical)
    path = os.path.join(OUT, d, "template_%s.ogg" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        tmp = tf.name
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
    os.unlink(tmp)
    print("wrote", path)


def secs(s):
    return np.arange(int(s * SR)) / SR


# --- the station ------------------------------------------------------------------------

def vent():
    t = secs(12)
    n = rng.standard_normal(len(t))
    air = lp_fast(n, 600) * 0.6 + lp_fast(n, 180) * 0.8
    hum = 0.12 * np.sin(2 * np.pi * 60 * t) + 0.05 * np.sin(2 * np.pi * 120 * t + 0.3)
    flutter = 1.0 + 0.08 * np.sin(2 * np.pi * 0.21 * t) + 0.04 * np.sin(2 * np.pi * 1.7 * t)
    return norm(loopable((air + hum) * flutter), 0.5)


def radio_static():
    t = secs(14)
    n = rng.standard_normal(len(t))
    hiss = bp_fast(n, 300, 5000)
    crackle = np.zeros(len(t))
    for _ in range(260):
        i = rng.integers(0, len(t) - 400)
        crackle[i:i + 60] += rng.standard_normal(60) * rng.uniform(0.5, 2.0)
    crackle = bp_fast(crackle, 800, 7000)
    # a slow heterodyne whistle drifting in and out (a carrier being tuned past)
    f = 900 + 600 * np.sin(2 * np.pi * 0.05 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    whistle = 0.07 * np.sin(ph) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.07 * t)) ** 3
    fade = 0.75 + 0.25 * np.sin(2 * np.pi * 0.13 * t) * np.sin(2 * np.pi * 0.031 * t)
    return norm(loopable((hiss * 0.5 + crackle * 0.4 + whistle) * fade), 0.55)


def signal(variant):
    """The signal: a keyed tone pattern under static, regular but not human."""
    t = secs(6.0 + variant)
    n = rng.standard_normal(len(t))
    bed = bp_fast(n, 400, 4000) * 0.18
    carrier = 1210 + 40 * variant
    key = np.zeros(len(t))
    pattern = [[1, 1, 0, 1, 0, 0, 1, 1, 1, 0, 1], [1, 0, 1, 1, 0, 1, 0, 0, 1, 1, 0, 1], [1, 1, 1, 0, 0, 1, 0, 1, 1]][variant]
    unit = 0.19 + 0.03 * variant
    start = 0.8
    for i, b in enumerate(pattern * 2):
        a = int((start + i * unit) * SR)
        e = int((start + (i + 0.8) * unit) * SR)
        if b and e < len(t):
            key[a:e] = 1.0
    key = lp_fast(key, 40)
    tone = np.sin(2 * np.pi * carrier * t + 0.6 * np.sin(2 * np.pi * 3.1 * t))
    sub = 0.4 * np.sin(2 * np.pi * carrier * 0.5 * t)
    # a slow downward slide under it, as if something far away answers
    slide = 0.12 * np.sin(2 * np.pi * np.cumsum(220 - 80 * t / t[-1]) / SR) * env(len(t), 2.0, 2.0)
    x = bed + (tone + sub) * key * 0.32 + slide
    return norm(x * env(len(t), 0.3, 1.0), 0.6)


def relay():
    t = secs(0.25)
    x = rng.standard_normal(len(t)) * np.exp(-t * 90)
    x += 0.5 * np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 60)
    return norm(bp_fast(x, 500, 8000), 0.5)


def traffic_far():
    t = secs(20)
    n = rng.standard_normal(len(t))
    rumble = lp_fast(n, 140) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.07 * t) ** 2)
    hiss = lp_fast(n, 1200) * 0.15
    for _ in range(4):
        c = rng.uniform(2, 18)
        rumble += lp_fast(rng.standard_normal(len(t)), 300) * np.exp(-((t - c) / 1.8) ** 2) * 0.8
    return norm(loopable(rumble + hiss, 2.0), 0.5)


# --- the town ----------------------------------------------------------------------------

def car_pass(variant):
    t = secs(6)
    n = rng.standard_normal(len(t))
    c = 3.0 + 0.3 * variant
    e = np.exp(-((t - c) / (0.9 + 0.2 * variant)) ** 2)
    tyre = bp_fast(n, 200, 2500) * e
    eng_f = 70 + 30 * variant - 12 * np.tanh((t - c) * 2.0)
    eng = 0.6 * np.sin(2 * np.pi * np.cumsum(eng_f) / SR) * e
    return norm(tyre + eng, 0.55)


def birds(variant):
    t = secs(3.0)
    x = np.zeros(len(t))
    k = 0.2
    for i in range(4 + variant * 2):
        f0 = rng.uniform(2500, 4800)
        dur = rng.uniform(0.06, 0.18)
        a = int(k * SR)
        m = int(dur * SR)
        if a + m >= len(t):
            break
        tt = np.arange(m) / SR
        sweep = f0 + rng.uniform(-1500, 1500) * tt / dur
        x[a:a + m] += np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.sin(np.pi * tt / dur)
        k += dur + rng.uniform(0.04, 0.3)
    return norm(x, 0.45)


def crickets():
    t = secs(10)
    x = np.zeros(len(t))
    for c in range(5):
        f = rng.uniform(3800, 5200)
        rate = rng.uniform(2.5, 4.5)
        chirp = (np.sin(2 * np.pi * rate * t + c) > 0.6).astype(float)
        chirp = lp_fast(chirp, 60)
        x += np.sin(2 * np.pi * f * t) * chirp * (0.6 + 0.4 * np.sin(2 * np.pi * 0.11 * t + c))
    x += lp_fast(rng.standard_normal(len(t)), 300) * 0.3
    return norm(loopable(x), 0.4)


def bell():
    t = secs(8)
    x = np.zeros(len(t))
    for strike in (0.0, 2.4, 4.8):
        tt = np.clip(t - strike, 0, None)
        on = (t >= strike).astype(float)
        for ratio, amp, dec in ((0.5, 0.6, 0.5), (1.0, 1.0, 0.8), (1.19, 0.5, 1.1), (1.5, 0.35, 1.4), (2.0, 0.3, 1.8), (2.74, 0.15, 2.5)):
            x += on * amp * np.sin(2 * np.pi * 392 * ratio * tt) * np.exp(-tt * dec)
    x = lp_fast(x, 2200)
    return norm(x, 0.5)


def train_horn():
    t = secs(7)
    e = np.zeros(len(t))
    for a, b in ((0.3, 2.3), (2.7, 3.4), (3.8, 6.2)):
        e += ((t > a) & (t < b)).astype(float)
    e = lp_fast(e, 8)
    x = sum(np.sign(np.sin(2 * np.pi * f * t)) * 0.3 for f in (277, 330, 415))
    x = lp_fast(x, 900) * e
    x += lp_fast(rng.standard_normal(len(t)), 120) * 0.2
    return norm(x, 0.5)


def convert_swq(src_rel, logical, af):
    src = os.path.join(SWQ, src_rel)
    if not SWQ or not os.path.exists(src):
        print("skip (no SWQ clone):", logical)
        return
    d, name = os.path.split(logical)
    path = os.path.join(OUT, d, "template_%s.ogg" % name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-af", af, "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", path], check=True)
    print("wrote", path)


if __name__ == "__main__":
    write("hq/vent", vent())
    write("hq/radio_static", radio_static())
    for v in range(3):
        write("hq/signal_%d" % (v + 1), signal(v))
    write("hq/relay", relay())
    write("ambient/traffic_far", traffic_far())
    for v in range(2):
        write("town/car_pass_%d" % (v + 1), car_pass(v))
    for v in range(3):
        write("town/birds_%d" % (v + 1), birds(v))
    write("town/crickets", crickets())
    write("town/bell", bell())
    write("town/train_horn", train_horn())
    convert_swq("assets/audio/_inbox/ambiance/Environmental - Continuous/Natural ambiance 1.wav", "town/day_bed",
                "atrim=0:40,afade=t=in:d=1,afade=t=out:st=38:d=2,volume=0.9")
    convert_swq("assets/audio/ambient/template_wind_day.ogg", "town/wind_day", "volume=1.0")
