#!/usr/bin/env python3
"""Offline preview of the hand skin shader (src/03_hands.gd HAND_NOISE / HAND_LIT_SHADER) through the game's colour grading.

The baked hands have no UV map, so the shader makes the skin from the position on the hand. This script runs the same
functions on points of a baked hand (the view_R_<shape>.txt dumps of tools/bake_hands.gd), applies a stand-in for the game's
light (irradiance E), the ACES tone mapper, the grading (brightness 1.49, contrast 0.8, saturation 0.26) and the 7-level
retro rounding, and saves a picture. Usage: hand_look.py <dump dir> <shape> <out.png> [gain]
"""
import sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def fract(x):
    return x - np.floor(x)


def s2l(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def l2s(c):
    c = np.maximum(c, 0.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def hash3(p):
    p = fract(p * 0.1031)
    d = (p * (p[..., ::-1] + 31.32)).sum(-1, keepdims=True)
    p = p + d
    return fract((p[..., 0] + p[..., 1]) * p[..., 2])


def noise(x):
    i = np.floor(x)
    f = fract(x)
    f = f * f * (3 - 2 * f)
    def h(dx, dy, dz):
        return hash3(i + np.array([dx, dy, dz], float))
    mix = lambda a, b, t: a + (b - a) * t
    a = mix(h(0, 0, 0), h(1, 0, 0), f[..., 0])
    b = mix(h(0, 1, 0), h(1, 1, 0), f[..., 0])
    c = mix(h(0, 0, 1), h(1, 0, 1), f[..., 0])
    d = mix(h(0, 1, 1), h(1, 1, 1), f[..., 0])
    return mix(mix(a, b, f[..., 1]), mix(c, d, f[..., 1]), f[..., 2])


def fbm(p):
    s = 0.0
    w = 0.5
    for _ in range(4):
        s = s + w * noise(p)
        p = p * 2.03 + np.array([7.1, 3.7, 1.3])
        w *= 0.5
    return s / 0.9375


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hand_dirty(p):
    """p: (..., 3) grip-frame metres -> linear albedo (..., 3). Same as hand_dirty() in 03_hands.gd."""
    skin = s2l([0.60, 0.43, 0.29])
    mud = s2l([0.20, 0.14, 0.09])
    blot = fbm(p * 24.0)
    streak = fbm(np.stack([p[..., 0] * 80.0, p[..., 1] * 80.0, p[..., 2] * 22.0], -1) + 5.0)
    d = smoothstep(0.35, 0.70, blot) * 0.55 + smoothstep(0.40, 0.75, streak) * 0.30
    d = d + smoothstep(-0.10, -0.17, p[..., 2]) * 0.35
    d = np.clip(d, 0, 0.85)[..., None]
    return skin + (mud - skin) * d


def aces(c):
    A, B, C, D, E = 0.0245786, 0.000090537, 0.983729, 0.432951, 0.238081
    c = 1.8 * np.maximum(c, 0)
    return np.clip((c * (c + A) - B) / (c * (C * c + D) + E), 0, 1)


def grade(L, bcs=(1.49, 0.8, 0.26), levels=7):
    """scene-linear radiance -> what the player sees (approximation of the game's tonemap + grading + retro rounding)."""
    s = l2s(aces(L))
    s = s * bcs[0]
    s = 0.5 + (s - 0.5) * bcs[1]
    m = s.mean(-1, keepdims=True)
    s = m + (s - m) * bcs[2]
    s = np.clip(s, 0, 1)
    return np.round(s * (levels - 1)) / (levels - 1)


def load(d, shape):
    L = open(f"{d}/view_R_{shape}.txt").read().split("\n")
    nv, ni = map(int, L[0].split())
    V = np.array([list(map(float, l.split())) for l in L[1:1 + nv]])
    I = np.array(list(map(int, L[1 + nv:1 + nv + ni]))).reshape(-1, 3)
    G = np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1)       # dump frame (x, -z, y) -> grip frame
    return G, I


def render(G, I, gain, E, quant=True, n=140000, seed=1):
    rng = np.random.default_rng(seed)
    tv = G[I]
    area = np.linalg.norm(np.cross(tv[:, 1] - tv[:, 0], tv[:, 2] - tv[:, 0]), axis=1)
    k = rng.choice(len(I), n, p=area / area.sum())
    u, v = rng.random(n), rng.random(n)
    f = u + v > 1
    u[f], v[f] = 1 - u[f], 1 - v[f]
    P = tv[k, 0] + (tv[k, 1] - tv[k, 0]) * u[:, None] + (tv[k, 2] - tv[k, 0]) * v[:, None]
    N = np.cross(tv[k, 1] - tv[k, 0], tv[k, 2] - tv[k, 0])
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    N *= np.sign(-(N * P).sum(1, keepdims=True) + 1e-9) * -1  # outward from the hand's middle (stand-in)
    light = np.array([-0.4, 0.8, -0.45]); light /= np.linalg.norm(light)
    ndl = np.clip(N @ light, 0, 1)
    A = hand_dirty(P) * gain
    Lr = A * (E * (0.25 + 0.75 * ndl))[:, None] + A * 0.12
    col = grade(Lr) if quant else np.clip(l2s(aces(Lr)), 0, 1)
    return P, N, col


def main():
    d, shape, out = sys.argv[1], sys.argv[2], sys.argv[3]
    gain = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
    G, I = load(d, shape)
    es = [0.6, 1.2, 2.4]
    fig, axs = plt.subplots(2, len(es), figsize=(4.2 * len(es), 8))
    for j, E in enumerate(es):
        for r, (dirn, up) in enumerate([((-1, 0, 0), (0, 0, 1)), ((0, 0, 1), (0, 1, 0))]):
            P, N, col = render(G, I, gain, E)
            dd = np.array(dirn, float); uu = np.array(up, float)
            rr = np.cross(uu, dd); rr /= np.linalg.norm(rr); u2 = np.cross(dd, rr)
            depth = P @ dd
            o = np.argsort(depth)
            ax = axs[r, j]
            ax.scatter((P @ rr)[o], (P @ u2)[o], c=col[o], s=3.0, marker="s", linewidths=0)
            ax.set_facecolor("#202020"); ax.set_xlim(-0.11, 0.11); ax.set_ylim(-0.11, 0.11); ax.set_aspect("equal")
            ax.set_xticks([]); ax.set_yticks([])
            ax.set_title(f"{shape}  gain {gain}  light E={E}")
    plt.tight_layout(); plt.savefig(out, dpi=60)


if __name__ == "__main__":
    main()
