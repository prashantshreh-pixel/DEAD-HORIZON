"""
DEAD HORIZON — Reproducible Retro-Atmospheric Audio Generator
Synthesizes 14 crisp 16-bit WAV sound effects and 2 seamless ambient loops
directly into assets/audio/ using only Python standard library modules.
"""

import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 22050


def save_wav(rel_path: str, samples: list[float]) -> None:
    full = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with wave.open(full, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            frames.extend(struct.pack("<h", int(clamped * 32767.0)))
        wf.writeframes(bytes(frames))


def lowpass(samples: list[float], alpha: float) -> list[float]:
    out = []
    prev = 0.0
    for s in samples:
        prev = prev + alpha * (s - prev)
        out.append(prev)
    return out


def env_decay(i: int, n: int, power: float = 2.0) -> float:
    t = i / max(1, n - 1)
    attack = min(1.0, i / max(1.0, SR * 0.004))
    return attack * ((1.0 - t) ** power)


def build_sfx() -> None:
    rng = random.Random(1337)

    # 1. Footstep (soft crunch thud)
    n = int(SR * 0.09)
    s = [(rng.uniform(-1, 1) * 0.6 + math.sin(2 * math.pi * (95 - 40 * i / n) * i / SR) * 0.5) * env_decay(i, n, 2.8) for i in range(n)]
    save_wav("assets/audio/sfx/footstep.wav", lowpass(s, 0.25))

    # 2. Wood Chop (resonant timber crack)
    n = int(SR * 0.16)
    s = []
    for i in range(n):
        t = i / SR
        thud = math.sin(2 * math.pi * (175 * math.exp(-t * 14)) * t) * 0.75
        crack = rng.uniform(-1, 1) * math.exp(-t * 32) * 0.55
        s.append((thud + crack) * env_decay(i, n, 2.0))
    save_wav("assets/audio/sfx/wood_chop.wav", lowpass(s, 0.45))

    # 3. Rock Mine (metallic stone clink)
    n = int(SR * 0.18)
    s = []
    for i in range(n):
        t = i / SR
        ring = (math.sin(2 * math.pi * 1180 * t) * 0.45 + math.sin(2 * math.pi * 1790 * t) * 0.3) * math.exp(-t * 22)
        grit = rng.uniform(-1, 1) * math.exp(-t * 38) * 0.5
        s.append((ring + grit) * env_decay(i, n, 1.8))
    save_wav("assets/audio/sfx/rock_mine.wav", s)

    # 4. Melee Swing (airy whoosh)
    n = int(SR * 0.15)
    raw = [rng.uniform(-1, 1) * math.sin(math.pi * i / n) * 0.7 for i in range(n)]
    save_wav("assets/audio/sfx/melee_swing.wav", lowpass(raw, 0.22))

    # 5. Melee Hit (heavy impact)
    n = int(SR * 0.14)
    s = []
    for i in range(n):
        t = i / SR
        bass = math.sin(2 * math.pi * (130 * math.exp(-t * 18)) * t) * 0.85
        slap = rng.uniform(-1, 1) * math.exp(-t * 28) * 0.6
        s.append((bass + slap) * env_decay(i, n, 2.2))
    save_wav("assets/audio/sfx/melee_hit.wav", lowpass(s, 0.42))

    # 6. Player Hurt (low crunch)
    n = int(SR * 0.22)
    s = []
    for i in range(n):
        t = i / SR
        tone = math.sin(2 * math.pi * (160 - 95 * i / n) * t) * 0.7
        grit = rng.uniform(-1, 1) * 0.45
        s.append((tone + grit) * env_decay(i, n, 2.0))
    save_wav("assets/audio/sfx/player_hurt.wav", lowpass(s, 0.35))

    # 7. Zombie Alert (low eerie groan)
    n = int(SR * 0.42)
    s = []
    for i in range(n):
        t = i / SR
        f = 108.0 - 24.0 * (i / n) + 6.0 * math.sin(2 * math.pi * 7.0 * t)
        saw = (2.0 * ((f * t) % 1.0) - 1.0) * 0.45
        sub = math.sin(2 * math.pi * f * 0.5 * t) * 0.45
        rasp = rng.uniform(-1, 1) * 0.12
        env = math.sin(math.pi * (i / n)) ** 0.7
        s.append((saw + sub + rasp) * env * 0.75)
    save_wav("assets/audio/sfx/zombie_alert.wav", lowpass(s, 0.18))

    # 8. Zombie Die (collapse thump)
    n = int(SR * 0.30)
    s = []
    for i in range(n):
        t = i / SR
        groan = math.sin(2 * math.pi * (92 * math.exp(-t * 4.5)) * t) * 0.55
        thump = rng.uniform(-1, 1) * math.exp(-abs(t - 0.16) * 35) * 0.55
        s.append((groan + thump) * env_decay(i, n, 1.5))
    save_wav("assets/audio/sfx/zombie_die.wav", lowpass(s, 0.26))

    # 9. Door Toggle (wood creak + latch click)
    n = int(SR * 0.24)
    s = []
    for i in range(n):
        t = i / SR
        creak = math.sin(2 * math.pi * (240 + 75 * math.sin(t * 22)) * t) * 0.22 * math.sin(math.pi * i / n)
        latch = (rng.uniform(-1, 1) * 0.75 + math.sin(2 * math.pi * 420 * t) * 0.4) * math.exp(-abs(t - 0.19) * 80)
        s.append(creak + latch)
    save_wav("assets/audio/sfx/door_toggle.wav", lowpass(s, 0.48))

    # 10. Pickup Item (warm two-note muted chime)
    n = int(SR * 0.18)
    s = []
    for i in range(n):
        t = i / SR
        freq = 520.0 if t < 0.075 else 695.0
        s.append(math.sin(2 * math.pi * freq * t) * env_decay(i, n, 1.6) * 0.45)
    save_wav("assets/audio/sfx/pickup_item.wav", s)

    # 11. Craft Done (metallic tap + warm resolve)
    n = int(SR * 0.28)
    s = []
    for i in range(n):
        t = i / SR
        tap = math.sin(2 * math.pi * 880 * t) * math.exp(-t * 25) * 0.4
        resolve = math.sin(2 * math.pi * 587 * t) * math.exp(-max(0.0, t - 0.08) * 14) * (0.42 if t >= 0.08 else 0.0)
        s.append(tap + resolve)
    save_wav("assets/audio/sfx/craft_done.wav", s)

    # 12. Build Place (solid timber thump)
    n = int(SR * 0.22)
    s = []
    for i in range(n):
        t = i / SR
        thud = math.sin(2 * math.pi * (115 * math.exp(-t * 10)) * t) * 0.8
        snap = rng.uniform(-1, 1) * math.exp(-t * 30) * 0.45
        s.append((thud + snap) * env_decay(i, n, 1.9))
    save_wav("assets/audio/sfx/build_place.wav", lowpass(s, 0.35))

    # 13. Flashlight Click (crisp tactile switch)
    n = int(SR * 0.055)
    s = []
    for i in range(n):
        t = i / SR
        p1 = math.exp(-t * 140) * 0.75
        p2 = math.exp(-abs(t - 0.022) * 180) * 0.55
        s.append((rng.uniform(-1, 1) * 0.6 + math.sin(2 * math.pi * 2400 * t) * 0.4) * (p1 + p2))
    save_wav("assets/audio/sfx/flashlight_click.wav", s)

    # 14. UI Click (subtle dark slate tick)
    n = int(SR * 0.04)
    s = [(math.sin(2 * math.pi * 660 * (i / SR)) * 0.38 + rng.uniform(-1, 1) * 0.12) * env_decay(i, n, 3.0) for i in range(n)]
    save_wav("assets/audio/sfx/ui_click.wav", s)

    # 15. Gunshot (sharp loud crack + low boom echo)
    n = int(SR * 0.34)
    s = []
    for i in range(n):
        t = i / SR
        crack = rng.uniform(-1, 1) * math.exp(-t * 28) * 0.95
        boom = math.sin(2 * math.pi * (140 * math.exp(-t * 14)) * t) * math.exp(-t * 10) * 0.75
        tail = rng.uniform(-1, 1) * math.exp(-t * 7.5) * 0.25
        s.append((crack + boom + tail) * env_decay(i, n, 1.3))
    save_wav("assets/audio/sfx/gunshot.wav", lowpass(s, 0.65))

    # 16. Crossbow Twang (crisp plucked string)
    n = int(SR * 0.24)
    s = [0.55 * math.exp(-t * 14.0) * (math.sin(2 * math.pi * (240 + 95 * math.exp(-t * 18)) * t) + 0.32 * math.sin(2 * math.pi * 520 * t)) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/crossbow_twang.wav", s)

    # 17. Pump Shotgun Blast (massive low boom + wide scatter crack)
    n = int(SR * 0.42)
    s = [0.95 * math.exp(-t * 9.5) * (0.72 * rng.uniform(-1, 1) + 0.62 * math.sin(2 * math.pi * (115 * math.exp(-t * 11) + 42) * t)) * env_decay(i, n, 1.1) for i, t in ((i, i / SR) for i in range(n))]
    save_wav("assets/audio/sfx/shotgun_blast.wav", lowpass(s, 0.58))

    # 18. Spike Trap Snap
    n = int(SR * 0.18)
    s = [0.72 * math.exp(-t * 22.0) * (0.65 * rng.uniform(-1, 1) + 0.45 * math.sin(2 * math.pi * 680 * t)) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/trap_snap.wav", s)

    # 19. Campfire Cook Sizzle
    n = int(SR * 0.45)
    s = [0.32 * math.sin(math.pi * (t / 0.45)) * rng.uniform(-1, 1) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/cook_sizzle.wav", lowpass(s, 0.45))

    # 20. Radio Static & Tuning Chirp
    n = int(SR * 0.55)
    s = [0.36 * math.sin(math.pi * (t / 0.55)) * (0.65 * rng.uniform(-1, 1) + 0.35 * math.sin(2 * math.pi * (880 + 340 * math.sin(t * 16)) * t)) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/radio_static.wav", lowpass(s, 0.52))

    # 21. Barter Trade Chime
    n = int(SR * 0.28)
    s = [0.46 * math.exp(-t * 10.0) * math.sin(2 * math.pi * (880 if t < 0.09 else 1174) * t) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/trade_coin.wav", s)

    # 22. Blood Moon Horde Horn (ominous deep brass drone)
    n = int(SR * 1.4)
    s = [0.64 * math.sin(math.pi * (t / 1.4)) * (0.65 * math.sin(2 * math.pi * 92 * t) + 0.35 * math.sin(2 * math.pi * 138 * t) + 0.18 * math.sin(2 * math.pi * 184 * t)) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/horde_horn.wav", lowpass(s, 0.30))

    # 23. Crowbar / Lock Breach Clang
    n = int(SR * 0.26)
    s = [0.76 * math.exp(-t * 15.0) * (0.55 * math.sin(2 * math.pi * 420 * t) + 0.45 * rng.uniform(-1, 1)) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/lock_breach.wav", s)

    # 24. Noise Flare Ignition Hiss
    n = int(SR * 0.50)
    s = [0.44 * math.exp(-t * 3.5) * (0.75 * rng.uniform(-1, 1) + 0.25 * math.sin(2 * math.pi * 1400 * t)) for t in (i / SR for i in range(n))]
    save_wav("assets/audio/sfx/flare_hiss.wav", lowpass(s, 0.60))




def build_ambience() -> None:
    rng = random.Random(2026)
    dur = 6.0
    n = int(SR * dur)

    # Seamless desolate daytime wind loop
    raw = [rng.uniform(-1, 1) for _ in range(n)]
    wind = lowpass(lowpass(raw, 0.035), 0.035)
    # Crossfade ends for seamless loop + gentle breeze swell
    day_out = []
    for i in range(n):
        t = i / SR
        swell = 0.55 + 0.35 * math.sin(2 * math.pi * t / dur)
        day_out.append(wind[i] * swell * 0.42)
    fade = int(SR * 0.3)
    for i in range(fade):
        w = i / fade
        day_out[i] = day_out[i] * w + day_out[n - fade + i] * (1.0 - w)
    save_wav("assets/audio/ambience/day_wind.wav", day_out)

    # Seamless eerie night ambience (low wind + distant rhythmic crickets)
    raw2 = [rng.uniform(-1, 1) for _ in range(n)]
    nwind = lowpass(lowpass(raw2, 0.025), 0.025)
    night_out = []
    for i in range(n):
        t = i / SR
        base = nwind[i] * (0.45 + 0.25 * math.cos(2 * math.pi * t / dur)) * 0.48
        # Soft distant cricket pulse bursts
        cycle = t % 1.5
        chirp = 0.0
        if 0.2 < cycle < 0.36:
            pulse = math.sin(2 * math.pi * 24.0 * (cycle - 0.2))
            if pulse > 0.0:
                chirp = math.sin(2 * math.pi * 3850.0 * t) * pulse * 0.055
        night_out.append(base + chirp)
    for i in range(fade):
        w = i / fade
        night_out[i] = night_out[i] * w + night_out[n - fade + i] * (1.0 - w)
    save_wav("assets/audio/ambience/night_ambience.wav", night_out)

    # Seamless rain/storm ambience loop
    raw3 = [rng.uniform(-1, 1) for _ in range(n)]
    rain = lowpass(raw3, 0.28)
    rain_out = [rain[i] * (0.28 + 0.06 * math.sin(2 * math.pi * (i / SR) / dur)) for i in range(n)]
    for i in range(fade):
        w = i / fade
        rain_out[i] = rain_out[i] * w + rain_out[n - fade + i] * (1.0 - w)
    save_wav("assets/audio/ambience/rain_loop.wav", rain_out)



def main() -> None:
    build_sfx()
    build_ambience()
    print("Generated 27 retro-atmospheric WAV audio files (24 SFX + 3 seamless ambience loops).")


if __name__ == "__main__":
    main()
