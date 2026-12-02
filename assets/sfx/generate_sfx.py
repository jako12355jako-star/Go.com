"""Generate the phase-1 SFX library as PROCEDURAL PLACEHOLDER WAVs.

Synthesised here with pure Python (wave + math + random): filtered
noise bursts, sine sweeps and tones. No recorded audio, no
copyrighted material. A later assets pass may replace any file with
a real generated/recorded WAV of the same name — the game loads by
filename, so no code change is needed.

Run:  python3 generate_sfx.py   (writes *.wav next to this script)
"""
import math
import random
import struct
import wave
from pathlib import Path

SR = 22050
OUT = Path(__file__).parent


def write_wav(name, samples):
    path = OUT / name
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples)
        w.writeframes(frames)
    print("wrote", name, len(samples), "samples")


def noise_burst(duration, decay=4.0, lowpass=0.35, gain=0.9, seed=1):
    rng = random.Random(seed)
    n = int(SR * duration)
    out, prev = [], 0.0
    for i in range(n):
        t = i / n
        x = rng.uniform(-1, 1)
        prev = prev * (1 - lowpass) + x * lowpass
        out.append(prev * math.exp(-decay * t) * gain)
    return out


def tone(freq, duration, gain=0.6, slide_to=None, decay=3.0):
    n = int(SR * duration)
    out = []
    for i in range(n):
        t = i / n
        f = freq if slide_to is None else freq + (slide_to - freq) * t
        out.append(math.sin(2 * math.pi * f * i / SR) * math.exp(-decay * t) * gain)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for tr in tracks:
        for i, s in enumerate(tr):
            out[i] += s
    return [max(-1.0, min(1.0, s)) for s in out]


def loopable_noise(duration, seed=7, lowpass=0.2, gain=0.5):
    """Noise that loops cleanly: crossfade the end into the start."""
    rng = random.Random(seed)
    n = int(SR * duration)
    raw = []
    prev = 0.0
    for _ in range(n):
        x = rng.uniform(-1, 1)
        prev = prev * (1 - lowpass) + x * lowpass
        raw.append(prev * gain)
    fade = int(SR * 0.2)
    for i in range(fade):
        a = i / fade
        raw[i] = raw[i] * a + raw[-fade + i] * (1 - a) if False else raw[i]
    # Simple loop fix: blend last `fade` samples toward the first ones.
    out = raw[:]
    for i in range(fade):
        a = i / fade
        out[n - fade + i] = raw[n - fade + i] * (1 - a) + raw[i] * a
    return out


def engine_loop(duration=2.0, base=55.0):
    n = int(SR * duration)
    out = []
    for i in range(n):
        t = i / SR
        s = (math.sin(2 * math.pi * base * t) * 0.5
             + math.sin(2 * math.pi * base * 2 * t) * 0.25
             + math.sin(2 * math.pi * base * 3.7 * t) * 0.12)
        out.append(s * 0.5)
    # Crossfade loop seam.
    fade = int(SR * 0.1)
    for i in range(fade):
        a = i / fade
        out[n - fade + i] = out[n - fade + i] * (1 - a) + out[i] * a
    return out


# --- Gunshots: different crack / boom per weapon ---
write_wav("gunshot_rifle.wav", noise_burst(0.18, decay=14, lowpass=0.5, gain=1.0, seed=11))
write_wav("gunshot_pistol.wav", noise_burst(0.12, decay=18, lowpass=0.6, gain=0.8, seed=12))
write_wav("gunshot_shotgun.wav", mix(noise_burst(0.35, decay=7, lowpass=0.3, gain=1.0, seed=13),
                                      tone(90, 0.25, gain=0.5, slide_to=45)))
write_wav("gunshot_smg.wav", noise_burst(0.09, decay=22, lowpass=0.65, gain=0.7, seed=14))
write_wav("rocket_launch.wav", mix(noise_burst(0.8, decay=2.5, lowpass=0.25, gain=0.9, seed=15),
                                   tone(180, 0.8, gain=0.3, slide_to=60)))
# --- Explosions / crashes ---
write_wav("explosion.wav", mix(noise_burst(0.9, decay=3.5, lowpass=0.18, gain=1.0, seed=21),
                               tone(60, 0.7, gain=0.7, slide_to=30)))
write_wav("crash.wav", mix(noise_burst(0.5, decay=5, lowpass=0.3, gain=1.0, seed=22),
                           tone(120, 0.3, gain=0.4, slide_to=50)))
# --- Water / wind / air ---
write_wav("water_splash.wav", noise_burst(0.45, decay=5, lowpass=0.55, gain=0.8, seed=31))
write_wav("wind_loop.wav", loopable_noise(2.0, seed=32, lowpass=0.12, gain=0.45))
# --- Vehicles ---
write_wav("car_engine_loop.wav", engine_loop(2.0, base=55.0))
write_wav("plane_engine_loop.wav", engine_loop(2.0, base=82.0))
write_wav("wheel_roll.wav", loopable_noise(1.0, seed=33, lowpass=0.3, gain=0.25))
write_wav("brake_screech.wav", mix(tone(1400, 0.5, gain=0.25, slide_to=900, decay=1.5),
                                   noise_burst(0.5, decay=2, lowpass=0.7, gain=0.2, seed=34)))
write_wav("speed_whoosh.wav", noise_burst(0.6, decay=1.2, lowpass=0.4, gain=0.6, seed=35))
write_wav("landing_dust.wav", noise_burst(0.3, decay=6, lowpass=0.2, gain=0.6, seed=36))
# --- Movement / doors / pickups ---
write_wav("footstep_walk.wav", noise_burst(0.09, decay=25, lowpass=0.25, gain=0.5, seed=41))
write_wav("footstep_run.wav", noise_burst(0.07, decay=28, lowpass=0.3, gain=0.7, seed=42))
write_wav("door_open.wav", mix(tone(300, 0.35, gain=0.2, slide_to=180, decay=1.0),
                               noise_burst(0.2, decay=8, lowpass=0.4, gain=0.3, seed=43)))
write_wav("pickup.wav", mix(tone(660, 0.09, gain=0.4, decay=2.0), tone(990, 0.12, gain=0.35, decay=2.0)))
write_wav("reload.wav", mix(noise_burst(0.06, decay=30, lowpass=0.6, gain=0.6, seed=44),
                            [0.0] * 3000 + noise_burst(0.06, decay=30, lowpass=0.6, gain=0.6, seed=45)))
# --- UI / game flow ---
write_wav("ui_click.wav", tone(880, 0.07, gain=0.5, decay=12.0))
write_wav("game_start.wav", mix(tone(523, 0.5, gain=0.4, decay=1.5),
                                [0.0] * 5000 + tone(659, 0.5, gain=0.4, decay=1.5),
                                [0.0] * 10000 + tone(784, 0.7, gain=0.45, decay=1.2)))
write_wav("parachute_open.wav", noise_burst(0.5, decay=3, lowpass=0.35, gain=0.8, seed=51))
write_wav("zone_warning.wav", mix(tone(440, 0.25, gain=0.45, decay=1.0),
                                  [0.0] * 6000 + tone(440, 0.25, gain=0.45, decay=1.0),
                                  [0.0] * 12000 + tone(440, 0.25, gain=0.45, decay=1.0)))
write_wav("teammate_join.wav", mix(tone(587, 0.15, gain=0.4, decay=2.0),
                                   [0.0] * 3500 + tone(880, 0.25, gain=0.4, decay=2.0)))
print("done — all files are procedural placeholders, replaceable by real WAVs of the same name.")
