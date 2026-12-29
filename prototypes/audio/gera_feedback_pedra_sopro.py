"""Fase 2 v3 · Feedback & Interface (100% gerado localmente, ZERO pacotes externos).

Desenhado diretamente a partir do som APROVADO da Fase 1 (A · Papel & Giz):
  - Seco, tatil, sem claque oco de brinquedo, sem marimba, sem bipe sintetico.
  - Texturas curtas e controladas que cabem na lousa escura de Neo Magispelll.

Quatro direcoes coesas e realmente distintas:
  A · Giz Fino & Lousa      (textura pura de giz/ardosia, zero tom musical)
  B · Ardosia Fosca & Feltro (grave, abafado, confortavel, aveludado)
  C · Lacre & Pergaminho     (crocante, papel grosso, selo de cera, livro)
  D · Pedra & Sopro Runico   (mineral seco + fio harmonico bem sutil nos grandes momentos)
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
RNG = np.random.default_rng(20261231)


# ---------------------------------------------------------------------------
# DSP organico (noise-first foley + amortecimento real)
# ---------------------------------------------------------------------------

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


def vbp(x: np.ndarray, freqs: np.ndarray, q: float = 2.0) -> np.ndarray:
    """Filtro passa-banda com frequencia variante no tempo."""
    n = len(x)
    y = np.zeros(n, dtype=np.float64)
    x1 = x2 = y1 = y2 = 0.0
    k = 2.0 * math.pi / SR
    for i in range(n):
        f = float(max(60.0, min(freqs[i], SR * 0.44)))
        w = f * k
        a = math.sin(w) / (2.0 * q)
        inv = 1.0 / (1.0 + a)
        xi = float(x[i])
        yi = (a * xi - a * x2 + 2.0 * math.cos(w) * y1 - (1.0 - a) * y2) * inv
        y[i] = yi
        x2, x1, y2, y1 = x1, xi, y1, yi
    return y


def bell(t: np.ndarray, c: float, w: float) -> np.ndarray:
    return np.exp(-0.5 * ((t - c) / max(w, 1e-4)) ** 2)


def ar(t: np.ndarray, att: float, dec: float, pa: float = 1.2, pd: float = 2.5) -> np.ndarray:
    a = np.clip(t / max(att, 1e-4), 0.0, 1.0) ** pa
    d = np.exp(-np.maximum(t - att, 0.0) / max(dec, 1e-4) * pd)
    return a * np.where(t < att, 1.0, d)


def grain_chalk(n: int, env: np.ndarray, dens: float = 0.06, lo: float = 1800, hi: float = 6400) -> np.ndarray:
    """Micro-particulas irregulares identicas a familia da Fase 1 (Papel & Giz)."""
    m = (RNG.random(n) < dens).astype(np.float64) * RNG.uniform(-1.0, 1.0, n)
    return (bp(m, lo, hi, 2) * 0.85 + bp(nz(n), lo * 0.8, hi, 2) * 0.25) * env


def soft_thud(t: np.ndarray, f0: float, f1: float, dec: float) -> np.ndarray:
    """Corpo fisico muito curto e seco (sem cauda musical)."""
    f = f1 + (f0 - f1) * np.exp(-t * 28.0)
    return np.sin(2.0 * math.pi * np.cumsum(f) / SR) * ar(t, 0.0015, dec, 1.0, 3.0)


def filtered_knock(n: int, f_body: float, lo: float, hi: float, dec_s: float = 0.022) -> np.ndarray:
    """Batida seca e fechada (baixa ressonancia, zero som oco de bloco)."""
    t = np.arange(n, dtype=np.float64) / SR
    burst = bp(nz(n), lo, hi, 2) * ar(t, 0.0008, dec_s, 1.0, 3.2)
    body = soft_thud(t, f_body * 1.4, f_body, dec_s * 1.6) * 0.55
    return burst + body


def mix_at(dst: np.ndarray, src: np.ndarray, t_s: float, g: float = 1.0) -> None:
    i0 = max(0, int(round(t_s * SR)))
    i1 = min(len(dst), i0 + len(src))
    if i1 > i0:
        dst[i0:i1] += src[: i1 - i0] * g


def st_pan(m: np.ndarray, p: float = 0.0) -> np.ndarray:
    ang = (p + 1.0) * math.pi * 0.25
    return np.stack([m * math.cos(ang), m * math.sin(ang)], axis=-1)


def st_pair(l: np.ndarray, r: np.ndarray, w: float = 0.45) -> np.ndarray:
    mid = 0.5 * (l + r)
    side = 0.5 * (l - r) * w
    return np.stack([mid + side, mid - side], axis=-1)


def room(st: np.ndarray, wet: float = 0.11, decay: float = 0.14) -> np.ndarray:
    if wet <= 0.0:
        return st
    n_ir = int(SR * max(decay, 0.07))
    ir = np.zeros((n_ir, 2), dtype=np.float64)
    for ms, gl, gr in [(4.0, 0.48, 0.34), (11.2, 0.24, 0.32), (19.6, 0.14, 0.11)]:
        idx = int(SR * ms / 1000.0)
        if idx < n_ir:
            ir[idx, 0] += gl
            ir[idx, 1] += gr
    tt = np.arange(n_ir, dtype=np.float64) / SR
    ir[:, 0] += lp(nz(n_ir), 3200, 2) * np.exp(-tt / (decay * 0.30)) * 0.10
    ir[:, 1] += lp(nz(n_ir), 3000, 2) * np.exp(-tt / (decay * 0.30)) * 0.10
    ir /= max(np.sqrt(np.mean(ir ** 2)) * 13.0, 1e-6)
    wl = signal.fftconvolve(st[:, 0], ir[:, 0])[: len(st) + int(SR * 0.06)]
    wr = signal.fftconvolve(st[:, 1], ir[:, 1])[: len(st) + int(SR * 0.06)]
    out = np.zeros((len(wl), 2), dtype=np.float64)
    out[: len(st)] += st * (1.0 - wet * 0.3)
    out[:, 0] += wl * wet
    out[:, 1] += wr * wet
    return out


def master(st: np.ndarray, rms_db: float = -22.0, max_pk_db: float = -4.0) -> np.ndarray:
    """Mesmo padrao de dinamica da Fase 1 aprovada: limpo, controlado, nada estridente."""
    y = hp(st, 65.0, 2)
    y = np.tanh(y * 1.15) / math.tanh(1.15)
    mono = y.mean(axis=1)
    thr = max(float(np.max(np.abs(mono))) * 0.05, 1e-5)
    act = np.abs(mono) > thr
    cur_rms = float(np.sqrt(np.mean(y[act] ** 2))) if np.any(act) else float(np.sqrt(np.mean(y ** 2)))
    if cur_rms > 1e-6:
        y *= (10.0 ** (rms_db / 20.0)) / cur_rms
    ceil = 10.0 ** (max_pk_db / 20.0)
    pk = float(np.max(np.abs(y)))
    if pk > ceil:
        y *= ceil / pk
    ni = min(int(SR * 0.002), len(y) // 4)
    no = min(int(SR * 0.015), len(y) // 3)
    if ni > 1:
        y[:ni] *= np.linspace(0.0, 1.0, ni)[:, None]
    if no > 1:
        y[-no:] *= np.linspace(1.0, 0.0, no)[:, None]
    return y


def soft_harmonic_bed(t: np.ndarray, freqs: list[float], env: np.ndarray, bright: float = 1100.0) -> np.ndarray:
    """Sopro harmonico extremamente suave e filtrado (zero timbre de sino agudo ou bipe)."""
    y = np.zeros_like(t)
    for f in freqs:
        ph = RNG.uniform(0.0, math.tau)
        # Mistura seno + um pouquinho de segunda harmonica abafada para soar organico
        y += (np.sin(math.tau * f * t + ph) + 0.16 * np.sin(math.tau * f * 2.002 * t + ph)) / len(freqs)
    breath = bp(nz(len(t)), freqs[0] * 1.1, min(bright, 2400.0), 2) * 0.22
    return lp((y + breath) * env, bright, 2)


# ---------------------------------------------------------------------------
# A · GIZ FINO & LOUSA (extensao direta e pura da Fase 1 Papel & Giz)
# ---------------------------------------------------------------------------

def build_a() -> dict[str, np.ndarray]:
    out = {}

    # ui_tap: pontinha seca de giz encostando na ardosia (curtissimo, limpo)
    t = tax(0.075)
    m = grain_chalk(len(t), ar(t, 0.001, 0.016), 0.075, 1600, 5600) * 0.9 + soft_thud(t, 280, 150, 0.015) * 0.35
    out["ui_tap"] = room(st_pan(m), 0.08, 0.10)

    # ui_toggle: risquinho curto e macio de giz virando direcao
    t = tax(0.115)
    fc = 1400 + 2100 * np.clip(t / 0.075, 0.0, 1.0)
    sw = vbp(nz(len(t)), fc, 1.6) * bell(t, 0.036, 0.018) * 0.72
    gr = grain_chalk(len(t), bell(t, 0.038, 0.020), 0.07, 1700, 6200) * 0.65
    tap = np.zeros_like(t)
    mix_at(tap, filtered_knock(int(SR * 0.05), 210, 900, 3200, 0.012), 0.048, 0.55)
    out["ui_toggle"] = room(st_pan(sw + gr + tap, 0.03), 0.09, 0.11)

    # ui_wheel_tick: micro-raspado seco (discreto, gostoso de girar rapido)
    t = tax(0.055)
    m = grain_chalk(len(t), ar(t, 0.0008, 0.010), 0.085, 2200, 6800) * 0.85 + soft_thud(t, 360, 200, 0.009) * 0.28
    out["ui_wheel_tick"] = room(st_pan(m, 0.04), 0.05, 0.07)

    # ui_equip: traco duplo rapido (encaixa na lousa!)
    t = tax(0.18)
    buf = np.zeros_like(t)
    fc = 1100 + 1800 * np.clip(t / 0.10, 0.0, 1.0)
    buf += vbp(nz(len(t)), fc, 1.6) * bell(t, 0.042, 0.022) * 0.65
    buf += grain_chalk(len(t), bell(t, 0.045, 0.024), 0.08, 1500, 5800) * 0.75
    mix_at(buf, filtered_knock(int(SR * 0.09), 165, 550, 2400, 0.022), 0.055, 0.95)
    out["ui_equip"] = room(st_pair(buf, np.roll(buf, 7), 0.35), 0.12, 0.14)

    # ui_ready: risco firme + batida abafada na ardosia (confirmacao forte e seca)
    t = tax(0.28)
    fc = 850 + 1650 * np.sin(np.clip(t / 0.16, 0.0, 1.0) * math.pi)
    stroke = vbp(nz(len(t)), fc, 1.5) * bell(t, 0.068, 0.032) * 0.82
    gr = grain_chalk(len(t), bell(t, 0.070, 0.036), 0.09, 1300, 5400) * 0.72
    thump = np.zeros_like(t)
    mix_at(thump, filtered_knock(int(SR * 0.16), 115, 280, 1800, 0.040), 0.092, 1.25)
    out["ui_ready"] = room(st_pair(stroke + gr + thump, stroke * 0.86 + gr * 0.92 + thump, 0.48), 0.15, 0.18)

    # phase_change: apagador correndo largo pela lousa + assentamento grave
    t = tax(0.48)
    fc = 520 + 1450 * np.sin(np.clip(t / 0.30, 0.0, 1.0) * math.pi)
    wipe = vbp(nz(len(t)), fc, 1.25) * bell(t, 0.15, 0.078) * 1.0
    gr = grain_chalk(len(t), bell(t, 0.155, 0.082), 0.075, 950, 4400) * 0.58
    end_th = np.zeros_like(t)
    mix_at(end_th, soft_thud(tax(0.22), 145, 72, 0.055), 0.22, 0.78)
    out["phase_change"] = room(st_pair(wipe + gr + end_th, wipe * 0.82 + gr * 0.9 + end_th, 0.62), 0.18, 0.23)

    # seal_stamp: carimbo curtinho de giz
    t = tax(0.14)
    m = filtered_knock(len(t), 155, 600, 2900, 0.020) * 0.95 + grain_chalk(len(t), ar(t, 0.002, 0.028), 0.08, 1600, 5600) * 0.55
    out["seal_stamp"] = room(st_pan(m, -0.04), 0.11, 0.13)

    # inspect_open: deslize suave de folha/lousa para perto
    t = tax(0.24)
    fc = 650 + 1500 * np.clip(t / 0.18, 0.0, 1.0)
    m = vbp(nz(len(t)), fc, 1.45) * bell(t, 0.085, 0.042) * 0.85 + grain_chalk(len(t), bell(t, 0.095, 0.036), 0.055, 1300, 4600) * 0.38
    out["inspect_open"] = room(st_pan(m, 0.03), 0.12, 0.15)

    # spell_announce: risco longo em arco acima da carta
    t = tax(0.44)
    fc = 680 + 2100 * np.sin(np.clip(t / 0.32, 0.0, 1.0) * math.pi)
    m = vbp(nz(len(t)), fc, 1.65) * bell(t, 0.155, 0.072) * 0.88 + grain_chalk(len(t), bell(t, 0.16, 0.075), 0.09, 1300, 5800) * 0.65
    mix_at(m, soft_thud(tax(0.18), 160, 78, 0.048), 0.12, 0.62)
    out["spell_announce"] = room(st_pair(m, np.roll(m, 14) * 0.88, 0.58), 0.18, 0.22)

    # reaction_alert: dois riscos rapidos e firmes de giz (chama atencao sem incomodar!)
    t = tax(0.26)
    buf = np.zeros_like(t)
    mix_at(buf, filtered_knock(int(SR * 0.09), 260, 1200, 4200, 0.015) + grain_chalk(int(SR * 0.09), ar(tax(0.09), 0.001, 0.018), 0.09), 0.0, 0.95)
    mix_at(buf, filtered_knock(int(SR * 0.11), 330, 1400, 4800, 0.018) + grain_chalk(int(SR * 0.11), ar(tax(0.11), 0.001, 0.022), 0.09), 0.098, 1.10)
    out["reaction_alert"] = room(st_pan(buf, 0.0), 0.11, 0.14)

    return {k: master(v, -21.5, -4.0) for k, v in out.items()}


# ---------------------------------------------------------------------------
# B · ARDOSIA FOSCA & FELTRO (mais grave, aveludado, suave para sessoes longas)
# ---------------------------------------------------------------------------

def build_b() -> dict[str, np.ndarray]:
    out = {}

    t = tax(0.09)
    m = filtered_knock(len(t), 160, 320, 1450, 0.018)
    out["ui_tap"] = room(st_pan(m), 0.10, 0.12)

    t = tax(0.14)
    buf = np.zeros_like(t)
    mix_at(buf, filtered_knock(int(SR * 0.08), 140, 280, 1250, 0.016), 0.0, 0.72)
    mix_at(buf, filtered_knock(int(SR * 0.09), 195, 360, 1550, 0.018), 0.048, 0.95)
    out["ui_toggle"] = room(st_pan(buf, 0.02), 0.11, 0.13)

    t = tax(0.06)
    m = filtered_knock(len(t), 235, 500, 1900, 0.010) * 0.85
    out["ui_wheel_tick"] = room(st_pan(m, 0.04), 0.06, 0.08)

    t = tax(0.20)
    buf = np.zeros_like(t)
    mix_at(buf, bp(nz(int(SR * 0.12)), 260, 1150, 2) * bell(tax(0.12), 0.04, 0.024) * 0.55, 0.0, 1.0)
    mix_at(buf, filtered_knock(int(SR * 0.15), 128, 220, 1250, 0.032), 0.035, 1.15)
    out["ui_equip"] = room(st_pair(buf, np.roll(buf, 6), 0.35), 0.14, 0.17)

    t = tax(0.32)
    th = soft_thud(t, 128, 62, 0.085) * 1.15 + lp(nz(len(t)), 780, 2) * ar(t, 0.004, 0.065) * 0.65
    felt = np.zeros_like(t)
    mix_at(felt, filtered_knock(int(SR * 0.16), 162, 260, 1300, 0.036), 0.055, 0.72)
    out["ui_ready"] = room(st_pair(th + felt, th * 0.92 + felt, 0.45), 0.18, 0.22)

    t = tax(0.52)
    fc = 260 + 780 * np.sin(np.clip(t / 0.32, 0.0, 1.0) * math.pi)
    brush = vbp(nz(len(t)), fc, 1.15) * bell(t, 0.16, 0.085) * 1.1
    sub = np.zeros_like(t)
    mix_at(sub, soft_thud(tax(0.26), 118, 54, 0.075), 0.16, 0.95)
    out["phase_change"] = room(st_pair(brush + sub, brush * 0.85 + sub, 0.58), 0.20, 0.25)

    t = tax(0.16)
    out["seal_stamp"] = room(st_pan(filtered_knock(len(t), 132, 240, 1350, 0.028), -0.03), 0.12, 0.15)

    t = tax(0.26)
    fc = 280 + 820 * np.clip(t / 0.19, 0.0, 1.0)
    m = vbp(nz(len(t)), fc, 1.25) * bell(t, 0.095, 0.048) * 0.95
    out["inspect_open"] = room(st_pan(m, 0.03), 0.14, 0.17)

    t = tax(0.46)
    fc = 260 + 980 * np.sin(np.clip(t / 0.34, 0.0, 1.0) * math.pi)
    air = vbp(nz(len(t)), fc, 1.35) * bell(t, 0.165, 0.085) * 0.95
    body = soft_thud(t, 118, 58, 0.12) * 0.82
    out["spell_announce"] = room(st_pair(air + body, np.roll(air, 12) * 0.9 + body, 0.62), 0.22, 0.28)

    t = tax(0.28)
    buf = np.zeros_like(t)
    mix_at(buf, filtered_knock(int(SR * 0.10), 198, 420, 1850, 0.020), 0.0, 0.95)
    mix_at(buf, filtered_knock(int(SR * 0.13), 248, 520, 2200, 0.024), 0.105, 1.10)
    out["reaction_alert"] = room(st_pan(buf, 0.0), 0.14, 0.17)

    return {k: master(v, -21.0, -4.0) for k, v in out.items()}


# ---------------------------------------------------------------------------
# C · LACRE & PERGAMINHO (crocante, papel grosso, livro e cera)
# ---------------------------------------------------------------------------

def paper_snap(n: int, lo: float = 1100, hi: float = 5200, dec: float = 0.018) -> np.ndarray:
    t = np.arange(n, dtype=np.float64) / SR
    env = ar(t, 0.001, dec, 1.1, 3.0)
    crisp = bp(nz(n), lo, hi, 2) * env
    crackle = bp((RNG.random(n) < 0.045).astype(np.float64) * RNG.uniform(-1, 1, n), lo * 1.2, hi * 1.2, 2) * env * 0.55
    return crisp + crackle


def build_c() -> dict[str, np.ndarray]:
    out = {}

    t = tax(0.095)
    m = paper_snap(len(t), 1200, 4800, 0.015) * 0.9 + soft_thud(t, 240, 120, 0.014) * 0.42
    out["ui_tap"] = room(st_pan(m), 0.09, 0.11)

    t = tax(0.15)
    buf = np.zeros_like(t)
    mix_at(buf, paper_snap(int(SR * 0.08), 900, 3800, 0.016), 0.0, 0.72)
    mix_at(buf, paper_snap(int(SR * 0.09), 1500, 5600, 0.016), 0.046, 0.95)
    out["ui_toggle"] = room(st_pan(buf, 0.02), 0.10, 0.12)

    t = tax(0.06)
    m = paper_snap(len(t), 1800, 6200, 0.008) * 0.85
    out["ui_wheel_tick"] = room(st_pan(m, 0.05), 0.06, 0.07)

    t = tax(0.22)
    buf = np.zeros_like(t)
    fc = 900 + 1800 * np.clip(t / 0.12, 0.0, 1.0)
    buf += vbp(nz(len(t)), fc, 1.4) * bell(t, 0.045, 0.026) * 0.65
    mix_at(buf, paper_snap(int(SR * 0.11), 850, 4200, 0.022) + soft_thud(tax(0.11), 175, 88, 0.028) * 0.75, 0.055, 1.0)
    out["ui_equip"] = room(st_pair(buf, np.roll(buf, 9), 0.42), 0.13, 0.16)

    t = tax(0.32)
    # Folha assentando + lacre firme de cera
    page = vbp(nz(len(t)), 700 + 1500 * np.sin(np.clip(t / 0.16, 0.0, 1.0) * math.pi), 1.35) * bell(t, 0.062, 0.032) * 0.75
    seal = np.zeros_like(t)
    mix_at(seal, paper_snap(int(SR * 0.18), 650, 3400, 0.032) * 0.85 + soft_thud(tax(0.18), 145, 68, 0.055) * 1.15, 0.078, 1.05)
    out["ui_ready"] = room(st_pair(page + seal, page * 0.86 + seal, 0.50), 0.16, 0.20)

    t = tax(0.50)
    # Virada larga de livro/pergaminho + capa fechando abafada
    fc = 650 + 2100 * np.sin(np.clip(t / 0.26, 0.0, 1.0) * math.pi)
    turn = vbp(nz(len(t)), fc, 1.4) * bell(t, 0.125, 0.060) * 0.95
    cr = paper_snap(len(t), 1200, 5200, 0.055) * bell(t, 0.13, 0.055) * 0.55
    close = np.zeros_like(t)
    mix_at(close, soft_thud(tax(0.24), 150, 66, 0.060) * 1.1 + lp(nz(int(SR * 0.24)), 950, 2) * ar(tax(0.24), 0.002, 0.045) * 0.72, 0.21, 1.0)
    out["phase_change"] = room(st_pair(turn + cr + close, turn * 0.82 + cr * 0.9 + close, 0.62), 0.19, 0.24)

    t = tax(0.15)
    m = paper_snap(len(t), 950, 4000, 0.022) * 0.88 + soft_thud(t, 165, 84, 0.032) * 0.82
    out["seal_stamp"] = room(st_pan(m, -0.04), 0.12, 0.14)

    t = tax(0.28)
    fc = 850 + 2050 * np.clip(t / 0.20, 0.0, 1.0)
    m = vbp(nz(len(t)), fc, 1.55) * bell(t, 0.095, 0.046) * 0.90 + paper_snap(len(t), 1600, 5400, 0.04) * bell(t, 0.11, 0.035) * 0.48
    out["inspect_open"] = room(st_pan(m, 0.03), 0.14, 0.17)

    t = tax(0.44)
    fc = 750 + 2150 * np.sin(np.clip(t / 0.30, 0.0, 1.0) * math.pi)
    m = vbp(nz(len(t)), fc, 1.65) * bell(t, 0.145, 0.068) * 0.92 + paper_snap(len(t), 1400, 5600, 0.06) * bell(t, 0.15, 0.065) * 0.55
    out["spell_announce"] = room(st_pair(m, np.roll(m, 12) * 0.9, 0.58), 0.18, 0.22)

    t = tax(0.26)
    buf = np.zeros_like(t)
    mix_at(buf, paper_snap(int(SR * 0.09), 1500, 5800, 0.015) * 1.0 + soft_thud(tax(0.09), 260, 140, 0.015) * 0.55, 0.0, 0.95)
    mix_at(buf, paper_snap(int(SR * 0.11), 1700, 6200, 0.017) * 1.05 + soft_thud(tax(0.11), 320, 175, 0.017) * 0.62, 0.098, 1.1)
    out["reaction_alert"] = room(st_pan(buf, 0.0), 0.11, 0.14)

    return {k: master(v, -21.5, -4.0) for k, v in out.items()}


# ---------------------------------------------------------------------------
# D · PEDRA & SOPRO RUNICO (mineral limpo + fio harmonico discreto nos grandes!)
# ---------------------------------------------------------------------------

def build_d() -> dict[str, np.ndarray]:
    out = {}

    # Botoes continuam secos e limpos (zero fadiga!)
    t = tax(0.08)
    m = filtered_knock(len(t), 230, 800, 3200, 0.014) * 0.9 + grain_chalk(len(t), ar(t, 0.001, 0.012), 0.05, 1800, 5200) * 0.35
    out["ui_tap"] = room(st_pan(m), 0.10, 0.12)

    t = tax(0.14)
    buf = np.zeros_like(t)
    mix_at(buf, filtered_knock(int(SR * 0.07), 205, 700, 2900, 0.012), 0.0, 0.72)
    mix_at(buf, filtered_knock(int(SR * 0.09), 275, 900, 3500, 0.015), 0.048, 0.95)
    out["ui_toggle"] = room(st_pan(buf, 0.03), 0.11, 0.13)

    t = tax(0.055)
    m = filtered_knock(len(t), 340, 1200, 4400, 0.008) * 0.82
    out["ui_wheel_tick"] = room(st_pan(m, 0.05), 0.07, 0.08)

    # Equipar: pedra assentando + sopro harmonico muito sutil (quinta quente)
    t = tax(0.28)
    st = np.zeros_like(t)
    mix_at(st, filtered_knock(int(SR * 0.14), 175, 500, 2400, 0.025), 0.0, 1.0)
    hum = soft_harmonic_bed(t, [293.66, 440.0], ar(t, 0.012, 0.12, 1.2, 2.2), 1150.0) * 0.42
    out["ui_equip"] = room(st_pair(st + hum, st * 0.9 + hum * 1.06, 0.50), 0.18, 0.23)

    # Pronto: pedra grave + quinta arcana quente e contida
    t = tax(0.42)
    st = filtered_knock(len(t), 130, 320, 1800, 0.042) * 1.1
    hum = soft_harmonic_bed(t, [220.0, 329.63, 440.0], ar(t, 0.018, 0.20, 1.3, 2.0), 1200.0) * 0.58
    out["ui_ready"] = room(st_pair(st + hum, st * 0.92 + hum * 1.08, 0.62), 0.24, 0.30)

    # Troca de fase: varrida de poeira mineral + sopro grave misterioso
    t = tax(0.60)
    fc = 420 + 1350 * np.sin(np.clip(t / 0.34, 0.0, 1.0) * math.pi)
    sw = vbp(nz(len(t)), fc, 1.45) * bell(t, 0.16, 0.085) * 0.85
    hum = soft_harmonic_bed(t, [146.83, 220.0, 293.66], bell(t, 0.24, 0.135), 980.0) * 0.68
    th = np.zeros_like(t)
    mix_at(th, soft_thud(tax(0.24), 132, 62, 0.065), 0.17, 0.72)
    out["phase_change"] = room(st_pair(sw + hum + th, sw * 0.82 + hum * 1.08 + th, 0.70), 0.26, 0.34)

    t = tax(0.18)
    m = filtered_knock(len(t), 185, 580, 2600, 0.024) * 0.92 + soft_harmonic_bed(t, [392.0], ar(t, 0.008, 0.065), 950.0) * 0.28
    out["seal_stamp"] = room(st_pan(m, -0.04), 0.16, 0.19)

    t = tax(0.28)
    fc = 540 + 1350 * np.clip(t / 0.20, 0.0, 1.0)
    sw = vbp(nz(len(t)), fc, 1.5) * bell(t, 0.095, 0.048) * 0.72
    hum = soft_harmonic_bed(t, [293.66, 440.0], bell(t, 0.12, 0.065), 1100.0) * 0.32
    out["inspect_open"] = room(st_pair(sw + hum, sw * 0.86 + hum * 1.06, 0.55), 0.20, 0.24)

    t = tax(0.52)
    fc = 460 + 1550 * np.sin(np.clip(t / 0.36, 0.0, 1.0) * math.pi)
    sw = vbp(nz(len(t)), fc, 1.6) * bell(t, 0.17, 0.085) * 0.78
    hum = soft_harmonic_bed(t, [196.0, 233.08, 293.66], bell(t, 0.21, 0.115), 1080.0) * 0.62  # menor sutil
    out["spell_announce"] = room(st_pair(sw + hum, sw * 0.85 + hum * 1.1, 0.72), 0.26, 0.34)

    t = tax(0.32)
    p1 = soft_harmonic_bed(t, [523.25], bell(t, 0.032, 0.018), 1600.0) * 0.72
    p2 = soft_harmonic_bed(t, [659.25], bell(t, 0.128, 0.022), 1850.0) * 0.82
    k1 = np.zeros_like(t)
    mix_at(k1, filtered_knock(int(SR * 0.08), 260, 1100, 3600, 0.013), 0.0, 0.62)
    mix_at(k1, filtered_knock(int(SR * 0.09), 330, 1300, 4100, 0.015), 0.098, 0.72)
    out["reaction_alert"] = room(st_pan(p1 + p2 + k1, 0.0), 0.18, 0.22)

    return {k: master(v, -21.5, -4.0) for k, v in out.items()}


def main() -> None:
    root = Path(__file__).resolve().parent
    pdir = root / "paletas"
    if pdir.exists():
        shutil.rmtree(pdir)
    palettes = {
        "a_giz_fino": ("A · Giz Fino & Lousa", build_a),
        "b_ardosia_feltro": ("B · Ardósia Fosca & Feltro", build_b),
        "c_lacre_pergaminho": ("C · Lacre & Pergaminho", build_c),
        "d_pedra_sopro": ("D · Pedra & Sopro Rúnico", build_d),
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
