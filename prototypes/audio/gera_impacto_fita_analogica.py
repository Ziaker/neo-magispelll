"""Fase 3 (nova abordagem) · Impacto & Combate.

100% gerado localmente, ZERO pacotes externos.
Abandona por completo a formula anterior (glass_shards + res_bell + sub_drop repetida).
Cada opcao usa uma ARQUITETURA FISICA TOTALMENTE DIFERENTE:

  A · Percussao de Couro (Taiko / Baque Humano)
      Membrana circular real (raizes de Bessel 1.00, 1.59, 2.14, 2.30, 2.65, 2.92),
      tensao caindo no ataque, tapa de palma e aro de madeira no encaixe.

  B · Fita Lo-Fi & Tinta Seca (Analogico / Grao)
      Saturacao quente de fita, leve instabilidade (wow/flutter), swoosh reverso
      de papel na subida e estalo seco comprimido sem agudos de vidro.

  C · Giz & Lousa Puro (100% Diegetico, Zero Tom Musical)
      Somente o que existe na cena: giz quebrando, cartolina batendo na mesa,
      regua/aresta no encaixe, riscado frenetico na mortal e nuvem de poeira no golpe.

  D · Ressonancia Vocal / Formante (Cinematico Sombrio)
      Filtros formantes [F1, F2, F3] excitados por pulso glotal + sopro, criando
      coro/chifre grave sombrio sob pancadas pesadas de mesa (clima ritual).
"""

from __future__ import annotations

import json
import math
import shutil
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
RNG = np.random.default_rng(20261291)


def tax(dur: float) -> np.ndarray:
    return np.arange(int(round(dur * SR)), dtype=np.float64) / SR


def nz(n: int) -> np.ndarray:
    return RNG.standard_normal(n)


def bp(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
    nyq = SR * 0.5
    lo = max(25.0, min(lo, nyq - 250.0))
    hi = max(lo + 40.0, min(hi, nyq - 100.0))
    return signal.sosfilt(signal.butter(order, [lo / nyq, hi / nyq], btype="band", output="sos"), x)


def lp(x: np.ndarray, cut: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, max(40.0, min(cut, SR * 0.45)) / (SR * 0.5), btype="low", output="sos"), x)


def hp(x: np.ndarray, cut: float, order: int = 2) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, max(25.0, cut) / (SR * 0.5), btype="high", output="sos"), x)


def vbp(x: np.ndarray, freqs: np.ndarray, q: float = 1.8) -> np.ndarray:
    n = len(x)
    y = np.zeros(n, dtype=np.float64)
    x1 = x2 = y1 = y2 = 0.0
    k = math.tau / SR
    for i in range(n):
        f = float(max(55.0, min(freqs[i], SR * 0.44)))
        w = f * k
        a = math.sin(w) / (2.0 * q)
        inv = 1.0 / (1.0 + a)
        xi = float(x[i])
        yi = (a * xi - a * x2 + 2.0 * math.cos(w) * y1 - (1.0 - a) * y2) * inv
        y[i] = yi
        x2, x1, y2, y1 = x1, xi, y1, yi
    return y


def ar(t: np.ndarray, att: float, dec: float, pa: float = 1.0, pd: float = 2.6) -> np.ndarray:
    a = np.clip(t / max(att, 1e-4), 0.0, 1.0) ** pa
    d = np.exp(-np.maximum(t - att, 0.0) / max(dec, 1e-4) * pd)
    return a * np.where(t < att, 1.0, d)


def bell(t: np.ndarray, c: float, w: float) -> np.ndarray:
    return np.exp(-0.5 * ((t - c) / max(w, 1e-4)) ** 2)


def mix_at(dst: np.ndarray, src: np.ndarray, t_s: float, g: float = 1.0) -> None:
    i0 = max(0, int(round(t_s * SR)))
    i1 = min(len(dst), i0 + len(src))
    if i1 > i0:
        dst[i0:i1] += src[: i1 - i0] * g


def st_pan(m: np.ndarray, p: float = 0.0) -> np.ndarray:
    ang = (p + 1.0) * math.pi * 0.25
    return np.stack([m * math.cos(ang), m * math.sin(ang)], axis=-1)


def st_pair(l: np.ndarray, r: np.ndarray, w: float = 0.65) -> np.ndarray:
    m = 0.5 * (l + r)
    s = 0.5 * (l - r) * w
    return np.stack([m + s, m - s], axis=-1)


def room(st: np.ndarray, wet: float = 0.20, decay: float = 0.28) -> np.ndarray:
    n_ir = int(SR * max(decay, 0.09))
    ir = np.zeros((n_ir, 2), dtype=np.float64)
    for ms, gl, gr in [(4.8, 0.55, 0.36), (12.2, 0.30, 0.42), (22.0, 0.18, 0.15), (35.0, 0.11, 0.12)]:
        idx = int(SR * ms / 1000.0)
        if idx < n_ir:
            ir[idx, 0] += gl
            ir[idx, 1] += gr
    tt = np.arange(n_ir, dtype=np.float64) / SR
    ir[:, 0] += lp(nz(n_ir), 3800, 2) * np.exp(-tt / (decay * 0.36)) * 0.13
    ir[:, 1] += lp(nz(n_ir), 3500, 2) * np.exp(-tt / (decay * 0.36)) * 0.13
    ir /= max(np.sqrt(np.mean(ir ** 2)) * 12.0, 1e-6)
    wl = signal.fftconvolve(st[:, 0], ir[:, 0])[: len(st) + int(SR * 0.12)]
    wr = signal.fftconvolve(st[:, 1], ir[:, 1])[: len(st) + int(SR * 0.12)]
    out = np.zeros((len(wl), 2), dtype=np.float64)
    out[: len(st)] += st * (1.0 - wet * 0.28)
    out[:, 0] += wl * wet
    out[:, 1] += wr * wet
    return out


def master(st: np.ndarray, rms_db: float = -17.5, max_pk_db: float = -2.0, drive: float = 1.3) -> np.ndarray:
    y = hp(st, 42.0, 2)
    y = np.tanh(y * drive) / math.tanh(drive)
    mono = y.mean(axis=1)
    thr = max(float(np.max(np.abs(mono))) * 0.05, 1e-5)
    act = np.abs(mono) > thr
    cur = float(np.sqrt(np.mean(y[act] ** 2))) if np.any(act) else float(np.sqrt(np.mean(y ** 2)))
    if cur > 1e-6:
        y *= (10.0 ** (rms_db / 20.0)) / cur
    ceil = 10.0 ** (max_pk_db / 20.0)
    pk = float(np.max(np.abs(y)))
    if pk > ceil:
        y *= ceil / pk
    ni = min(int(SR * 0.0015), len(y) // 4)
    no = min(int(SR * 0.022), len(y) // 3)
    if ni > 1:
        y[:ni] *= np.linspace(0.0, 1.0, ni)[:, None]
    if no > 1:
        y[-no:] *= np.linspace(1.0, 0.0, no)[:, None]
    return y


# ---------------------------------------------------------------------------
# A · PERCUSSAO DE COURO (Membrana circular real de Bessel — Taiko / baque)
# ---------------------------------------------------------------------------

def membrane_drum(dur: float, f0: float, bend_ratio: float = 1.55, dec: float = 0.28, slap: float = 0.85, rim: float = 0.0) -> np.ndarray:
    t = tax(dur)
    # Raizes reais da membrana circular (Bessel J_m,n): nada de sino digital!
    bessel = [(1.000, 1.00, 1.00), (1.593, 0.62, 0.62), (2.136, 0.45, 0.40), (2.295, 0.38, 0.34), (2.653, 0.28, 0.22), (2.918, 0.22, 0.16)]
    pitch_env = 1.0 + (bend_ratio - 1.0) * np.exp(-t * 22.0)
    out = np.zeros_like(t)
    for ratio, d_mul, amp in bessel:
        f = f0 * ratio * pitch_env
        ph = math.tau * np.cumsum(f) / SR + RNG.uniform(0, math.tau)
        out += np.sin(ph) * np.exp(-t / max(dec * d_mul, 0.015)) * amp
    # Tapa de palma / baqueta de feltro no couro
    skin_slap = bp(nz(len(t)), 280, 2900, 2) * ar(t, 0.0008, 0.022) * slap
    out += skin_slap
    if rim > 0.0:
        # Aro seco de madeira (bachi no casco)
        rim_hit = bp(nz(len(t)), 900, 4600, 2) * ar(t, 0.0005, 0.014) * rim
        ex = rim_hit
        for rf, rq, rg in [(540, 14, 0.8), (1180, 16, 0.52)]:
            w = math.tau * rf / SR
            a = math.sin(w) / (2.0 * rq)
            out += signal.lfilter([a, 0, -a], [1 + a, -2 * math.cos(w), 1 - a], ex) * rg * rim
    return lp(out, 4800, 2)


def build_a() -> dict[str, np.ndarray]:
    out = {}

    # pair_snap: aro de madeira + tom rapido (trava firme!)
    b = membrane_drum(0.28, 175, 1.45, 0.085, 0.75, 1.05)
    b2 = np.zeros_like(b)
    mix_at(b2, membrane_drum(0.18, 260, 1.3, 0.06, 0.65, 0.85), 0.032, 0.85)
    out["pair_snap"] = room(st_pair(b + b2, np.roll(b, 5) * 0.94 + b2, 0.45), 0.16, 0.20)

    # clash: dois tambores medios + estalo de baqueta
    l = membrane_drum(0.42, 132, 1.65, 0.14, 1.1, 0.65)
    r = membrane_drum(0.42, 148, 1.60, 0.13, 1.05, 0.6)
    out["clash"] = room(st_pair(l, r, 0.72), 0.22, 0.28)

    # anticipate: rufada curta acelerada (subindo tensao!)
    t = tax(0.32)
    buf = np.zeros_like(t)
    for t0, f, g in [(0.00, 130, 0.42), (0.09, 150, 0.58), (0.16, 175, 0.76), (0.215, 210, 0.98)]:
        mix_at(buf, membrane_drum(0.12, f, 1.25, 0.04, 0.7, 0.5), t0, g)
    out["anticipate"] = room(st_pair(buf, np.roll(buf, 4) * 0.95, 0.48), 0.16, 0.20)

    # combat_tie: dois golpes simultaneos secos sem vencedor
    out["combat_tie"] = room(st_pair(membrane_drum(0.40, 118, 1.35, 0.13, 0.9, 0.4), membrane_drum(0.40, 124, 1.32, 0.13, 0.85, 0.4), 0.65), 0.20, 0.26)

    # combat_win_light: golpe firme de tambor medio + aro
    out["combat_win_light"] = room(st_pair(membrane_drum(0.50, 96, 1.55, 0.18, 1.0, 0.5), membrane_drum(0.50, 99, 1.52, 0.17, 0.95, 0.45), 0.55), 0.24, 0.30)

    # combat_win_heavy: TAIKO GIGANTE! grave monumental + tapa de couro + aro duplo
    l = membrane_drum(0.95, 62, 1.85, 0.38, 1.45, 0.65)
    r = membrane_drum(0.95, 64, 1.82, 0.36, 1.35, 0.55)
    # Pequeno contra-golpe imediato de casco
    mix_at(l, membrane_drum(0.28, 185, 1.3, 0.09, 0.9, 0.9), 0.025, 0.42)
    out["combat_win_heavy"] = room(st_pair(l, r, 0.75), 0.32, 0.46)

    # card_shatter: rasgo de pele/couro + estalo seco de baqueta
    t = tax(0.32)
    rip = bp(nz(len(t)), 700, 4800, 2) * ar(t, 0.0008, 0.065) * 1.25
    stick = membrane_drum(0.32, 240, 1.4, 0.045, 0.9, 1.1) * 0.75
    out["card_shatter"] = room(st_pair(rip + stick, rip * 0.88 + np.roll(stick, 6), 0.60), 0.16, 0.20)

    # life_hit: batida dupla de coracao em taiko fundo (tum-TUM!)
    t = tax(0.76)
    buf = np.zeros_like(t)
    mix_at(buf, membrane_drum(0.26, 78, 1.4, 0.11, 0.75, 0.0), 0.0, 0.72)
    mix_at(buf, membrane_drum(0.60, 56, 1.75, 0.28, 1.25, 0.45), 0.11, 1.25)
    out["life_hit"] = room(st_pair(buf, np.roll(buf, 8) * 0.94, 0.65), 0.28, 0.38)

    # match_victory: sequencia heroica de taikos crescentes
    t = tax(1.20)
    buf = np.zeros_like(t)
    for t0, f, d, g in [(0.0, 110, 0.14, 0.8), (0.14, 130.8, 0.16, 0.92), (0.28, 164.8, 0.18, 1.05), (0.44, 98, 0.42, 1.25)]:
        mix_at(buf, membrane_drum(0.75, f, 1.5, d, 1.0, 0.5), t0, g)
    out["match_victory"] = room(st_pair(buf, np.roll(buf, 11) * 0.94, 0.72), 0.30, 0.44)

    # match_defeat: dois taikos lentos e fundos morrendo no vazio
    t = tax(1.25)
    buf = np.zeros_like(t)
    mix_at(buf, membrane_drum(0.55, 82, 1.45, 0.24, 0.85, 0.2), 0.0, 1.05)
    mix_at(buf, membrane_drum(0.85, 52, 1.65, 0.42, 1.15, 0.0), 0.36, 1.30)
    out["match_defeat"] = room(st_pair(buf, np.roll(buf, 12) * 0.94, 0.72), 0.34, 0.48)

    return {k: master(v, -17.0, -2.0, 1.38) for k, v in out.items()}


# ---------------------------------------------------------------------------
# B · FITA LO-FI & TINTA SECA (Analogico, saturado, quente, zero brilho digital)
# ---------------------------------------------------------------------------

def tape_fx(x: np.ndarray, wow_hz: float = 3.2, depth_ms: float = 1.6, sat: float = 2.4) -> np.ndarray:
    """Saturacao de fita cassete + micro wow/flutter + corte suave acima de 5.2 kHz."""
    n = len(x)
    t = np.arange(n, dtype=np.float64) / SR
    d = (depth_ms * 0.001 * SR) * (0.5 + 0.5 * np.sin(math.tau * wow_hz * t))
    idx = np.clip(np.arange(n, dtype=np.float64) - d, 0, n - 1)
    i0 = idx.astype(np.int64)
    frac = idx - i0
    i1 = np.minimum(i0 + 1, n - 1)
    warbled = x[i0] * (1.0 - frac) + x[i1] * frac
    sat_x = np.tanh(warbled * sat) / math.tanh(sat)
    return lp(hp(sat_x, 60.0, 2), 5200.0, 2)


def analog_thump(dur: float, f0: float, f1: float, dec: float, crunch: float = 0.8) -> np.ndarray:
    t = tax(dur)
    f = f1 + (f0 - f1) * np.exp(-t * 16.0)
    core = np.sin(math.tau * np.cumsum(f) / SR) * ar(t, 0.002, dec, 1.0, 2.3)
    noise_hit = bp(nz(len(t)), 240, 2600, 2) * ar(t, 0.001, 0.036) * crunch
    hiss = bp(nz(len(t)), 1400, 4600, 2) * ar(t, 0.002, dec * 1.1) * 0.08
    return tape_fx(core * 1.2 + noise_hit + hiss, 3.8, 1.4, 2.5)


def build_b() -> dict[str, np.ndarray]:
    out = {}

    # pair_snap: clack analogico de trava de cartucho / cassete
    t = tax(0.24)
    s1 = bp(nz(len(t)), 600, 3800, 2) * ar(t, 0.0008, 0.018) * 1.2
    s2 = analog_thump(0.24, 220, 88, 0.07, 0.7)
    out["pair_snap"] = room(st_pair(tape_fx(s1 + s2, 4.5, 1.0, 2.2), tape_fx(s1 * 0.9 + s2, 3.2, 1.3, 2.2), 0.55), 0.14, 0.18)

    # clash: estalo analogico quente + arrasto de fita
    c = analog_thump(0.38, 185, 68, 0.12, 1.25)
    t = tax(0.38)
    cr = tape_fx(bp(nz(len(t)), 500, 3800, 2) * ar(t, 0.001, 0.048) * 1.1, 5.2, 2.1, 2.8)
    out["clash"] = room(st_pair(c + cr, np.roll(c, 6) + cr * 0.9, 0.66), 0.18, 0.24)

    # anticipate: swoosh REVERSO de papel/fita puxando o ar!
    t = tax(0.32)
    env = np.clip(t / 0.29, 0.0, 1.0) ** 2.6
    env *= np.where(t < 0.29, 1.0, np.maximum(0.0, (0.32 - t) / 0.03))
    fc = 320 + 2600 * (t / 0.32) ** 1.8
    sw = tape_fx(vbp(nz(len(t)), fc, 1.9) * env * 1.35, 2.8, 2.2, 2.1)
    out["anticipate"] = room(st_pair(sw, np.roll(sw, 9) * 0.92, 0.68), 0.16, 0.22)

    # combat_tie: freio seco de fita parando
    t = tax(0.42)
    fc = 2400 * np.exp(-t * 6.5) + 180
    br = tape_fx(vbp(nz(len(t)), fc, 2.2) * ar(t, 0.002, 0.20) * 1.15, 6.0, 2.6, 2.6)
    out["combat_tie"] = room(st_pair(br + analog_thump(0.42, 140, 62, 0.12, 0.7), br * 0.88 + analog_thump(0.42, 136, 60, 0.12, 0.65), 0.62), 0.18, 0.24)

    # combat_win_light: bump quente saturado + snap
    out["combat_win_light"] = room(st_pair(analog_thump(0.44, 172, 58, 0.16, 1.05), analog_thump(0.44, 168, 56, 0.15, 0.95), 0.56), 0.20, 0.26)

    # combat_win_heavy: BOOM de fita saturada + rasgo de tinta seca + wow grave
    boom = analog_thump(0.84, 152, 40, 0.38, 1.55)
    t = tax(0.84)
    tear = tape_fx(bp(nz(len(t)), 350, 3400, 2) * ar(t, 0.001, 0.11) * 1.35, 7.0, 3.0, 3.0)
    out["combat_win_heavy"] = room(st_pair(boom + tear, np.roll(boom, 10) * 0.95 + tear * 0.9, 0.74), 0.26, 0.36)

    # card_shatter: rasgo comprimido seco
    t = tax(0.32)
    rip = tape_fx(bp(nz(len(t)), 700, 4400, 2) * ar(t, 0.0008, 0.068) * 1.35, 5.0, 1.8, 2.8)
    out["card_shatter"] = room(st_pair(rip, np.roll(rip, 5) * 0.9, 0.58), 0.14, 0.18)

    # life_hit: fita mastigando / freando grave
    t = tax(0.72)
    buf = analog_thump(0.72, 128, 38, 0.32, 1.3)
    chew = tape_fx(vbp(nz(len(t)), 1600 * np.exp(-t * 4.5) + 160, 2.0) * ar(t, 0.002, 0.28) * 0.95, 7.5, 3.8, 3.0)
    out["life_hit"] = room(st_pair(buf + chew, np.roll(buf, 8) + chew * 0.92, 0.72), 0.24, 0.34)

    # match_victory: acorde quente de fita analogica (orgao velho / Rhodes abafado)
    t = tax(1.25)
    sig = np.zeros_like(t)
    for f, a in [(220.0, 0.7), (277.2, 0.55), (329.6, 0.6), (440.0, 0.45)]:
        sig += (np.sin(math.tau * f * t) + 0.28 * np.sin(math.tau * f * 2 * t)) * a
    sig = tape_fx(sig * ar(t, 0.025, 0.65, 1.2, 2.0) + nz(len(t)) * 0.02 * ar(t, 0.02, 0.6), 2.6, 2.4, 2.4)
    out["match_victory"] = room(st_pair(sig, np.roll(sig, 18) * 0.96, 0.80), 0.32, 0.46)

    # match_defeat: fita DESACELERANDO (pitch drop real!) em acorde menor
    t = tax(1.30)
    drag = np.exp(-t * 1.15) * 0.65 + 0.35
    sig = np.zeros_like(t)
    for f, a in [(196.0, 0.75), (233.1, 0.65), (293.7, 0.55)]:
        ph = math.tau * np.cumsum(f * drag) / SR
        sig += (np.sin(ph) + 0.25 * np.sin(ph * 2)) * a
    sig = tape_fx(sig * ar(t, 0.02, 0.82, 1.2, 2.0) + nz(len(t)) * 0.03 * ar(t, 0.01, 0.65), 3.4, 3.0, 2.6)
    out["match_defeat"] = room(st_pair(sig, np.roll(sig, 20) * 0.96, 0.80), 0.34, 0.48)

    return {k: master(v, -17.5, -2.0, 1.22) for k, v in out.items()}


# ---------------------------------------------------------------------------
# C · GIZ & LOUSA PURO (100% Diegetico — zero nota musical, so fisica real!)
# ---------------------------------------------------------------------------

def chalk_snap(dur: float, n_cracks: int = 3, lo: float = 1200, hi: float = 6500) -> np.ndarray:
    n = int(round(dur * SR))
    out = np.zeros(n, dtype=np.float64)
    for k in range(n_cracks):
        t0 = RNG.uniform(0.0, dur * 0.14) if k > 0 else 0.0
        ln = min(int(SR * 0.045), n - int(t0 * SR))
        if ln <= 8:
            continue
        tt = np.arange(ln, dtype=np.float64) / SR
        # Micro-ruptura seca de bastao de giz quebrando (ruido curto + poeira)
        c = bp(nz(ln), lo, hi, 2) * ar(tt, 0.0004, RNG.uniform(0.007, 0.015), 1.0, 3.5)
        dust = bp(nz(ln), lo * 1.1, min(hi * 1.2, 8500), 2) * ar(tt, 0.002, 0.026) * 0.35
        i0 = int(t0 * SR)
        out[i0 : i0 + ln] += (c + dust) * (1.0 if k == 0 else RNG.uniform(0.45, 0.8))
    return out


def desk_slam(dur: float, weight: float = 1.0) -> np.ndarray:
    t = tax(dur)
    f = 62 + 125 * np.exp(-t * 24.0)
    wood = np.sin(math.tau * np.cumsum(f) / SR) * ar(t, 0.001, 0.08 + 0.10 * weight, 1.0, 2.8) * weight
    palm = bp(nz(len(t)), 240, 2200, 2) * ar(t, 0.0007, 0.032 + 0.02 * weight) * (0.9 + 0.5 * weight)
    dust = bp((RNG.random(len(t)) < 0.08).astype(np.float64) * RNG.uniform(-1, 1, len(t)), 1400, 5600, 2) * ar(t, 0.008, 0.16 * weight) * 0.55
    return wood + palm + dust


def build_c() -> dict[str, np.ndarray]:
    out = {}

    # pair_snap: duas cartas batendo juntas com aresta de cartolina + encaixe na lousa
    t = tax(0.24)
    cl = desk_slam(0.24, 0.52)
    ch = chalk_snap(0.24, 2, 1600, 5800) * 0.85
    out["pair_snap"] = room(st_pair(cl + ch, cl * 0.92 + np.roll(ch, 5), 0.45), 0.12, 0.15)

    # clash: pancada seca de duas pilhas de cartao + giz riscando forte
    l = desk_slam(0.36, 0.82) + chalk_snap(0.36, 4, 1500, 6800) * 1.1
    r = desk_slam(0.36, 0.78) + chalk_snap(0.36, 3, 1800, 6400) * 1.0
    out["clash"] = room(st_pair(l, r, 0.70), 0.16, 0.22)

    # anticipate: riscado frenetico e curto de giz subindo pela lousa!
    t = tax(0.32)
    env = np.clip(t / 0.28, 0.0, 1.0) ** 1.7 * np.where(t < 0.29, 1.0, np.maximum(0.0, (0.32 - t) / 0.03))
    fc = 900 + 3800 * (t / 0.32)
    gr = bp((RNG.random(len(t)) < 0.12).astype(np.float64) * RNG.uniform(-1, 1, len(t)), 1400, 6800, 2) * env
    sc = vbp(nz(len(t)), fc, 2.2) * env * 0.9
    out["anticipate"] = room(st_pair(sc + gr, np.roll(sc, 6) + gr * 0.9, 0.60), 0.12, 0.16)

    # combat_tie: rasura dupla de giz apagando as duas cartas
    t = tax(0.42)
    buf = np.zeros_like(t)
    mix_at(buf, vbp(nz(int(SR * 0.18)), 2200 - 1100 * tax(0.18) / 0.18, 1.6) * bell(tax(0.18), 0.08, 0.038), 0.0, 1.0)
    mix_at(buf, vbp(nz(int(SR * 0.18)), 1700 + 900 * tax(0.18) / 0.18, 1.6) * bell(tax(0.18), 0.08, 0.038), 0.13, 0.9)
    buf += desk_slam(0.42, 0.55) * 0.72
    out["combat_tie"] = room(st_pair(buf, np.roll(buf, 8) * 0.9, 0.58), 0.14, 0.19)

    # combat_win_light: cartolina batendo firme na lousa + risquinho de giz
    out["combat_win_light"] = room(st_pair(desk_slam(0.42, 0.92) + chalk_snap(0.42, 2, 1300, 5600) * 0.7, desk_slam(0.42, 0.88), 0.52), 0.16, 0.22)

    # combat_win_heavy: pancada BRUTAL na mesa de madeira + bastao de giz estourando em poeira!
    l = desk_slam(0.78, 1.48) + chalk_snap(0.78, 7, 1100, 6800) * 1.4
    r = desk_slam(0.78, 1.42) + chalk_snap(0.78, 6, 1300, 6400) * 1.3
    out["combat_win_heavy"] = room(st_pair(l, r, 0.72), 0.22, 0.30)

    # card_shatter: carta rasgando no meio + giz quebrando
    t = tax(0.32)
    rip = bp(nz(len(t)), 900, 6200, 2) * ar(t, 0.0006, 0.075) * 1.25
    cs = chalk_snap(0.32, 4, 1500, 6800) * 1.15
    out["card_shatter"] = room(st_pair(rip + cs, rip * 0.88 + np.roll(cs, 6), 0.62), 0.14, 0.18)

    # life_hit: lousa trincando forte + nuvem de giz
    l = desk_slam(0.68, 1.32) + chalk_snap(0.68, 6, 950, 5400) * 1.35
    r = desk_slam(0.68, 1.25)
    mix_at(r, chalk_snap(0.40, 4, 1100, 5200) * 0.9, 0.11, 1.0)
    out["life_hit"] = room(st_pair(l, r, 0.68), 0.22, 0.30)

    # match_victory: batida dupla de celebracao na mesa + giz riscando rapido
    t = tax(0.95)
    buf = np.zeros_like(t)
    mix_at(buf, desk_slam(0.30, 0.85), 0.0, 0.9)
    mix_at(buf, desk_slam(0.32, 0.95), 0.16, 1.0)
    mix_at(buf, desk_slam(0.55, 1.35) + chalk_snap(0.55, 4, 1400, 6000) * 0.85, 0.34, 1.15)
    out["match_victory"] = room(st_pair(buf, np.roll(buf, 8) * 0.92, 0.65), 0.22, 0.30)

    # match_defeat: apagador longo limpando tudo + silencio/pancada fraca
    t = tax(1.05)
    fc = 1400 * np.exp(-t * 2.1) + 220
    wipe = vbp(nz(len(t)), fc, 1.2) * bell(t, 0.38, 0.22) * 1.15
    th = desk_slam(1.05, 1.15) * 0.9
    out["match_defeat"] = room(st_pair(wipe + th, wipe * 0.86 + th, 0.68), 0.24, 0.34)

    return {k: master(v, -17.5, -2.0, 1.32) for k, v in out.items()}


# ---------------------------------------------------------------------------
# D · RESSONANCIA VOCAL / FORMANTE (Coro grave sombrio + baque de mesa)
# ---------------------------------------------------------------------------

def formant_choir(dur: float, f0: float, vowel: str, env: np.ndarray, breath: float = 0.22) -> np.ndarray:
    """Sintese real de formantes vocais (pulso glotal serra filtrado + sopro)."""
    t = tax(dur)
    # Vibrato organico sutil
    vib = 1.0 + 0.008 * np.sin(math.tau * 4.8 * t)
    ph = math.tau * np.cumsum(f0 * vib) / SR
    # Excitador glotal (serra macia ate ~14 harmonicos)
    src = np.zeros_like(t)
    for k in range(1, 14):
        if f0 * k > SR * 0.4:
            break
        src += np.sin(k * ph) / (k ** 1.15)
    src += nz(len(t)) * breath
    vowels = {
        "u": [(320, 8, 1.0), (800, 10, 0.55), (2240, 14, 0.16)],
        "o": [(450, 8, 1.0), (880, 10, 0.62), (2420, 14, 0.18)],
        "a": [(710, 9, 1.0), (1180, 11, 0.65), (2600, 14, 0.22)],
    }
    out = np.zeros_like(t)
    for ff, q, g in vowels[vowel]:
        w = math.tau * ff / SR
        a = math.sin(w) / (2.0 * q)
        cw = math.cos(w)
        out += signal.lfilter([a, 0, -a], [1 + a, -2 * cw, 1 - a], src) * g
    return lp(out * env, 3000.0, 2)


def build_d() -> dict[str, np.ndarray]:
    out = {}

    # pair_snap: baque seco + respiracao/staccato grave de coro ("UH!")
    t = tax(0.32)
    sl = desk_slam(0.32, 0.68)
    vc = formant_choir(0.32, 146.8, "o", ar(t, 0.008, 0.14), 0.24) * 0.72
    out["pair_snap"] = room(st_pair(sl + vc, sl * 0.92 + np.roll(vc, 9) * 1.05, 0.62), 0.22, 0.28)

    # clash: choque seco + grito curto/tenso de quinta grave
    t = tax(0.46)
    sl = desk_slam(0.46, 0.92)
    v1 = formant_choir(0.46, 130.8, "a", ar(t, 0.006, 0.18), 0.28) * 0.72
    v2 = formant_choir(0.46, 196.0, "a", ar(t, 0.006, 0.18), 0.28) * 0.58
    out["clash"] = room(st_pair(sl + v1, sl * 0.9 + v2, 0.78), 0.26, 0.34)

    # anticipate: inalacao sombria crescente (ar + coro crescendo!)
    t = tax(0.32)
    env = np.clip(t / 0.28, 0.0, 1.0) ** 2.1 * np.where(t < 0.29, 1.0, np.maximum(0.0, (0.32 - t) / 0.03))
    vc = formant_choir(0.32, 110.0, "u", env, 0.45) * 0.95
    out["anticipate"] = room(st_pair(vc, np.roll(vc, 11) * 0.94, 0.72), 0.22, 0.26)

    # combat_tie: murmúrio tenso de segunda menor + baque
    t = tax(0.48)
    sl = desk_slam(0.48, 0.72)
    v1 = formant_choir(0.48, 123.5, "o", ar(t, 0.015, 0.24), 0.28) * 0.68
    v2 = formant_choir(0.48, 130.8, "o", ar(t, 0.015, 0.24), 0.28) * 0.62
    out["combat_tie"] = room(st_pair(sl + v1, sl * 0.9 + v2, 0.75), 0.26, 0.34)

    # combat_win_light: baque firme + acorde de coro curto
    t = tax(0.56)
    sl = desk_slam(0.56, 1.02)
    v1 = formant_choir(0.56, 146.8, "o", ar(t, 0.01, 0.28), 0.22) * 0.75
    v2 = formant_choir(0.56, 220.0, "a", ar(t, 0.01, 0.26), 0.22) * 0.62
    out["combat_win_light"] = room(st_pair(sl + v1, sl * 0.92 + v2, 0.76), 0.28, 0.38)

    # combat_win_heavy: CATEDRAL SOMBRIA! baque de mesa + coro pleno em quinta/oitava!
    t = tax(1.05)
    sl = desk_slam(1.05, 1.55)
    vl = formant_choir(1.05, 98.0, "a", ar(t, 0.012, 0.56), 0.26) * 0.95 + formant_choir(1.05, 196.0, "o", ar(t, 0.018, 0.52), 0.22) * 0.65
    vr = formant_choir(1.05, 146.8, "a", ar(t, 0.014, 0.54), 0.26) * 0.85 + formant_choir(1.05, 98.5, "u", ar(t, 0.012, 0.58), 0.24) * 0.80
    out["combat_win_heavy"] = room(st_pair(sl + vl, sl * 0.94 + vr, 0.86), 0.36, 0.52)

    # card_shatter: rasgo seco + exalacao aguda curta
    t = tax(0.36)
    rip = bp(nz(len(t)), 900, 4800, 2) * ar(t, 0.0008, 0.07) * 1.15
    vc = formant_choir(0.36, 196.0, "u", ar(t, 0.005, 0.14), 0.42) * 0.55
    out["card_shatter"] = room(st_pair(rip + vc, rip * 0.88 + np.roll(vc, 9), 0.66), 0.20, 0.26)

    # life_hit: batida no peito + lamento grave de coro
    t = tax(0.84)
    sl = desk_slam(0.84, 1.42)
    vl = formant_choir(0.84, 110.0, "o", ar(t, 0.015, 0.44), 0.28) * 0.88
    vr = formant_choir(0.84, 130.8, "u", ar(t, 0.015, 0.44), 0.28) * 0.78
    out["life_hit"] = room(st_pair(sl + vl, sl * 0.92 + vr, 0.80), 0.32, 0.44)

    # match_victory: acorde maior aberto de coro sombrio (sem cheese!)
    t = tax(1.40)
    env = bell(t, 0.58, 0.34)
    vl = formant_choir(1.40, 146.8, "o", env, 0.18) * 0.82 + formant_choir(1.40, 220.0, "a", env, 0.16) * 0.72
    vr = formant_choir(1.40, 185.0, "a", env, 0.18) * 0.72 + formant_choir(1.40, 293.7, "o", env, 0.16) * 0.62
    out["match_victory"] = room(st_pair(vl, vr, 0.88), 0.38, 0.56)

    # match_defeat: acorde menor descendente profundo
    t = tax(1.40)
    e1 = bell(t, 0.34, 0.22)
    e2 = bell(t, 0.78, 0.32)
    vl = formant_choir(1.40, 146.8, "o", e1, 0.24) * 0.78 + formant_choir(1.40, 98.0, "u", e2, 0.26) * 0.95
    vr = formant_choir(1.40, 174.6, "o", e1, 0.24) * 0.68 + formant_choir(1.40, 116.5, "u", e2, 0.26) * 0.85
    out["match_defeat"] = room(st_pair(vl, vr, 0.88), 0.38, 0.58)

    return {k: master(v, -17.0, -2.0, 1.28) for k, v in out.items()}


def main() -> None:
    root = Path(__file__).resolve().parent
    pdir = root / "paletas"
    if pdir.exists():
        shutil.rmtree(pdir)
    palettes = {
        "a_couro_taiko": ("A · Percussão de Couro", build_a),
        "b_fita_analogica": ("B · Fita Lo-Fi & Tinta", build_b),
        "c_giz_puro": ("C · Giz & Lousa Puro", build_c),
        "d_coro_formante": ("D · Coro Sombrio & Mesa", build_d),
    }
    meta = {}
    for key, (label, fn) in palettes.items():
        d = pdir / key
        d.mkdir(parents=True, exist_ok=True)
        sounds = fn()
        info = {}
        for name, audio in sounds.items():
            sf.write(str(d / f"{name}.wav"), audio, SR, subtype="PCM_16")
            rms = float(np.sqrt(np.mean(audio ** 2)))
            info[name] = {
                "dur_ms": round(len(audio) / SR * 1000.0, 1),
                "peak_db": round(20.0 * math.log10(max(float(np.max(np.abs(audio))), 1e-9)), 1),
                "rms_db": round(20.0 * math.log10(max(rms, 1e-9)), 1),
            }
        meta[key] = {"label": label, "sounds": info}
        print(f"OK {label}: {len(sounds)} sons")
    (root / "paletas_meta.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
