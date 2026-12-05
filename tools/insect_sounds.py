#!/usr/bin/env python3
"""Kukaiņu skaņu sagatavošana spēlei (0.99.16).

Lietošana: python3 -I tools/insect_sounds.py <avotu mape> <assets/audio mape>
Avoti — Wikimedia Commons faili vai to pārkodētās MP3 versijas (…/transcoded/…/<fails>.mp3; nosaukumi SOURCES); trūkstošos izlaiž. Iznākums: 22 050 Hz, mono, 16 bitu WAV.
Cilpām (LOOP) beigas pārklātas ar sākumu, lai atkārtojoties nav klikšķa; pārējiem — īsa ieskaņa un izskaņa.
"""
import os, subprocess, sys, wave
import numpy as np

RATE = 22050
HIGH = 44100  # sienāžu dziesma ir 10–18 kHz — 22 050 Hz to nogrieztu
# iznākuma nosaukums: (avota fails, sākums s, garums s, cilpa, mērķa skaļums dBFS pēc RMS, augšfiltrs Hz, iztveršana Hz)
SOURCES = {
    "bees_hive": ("bees_swarm.wav.mp3", 20.0, 20.0, True, -20.0, 80, RATE),
    "bee_fly": ("hummel.ogg.mp3", None, 6.0, True, -18.0, 80, RATE),
    "mosquito": ("komar.flac.mp3", None, 3.0, True, -20.0, 300, RATE),  # ierakstā spēcīga dūkoņa zem 60 Hz; ods ~700 Hz
    "grasshopper": ("chorthippus_par.oga.mp3", None, 20.0, False, -22.0, 1000, HIGH),
    "roesel": ("roeselii.oga.mp3", None, 20.0, False, -22.0, 1000, HIGH),
    "bush_cricket": ("tettigonia.ogg.mp3", None, 20.0, False, -22.0, 1000, HIGH),
    "field_cricket": ("gryllus.ogg", None, 20.0, False, -22.0, 1000, RATE),
    "wood_cricket": ("nemobius.oga.mp3", None, 20.0, False, -22.0, 1000, RATE),
}
FADE = 0.3
OVERLAP = 0.8


def decode(path, rate, high):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(rate), "-af", "highpass=f=%d:poles=2,highpass=f=%d:poles=2" % (high, high), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def loudest(data, length, RATE):
    """Sākums logam ar lielāko RMS (lai neņemtu klusumu ieraksta sākumā)."""
    n = int(length * RATE)
    if len(data) <= n:
        return 0
    step = RATE // 4
    best, best_at = -1.0, 0
    for at in range(0, len(data) - n, step):
        level = float(np.mean(data[at:at + n] ** 2))
        if level > best:
            best, best_at = level, at
    return best_at


def make(source, start, length, loop, target, high, RATE):
    data = decode(source, RATE, high)
    data = data - np.mean(data)
    total = length + (OVERLAP if loop else 0.0)
    at = int(start * RATE) if start is not None and start * RATE + total * RATE <= len(data) else loudest(data, total, RATE)
    piece = data[at:at + int(total * RATE)].copy()
    if loop:
        k = int(OVERLAP * RATE)
        body, tail = piece[:-k], piece[-k:]
        ramp = np.linspace(0.0, 1.0, k)
        body[:k] = body[:k] * ramp + tail * (1.0 - ramp)  # beigas pāriet sākumā
        piece = body
    else:
        k = int(FADE * RATE)
        piece[:k] *= np.linspace(0.0, 1.0, k)
        piece[-k:] *= np.linspace(1.0, 0.0, k)
    rms = float(np.sqrt(np.mean(piece ** 2))) or 1e-9
    piece *= 10 ** (target / 20.0) / rms
    peak = float(np.max(np.abs(piece)))
    if peak > 0.98:
        piece *= 0.98 / peak
    return (piece * 32767.0).astype("<i2")


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    source_dir, out_dir = sys.argv[1], sys.argv[2]
    for name, (file, start, length, loop, target, high, rate) in SOURCES.items():
        path = os.path.join(source_dir, file)
        if not os.path.exists(path) or os.path.getsize(path) < 20000:
            print("SKIP", name, "(nav avota", file + ")")
            continue
        samples = make(path, start, length, loop, target, high, rate)
        out = os.path.join(out_dir, name + ".wav")
        tmp = out + ".tmp"
        with wave.open(tmp, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
            w.writeframes(samples.tobytes())
        os.replace(tmp, out)
        print("OK", name, round(len(samples) / rate, 1), "s", rate, "Hz", os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
