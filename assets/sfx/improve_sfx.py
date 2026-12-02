#!/usr/bin/env python3
"""Phase-2 SFX improvement pass — Desert Storm (Battle Royale).

Re-synthesises the WEAK primary WAVs from phase 1 (thin 22.05 kHz
single-noise-burst gunshots, 0.07-0.09 s footsteps, flat explosion)
at 44.1 kHz mono 16-bit with layered bodies, and adds the three
sounds that had no event at all: plane_jump, bomb, water ambience
(water.wav already existed — it is now wired as `water_ambience`).

Everything here is ORIGINAL synthesis: numpy + scipy filtering of
white noise + oscillators. No recorded audio, no copyrighted audio,
no audio from any commercial game. NPC voice callouts (npc_*.wav)
are NOT touched by this script.

Run:  python3 improve_sfx.py   (writes *.wav next to this script)
"""
import numpy as np
import wave, os
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(20261202)


def save(name, x):
    x = np.asarray(x, dtype=float)
    peak = float(np.max(np.abs(x))) if len(x) else 0.0
    if peak > 0.95:
        x = x * (0.95 / peak)
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{name}: {len(x) / SR:.2f}s  44.1kHz")


def t(dur):
    return np.arange(int(SR * dur)) / SR


def noise(dur):
    return rng.standard_normal(int(SR * dur))


def lp(x, cutoff, order=2):
    sos = butter(order, cutoff, btype="low", fs=SR, output="sos")
    return sosfilt(sos, x)


def bp(x, lo, hi, order=2):
    sos = butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return sosfilt(sos, x)


def hp(x, cutoff, order=2):
    sos = butter(order, cutoff, btype="high", fs=SR, output="sos")
    return sosfilt(sos, x)


def exp_env(n, tau):
    return np.exp(-np.arange(n) / (SR * tau))


def sine(f, dur, amp=1.0, f1=None):
    tt = t(dur)
    if f1 is None:
        ph = 2 * np.pi * f * tt
    else:
        ph = 2 * np.pi * (f * tt + (f1 - f) * tt ** 2 / (2 * dur))
    return amp * np.sin(ph)


def fade(x, ms_in=5, ms_out=10):
    x = x.copy()
    n_in = int(SR * ms_in / 1000)
    n_out = int(SR * ms_out / 1000)
    x[:n_in] *= np.linspace(0, 1, n_in)
    x[-n_out:] *= np.linspace(1, 0, n_out)
    return x


def saw(f, dur):
    tt = t(dur)
    return 2 * ((f * tt) % 1) - 1


# ---------------------------------------------------------------- gunshots
# Layered: (1) sharp high crack, (2) mid body thump, (3) low boom,
# (4) short noise tail so the shot has weight instead of a bare click.
def gunshot(dur, body_f, body_amp, crack_amp, tau, boom_f=70, boom_amp=0.5):
    n_ = int(SR * dur)
    crack = hp(noise(dur), 1500) * exp_env(n_, tau) * crack_amp
    body = sine(body_f, dur, body_amp, f1=body_f * 0.45) * exp_env(n_, tau * 2.2)
    boom = sine(boom_f, dur, boom_amp, f1=boom_f * 0.6) * exp_env(n_, tau * 3.0)
    tail = lp(noise(dur), 900) * exp_env(n_, tau * 4.0) * 0.35
    return fade(crack + body + boom + tail, 2, 15)


save("gunshot_rifle.wav", gunshot(0.30, 170, 0.9, 1.0, 0.030))
save("gunshot_pistol.wav", gunshot(0.20, 210, 0.8, 0.9, 0.020, boom_f=90, boom_amp=0.35))
save("gunshot_shotgun.wav", gunshot(0.55, 95, 1.0, 0.9, 0.075, boom_f=55, boom_amp=0.9))
smg = np.zeros(int(0.40 * SR))
for start in (0.0, 0.13, 0.26):
    c = gunshot(0.13, 185, 0.8, 0.9, 0.020, boom_f=85, boom_amp=0.3)
    s = int(start * SR)
    smg[s:s + len(c)] += c
save("gunshot_smg.wav", smg)

# ---------------------------------------------------------------- explosion
# Layered: initial crack + deep 120->28 Hz boom + 45 Hz sub + long
# low rumble + sparse debris crackle in the tail.
n_ = int(2.0 * SR)
x = hp(noise(2.0), 800) * exp_env(n_, 0.06) * 1.0
x += sine(120, 2.0, 1.0, f1=28) * exp_env(n_, 0.45)
x += sine(48, 2.0, 0.7, f1=30) * exp_env(n_, 0.8)
x += lp(noise(2.0), 220) * exp_env(n_, 0.55) * 0.9
crackle = (np.abs(rng.standard_normal(n_)) > 3.2) * rng.standard_normal(n_)
x += lp(crackle, 2500) * np.exp(-np.arange(n_) / (SR * 0.9)) * 0.25
save("explosion.wav", fade(x, 3, 60))

# ---------------------------------------------------------------- bomb
# Distinct from explosion: slower fuse hiss, then a deeper, longer
# boom with a delayed secondary thump (0.35 s) — a dropped bomb,
# not a grenade pop.
n_ = int(2.2 * SR)
x = np.zeros(n_)
hiss = bp(noise(0.5), 4000, 8000) * 0.12 * np.linspace(0.2, 1.0, int(0.5 * SR))
x[:len(hiss)] += hiss
boom = sine(95, 2.2, 1.0, f1=24) * exp_env(n_, 0.6)
x += boom
x += lp(noise(2.2), 160) * exp_env(n_, 0.7) * 0.9
s2 = int(0.35 * SR)
ln = int(0.5 * SR)
x[s2:s2 + ln] += sine(60, 0.5, 0.8, f1=30) * exp_env(ln, 0.15)
save("bomb.wav", fade(x, 5, 80))

# ---------------------------------------------------------------- footsteps
def step(dur, amp, thump_f=95):
    n_ = int(SR * dur)
    s = sine(thump_f, dur, amp, f1=48) * exp_env(n_, 0.035)
    s += lp(noise(dur), 500) * exp_env(n_, 0.030) * amp * 0.5
    return s


walk = np.zeros(int(0.45 * SR))
for start in (0.03, 0.26):
    s = int(start * SR)
    st = step(0.13, 0.8)
    walk[s:s + len(st)] += st
save("footstep_walk.wav", fade(walk, 3, 10))

run = np.zeros(int(0.50 * SR))
for start in (0.03, 0.27):
    s = int(start * SR)
    st = step(0.11, 1.0, thump_f=110)
    run[s:s + len(st)] += st
save("footstep_run.wav", fade(run, 3, 10))

# ---------------------------------------------------------------- reload
# Three mechanical stages: mag out (click), mag in (clack), rack (snap).
x = np.zeros(int(0.7 * SR))


def click(at, dur, amp, lp_cut=3500):
    n_ = int(SR * dur)
    s = int(at * SR)
    c = lp(noise(dur), lp_cut) * exp_env(n_, 0.012) * amp
    c += sine(2200, dur, amp * 0.25) * exp_env(n_, 0.010)
    x[s:s + n_] += c


click(0.02, 0.07, 0.8)
click(0.28, 0.08, 1.0)
click(0.52, 0.09, 0.9, lp_cut=5000)
save("reload.wav", fade(x, 3, 15))

# ---------------------------------------------------------------- pickup
x = np.zeros(int(0.25 * SR))
for f, start, dur, amp in ((660, 0.0, 0.09, 0.45), (990, 0.09, 0.14, 0.4)):
    s = int(start * SR)
    ln = int(dur * SR)
    x[s:s + ln] += (sine(f, dur, amp) + sine(f * 2, dur, amp * 0.3)) * np.exp(
        -np.arange(ln) / (SR * 0.05))
save("pickup.wav", fade(x, 3, 15))

# ---------------------------------------------------------------- plane jump
# Freefall whoosh: rising bandpassed wind + falling whistle tone.
n_ = int(1.2 * SR)
x = bp(noise(1.2), 300, 1400) * np.linspace(0.2, 1.0, n_) ** 1.5 * 0.9
x += sine(950, 1.2, 0.12, f1=520) * np.linspace(0.0, 1.0, n_)
x += lp(noise(1.2), 300) * 0.3
save("plane_jump.wav", fade(x, 40, 60))

# ---------------------------------------------------------------- splash / dust
n_ = int(0.8 * SR)
x = bp(noise(0.8), 800, 4500) * exp_env(n_, 0.14) * 0.9
x += lp(noise(0.8), 400) * exp_env(n_, 0.25) * 0.5
drops = (np.abs(rng.standard_normal(n_)) > 3.4) * rng.standard_normal(n_)
x += bp(drops, 1500, 5000) * np.exp(-np.arange(n_) / (SR * 0.5)) * 0.2
save("water_splash.wav", fade(x, 3, 40))

n_ = int(0.5 * SR)
x = sine(85, 0.5, 0.7, f1=45) * exp_env(n_, 0.09)
x += lp(noise(0.5), 350) * exp_env(n_, 0.12) * 0.7
save("landing_dust.wav", fade(x, 3, 30))

# ---------------------------------------------------------------- loops @44.1k
# Seamless by construction: integer cycles for tonal loops, and a
# 0.3 s end->start crossfade for noise loops.


def loop_noise(dur, lo, hi, gain, seed=1):
    r = np.random.default_rng(seed)
    n_ = int(SR * dur)
    raw = r.standard_normal(n_)
    y = bp(raw, lo, hi) * gain
    m = int(0.3 * SR)
    y[-m:] = y[-m:] * np.linspace(1, 0, m) + y[:m] * np.linspace(0, 1, m)
    return y


save("wind_loop.wav", loop_noise(3.0, 100, 900, 1.1, seed=32) *
     (0.7 + 0.3 * np.sin(2 * np.pi * t(3.0) / 3.0)))
tt = t(2.0)
eng = saw(55, 2.0) * 0.35 + saw(110, 2.0) * 0.18 + sine(55, 2.0, 0.3)
eng += lp(noise(2.0), 300) * 0.12
save("car_engine_loop.wav", eng * (1 + 0.06 * np.sin(2 * np.pi * 2 * tt)) * 0.8)
tt = t(3.0)
eng = saw(70, 3.0) * 0.3 + saw(140, 3.0) * 0.15 + sine(70, 3.0, 0.35)
eng += lp(noise(3.0), 250) * 0.2
save("plane_engine_loop.wav", eng * 0.8)
save("wheel_roll.wav", loop_noise(1.5, 150, 1200, 0.55, seed=33))

# ---------------------------------------------------------------- one-shots upgraded to 44.1k
n_ = int(0.7 * SR)
sq = sine(1900, 0.7, 0.30, f1=850) * exp_env(n_, 0.30)
sq += sine(2650, 0.7, 0.12, f1=1400) * exp_env(n_, 0.25)
sq += lp(noise(0.7), 1200) * exp_env(n_, 0.20) * 0.4
save("brake_screech.wav", fade(sq, 10, 30))

n_ = int(0.8 * SR)
x = bp(noise(0.8), 400, 2500) * np.sin(np.pi * np.arange(n_) / n_) ** 1.5 * 0.9
save("speed_whoosh.wav", fade(x, 20, 40))

n_ = int(1.0 * SR)
x = bp(noise(1.0), 200, 1500) * np.linspace(0.15, 1.0, n_) ** 1.5 * 0.9
x += lp(noise(1.0), 250) * 0.25
save("parachute_open.wav", fade(x, 30, 40))

n_ = int(0.7 * SR)
cr = sine(140, 0.7, 0.25, f1=320) * np.linspace(0.2, 1.0, n_)
cr += lp(noise(0.7), 250) * 0.2
s = int(0.55 * SR)
ln = int(0.12 * SR)
cr[s:s + ln] += sine(80, 0.12, 0.9, f1=45) * exp_env(ln, 0.04)
save("door_open.wav", fade(cr, 10, 20))

n_ = int(1.0 * SR)
x = bp(noise(1.0), 300, 2000) * np.linspace(0.2, 1.0, n_) * 0.9
x += sine(240, 1.0, 0.25, f1=70) * exp_env(n_, 0.25)
save("rocket_launch.wav", fade(x, 20, 40))

x = np.zeros(int(0.6 * SR))
for f, start, dur, amp in ((587, 0.0, 0.18, 0.4), (880, 0.22, 0.3, 0.4)):
    s = int(start * SR)
    ln = int(dur * SR)
    x[s:s + ln] += (sine(f, dur, amp) + sine(f * 2, dur, amp * 0.25)) * np.exp(
        -np.arange(ln) / (SR * 0.18))
save("teammate_join.wav", fade(x, 5, 30))

print("IMPROVE DONE — all files original synthesis, 44.1 kHz mono 16-bit.")
