#!/usr/bin/env python3
"""Builds the "Opaline" sound theme: soft glass chimes, ticks and a bubble pop.

Everything is synthesized here, no samples. Glass is a handful of inharmonic
sine partials whose high end dies first; water is a fast upward pitch sweep.

    python3 sounds.py OUT_DIR        writes OUT_DIR/opaline/{index.theme,stereo/*.wav}
"""
import os
import sys
import wave

import numpy as np

RATE = 48000
rng = np.random.default_rng(7)  # fixed, so builds are reproducible


def note(name):
    """'A5' -> Hz. Sharps only (C#, F#...), which is all we use."""
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((names.index(pitch) + 12 * (octave - 4) - 9) / 12)


def silence(seconds):
    return np.zeros(int(seconds * RATE))


def timeline(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def envelope(t, attack, decay):
    """Quick linear rise, then an exponential fall with time constant `decay`."""
    rise = np.clip(t / max(attack, 1e-4), 0, 1)
    return rise * np.exp(-np.maximum(t - attack, 0) / decay)


# ratio, level, how much faster than the fundamental it fades
GLASS = [(1.0, 1.0, 1.0), (2.76, 0.32, 1.9), (5.40, 0.11, 3.2), (8.93, 0.04, 5.0)]
WOOD = [(1.0, 1.0, 1.0), (2.0, 0.28, 2.2), (3.0, 0.06, 3.5)]


def strike(freq, seconds, decay, partials=GLASS, attack=0.003):
    t = timeline(seconds)
    out = np.zeros_like(t)
    for ratio, level, faster in partials:
        if freq * ratio > RATE * 0.45:
            continue
        out += level * np.sin(2 * np.pi * freq * ratio * t) * envelope(t, attack, decay / faster)
    return out


def sweep(f0, f1, seconds, decay, attack=0.002):
    """A sine gliding from f0 to f1 (exponentially), like a drop of water."""
    t = timeline(seconds)
    freq = f0 * (f1 / f0) ** np.clip(t / seconds, 0, 1)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase) * envelope(t, attack, decay)


def noise(seconds, low, high, decay, attack=0.001):
    """Band-limited noise, shaped in the frequency domain."""
    n = int(seconds * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    freqs = np.fft.rfftfreq(n, 1 / RATE)
    spectrum[(freqs < low) | (freqs > high)] = 0
    out = np.fft.irfft(spectrum, n)
    out /= np.max(np.abs(out)) or 1
    return out * envelope(timeline(seconds), attack, decay)


def place(track, sound, at):
    """Mix `sound` into `track` starting at `at` seconds, growing it if needed."""
    start = int(at * RATE)
    end = start + len(sound)
    if end > len(track):
        track = np.concatenate([track, np.zeros(end - len(track))])
    track[start:end] += sound
    return track


def comb(x, delay_s, feedback):
    d = int(delay_s * RATE)
    y = np.copy(x)
    for k in range(d, len(y), d):
        y[k:k + d] += feedback * y[k - d:k][: len(y[k:k + d])]
    return y


def room(x, mix=0.16, size=1.0):
    """A small, bright room: a few parallel combs, enough to make it feel placed."""
    tail = np.concatenate([x, silence(0.6 * size)])
    wet = sum(comb(tail, s * size, 0.62) for s in (0.0297, 0.0371, 0.0411, 0.0437)) / 4
    return tail * (1 - mix) + wet * mix


def stereo(x, width=0.00035):
    """A hair of delay on one side so it sounds wide instead of dead centre."""
    shift = int(width * RATE)
    right = np.concatenate([np.zeros(shift), x[: len(x) - shift]])
    return np.stack([x, right], axis=1)


def finish(x, peak_db):
    x = x - np.mean(x)
    fade = min(len(x), int(0.03 * RATE))
    x[-fade:] *= np.linspace(1, 0, fade)
    # trim trailing near-silence so files stay small
    loud = np.nonzero(np.abs(x) > 1e-4 * np.max(np.abs(x)))[0]
    if len(loud):
        x = x[: loud[-1] + 1]
    return x / np.max(np.abs(x)) * 10 ** (peak_db / 20)


# --- the sounds -----------------------------------------------------------------

def login():
    # a rising D major 9 shimmer over a slow, warm pad
    t = silence(0)
    for i, n in enumerate(["D5", "A5", "C#6", "E6", "F#6"]):
        t = place(t, strike(note(n), 2.2, 0.9 - i * 0.08) * (0.9 - i * 0.1), 0.09 * i)
    pad_t = timeline(2.4)
    pad = (np.sin(2 * np.pi * note("D4") * pad_t) + 0.6 * np.sin(2 * np.pi * note("A4") * pad_t))
    pad *= np.clip(pad_t / 0.45, 0, 1) * np.exp(-np.maximum(pad_t - 0.45, 0) / 0.7)
    t = place(t, pad * 0.22, 0)
    return finish(room(t, 0.2, 1.2), -9)


def logout():
    t = silence(0)
    for i, n in enumerate(["E6", "C#6", "A5", "D5"]):
        t = place(t, strike(note(n), 1.4, 0.55) * 0.8, 0.085 * i)
    return finish(room(t, 0.2), -11)


def message():
    t = place(silence(0), strike(note("B5"), 0.8, 0.28), 0)
    t = place(t, strike(note("E6"), 0.9, 0.36) * 0.9, 0.075)
    return finish(room(t), -12)


def tick():
    return finish(sweep(620, 1250, 0.07, 0.022), -15)


def bubble():
    pop = sweep(380, 1500, 0.11, 0.035)
    click = noise(0.02, 2500, 9000, 0.003) * 0.15
    return finish(room(place(pop, click, 0.0), 0.1, 0.6), -13)


def shutter():
    t = silence(0)
    for at, level in ((0.0, 1.0), (0.065, 0.7)):
        t = place(t, noise(0.06, 1800, 12000, 0.012) * level, at)
        t = place(t, strike(160, 0.05, 0.01, WOOD) * 0.5 * level, at)
    return finish(t, -14)


def error():
    t = place(silence(0), strike(note("A3"), 0.5, 0.13, WOOD), 0)
    t = place(t, strike(note("F3"), 0.6, 0.16, WOOD), 0.12)
    return finish(room(t, 0.1), -12)


def warning():
    return finish(room(strike(note("A4"), 0.7, 0.2, WOOD)), -13)


def lock():
    t = place(silence(0), strike(note("E6"), 0.6, 0.2), 0)
    t = place(t, strike(note("A5"), 0.8, 0.3), 0.07)
    return finish(room(t), -13)


def unlock():
    t = place(silence(0), strike(note("A5"), 0.6, 0.2), 0)
    t = place(t, strike(note("E6"), 0.9, 0.34), 0.07)
    t = place(t, strike(note("A6"), 0.9, 0.3) * 0.35, 0.14)
    return finish(room(t), -12)


def plug_in():
    t = place(silence(0), sweep(500, 760, 0.09, 0.03), 0)
    t = place(t, sweep(760, 1150, 0.12, 0.04), 0.07)
    return finish(t, -14)


def plug_out():
    t = place(silence(0), sweep(1150, 760, 0.09, 0.03), 0)
    t = place(t, sweep(760, 500, 0.12, 0.04), 0.07)
    return finish(t, -14)


def bell():
    return finish(room(strike(note("A5"), 0.6, 0.2)), -14)


def complete():
    t = silence(0)
    for i, n in enumerate(["A5", "C#6", "E6"]):
        t = place(t, strike(note(n), 0.9, 0.3) * (1 - 0.1 * i), 0.07 * i)
    return finish(room(t), -12)


def trash():
    swish = noise(0.35, 600, 7000, 0.09, attack=0.06)
    return finish(place(swish, strike(note("D5"), 0.5, 0.12, WOOD) * 0.3, 0.12), -15)


# name -> generator; extra names are freedesktop aliases that should sound the same
SOUNDS = {
    "desktop-login": (login, []),
    "desktop-logout": (logout, []),
    "message-new-instant": (message, ["message", "message-new-email"]),
    "audio-volume-change": (tick, []),
    "opaline-bubble": (bubble, []),
    "screen-capture": (shutter, ["camera-shutter"]),
    "dialog-error": (error, []),
    "dialog-warning": (warning, []),
    "desktop-screen-lock": (lock, []),
    "desktop-screen-unlock": (unlock, []),
    "device-added": (plug_in, ["power-plug"]),
    "device-removed": (plug_out, ["power-unplug"]),
    "bell": (bell, ["bell-window-system", "bell-terminal"]),
    "complete": (complete, []),
    "trash-empty": (trash, []),
}


def write_wav(path, samples):
    data = stereo(samples)
    pcm = np.clip(data * 32767, -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def build(out_dir):
    theme = os.path.join(out_dir, "opaline")
    stereo_dir = os.path.join(theme, "stereo")
    os.makedirs(stereo_dir, exist_ok=True)
    for name, (make, aliases) in SOUNDS.items():
        write_wav(os.path.join(stereo_dir, name + ".wav"), make())
        for alias in aliases:
            link = os.path.join(stereo_dir, alias + ".wav")
            if os.path.lexists(link):
                os.unlink(link)
            os.symlink(name + ".wav", link)
    with open(os.path.join(theme, "index.theme"), "w") as f:
        f.write("[Sound Theme]\nName=Opaline\nComment=Soft glass chimes, drawn by code\n"
                "Inherits=freedesktop\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    build(sys.argv[1])
