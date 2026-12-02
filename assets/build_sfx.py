#!/usr/bin/env python3
"""Synthesise the Dust Valley Royale SFX library: numpy + stdlib wave only.
All sounds are original synthesis (filtered noise / oscillators). No copyrighted audio.
44.1 kHz, mono, 16-bit PCM."""
import numpy as np
import wave, os

SR = 44100
OUT = os.path.expanduser("~/workspace/battle-royale/assets/sfx")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def save(name, x):
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{name}: {len(x)/SR:.2f}s")

def t(dur):
    return np.arange(int(SR * dur)) / SR

def noise(dur):
    return rng.standard_normal(int(SR * dur))

def lowpass(x, alpha):
    """One-pole lowpass; alpha small = darker."""
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc); y[i] = acc
    return y

def bandpass(x, lo=0.02, hi=0.2):
    # crude bandpass: lowpass minus stronger lowpass
    return lowpass(x, hi) - lowpass(x, lo)

def env_exp(n, tau):
    return np.exp(-np.arange(n) / (SR * tau))

def fade(x, ms=10):
    n = int(SR * ms / 1000)
    w = np.linspace(0, 1, n)
    x[:n] *= w; x[-n:] *= w[::-1]
    return x

def sine(f, dur, amp=1.0, f1=None):
    tt = t(dur)
    if f1 is None:
        ph = 2 * np.pi * f * tt
    else:  # linear chirp
        ph = 2 * np.pi * (f * tt + (f1 - f) * tt ** 2 / (2 * dur))
    return amp * np.sin(ph)

def saw(f, dur):
    tt = t(dur)
    return 2 * ((f * tt) % 1) - 1

# --- 1. water.wav — 3s loop, filtered noise with slow swell (loopable: crossfade ends) ---
n = noise(3.0)
w = lowpass(n, 0.08) * 0.9 + lowpass(n, 0.02) * 0.6
swell = 0.75 + 0.25 * np.sin(2 * np.pi * t(3.0) / 3.0)
w *= swell
# make loop seamless: crossfade last 0.3s with first 0.3s
m = int(0.3 * SR); w[:m] = w[:m] * np.linspace(0, 1, m) + w[-m:] * np.linspace(1, 0, m); w = w[:-m]
w = np.concatenate([w, w[:m]]) if False else w  # keep 3s, ends now match by construction
save("water.wav", fade(w, 5) * 0.8)

# --- 2. wind.wav — 3s loop, filtered noise swell ---
n = noise(3.0)
w = bandpass(n, 0.005, 0.06) * 1.4
swell = 0.6 + 0.4 * np.sin(2 * np.pi * t(3.0) / 3.0 + 0.5) ** 2
w *= swell
m = int(0.3 * SR); w[:m] = w[:m] * np.linspace(0, 1, m) + w[-m:] * np.linspace(1, 0, m)
save("wind.wav", fade(w, 5) * 0.8)

# --- 3. crash.wav — 1s, noise burst + low thump ---
x = noise(1.0) * env_exp(int(SR), 0.12) * 0.9
x += sine(70, 1.0, 0.9, f1=35) * env_exp(int(SR), 0.25)
save("crash.wav", fade(x, 5))

# --- 4. car_engine.wav — 2s loop, low sawtooth (55 Hz, integer cycles -> seamless) ---
tt = t(2.0)
eng = saw(55, 2.0) * 0.35 + saw(110, 2.0) * 0.18 + sine(55, 2.0, 0.3)
eng += lowpass(noise(2.0), 0.05) * 0.12
wob = 1 + 0.06 * np.sin(2 * np.pi * 2 * tt)
save("car_engine.wav", eng * wob * 0.8)

# --- 5. wheels_dust.wav — 1s soft noise ---
x = lowpass(noise(1.0), 0.06) * 0.7
x *= np.linspace(0.4, 1.0, int(SR))  # build up
save("wheels_dust.wav", fade(x, 20))

# --- 6. braking.wav — 0.8s descending squeal + noise ---
sq = sine(1900, 0.8, 0.35, f1=850) * env_exp(int(0.8 * SR), 0.3)
nz = lowpass(noise(0.8), 0.15) * env_exp(int(0.8 * SR), 0.2) * 0.5
save("braking.wav", fade(sq + nz, 10))

# --- gun helpers ---
def crack(dur, body_f, body_amp, noise_amp, tau):
    n_ = int(SR * dur)
    x = noise(dur) * env_exp(n_, tau) * noise_amp
    x += sine(body_f, dur, body_amp, f1=body_f * 0.5) * env_exp(n_, tau * 1.5)
    return fade(x, 3)

save("gun_rifle.wav", crack(0.25, 160, 0.9, 1.0, 0.03))       # sharp crack
save("gun_pistol.wav", crack(0.16, 200, 0.8, 0.9, 0.02))      # shorter crack
save("gun_shotgun.wav", crack(0.5, 90, 1.0, 0.9, 0.08))       # deep boom
# gun_smg: 3 rapid cracks in 0.4s
smg = np.zeros(int(0.4 * SR))
for i, start in enumerate([0.0, 0.13, 0.26]):
    c = crack(0.12, 180, 0.8, 0.9, 0.02)
    s = int(start * SR); smg[s:s + len(c)] += c
save("gun_smg.wav", smg)

# --- 11. door.wav — 0.7s creak (slow rising saw-ish sweep) + thunk ---
cr = sine(140, 0.7, 0.25, f1=320) * np.linspace(0.2, 1.0, int(0.7 * SR))
cr += lowpass(noise(0.7), 0.03) * 0.2
thunk = np.zeros(int(0.7 * SR)); s = int(0.55 * SR)
thunk[s:s + int(0.12 * SR)] = sine(80, 0.12, 0.9, f1=45) * env_exp(int(0.12 * SR), 0.04)
save("door.wav", fade(cr + thunk, 10))

# --- 12. footsteps_run.wav — 0.6s, 2 steps ---
x = np.zeros(int(0.6 * SR))
for start in (0.05, 0.35):
    s = int(start * SR); ln = int(0.12 * SR)
    step = sine(95, 0.12, 0.9, f1=50) * env_exp(ln, 0.035)
    step += lowpass(noise(0.12), 0.2) * env_exp(ln, 0.03) * 0.5
    x[s:s + ln] += step
save("footsteps_run.wav", fade(x, 5))

# --- 13. ui_click.wav — 0.08s blip ---
save("ui_click.wav", sine(880, 0.08, 0.6) * env_exp(int(0.08 * SR), 0.02))

# --- 14. game_start.wav — 1.5s rising jingle (C5 E5 G5 C6) ---
notes = [(523.25, 0.0, 0.3), (659.25, 0.3, 0.3), (783.99, 0.6, 0.3), (1046.5, 0.9, 0.6)]
x = np.zeros(int(1.5 * SR))
for f, start, dur in notes:
    s = int(start * SR); ln = int(dur * SR)
    x[s:s + ln] += (sine(f, dur, 0.5) + sine(f * 2, dur, 0.15)) * np.exp(-np.arange(ln) / (SR * 0.25))
save("game_start.wav", fade(x, 10))

# --- 15. parachute.wav — 2s wind rush swell ---
n = noise(2.0)
x = bandpass(n, 0.01, 0.12) * 1.2
x *= np.linspace(0.3, 1.0, int(2 * SR)) ** 1.5
save("parachute.wav", fade(x, 30))

# --- 16. zone_warning.wav — 1s, alarm beep x2 ---
x = np.zeros(int(1.0 * SR))
for start in (0.05, 0.55):
    s = int(start * SR); ln = int(0.35 * SR)
    beep = (sine(880, 0.35, 0.5) + sine(1174, 0.35, 0.2)) * np.hanning(ln)
    x[s:s + ln] += beep
save("zone_warning.wav", x)

# --- 17. explosion.wav — 1.5s noise boom + low sine drop ---
n_ = int(1.5 * SR)
x = noise(1.5) * env_exp(n_, 0.35) * 1.0
x += sine(120, 1.5, 1.0, f1=28) * env_exp(n_, 0.5)
x = lowpass(x, 0.25)
save("explosion.wav", fade(x, 5))

# --- 18. plane_engine.wav — 3s loop, low drone (70 Hz saw, integer cycles) ---
eng = saw(70, 3.0) * 0.3 + saw(140, 3.0) * 0.15 + sine(70, 3.0, 0.35)
eng += lowpass(noise(3.0), 0.04) * 0.2
save("plane_engine.wav", eng * 0.8)

# --- 19. teammate_ping.wav — 0.5s soft double beep ---
x = np.zeros(int(0.5 * SR))
for start in (0.02, 0.22):
    s = int(start * SR); ln = int(0.14 * SR)
    x[s:s + ln] += sine(1250, 0.14, 0.45) * np.hanning(ln)
save("teammate_ping.wav", x)

print("SFX DONE:", len(os.listdir(OUT)), "files")
