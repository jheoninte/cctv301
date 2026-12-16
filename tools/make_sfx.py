"""Generate the game's small UI sound effects as 16-bit mono WAV.

No external assets or licenses: everything is synthesized here.
Usage (repo root):  python tools/make_sfx.py
Writes assets/audio/sfx/*.wav
"""
import math
import pathlib
import random
import struct
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio" / "sfx"
RATE = 44100


def tone(freq, dur, vol=0.5, shape="sine", attack=0.005, release=0.06):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        ph = 2 * math.pi * freq * t
        if shape == "sine":
            s = math.sin(ph)
        elif shape == "square":
            s = 1.0 if math.sin(ph) >= 0 else -1.0
            s *= 0.5
        elif shape == "tri":
            s = 2 / math.pi * math.asin(math.sin(ph))
        else:
            s = random.uniform(-1, 1)
        env = min(1.0, t / attack) if attack > 0 else 1.0
        env *= min(1.0, (dur - t) / release) if release > 0 else 1.0
        out.append(s * vol * max(0.0, env))
    return out


def silence(dur):
    return [0.0] * int(RATE * dur)


def mix(*parts):
    n = max(len(p) for p in parts)
    return [sum(p[i] for p in parts if i < len(p)) for i in range(n)]


def clear_note(freq, duration, volume):
    # The higher partials fade first, giving each note a struck, bell-like attack.
    return mix(
        tone(freq, duration, volume, attack=0.007, release=duration * 0.89),
        tone(freq * 2, duration * 0.42, volume * 0.24, attack=0.003, release=duration * 0.37),
        tone(freq * 3, duration * 0.20, volume * 0.08, attack=0.002, release=duration * 0.17),
    )


def verdict_clear():
    # A compact impact marks contact, then D resolves to a sustained G-major chord.
    contact = mix(
        tone(185, 0.095, 0.32, "tri", 0.001, 0.089),
        tone(740, 0.025, 0.12, "tri", 0.001, 0.022),
    )
    pickup = mix(clear_note(587.33, 0.19, 0.28), clear_note(440.00, 0.15, 0.10))
    resolved = mix(
        clear_note(196.00, 0.66, 0.22),  # G3
        clear_note(293.66, 0.59, 0.14),  # D4
        clear_note(493.88, 0.54, 0.15),  # B4
        clear_note(783.99, 0.56, 0.26),  # G5
    )
    return mix(contact, silence(0.018) + pickup, silence(0.137) + resolved)


def save(name, samples):
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max(1e-9, max(abs(s) for s in samples))
    scale = min(1.0, 0.9 / peak)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s * scale * 32767)) for s in samples))


def main():
    random.seed(301)
    # UI tap: short soft tick
    save("click", tone(1800, 0.035, 0.35, "tri", 0.001, 0.03))
    # Clue found: two rising notes, like a camera "lock on"
    save("mark_found", tone(880, 0.09, 0.5) + tone(1320, 0.22, 0.5, release=0.15))
    # Already recorded: one neutral blip
    save("mark_already", tone(660, 0.12, 0.4, release=0.08))
    # Nothing there: low dull buzz
    save("mark_none", mix(tone(140, 0.22, 0.35, "square", 0.005, 0.08), tone(0, 0.22, 0.05, "noise")))
    # Camera / time switch: brief static burst
    save("switch", tone(0, 0.08, 0.25, "noise", 0.002, 0.05))
    # Report submitted / verdict
    save("verdict_correct", verdict_clear())
    save("verdict_wrong", tone(392, 0.18, 0.45, "tri") + silence(0.03) + tone(311, 0.45, 0.45, "tri", release=0.3))
    # Prologue: monitor turning on / signal lost (crackly static that fades)
    st = tone(0, 0.7, 0.45, "noise", 0.003, 0.4)
    crackle = [x * (1.0 if random.random() < 0.08 else 0.25) for x in st]
    save("static", mix(crackle, tone(60, 0.7, 0.18, "square", 0.003, 0.4)))
    # Typewriter-like tick for text appearing
    save("type", mix(tone(2600, 0.018, 0.22, "tri", 0.0005, 0.015), tone(0, 0.012, 0.08, "noise", 0.0005, 0.01)))
    # Stinger when the figure looks at the camera: low hit + dissonant high cluster
    hit = mix(tone(55, 1.6, 0.6, "sine", 0.002, 1.4), tone(0, 0.25, 0.3, "noise", 0.001, 0.2))
    cluster = mix(tone(1480, 1.6, 0.10, "sine", 0.05, 1.2), tone(1568, 1.6, 0.10, "sine", 0.05, 1.2), tone(2217, 1.6, 0.06, "tri", 0.05, 1.2))
    save("stinger", mix(hit, cluster))
    # Heartbeat-like low thump (two beats)
    beat = tone(48, 0.16, 0.7, "sine", 0.002, 0.12)
    save("thump", beat + silence(0.12) + [x * 0.7 for x in beat])
    # Camera shutter: sharp click, short noise burst, second softer click
    click1 = mix(tone(0, 0.012, 0.7, "noise", 0.0005, 0.008), tone(3200, 0.012, 0.3, "square", 0.0005, 0.008))
    body = tone(0, 0.06, 0.25, "noise", 0.001, 0.05)
    click2 = [x * 0.6 for x in click1]
    save("shutter", click1 + body + silence(0.03) + click2)
    # Hanko stamp: heavy low thud + short paper slap
    thud = mix(tone(70, 0.35, 0.8, "sine", 0.001, 0.3), tone(140, 0.12, 0.3, "tri", 0.001, 0.1))
    slap = tone(0, 0.05, 0.5, "noise", 0.0005, 0.04)
    save("stamp", mix(thud, slap))
    # Evidence card appearing in the solution recap: soft paper flick
    save("card", mix(tone(0, 0.07, 0.3, "noise", 0.002, 0.06), tone(900, 0.05, 0.12, "sine", 0.002, 0.04)))
    print("wrote", sorted(p.name for p in OUT.glob("*.wav")))


if __name__ == "__main__":
    main()
