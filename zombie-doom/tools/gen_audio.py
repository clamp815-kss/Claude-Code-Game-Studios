"""절차적 효과음 생성기 (표준 라이브러리만 사용).

실행: python tools/gen_audio.py  -> audio/*.wav 생성
총성, 재장전, 좀비 신음/피격, 플레이어 피격, 아이템 획득, 빈 탄창, 앰비언트 바람.
"""
import math, os, random, struct, wave

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(1337)


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = 0.92 / peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * gain)) * 32767)) for s in samples))


def lowpass(x, a):
    y, p = [], 0.0
    for s in x:
        p += a * (s - p)
        y.append(p)
    return y


def noise(n):
    return [rng.uniform(-1, 1) for _ in range(n)]


def gunshot(dur, body_hz, crack, tail):
    n = int(SR * dur)
    nz = noise(n)
    low = lowpass(nz, 0.08)
    out = []
    for i in range(n):
        t = i / SR
        env_c = math.exp(-t * 90)          # 초기 크랙
        env_b = math.exp(-t * tail)        # 몸통 / 잔향
        thump = math.sin(2 * math.pi * body_hz * t * (1 - t * 1.5)) * math.exp(-t * 28)
        out.append(nz[i] * env_c * crack + low[i] * env_b * 2.4 + thump * 0.9)
    return out


def click(freqs, dur=0.06):
    n = int(SR * dur)
    return [sum(math.sin(2 * math.pi * f * i / SR) for f in freqs) * math.exp(-i / SR * 70)
            + rng.uniform(-1, 1) * math.exp(-i / SR * 160) * 0.6 for i in range(n)]


def silence(d):
    return [0.0] * int(SR * d)


def groan(dur, base, seed):
    r = random.Random(seed)
    n = int(SR * dur)
    nz = lowpass([r.uniform(-1, 1) for _ in range(n)], 0.15)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        f = base * (1 + 0.25 * math.sin(2 * math.pi * 0.9 * t + seed) + 0.08 * math.sin(2 * math.pi * 7 * t))
        ph += 2 * math.pi * f / SR
        # 거친 성대음: 펄스열 + 포먼트 느낌의 배음
        v = (math.sin(ph) + 0.6 * math.sin(2 * ph + 0.3) + 0.45 * math.sin(3 * ph) + 0.3 * math.sin(5 * ph))
        v = math.tanh(v * 1.6) + nz[i] * 0.9
        env = min(1, t * 6) * min(1, (dur - t) * 3)
        out.append(v * env)
    return lowpass(out, 0.35)


# 무기
write("pistol_shot", gunshot(0.55, 140, 1.0, 9))
write("rifle_shot", gunshot(1.3, 85, 1.3, 4.2))
write("revolver_shot", gunshot(0.9, 110, 1.2, 6))
write("shotgun_shot", [a + b * 0.7 for a, b in zip(gunshot(1.1, 70, 1.4, 4.8), gunshot(1.1, 95, 0.8, 5.5))])
write("smg_shot", gunshot(0.22, 170, 0.8, 18))
write("ar_shot", gunshot(0.4, 120, 1.0, 11))
write("shotgun_pump", click([700, 1300], 0.09) + silence(0.16) + click([900, 1600], 0.1))
write("bolt_cycle", click([1800, 2600]) + silence(0.12) + click([1200, 2100], 0.08) + silence(0.1) + click([2200, 3100]))
write("reload", click([1500, 2400]) + silence(0.35) + click([900, 1700], 0.09) + silence(0.25) + click([2000, 3000]))
write("dry_fire", click([3200, 4100], 0.04))

# 좀비
for k in range(3):
    write(f"zombie_groan_{k}", groan(1.4 + k * 0.4, 70 + k * 18, k * 3.1))
write("zombie_attack", groan(0.7, 120, 9.0))
write("zombie_death", groan(1.6, 55, 4.4))
hit = lowpass(noise(int(SR * 0.18)), 0.25)
write("flesh_hit", [s * math.exp(-i / SR * 25) for i, s in enumerate(hit)])

# 플레이어 / UI
write("player_hurt", [math.tanh(3 * math.sin(2 * math.pi * (180 - i / SR * 200) * i / SR)) * math.exp(-i / SR * 9)
                      for i in range(int(SR * 0.35))])
write("pickup", [math.sin(2 * math.pi * (660 + 600 * (i / SR)) * i / SR) * math.exp(-i / SR * 8)
                 for i in range(int(SR * 0.3))])

# 앰비언트 바람 (루프)
n = int(SR * 8)
w = lowpass(noise(n), 0.02)
write("ambient_wind", [w[i] * (0.6 + 0.4 * math.sin(2 * math.pi * i / n)) for i in range(n)])
print("ok", sorted(os.listdir(OUT)))
