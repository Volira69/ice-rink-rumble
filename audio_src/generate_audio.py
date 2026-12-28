"""Synthesize every sound effect and the looping music track for the game.

Run from the project root:
    python audio_src/generate_audio.py

Only the Python standard library is used. Output: 22.05 kHz, 16-bit mono WAVs
in assets/audio/. The music loop is mixed into a circular buffer, so its tail
wraps seamlessly into the start.
"""
import array
import math
import os
import random
import wave

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
os.makedirs(OUT, exist_ok=True)
random.seed(20261226)
TAU = math.tau


def write_wav(name, samples):
    # normalise softly, then write 16-bit mono PCM
    peak = max(1e-9, max(abs(s) for s in samples))
    scale = 0.92 / peak if peak > 0.92 else 1.0
    data = array.array('h', (int(max(-1.0, min(1.0, s * scale)) * 32767) for s in samples))
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("WROTE %s (%.1f KB, %.2fs)" % (path, os.path.getsize(path) / 1024.0, len(samples) / SR))


def tri(phase):
    return 2.0 / math.pi * math.asin(math.sin(phase))


def sq(phase, duty=0.5):
    return 1.0 if (phase / TAU) % 1.0 < duty else -1.0


def saw(phase):
    return 2.0 * ((phase / TAU) % 1.0) - 1.0


def sweep(duration, f0, f1, wave_fn, amp=0.5, attack=0.005, decay=8.0, curve=1.0, vibrato=0.0, vib_hz=28.0):
    n = int(duration * SR)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR
        frac = t / duration
        f = f0 * (f1 / f0) ** (frac ** curve) if f1 > 0 else f0
        if vibrato:
            f *= 1.0 + vibrato * math.sin(TAU * vib_hz * t)
        phase += TAU * f / SR
        env = min(1.0, t / attack) * math.exp(-decay * frac) * (1.0 - frac) ** 0.35
        out[i] = wave_fn(phase) * amp * env
    return out


def mix_into(dst, src, start=0, gain=1.0, wrap=False):
    n = len(dst)
    for i, s in enumerate(src):
        j = start + i
        if wrap:
            dst[j % n] += s * gain
        elif 0 <= j < n:
            dst[j] += s * gain


def noise_burst(duration, amp=0.4, decay=30.0, highpass=0.75, attack=0.002):
    n = int(duration * SR)
    out = [0.0] * n
    prev = 0.0
    for i in range(n):
        t = i / SR
        white = random.uniform(-1.0, 1.0)
        hp = white - prev * highpass
        prev = white
        env = min(1.0, t / attack) * math.exp(-decay * t)
        out[i] = hp * amp * env
    return out


def silence(duration):
    return [0.0] * int(duration * SR)


def make_sfx():
    # --- Fish Launcher shot: a bubbly downward "p-thoo"
    n = int(0.17 * SR)
    out = [0.0] * n
    mix_into(out, sweep(0.17, 1250.0, 420.0, tri, amp=0.55, decay=8.0, vibrato=0.025, vib_hz=40.0))
    mix_into(out, sweep(0.12, 620.0, 260.0, lambda p: sq(p, 0.35), amp=0.14, decay=14.0))
    mix_into(out, noise_burst(0.06, amp=0.18, decay=55.0, highpass=0.3), 0)
    write_wav("shoot", out)

    # --- projectile hit: short crisp knock
    out = silence(0.10)
    mix_into(out, sweep(0.10, 250.0, 110.0, lambda p: sq(p, 0.5), amp=0.35, decay=16.0))
    mix_into(out, noise_burst(0.08, amp=0.4, decay=48.0, highpass=0.72))
    write_wav("hit", out)

    # --- enemy defeated: pop + falling squeak
    out = silence(0.22)
    mix_into(out, sweep(0.20, 540.0, 120.0, tri, amp=0.5, decay=7.0, curve=0.7))
    mix_into(out, sweep(0.14, 900.0, 300.0, lambda p: sq(p, 0.3), amp=0.13, decay=13.0))
    mix_into(out, noise_burst(0.08, amp=0.25, decay=40.0, highpass=0.5))
    write_wav("enemy_die", out)

    # --- XP pickup: bright ice chime
    out = silence(0.10)
    mix_into(out, sweep(0.10, 1280.0, 1900.0, lambda p: 0.7 * tri(p) + 0.3 * math.sin(p), amp=0.48, decay=7.0, attack=0.003))
    mix_into(out, sweep(0.08, 2560.0, 3200.0, math.sin, amp=0.15, decay=12.0))
    write_wav("xp", out)

    # --- player hurt: low growl + noise
    out = silence(0.27)
    mix_into(out, sweep(0.26, 230.0, 72.0, lambda p: 0.55 * saw(p) + 0.45 * sq(p, 0.42), amp=0.5, decay=5.5))
    mix_into(out, noise_burst(0.14, amp=0.32, decay=26.0, highpass=0.25))
    write_wav("hurt", out)

    # --- level up: sparkling major arpeggio
    out = silence(0.86)
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.51]
    for i, f in enumerate(notes):
        start = int(i * 0.085 * SR)
        tone = sweep(0.38, f, f * 1.003, lambda p: 0.65 * tri(p) + 0.35 * sq(p, 0.3), amp=0.32, decay=6.5, attack=0.004)
        mix_into(out, tone, start)
        mix_into(out, tone, start + int(0.14 * SR), gain=0.22)
    shimmer = noise_burst(0.5, amp=0.10, decay=8.0, highpass=0.9)
    mix_into(out, shimmer, int(0.18 * SR))
    write_wav("level_up", out)

    # --- phase two alarm: klaxon with a deep impact
    out = silence(1.25)
    for i, start in enumerate((0.0, 0.32, 0.64, 0.96)):
        f0 = 392.0 if i % 2 == 0 else 311.0
        tone = sweep(0.30, f0, f0 * 0.94, lambda p: 0.6 * saw(p) + 0.4 * sq(p, 0.5), amp=0.40, decay=3.0, attack=0.01)
        mix_into(out, tone, int(start * SR))
        mix_into(out, sweep(0.24, f0 * 2, f0 * 1.85, tri, amp=0.13, decay=5.0, attack=0.01), int(start * SR))
    boom = sweep(0.8, 105.0, 42.0, math.sin, amp=0.55, decay=5.0, attack=0.004)
    mix_into(out, boom, 0)
    mix_into(out, noise_burst(0.35, amp=0.22, decay=11.0, highpass=0.3), 0)
    write_wav("phase_two", out)

    # --- game over: slow descending minor phrase
    out = silence(1.45)
    phrase = [(440.0, 0.0, 0.42), (349.23, 0.26, 0.42), (293.66, 0.52, 0.42), (220.0, 0.78, 0.65)]
    for f, start, dur in phrase:
        tone = sweep(dur, f, f * 0.994, lambda p: 0.6 * tri(p) + 0.4 * math.sin(p), amp=0.40, decay=3.8, attack=0.015)
        mix_into(out, tone, int(start * SR))
        pad = sweep(dur, f * 0.5, f * 0.5, math.sin, amp=0.16, decay=2.6, attack=0.03)
        mix_into(out, pad, int(start * SR))
    low = sweep(1.3, 65.0, 55.0, math.sin, amp=0.30, decay=2.0, attack=0.05)
    mix_into(out, low, int(0.1 * SR))
    write_wav("game_over", out)

    # --- UI blips
    write_wav("ui_click", sweep(0.075, 880.0, 990.0, tri, amp=0.38, decay=12.0, attack=0.002))
    out = silence(0.20)
    mix_into(out, sweep(0.09, 660.0, 664.0, tri, amp=0.36, decay=10.0, attack=0.003), 0)
    mix_into(out, sweep(0.13, 990.0, 994.0, tri, amp=0.36, decay=9.0, attack=0.003), int(0.075 * SR))
    write_wav("ui_confirm", out)

    # --- spawn puff (reserved)
    write_wav("spawn", noise_burst(0.16, amp=0.28, decay=18.0, highpass=0.2))


def midi(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def make_music():
    """16-second dance loop in A minor at 120 BPM, 8 bars of 4/4."""
    bpm = 120.0
    beat = 60.0 / bpm
    bars = 8
    bar_len = 4 * beat
    total = bars * bar_len
    n = int(total * SR)
    buf = [0.0] * n

    # Am, F, C, G, Am, F, C, G (midi chord voicings around middle C)
    chords = [
        (45, [57, 60, 64, 69]),   # A2 | A3 C4 E4 A4
        (41, [53, 57, 60, 65]),   # F2 | F3 A3 C4 F4
        (48, [60, 64, 67, 72]),   # C3 | C4 E4 G4 C5
        (43, [55, 59, 62, 67]),   # G2 | G3 B3 D4 G4
        (45, [57, 60, 64, 69]),
        (41, [53, 57, 60, 65]),
        (48, [60, 64, 67, 72]),
        (43, [55, 59, 62, 67]),
    ]
    arp_pattern = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 3, 2, 1]
    bass_pattern = [0, 0, 12, 0, 0, 7, 12, 7]

    # Soft pad underneath everything (circular so releases wrap into the loop).
    for b, (root, chord) in enumerate(chords):
        base = int(b * bar_len * SR)
        for note in chord[:3]:
            f = midi(note - 12)
            dur = bar_len + 0.6
            cnt = int(dur * SR)
            phase = 0.0
            for i in range(cnt):
                t = i / SR
                if t < bar_len:
                    env = min(1.0, t / 0.28)
                else:
                    env = max(0.0, 1.0 - (t - bar_len) / 0.6)
                phase += TAU * f / SR
                s = (math.sin(phase) * 0.65 + tri(phase * 1.003) * 0.35) * 0.05 * env
                buf[(base + i) % n] += s

    # Arpeggio (icy triangle plucks with dotted-eighth echo).
    step_len = bar_len / 16.0
    for b, (root, chord) in enumerate(chords):
        for step in range(16):
            note = chord[arp_pattern[step]]
            if step % 8 == 3:
                note += 12
            f = midi(note) * 2.0  # an octave up: bright, chiptune-like
            start = int((b * bar_len + step * step_len) * SR)
            dur = step_len * 0.88
            cnt = int(dur * SR)
            note_buf = [0.0] * cnt
            phase = 0.0
            for i in range(cnt):
                t = i / SR
                env = min(1.0, t / 0.006) * math.exp(-7.5 * t) * (1.0 - i / cnt) ** 0.3
                phase += TAU * f / SR
                s = (0.72 * tri(phase) + 0.28 * math.sin(phase * 2.0)) * 0.165 * env
                note_buf[i] = s
            accent = 1.0 if step % 4 == 0 else 0.84
            mix_into(buf, note_buf, start, gain=accent, wrap=True)
            mix_into(buf, note_buf, start + int(0.375 * SR), gain=0.28 * accent, wrap=True)
            mix_into(buf, note_buf, start + int(0.75 * SR), gain=0.12 * accent, wrap=True)

    # Bass: bouncing eighth-note line.
    eighth = beat / 2.0
    for b, (root, chord) in enumerate(chords):
        for step in range(8):
            f = midi(root + bass_pattern[step])
            start = int((b * bar_len + step * eighth) * SR)
            dur = eighth * 0.86
            cnt = int(dur * SR)
            phase = 0.0
            amp = 0.20 if step % 2 == 0 else 0.15
            for i in range(cnt):
                t = i / SR
                env = min(1.0, t / 0.008) * math.exp(-5.0 * t) * (1.0 - i / cnt) ** 0.25
                phase += TAU * f / SR
                s = (0.62 * math.sin(phase) + 0.30 * saw(phase) + 0.16 * math.sin(phase * 2.0)) * amp * env
                buf[(start + i) % n] += s

    # Drums: four-on-the-floor kick, snare on 2 and 4, off-beat hats.
    kick_len = int(0.24 * SR)
    drum_cache = {}

    def kick():
        if 'k' not in drum_cache:
            phase = 0.0
            arr = [0.0] * kick_len
            for i in range(kick_len):
                t = i / SR
                f = 44.0 + 120.0 * math.exp(-t * 32.0)
                phase += TAU * f / SR
                env = math.exp(-t * 15.0) * min(1.0, t / 0.002)
                arr[i] = math.sin(phase) * 0.34 * env
            drum_cache['k'] = arr
        return drum_cache['k']

    def snare():
        if 's' not in drum_cache:
            arr = noise_burst(0.18, amp=0.20, decay=24.0, highpass=0.82)
            mix_into(arr, sweep(0.10, 190.0, 150.0, lambda p: tri(p), amp=0.16, decay=13.0))
            drum_cache['s'] = arr
        return drum_cache['s']

    def hat(open_hat=False):
        key = 'ho' if open_hat else 'hc'
        if key not in drum_cache:
            if open_hat:
                drum_cache[key] = noise_burst(0.16, amp=0.075, decay=17.0, highpass=0.93)
            else:
                drum_cache[key] = noise_burst(0.055, amp=0.09, decay=75.0, highpass=0.95)
        return drum_cache[key]

    snare_arr = snare()
    for b in range(bars):
        bar_start = b * bar_len
        for beat_i in range(4):
            mix_into(buf, kick(), int((bar_start + beat_i * beat) * SR), wrap=True)
        for off in (0.0, 0.5):
            for b2 in (1, 3):
                mix_into(buf, snare_arr, int((bar_start + (b2 + off) * beat) * SR), gain=0.9, wrap=True)
        for e in range(8):
            is_off = (e % 2 == 1)
            mix_into(buf, hat(open_hat=(is_off and e in (3, 7))), int((bar_start + e * eighth) * SR), gain=1.0 if is_off else 0.62, wrap=True)

    # Gentle bus saturation and peak normalisation in write_wav.
    out = [math.tanh(s * 1.15) for s in buf]
    write_wav("music", out)


def make_extra_sfx():
    # --- treasure chest opens: wooden thunk + sparkle
    out = silence(0.55)
    mix_into(out, sweep(0.22, 190.0, 85.0, lambda p: 0.5 * tri(p) + 0.5 * math.sin(p), amp=0.55, decay=8.0))
    mix_into(out, noise_burst(0.12, amp=0.3, decay=34.0, highpass=0.35), 0)
    for i, f in enumerate((783.99, 987.77, 1174.66, 1567.98)):
        mix_into(out, sweep(0.24, f, f * 1.004, tri, amp=0.22, decay=8.0, attack=0.004), int((0.12 + i * 0.07) * SR))
    write_wav("chest", out)

    # --- passive item received: soft rising chime
    out = silence(0.6)
    for i, f in enumerate((659.25, 830.61, 987.77, 1318.51)):
        mix_into(out, sweep(0.32, f, f * 1.003, lambda p: 0.7 * tri(p) + 0.3 * math.sin(p), amp=0.3, decay=7.0, attack=0.004), int(i * 0.065 * SR))
    write_wav("item", out)

    # --- new weapon fanfare
    out = silence(0.85)
    for i, f in enumerate((392.0, 523.25, 659.25, 783.99, 1046.5)):
        mix_into(out, sweep(0.36, f, f * 1.004, lambda p: 0.55 * tri(p) + 0.45 * sq(p, 0.35), amp=0.3, decay=5.5, attack=0.006), int(i * 0.08 * SR))
    mix_into(out, noise_burst(0.35, amp=0.08, decay=10.0, highpass=0.9), int(0.1 * SR))
    write_wav("weapon_get", out)

    # --- ice breath: cold whoosh + frost crackle
    out = silence(0.42)
    mix_into(out, sweep(0.4, 280.0, 120.0, tri, amp=0.3, decay=4.5, attack=0.03, vibrato=0.03, vib_hz=22.0))
    mix_into(out, noise_burst(0.4, amp=0.35, decay=6.5, highpass=0.35, attack=0.02))
    mix_into(out, sweep(0.3, 1600.0, 2400.0, math.sin, amp=0.08, decay=8.0, attack=0.02))
    write_wav("ice_breath", out)

    # --- penguin cry: loud squawk wave
    out = silence(0.45)
    mix_into(out, sweep(0.4, 880.0, 310.0, lambda p: 0.55 * saw(p) + 0.45 * tri(p), amp=0.42, decay=3.6, attack=0.008, vibrato=0.06, vib_hz=34.0))
    mix_into(out, sweep(0.28, 1320.0, 520.0, lambda p: 0.5 * tri(p) + 0.5 * sq(p, 0.3), amp=0.14, decay=6.0, attack=0.005))
    mix_into(out, noise_burst(0.16, amp=0.14, decay=20.0, highpass=0.55), 0)
    write_wav("penguin_cry", out)

    # --- ice net: shimmering freeze
    out = silence(0.55)
    for i, f in enumerate((1567.98, 1975.53, 2349.32, 1760.0)):
        mix_into(out, sweep(0.34, f, f * 0.985, lambda p: 0.6 * math.sin(p) + 0.4 * tri(p), amp=0.24, decay=8.0, attack=0.004), int(i * 0.055 * SR))
    mix_into(out, noise_burst(0.36, amp=0.12, decay=9.0, highpass=0.88), 0)
    write_wav("ice_net", out)

    # --- snowball throw and soft landing
    out = silence(0.26)
    mix_into(out, noise_burst(0.22, amp=0.34, decay=12.0, highpass=0.45, attack=0.03))
    mix_into(out, sweep(0.2, 520.0, 980.0, tri, amp=0.16, decay=7.0, attack=0.02))
    write_wav("snowball", out)
    out = silence(0.22)
    mix_into(out, sweep(0.2, 150.0, 70.0, math.sin, amp=0.5, decay=11.0))
    mix_into(out, noise_burst(0.16, amp=0.3, decay=28.0, highpass=0.25))
    write_wav("snowball_hit", out)

    # --- beak sword slash
    out = silence(0.2)
    mix_into(out, noise_burst(0.16, amp=0.42, decay=26.0, highpass=0.8))
    mix_into(out, sweep(0.16, 1450.0, 360.0, tri, amp=0.32, decay=11.0, curve=0.7))
    write_wav("beak_sword", out)

    # --- egg bomb throw and explosion
    out = silence(0.24)
    mix_into(out, noise_burst(0.2, amp=0.28, decay=14.0, highpass=0.5, attack=0.04))
    mix_into(out, sweep(0.2, 360.0, 700.0, tri, amp=0.14, decay=8.0, attack=0.02))
    write_wav("bomb_throw", out)
    out = silence(1.0)
    mix_into(out, sweep(0.85, 115.0, 34.0, math.sin, amp=0.8, decay=4.2, attack=0.004))
    mix_into(out, sweep(0.5, 220.0, 48.0, lambda p: 0.5 * saw(p) + 0.5 * tri(p), amp=0.35, decay=7.0, attack=0.004))
    mix_into(out, noise_burst(0.7, amp=0.5, decay=6.5, highpass=0.18, attack=0.004))
    mix_into(out, noise_burst(0.22, amp=0.25, decay=22.0, highpass=0.8), 0)
    write_wav("bomb", out)

    # --- electric zap: buzzing discharge
    out = silence(0.3)
    mix_into(out, sweep(0.26, 1900.0, 480.0, lambda p: 0.5 * saw(p) + 0.5 * sq(p, 0.25), amp=0.3, decay=6.5, attack=0.003, vibrato=0.16, vib_hz=70.0))
    mix_into(out, noise_burst(0.2, amp=0.32, decay=16.0, highpass=0.86), 0)
    write_wav("zap", out)

    # --- miniboss death
    out = silence(1.1)
    mix_into(out, sweep(0.95, 260.0, 55.0, lambda p: 0.5 * saw(p) + 0.5 * tri(p), amp=0.55, decay=3.2, attack=0.01, vibrato=0.05, vib_hz=24.0))
    mix_into(out, sweep(0.7, 90.0, 34.0, math.sin, amp=0.6, decay=4.0))
    mix_into(out, noise_burst(0.5, amp=0.3, decay=8.0, highpass=0.25))
    write_wav("boss_die", out)

    # --- portal opening
    out = silence(0.6)
    mix_into(out, sweep(0.55, 180.0, 760.0, lambda p: 0.5 * tri(p) + 0.5 * math.sin(p), amp=0.32, decay=2.6, attack=0.06, vibrato=0.03, vib_hz=18.0))
    mix_into(out, noise_burst(0.5, amp=0.18, decay=4.5, highpass=0.3, attack=0.08))
    write_wav("portal", out)

    # --- miniboss warning horn
    out = silence(0.95)
    mix_into(out, sweep(0.9, 146.83, 138.59, lambda p: 0.55 * saw(p) + 0.45 * sq(p, 0.4), amp=0.42, decay=1.8, attack=0.03))
    mix_into(out, sweep(0.9, 220.0, 207.65, lambda p: 0.5 * saw(p) + 0.5 * tri(p), amp=0.3, decay=2.0, attack=0.04))
    mix_into(out, noise_burst(0.2, amp=0.16, decay=12.0, highpass=0.2), 0)
    write_wav("boss", out)

    # --- shop purchase and denied click
    out = silence(0.34)
    mix_into(out, sweep(0.16, 1046.5, 1048.0, tri, amp=0.34, decay=9.0, attack=0.002), 0)
    mix_into(out, sweep(0.22, 1567.98, 1570.0, tri, amp=0.34, decay=8.0, attack=0.002), int(0.07 * SR))
    write_wav("buy", out)
    out = silence(0.16)
    mix_into(out, sweep(0.15, 190.0, 145.0, lambda p: sq(p, 0.5), amp=0.24, decay=10.0, attack=0.002))
    write_wav("deny", out)


def make_music_phase2():
    """16-second tense loop in D minor at 150 BPM, 10 bars of 4/4."""
    bpm = 150.0
    beat = 60.0 / bpm
    bar_len = 4 * beat
    bars = 10
    total = bars * bar_len
    n = int(round(total * SR))
    buf = [0.0] * n

    # Dm, Dm, Bb, Bb, Gm, Gm, A, A, Dm, Dm
    chords = [
        (38, [50, 53, 57, 62]), (38, [50, 53, 57, 62]),
        (34, [46, 50, 53, 58]), (34, [46, 50, 53, 58]),
        (31, [43, 46, 50, 55]), (31, [43, 46, 50, 55]),
        (33, [45, 49, 52, 57]), (33, [45, 49, 52, 57]),
        (38, [50, 53, 57, 62]), (38, [50, 53, 57, 62]),
    ]
    arp_pattern = [0, 2, 1, 3, 2, 0, 3, 2, 0, 2, 1, 3, 2, 3, 1, 2]
    bass_pattern = [0, 0, 12, 0, 7, 0, 12, 7]

    # Low, dark pad.
    for b, (root, chord) in enumerate(chords):
        base = int(round(b * bar_len * SR))
        for note in chord[:3]:
            f = midi(note - 12)
            dur = bar_len + 0.5
            cnt = int(dur * SR)
            phase = 0.0
            for i in range(cnt):
                t = i / SR
                if t < bar_len:
                    env = min(1.0, t / 0.2)
                else:
                    env = max(0.0, 1.0 - (t - bar_len) / 0.5)
                phase += TAU * f / SR
                s = (saw(phase) * 0.3 + math.sin(phase) * 0.7) * 0.075 * env
                buf[(base + i) % n] += s

    # Sharp saw-topped 16th arpeggio with dotted-sixteenth echo.
    step_len = bar_len / 16.0
    for b, (root, chord) in enumerate(chords):
        for step in range(16):
            note = chord[arp_pattern[step]]
            if step % 8 == 5:
                note += 12
            f = midi(note) * 2.0
            start = int(round((b * bar_len + step * step_len) * SR))
            dur = step_len * 0.9
            cnt = int(dur * SR)
            nb = [0.0] * cnt
            phase = 0.0
            for i in range(cnt):
                t = i / SR
                env = min(1.0, t / 0.005) * math.exp(-9.0 * t) * (1.0 - i / cnt) ** 0.25
                phase += TAU * f / SR
                s = (0.45 * saw(phase) + 0.4 * tri(phase) + 0.15 * sq(phase, 0.3)) * 0.135 * env
                nb[i] = s
            accent = 1.0 if step % 4 == 0 else 0.82
            mix_into(buf, nb, start, gain=accent, wrap=True)
            mix_into(buf, nb, start + int(0.5 * step_len * SR), gain=0.26 * accent, wrap=True)
            mix_into(buf, nb, start + int(1.0 * step_len * SR), gain=0.12 * accent, wrap=True)

    # Driving eighth-note bass.
    eighth = beat / 2.0
    for b, (root, chord) in enumerate(chords):
        for step in range(8):
            f = midi(root + bass_pattern[step])
            start = int(round((b * bar_len + step * eighth) * SR))
            dur = eighth * 0.9
            cnt = int(dur * SR)
            phase = 0.0
            amp = 0.23 if step % 2 == 0 else 0.17
            for i in range(cnt):
                t = i / SR
                env = min(1.0, t / 0.006) * math.exp(-5.5 * t) * (1.0 - i / cnt) ** 0.2
                phase += TAU * f / SR
                s = (0.55 * saw(phase) + 0.35 * math.sin(phase) + 0.1 * sq(phase, 0.5)) * amp * env
                buf[(start + i) % n] += s

    # Drums: four-on-the-floor kick with off-beat pushes, snare on 2 and 4, 16th hats.
    kick_len = int(0.22 * SR)
    kick_arr = [0.0] * kick_len
    phase = 0.0
    for i in range(kick_len):
        t = i / SR
        f = 46.0 + 135.0 * math.exp(-t * 34.0)
        phase += TAU * f / SR
        env = math.exp(-t * 16.0) * min(1.0, t / 0.002)
        kick_arr[i] = math.sin(phase) * 0.44 * env
    snare_arr = noise_burst(0.17, amp=0.26, decay=25.0, highpass=0.82)
    mix_into(snare_arr, sweep(0.11, 200.0, 150.0, tri, amp=0.2, decay=13.0))
    hat_c = noise_burst(0.045, amp=0.1, decay=85.0, highpass=0.95)
    hat_o = noise_burst(0.14, amp=0.085, decay=18.0, highpass=0.93)
    for b in range(bars):
        bar_start = b * bar_len
        for beat_i in range(4):
            mix_into(buf, kick_arr, int(round((bar_start + beat_i * beat) * SR)), wrap=True)
            mix_into(buf, kick_arr, int(round((bar_start + (beat_i + 0.75) * beat) * SR)), gain=0.45, wrap=True)
        for b2 in (1, 3):
            mix_into(buf, snare_arr, int(round((bar_start + b2 * beat) * SR)), gain=1.0, wrap=True)
            mix_into(buf, snare_arr, int(round((bar_start + (b2 + 0.5) * beat) * SR)), gain=0.32, wrap=True)
        for s16 in range(16):
            gain = 0.85 if s16 % 4 == 2 else (0.58 if s16 % 2 == 1 else 0.4)
            mix_into(buf, hat_c, int(round((bar_start + s16 * step_len) * SR)), gain=gain, wrap=True)
        mix_into(buf, hat_o, int(round((bar_start + 3.5 * beat) * SR)), gain=0.85, wrap=True)

    # Two-tone alarm stabs every two bars.
    for b in range(0, bars, 2):
        for k, f in enumerate((622.25, 493.88)):
            stab = sweep(0.24, f, f * 0.96, lambda p: 0.55 * saw(p) + 0.45 * sq(p, 0.4), amp=0.16, decay=4.0, attack=0.01)
            mix_into(buf, stab, int(round((b * bar_len + (3.0 + k * 0.5) * beat) * SR)), wrap=True)

    out = [math.tanh(s * 1.22) for s in buf]
    write_wav("music_phase2", out)


def make_fish_catch_sfx():
    out = silence(0.45)
    # Cheerful rising arpeggio.
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5, 1318.5)):
        mix_into(out, sweep(0.18, f, f * 1.002, lambda p: 0.6 * tri(p) + 0.4 * math.sin(p), amp=0.22, decay=6.0, attack=0.004), int(i * 0.05 * SR))
    mix_into(out, noise_burst(0.12, amp=0.18, decay=40.0, highpass=0.6, attack=0.001))
    write_wav("fish_catch", out)


def make_melee_sfx():
    # --- melee impact: short bright clang with a snowy thump
    out = silence(0.16)
    mix_into(out, sweep(0.14, 430.0, 135.0, tri, amp=0.42, decay=18.0, attack=0.002))
    mix_into(out, sweep(0.10, 1900.0, 860.0, lambda p: 0.5 * sq(p, 0.25) + 0.5 * tri(p), amp=0.14, decay=22.0, attack=0.001))
    mix_into(out, noise_burst(0.09, amp=0.32, decay=46.0, highpass=0.72, attack=0.001))
    write_wav("hit_melee", out)


def make_movement_sfx():
    # --- dodge roll: airy snow whoosh
    out = silence(0.34)
    mix_into(out, noise_burst(0.3, amp=0.42, decay=9.0, highpass=0.25, attack=0.03))
    mix_into(out, sweep(0.28, 180.0, 520.0, tri, amp=0.22, decay=6.0, attack=0.02))
    write_wav("roll", out)

    # --- run step on snow: short crunch
    out = silence(0.14)
    mix_into(out, noise_burst(0.12, amp=0.3, decay=34.0, highpass=0.4))
    mix_into(out, sweep(0.1, 140.0, 80.0, math.sin, amp=0.12, decay=20.0))
    write_wav("run_step", out)

    # --- level-up heal: warm rising chime
    out = silence(0.5)
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        mix_into(out, sweep(0.3, f, f * 1.002, lambda p: 0.6 * tri(p) + 0.4 * math.sin(p), amp=0.26, decay=7.0, attack=0.006), int(i * 0.055 * SR))
    write_wav("heal", out)



# ===========================================================================
# Level music: unique theme for every level (+ the final wave uses
# music_phase2). All loops are mixed into a circular buffer, so the tail
# wraps seamlessly into the start.
# ===========================================================================

def _voice(kind, phase):
    if kind == "tri":
        return 0.72 * tri(phase) + 0.28 * math.sin(phase * 2.0)
    if kind == "bell":
        return 0.58 * math.sin(phase) + 0.27 * tri(phase * 2.0) + 0.15 * math.sin(phase * 3.0)
    if kind == "saw":
        return 0.55 * saw(phase) + 0.32 * tri(phase) + 0.13 * sq(phase, 0.3)
    if kind == "pluck":
        return 0.60 * math.sin(phase) + 0.30 * saw(phase) + 0.10 * math.sin(phase * 2.0)
    return math.sin(phase)


def _pluck(dur, f, kind="tri", amp=0.16, decay=7.0, attack=0.006, tail=0.3):
    cnt = max(1, int(dur * SR))
    out = [0.0] * cnt
    phase = 0.0
    for i in range(cnt):
        t = i / SR
        env = min(1.0, t / attack) * math.exp(-decay * t) * (1.0 - i / cnt) ** tail
        phase += TAU * f / SR
        out[i] = _voice(kind, phase) * amp * env
    return out


def _pad(buf, n, base, bar_len, notes, kind="sine", amp=0.05, attack=0.3, release=0.6, detune=1.003):
    for note in notes:
        f = midi(note)
        dur = bar_len + release
        cnt = int(dur * SR)
        phase = 0.0
        phase2 = 0.0
        for i in range(cnt):
            t = i / SR
            env = min(1.0, t / attack) if t < bar_len else max(0.0, 1.0 - (t - bar_len) / release)
            phase += TAU * f / SR
            phase2 += TAU * f * detune / SR
            if kind == "glass":
                s = math.sin(phase) * 0.55 + tri(phase2) * 0.30 + math.sin(phase * 2.0) * 0.15
            elif kind == "dark":
                s = saw(phase) * 0.32 + math.sin(phase) * 0.68
            elif kind == "warm":
                s = math.sin(phase) * 0.70 + tri(phase) * 0.30
            else:
                s = math.sin(phase) * 0.80 + math.sin(phase2) * 0.20
            buf[(base + i) % n] += s * amp * env


def _kick(amp=0.3, length=0.22, hi=120.0, lo=45.0, decay=16.0):
    cnt = int(length * SR)
    out = [0.0] * cnt
    phase = 0.0
    for i in range(cnt):
        t = i / SR
        f = lo + hi * math.exp(-t * 32.0)
        phase += TAU * f / SR
        out[i] = math.sin(phase) * amp * math.exp(-t * decay) * min(1.0, t / 0.002)
    return out


def make_music_level1():
    """Level 1 (day rink): light, cheerful F major tune at 108 BPM, 8 bars."""
    bpm = 108.0
    beat = 60.0 / bpm
    bar_len = 4 * beat
    bars = 8
    n = int(round(bars * bar_len * SR))
    buf = [0.0] * n
    chords = [
        (41, [53, 57, 60, 65]), (38, [50, 53, 57, 62]),
        (34, [46, 50, 53, 58]), (36, [48, 52, 55, 60]),
        (41, [53, 57, 60, 65]), (38, [50, 53, 57, 62]),
        (34, [46, 50, 53, 58]), (36, [48, 52, 55, 60]),
    ]
    arp = [0, 2, 1, 3, 2, 1, 3, 2]
    for b, (root, chord) in enumerate(chords):
        _pad(buf, n, int(round(b * bar_len * SR)), bar_len, [c - 12 for c in chord[:3]], "warm", amp=0.050)
    eighth = beat / 2.0
    for b, (root, chord) in enumerate(chords):
        for st in range(8):
            note = chord[arp[st]]
            if st == 5:
                note += 12
            tone = _pluck(eighth * 0.9, midi(note + 12), "bell", amp=0.12, decay=6.5, attack=0.004)
            start = int(round((b * bar_len + st * eighth) * SR))
            mix_into(buf, tone, start, gain=1.0 if st % 4 == 0 else 0.82, wrap=True)
            mix_into(buf, tone, start + int(0.75 * beat * SR), gain=0.24, wrap=True)
            mix_into(buf, tone, start + int(1.5 * beat * SR), gain=0.10, wrap=True)
        for q in range(4):
            f = midi(root + (12 if q == 2 else 0))
            nb = _pluck(beat * 0.85, f, "pluck", amp=0.17 if q % 2 == 0 else 0.13, decay=6.0, attack=0.008)
            mix_into(buf, nb, int(round((b * bar_len + q * beat) * SR)), wrap=True)
    kick = _kick(0.24, 0.24, 100.0, 42.0, 15.0)
    rim = noise_burst(0.06, amp=0.10, decay=60.0, highpass=0.70)
    shaker = noise_burst(0.05, amp=0.055, decay=70.0, highpass=0.92)
    for b in range(bars):
        bs = b * bar_len
        for q in (0, 2):
            mix_into(buf, kick, int(round((bs + q * beat) * SR)), wrap=True)
        for q in (1, 3):
            mix_into(buf, rim, int(round((bs + q * beat) * SR)), wrap=True)
        for e in range(8):
            mix_into(buf, shaker, int(round((bs + e * eighth) * SR)), gain=0.8 if e % 2 == 1 else 0.5, wrap=True)
    out = [math.tanh(s * 1.30) * 1.45 for s in buf]
    write_wav("music_level1", out)


def make_music_level2():
    """Level 2 (twilight): slow dreamy E minor at 92 BPM, 8 bars."""
    bpm = 92.0
    beat = 60.0 / bpm
    bar_len = 4 * beat
    bars = 8
    n = int(round(bars * bar_len * SR))
    buf = [0.0] * n
    chords = [
        (40, [52, 55, 59, 64]), (36, [48, 52, 55, 60]),
        (43, [47, 50, 55, 59]), (38, [50, 54, 57, 62]),
        (40, [52, 55, 59, 64]), (36, [48, 52, 55, 60]),
        (45, [45, 48, 52, 57]), (47, [47, 50, 54, 59]),
    ]
    arp = [0, 1, 2, 3, 2, 1, 0, 2]
    for b, (root, chord) in enumerate(chords):
        bs = int(round(b * bar_len * SR))
        _pad(buf, n, bs, bar_len, [c - 12 for c in chord[:3]], "glass", amp=0.048, attack=0.45, release=0.9)
        _pad(buf, n, bs, bar_len, [chord[3]], "sine", amp=0.020, attack=0.6, release=0.9)
    eighth = beat / 2.0
    for b, (root, chord) in enumerate(chords):
        for st in range(8):
            if st in (3, 6) and b % 2 == 1:
                continue  # breathing space
            tone = _pluck(eighth * 1.1, midi(chord[arp[st]] + 12), "bell", amp=0.10, decay=4.2, attack=0.012)
            start = int(round((b * bar_len + st * eighth) * SR))
            mix_into(buf, tone, start, gain=1.0 if st % 4 == 0 else 0.8, wrap=True)
            mix_into(buf, tone, start + int(1.0 * beat * SR), gain=0.26, wrap=True)
            mix_into(buf, tone, start + int(2.0 * beat * SR), gain=0.12, wrap=True)
        for q in (0, 2):
            f = midi(root - 12 if root > 43 else root)
            nb = _pluck(beat * 1.8, f, "pluck", amp=0.19, decay=2.2, attack=0.02, tail=0.4)
            mix_into(buf, nb, int(round((b * bar_len + q * beat) * SR)), wrap=True)
        if b % 2 == 0:
            ch = _pluck(1.6, midi(chord[2] + 24), "bell", amp=0.05, decay=2.4, attack=0.005)
            mix_into(buf, ch, int(round((b * bar_len + 2.5 * beat) * SR)), wrap=True)
    kick = _kick(0.20, 0.26, 80.0, 40.0, 13.0)
    brush = noise_burst(0.30, amp=0.05, decay=9.0, highpass=0.75, attack=0.05)
    for b in range(bars):
        bs = b * bar_len
        mix_into(buf, kick, int(round(bs * SR)), wrap=True)
        mix_into(buf, kick, int(round((bs + 2.5 * beat) * SR)), gain=0.55, wrap=True)
        mix_into(buf, brush, int(round((bs + 1.0 * beat) * SR)), wrap=True)
        mix_into(buf, brush, int(round((bs + 3.0 * beat) * SR)), wrap=True)
    out = [math.tanh(s * 1.30) * 2.05 for s in buf]
    write_wav("music_level2", out)


def make_music_level3():
    """Level 3 (aurora): bright, icy G major dance at 128 BPM, 8 bars."""
    bpm = 128.0
    beat = 60.0 / bpm
    bar_len = 4 * beat
    bars = 8
    n = int(round(bars * bar_len * SR))
    buf = [0.0] * n
    chords = [
        (43, [55, 59, 62, 67]), (40, [52, 55, 59, 64]),
        (36, [48, 52, 55, 60]), (38, [50, 54, 57, 62]),
        (43, [55, 59, 62, 67]), (40, [52, 55, 59, 64]),
        (45, [45, 48, 52, 57]), (38, [50, 54, 57, 62]),
    ]
    arp = [0, 2, 1, 3, 2, 3, 1, 2, 0, 2, 3, 1, 2, 3, 1, 2]
    for b, (root, chord) in enumerate(chords):
        _pad(buf, n, int(round(b * bar_len * SR)), bar_len, [c - 12 for c in chord[:3]], "glass", amp=0.042, attack=0.2, release=0.45)
    step = bar_len / 16.0
    for b, (root, chord) in enumerate(chords):
        for st in range(16):
            note = chord[arp[st]]
            if st % 8 == 5:
                note += 12
            tone = _pluck(step * 0.9, midi(note + 12), "tri", amp=0.115, decay=9.0, attack=0.004, tail=0.25)
            start = int(round((b * bar_len + st * step) * SR))
            acc = 1.0 if st % 4 == 0 else 0.84
            mix_into(buf, tone, start, gain=acc, wrap=True)
            mix_into(buf, tone, start + int(0.5 * step * SR), gain=0.26 * acc, wrap=True)
            mix_into(buf, tone, start + int(1.0 * step * SR), gain=0.12 * acc, wrap=True)
        for k in range(2):
            sp = _pluck(0.5, midi(chord[2] + 24 + k * 2), "bell", amp=0.040, decay=4.0, attack=0.004)
            mix_into(buf, sp, int(round((b * bar_len + (1.5 + k * 2.0) * beat) * SR)), wrap=True)
    eighth = beat / 2.0
    bass_pat = [0, 0, 12, 0, 7, 0, 12, 7]
    for b, (root, chord) in enumerate(chords):
        for st in range(8):
            nb = _pluck(eighth * 0.88, midi(root + bass_pat[st]), "pluck", amp=0.20 if st % 2 == 0 else 0.15, decay=5.5, attack=0.006, tail=0.25)
            mix_into(buf, nb, int(round((b * bar_len + st * eighth) * SR)), wrap=True)
    kick = _kick(0.34, 0.22, 135.0, 46.0, 16.0)
    snare = noise_burst(0.16, amp=0.17, decay=26.0, highpass=0.82)
    mix_into(snare, sweep(0.09, 190.0, 150.0, tri, amp=0.12, decay=13.0))
    hat_c = noise_burst(0.045, amp=0.075, decay=85.0, highpass=0.95)
    hat_o = noise_burst(0.14, amp=0.070, decay=18.0, highpass=0.93)
    for b in range(bars):
        bs = b * bar_len
        for q in range(4):
            mix_into(buf, kick, int(round((bs + q * beat) * SR)), wrap=True)
        for q in (1, 3):
            mix_into(buf, snare, int(round((bs + q * beat) * SR)), wrap=True)
        for s16 in range(16):
            g = 0.80 if s16 % 4 == 2 else (0.55 if s16 % 2 == 1 else 0.38)
            mix_into(buf, hat_c, int(round((bs + s16 * step) * SR)), gain=g, wrap=True)
        mix_into(buf, hat_o, int(round((bs + 3.5 * beat) * SR)), gain=0.80, wrap=True)
    out = [math.tanh(s * 1.15) for s in buf]
    write_wav("music_level3", out)


def make_music_level4():
    """Level 4 (boss lair): dark, heavy C minor march at 100 BPM, 8 bars."""
    bpm = 100.0
    beat = 60.0 / bpm
    bar_len = 4 * beat
    bars = 8
    n = int(round(bars * bar_len * SR))
    buf = [0.0] * n
    chords = [
        (36, [48, 51, 55, 60]), (32, [44, 48, 51, 56]),
        (29, [41, 44, 48, 53]), (31, [43, 47, 50, 55]),
        (36, [48, 51, 55, 60]), (32, [44, 48, 51, 56]),
        (29, [41, 44, 48, 53]), (31, [43, 47, 50, 55]),
    ]
    arp = [0, 0, 2, 0, 1, 0, 2, 3]
    for b, (root, chord) in enumerate(chords):
        bs = int(round(b * bar_len * SR))
        _pad(buf, n, bs, bar_len, [chord[0] - 12, chord[1] - 12, chord[2] - 12], "dark", amp=0.058, attack=0.35, release=0.7)
        _pad(buf, n, bs, bar_len, [chord[3]], "sine", amp=0.018, attack=0.5, release=0.7)
        f0 = midi(root)
        cnt = int(bar_len * SR)
        phase = 0.0
        for i in range(cnt):
            t = i / SR
            env = min(1.0, t / 0.15) * min(1.0, max(0.0, (bar_len - t) / 0.2))
            phase += TAU * f0 / SR
            buf[(bs + i) % n] += (math.sin(phase) * 0.55 + saw(phase) * 0.15) * 0.11 * env
    eighth = beat / 2.0
    for b, (root, chord) in enumerate(chords):
        for st in range(8):
            if st in (2, 5):
                continue  # sparse, heavy feel
            tone = _pluck(eighth * 1.4, midi(chord[arp[st]]), "saw", amp=0.10, decay=3.6, attack=0.012, tail=0.35)
            start = int(round((b * bar_len + st * eighth) * SR))
            mix_into(buf, tone, start, gain=1.0 if st % 4 == 0 else 0.8, wrap=True)
            mix_into(buf, tone, start + int(0.75 * beat * SR), gain=0.25, wrap=True)
            mix_into(buf, tone, start + int(1.5 * beat * SR), gain=0.12, wrap=True)
    kick = _kick(0.40, 0.30, 90.0, 38.0, 12.0)
    snare = noise_burst(0.24, amp=0.22, decay=20.0, highpass=0.78)
    mix_into(snare, sweep(0.14, 165.0, 120.0, tri, amp=0.16, decay=11.0))
    hat_c = noise_burst(0.05, amp=0.060, decay=80.0, highpass=0.94)
    for b in range(bars):
        bs = b * bar_len
        mix_into(buf, kick, int(round(bs * SR)), wrap=True)
        mix_into(buf, kick, int(round((bs + 2.0 * beat) * SR)), gain=0.9, wrap=True)
        mix_into(buf, kick, int(round((bs + 2.75 * beat) * SR)), gain=0.4, wrap=True)
        mix_into(buf, snare, int(round((bs + 2.0 * beat) * SR)), wrap=True)
        for e in range(8):
            mix_into(buf, hat_c, int(round((bs + e * eighth) * SR)), gain=0.7 if e % 2 == 1 else 0.42, wrap=True)
    for b in range(0, bars, 2):
        root = chords[b][0]
        toll = _pluck(2.4, midi(root + 24), "bell", amp=0.075, decay=1.6, attack=0.008, tail=0.4)
        mix_into(buf, toll, int(round(b * bar_len * SR)), wrap=True)
    out = [math.tanh(s * 1.20) for s in buf]
    write_wav("music_level4", out)


def make_level_music():
    make_music_level1()
    make_music_level2()
    make_music_level3()
    make_music_level4()


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "levels":
        # Only the per-level music themes.
        make_level_music()
    else:
        make_sfx()
        make_extra_sfx()
        make_movement_sfx()
        make_melee_sfx()
        make_fish_catch_sfx()
        make_music()
        make_music_phase2()
        make_level_music()
    print("AUDIO DONE")
