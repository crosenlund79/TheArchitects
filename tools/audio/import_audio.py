#!/usr/bin/env python3
"""Dev tool (M001): builds the packaged template_ sounds in assets/audio/.

Sources: the owner's SirensWentQuiet sound library (a local clone, path given
as the first argument) plus two sounds synthesised here (electrical hum, TV
static). Converts to OGG Vorbis with ffmpeg, cuts single footsteps out of
the multi-step recordings, and trims/levels. Re-run only when the source
selection changes; the game never runs this. Usage:

    python3 tools/audio/import_audio.py /path/to/sirenswentquiet
"""
import math
import os
import random
import struct
import subprocess
import sys
import tempfile
import wave

SWQ = sys.argv[1] if len(sys.argv) > 1 else "../sirenswentquiet"
INBOX = os.path.join(SWQ, "assets/audio/_inbox")
TPL = os.path.join(SWQ, "assets/audio")
OUT = os.path.join(os.path.dirname(__file__), "../../assets/audio")

AMB_C = "ambiance/Environmental - Continuous"
AMB_I = "ambiance/Environmental - Intermittent"

# logical name -> (source, ffmpeg audio filter, mono?)
SIMPLE = {
    "ambient/forest_bed": (f"{INBOX}/{AMB_C}/Natural ambiance 1.wav", "volume=0.9", False),
    "ambient/wind": (f"{TPL}/ambient/template_night.ogg", "", False),
    "ambient/tension": (f"{TPL}/ambient/template_tension.ogg", "", False),
    "ambient/owl_1": (f"{INBOX}/{AMB_I}/Nighttime - Owl howling 1.wav", "", True),
    "ambient/owl_2": (f"{INBOX}/{AMB_I}/Nighttime - Owl howling 2.wav", "", True),
    "ambient/owl_3": (f"{INBOX}/{AMB_I}/Nighttime - Owl howling 3.wav", "", True),
    "ambient/wildlife_1": (f"{INBOX}/{AMB_I}/Nighttime - Wolf howl 1.wav", "", True),
    "ambient/wildlife_2": (f"{INBOX}/{AMB_I}/Nighttime - Wolf howl 2.wav", "", True),
    # placeholder "distant dog": SWQ's barking recordings, muffled by distance
    "ambient/dog_1": (f"{INBOX}/Architect followers - human bark like a dog 1.wav", "lowpass=f=1800,volume=0.8", True),
    "ambient/dog_2": (f"{INBOX}/Architect followers - human bark like a dog 3.wav", "lowpass=f=1800,volume=0.8", True),
    "ambient/creak_1": (f"{INBOX}/{AMB_I}/Wooden house periodic ambiance 1.wav", "", True),
    "ambient/creak_2": (f"{INBOX}/{AMB_I}/Wooden house periodic ambiance 2.wav", "", True),
    "ambient/creak_3": (f"{INBOX}/{AMB_I}/Wooden house periodic ambiance 3.wav", "", True),
    "ambient/creak_4": (f"{INBOX}/{AMB_I}/Wooden house periodic ambiance 4.wav", "", True),
    "ambient/disturbance_1": (f"{TPL}/ambient/template_distant_1.ogg", "", True),
    "ambient/disturbance_2": (f"{TPL}/ambient/template_distant_2.ogg", "", True),
    "door/open_1": (f"{INBOX}/foley/Door open 1.wav", "", True),
    "door/open_2": (f"{INBOX}/foley/Door open 2.wav", "", True),
    "door/close_1": (f"{INBOX}/foley/Door close 1.wav", "", True),
    "door/close_2": (f"{INBOX}/foley/Door close 2.wav", "", True),
    "weapon/revolver": (f"{INBOX}/foley/Weapon - Handgun Shot 01.wav", "", True),
    "weapon/rifle": (f"{INBOX}/foley/Weapon - Handgun Shot 02.wav", "asetrate=48000*0.78,aresample=48000,lowpass=f=6000", True),
    "weapon/shotgun": (f"{TPL}/weapon/template_shotgun_fire.ogg", "", True),
    "creature/vocal_1": (f"{INBOX}/foley/Enemy - Vocal 1.wav", "", True),
    "creature/vocal_2": (f"{INBOX}/foley/Enemy - Vocal 2.wav", "", True),
    "creature/vocal_3": (f"{INBOX}/foley/Enemy - Vocal 3.wav", "", True),
    "creature/vocal_4": (f"{INBOX}/foley/Enemy - Vocal 4.wav", "", True),
    "creature/knock_1": (f"{INBOX}/foley/Enemy - Heavy impact wood 1.wav", "", True),
    "creature/knock_2": (f"{INBOX}/foley/Enemy - Heavy impact wood 2.wav", "", True),
    "creature/attack": (f"{TPL}/enemy/template_attack.ogg", "", True),
    "creature/hurt": (f"{TPL}/enemy/template_hit.ogg", "", True),
    "creature/death": (f"{TPL}/enemy/template_death.ogg", "", True),
    "hunter/hurt": (f"{TPL}/player/template_hurt.ogg", "", True),
    "hunter/death": (f"{TPL}/player/template_death.ogg", "", True),
    "impact/flesh": (f"{TPL}/impact/template_flesh.ogg", "", True),
    "impact/wood": (f"{TPL}/impact/template_wood.ogg", "", True),
    "impact/ground": (f"{TPL}/impact/template_ground.ogg", "", True),
    "stinger/reveal": (f"{TPL}/stinger/template_invasion.ogg", "", False),
    "ui/click": (f"{TPL}/ui/template_click.ogg", "", True),
    "ui/turn": (f"{TPL}/ui/template_open.ogg", "", True),
    "switch/toggle": (f"{TPL}/ui/template_click.ogg", "asetrate=44100*0.7,aresample=44100", True),
}

# multi-step recordings -> 4 single steps each
STEPS = {
    "step/wood": f"{INBOX}/foley/Footsteps - wood floor.wav",
    "step/outdoor": f"{INBOX}/foley/Footsteps - Snow.wav",
}
CREATURE_STEPS = {f"step/creature_{i}": f"{INBOX}/foley/Enemy - Footsteps Snow {i}.wav" for i in range(1, 5)}


def out_path(logical):
    d, f = os.path.split(logical)
    p = os.path.join(OUT, d, "template_" + f + ".ogg")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def ffmpeg(src, dst, af="", mono=False, extra=None):
    cmd = ["ffmpeg", "-y", "-v", "error", "-i", src]
    filters = [x for x in [af, "silenceremove=start_periods=1:start_threshold=-55dB"] if x]
    cmd += ["-af", ",".join(filters)]
    if mono:
        cmd += ["-ac", "1"]
    cmd += (extra or []) + ["-c:a", "libvorbis", "-q:a", "3", dst]
    subprocess.run(cmd, check=True)


def read_pcm(src):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-ac", "1", "-ar", "48000", "-f", "s16le", "-"],
                         check=True, capture_output=True).stdout
    return struct.unpack("<%dh" % (len(raw) // 2), raw)


def write_wav(path, samples, rate=48000):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(struct.pack("<%dh" % len(samples), *[max(-32767, min(32767, int(s))) for s in samples]))


def cut_steps(logical, src, count=4):
    s = read_pcm(src)
    win = 480
    env = [max(abs(x) for x in s[i:i + win]) for i in range(0, len(s) - win, win)]
    peak = max(env) or 1
    onsets = []
    last = -999
    for i, e in enumerate(env):
        if e > 0.35 * peak and i - last > 25:
            onsets.append(i)
            last = i
    onsets = onsets[:count] or [0]
    for n, o in enumerate(onsets):
        a = max(0, o * win - 960)
        seg = list(s[a:a + int(0.42 * 48000)])
        fade = 4800
        for k in range(min(fade, len(seg))):
            seg[-1 - k] *= k / fade
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
            write_wav(t.name, seg)
            ffmpeg(t.name, out_path(f"{logical}_{n + 1}"), "", True)
            os.unlink(t.name)


def synth_hum():
    rate = 48000
    n = rate * 4
    out = []
    for i in range(n):
        t = i / rate
        v = 0.5 * math.sin(2 * math.pi * 50 * t) + 0.3 * math.sin(2 * math.pi * 100 * t) + 0.15 * math.sin(2 * math.pi * 150 * t)
        v += 0.04 * math.sin(2 * math.pi * 1000 * t) * (0.5 + 0.5 * math.sin(2 * math.pi * 0.5 * t))
        out.append(v * 5000)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
        write_wav(t.name, out)
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", "3", out_path("ambient/hum")], check=True)
        os.unlink(t.name)


def synth_static():
    rate = 48000
    n = rate * 6
    rnd = random.Random(3)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / rate
        w = rnd.uniform(-1, 1)
        lp = lp * 0.55 + w * 0.45
        amp = 0.55 + 0.25 * math.sin(2 * math.pi * 0.31 * t) + 0.2 * math.sin(2 * math.pi * 7.0 * t)
        buzz = 0.08 * math.copysign(1.0, math.sin(2 * math.pi * 60 * t))
        out.append((lp * amp + buzz) * 3500)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
        write_wav(t.name, out)
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", "2", out_path("ambient/tv_static")], check=True)
        os.unlink(t.name)


def main():
    for logical, (src, af, mono) in SIMPLE.items():
        ffmpeg(src, out_path(logical), af, mono)
    for logical, src in STEPS.items():
        cut_steps(logical, src)
    for logical, src in CREATURE_STEPS.items():
        ffmpeg(src, out_path(logical), "atrim=0:0.6,afade=t=out:st=0.4:d=0.2", True)
    synth_hum()
    synth_static()
    print("done")


if __name__ == "__main__":
    main()
