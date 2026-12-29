"""Gera 4 paletas sonoras distintas para a Fase 1 (Sons de Carta) de Neo Magispelll.

Cada paleta produz os mesmos eventos de carta:
  - pick.wav        (pegar / selecionar / destacar)
  - flip.wav        (virar / revelar carta)
  - deal_slide.wav  (carta deslizando do baralho ate a mao)
  - throw_whoosh.wav (arremesso / Giro no ar)
  - throw_apex.wav  (instante mais alto do giro)
  - land_light.wav  (pouso leve, carta baixa 2-4)
  - land_heavy.wav  (pouso pesado, carta alta 8-10)
  - land_pat.wav    (tapinha de assentamento no slot)
  - return.wav      (voltar para a mao)

Saida em 48 kHz stereo float32 -> int16 WAV, normalizada por loudness (RMS ativo)
para que a comparacao entre A, B, C e D julgue timbre e identidade, nao volume.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
RNG = np.random.default_rng(20261228)


# ---------------------------------------------------------------------------
# Utilidades DSP
# ---------------------------------------------------------------------------

def t_axis(dur: float) -> np.ndarray:
    return np.arange(int(round(dur * SR)), dtype=np.float64) / SR


def noise(n: int, seed: int | None = None) -> np.ndarray:
    rng = RNG if seed is None else np.random.default_rng(seed)
    return rng.standard_normal(n)


def bandpass(x: np.ndarray, lo: float, hi: float, order: int = 3) -> np.ndarray:
    nyq = SR * 0.5
    lo = max(20.0, min(lo, nyq - 200.0))
    hi = max(lo + 40.0, min(hi, nyq - 80.0))
    sos = signal.butter(order, [lo / nyq, hi / nyq], btype="band", output="sos")
    return signal.sosfilt(sos, x)


def lowpass(x: np.ndarray, cutoff: float, order: int = 3) -> np.ndarray:
    nyq = SR * 0.5
    sos = signal.butter(order, min(cutoff, nyq - 80.0) / nyq, btype="low", output="sos")
    return signal.sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    nyq = SR * 0.5
    sos = signal.butter(order, max(20.0, cutoff) / nyq, btype="high", output="sos")
    return signal.sosfilt(sos, x)


def time_varying_bp(x: np.ndarray, freqs: np.ndarray, q: float = 2.5) -> np.ndarray:
    """Filtro passa-banda com frequencia central variavel (biquad direto)."""
    n = len(x)
    y = np.zeros(n, dtype=np.float64)
    x1 = x2 = y1 = y2 = 0.0
    two_pi_sr = 2.0 * math.pi / SR
    for i in range(n):
        f = float(max(60.0, min(freqs[i], SR * 0.45)))
        w0 = f * two_pi_sr
        sw = math.sin(w0)
        cw = math.cos(w0)
        alpha = sw / (2.0 * q)
        b0 = alpha
        b2 = -alpha
        a0 = 1.0 + alpha
        a1 = -2.0 * cw
        a2 = 1.0 - alpha
        inv_a0 = 1.0 / a0
        xi = float(x[i])
        yi = (b0 * xi + b2 * x2 - a1 * y1 - a2 * y2) * inv_a0
        y[i] = yi
        x2, x1 = x1, xi
        y2, y1 = y1, yi
    return y


def modal_ring(t: np.ndarray, modes: list[tuple[float, float, float]]) -> np.ndarray:
    """Soma de modos amortecidos: (freq_hz, decay_s, amp)."""
    out = np.zeros_like(t)
    for f, dec, amp in modes:
        phase = RNG.uniform(0.0, 2.0 * math.pi)
        out += amp * np.sin(2.0 * math.pi * f * t + phase) * np.exp(-t / max(dec, 1e-4))
    return out


def env_ar(t: np.ndarray, attack: float, decay: float, p_att: float = 1.5, p_dec: float = 2.0) -> np.ndarray:
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0) ** p_att
    d = np.exp(-np.maximum(t - attack, 0.0) / max(decay, 1e-4) * p_dec)
    return a * np.where(t < attack, 1.0, d)


def env_bell(t: np.ndarray, center: float, width: float) -> np.ndarray:
    return np.exp(-0.5 * ((t - center) / max(width, 1e-4)) ** 2)


def chalk_grain(n: int, density: float = 0.035, seed: int | None = None) -> np.ndarray:
    """Micro-impactos irregulares que simulam grao de giz raspando na lousa."""
    rng = RNG if seed is None else np.random.default_rng(seed)
    mask = (rng.random(n) < density).astype(np.float64)
    vals = rng.uniform(-1.0, 1.0, n) * mask
    return bandpass(vals, 1400, 6200, 2)


def stereo_pan(x: np.ndarray, pan: float = 0.0) -> np.ndarray:
    """Equal-power pan (-1..+1)."""
    angle = (pan + 1.0) * math.pi * 0.25
    return np.stack([x * math.cos(angle), x * math.sin(angle)], axis=-1)


def stereo_spread(x_l: np.ndarray, x_r: np.ndarray, width: float = 0.5) -> np.ndarray:
    mid = 0.5 * (x_l + x_r)
    side = 0.5 * (x_l - x_r) * width
    return np.stack([mid + side, mid - side], axis=-1)


def short_room(stereo: np.ndarray, wet: float = 0.16, decay: float = 0.22, pre_ms: float = 5.0) -> np.ndarray:
    """Reverb curto de sala de mesa (early reflections + cauda suave filtrada)."""
    if wet <= 0.0:
        return stereo
    n_ir = int(SR * max(decay, 0.08))
    ir = np.zeros((n_ir, 2), dtype=np.float64)
    # Reflexoes iniciais de mesa / paredes
    taps = [
        (pre_ms, 0.55, 0.35),
        (pre_ms + 7.2, 0.28, 0.42),
        (pre_ms + 13.7, 0.22, 0.19),
        (pre_ms + 21.3, 0.14, 0.24),
        (pre_ms + 33.1, 0.10, 0.09),
    ]
    for ms, gl, gr in taps:
        idx = int(SR * ms / 1000.0)
        if idx < n_ir:
            ir[idx, 0] += gl
            ir[idx, 1] += gr
    # Cauda difusa bem curta
    tail_t = np.arange(n_ir, dtype=np.float64) / SR
    tail_env = np.exp(-tail_t / (decay * 0.36)) * (1.0 - np.exp(-tail_t / 0.012))
    ir[:, 0] += lowpass(noise(n_ir), 4200, 2) * tail_env * 0.14
    ir[:, 1] += lowpass(noise(n_ir), 3900, 2) * tail_env * 0.14
    # Normaliza energia da IR
    ir /= max(np.sqrt(np.mean(ir ** 2)) * 12.0, 1e-6)
    wl = signal.fftconvolve(stereo[:, 0], ir[:, 0])[: len(stereo) + int(SR * 0.12)]
    wr = signal.fftconvolve(stereo[:, 1], ir[:, 1])[: len(stereo) + int(SR * 0.12)]
    out = np.zeros((len(wl), 2), dtype=np.float64)
    out[: len(stereo)] += stereo * (1.0 - wet * 0.35)
    out[:, 0] += wl * wet
    out[:, 1] += wr * wet
    return out


def soft_limit(x: np.ndarray, drive: float = 1.0, ceiling: float = 0.89) -> np.ndarray:
    y = np.tanh(x * drive) / math.tanh(drive) if drive > 0.0 else x
    peak = float(np.max(np.abs(y)))
    if peak > ceiling:
        y = y * (ceiling / peak)
    return y


def normalize_peak(x: np.ndarray, target_db: float = -3.0) -> np.ndarray:
    peak = float(np.max(np.abs(x)))
    if peak < 1e-7:
        return x
    return x * (10.0 ** (target_db / 20.0) / peak)


def fade_edges(x: np.ndarray, fi: float = 0.002, fo: float = 0.012) -> np.ndarray:
    n = len(x)
    ni = min(int(SR * fi), n // 3)
    no = min(int(SR * fo), n // 3)
    y = x.copy()
    if ni > 1:
        y[:ni] *= np.linspace(0.0, 1.0, ni)[:, None]
    if no > 1:
        y[-no:] *= np.linspace(1.0, 0.0, no)[:, None]
    return y


def pitch_sweep_sine(t: np.ndarray, f0: float, f1: float, k: float = 14.0) -> np.ndarray:
    f = f1 + (f0 - f1) * np.exp(-k * t)
    phase = 2.0 * math.pi * np.cumsum(f) / SR
    return np.sin(phase)


def add_layer(buf: np.ndarray, clip: np.ndarray, start_s: float = 0.0, gain: float = 1.0) -> None:
    i0 = int(round(start_s * SR))
    if i0 >= len(buf):
        return
    i1 = min(len(buf), i0 + len(clip))
    if i1 > i0:
        buf[i0:i1] += clip[: i1 - i0] * gain


# ---------------------------------------------------------------------------
# Paleta A: PAPEL & GIZ (tatil artesanal — lousa escura + cartolina + giz)
# ---------------------------------------------------------------------------

def build_a() -> dict[str, np.ndarray]:
    out = {}

    # pick: beliscao seco de cartolina + micro raspado de giz
    t = t_axis(0.11)
    n = len(t)
    snap = bandpass(noise(n), 900, 4200, 2) * env_ar(t, 0.002, 0.022, 1.2, 3.0)
    scrape = chalk_grain(n, 0.045) * env_ar(t, 0.006, 0.032, 1.3, 2.4) * 0.55
    body = modal_ring(t, [(290, 0.018, 0.25), (610, 0.012, 0.14)]) * env_ar(t, 0.001, 0.03, 1.0, 2.0)
    out["pick"] = short_room(stereo_pan(snap * 0.9 + scrape + body, -0.05), wet=0.10, decay=0.12)

    # flip: virada macia de papel espesso (dois tempos: levantar + virar)
    t = t_axis(0.24)
    n = len(t)
    f_curve = 850 + 2100 * np.sin(np.clip(t / 0.17, 0.0, 1.0) * math.pi)
    swish = time_varying_bp(noise(n), f_curve, q=1.9) * env_bell(t, 0.075, 0.038)
    edge = bandpass(noise(n), 2400, 6200, 2) * env_bell(t, 0.115, 0.014) * 0.55
    chalk_tail = chalk_grain(n, 0.03) * env_bell(t, 0.13, 0.035) * 0.35
    out["flip"] = short_room(stereo_pan(swish * 1.15 + edge + chalk_tail, 0.04), wet=0.14, decay=0.16)

    # deal_slide: deslize seco de papel na ardósia
    t = t_axis(0.26)
    n = len(t)
    f_curve = 620 + 1350 * (1.0 - np.exp(-t * 14.0))
    slide = time_varying_bp(noise(n), f_curve, q=1.5) * env_ar(t, 0.025, 0.14, 1.4, 2.2)
    grain = chalk_grain(n, 0.055) * env_ar(t, 0.02, 0.13, 1.2, 2.0) * 0.42
    stop = bandpass(noise(n), 500, 1800, 2) * env_bell(t, 0.17, 0.011) * 0.35
    out["deal_slide"] = short_room(stereo_spread(slide + grain + stop, slide * 0.85 + grain * 0.95 + stop, 0.55), wet=0.13, decay=0.16)

    # throw_whoosh: arraste rapido no ar com poeira de giz (doppler leve)
    t = t_axis(0.42)
    n = len(t)
    env = env_bell(t, 0.13, 0.068) * 1.1 + env_bell(t, 0.25, 0.055) * 0.45
    f1 = 420 + 2400 * np.exp(-((t - 0.12) / 0.095) ** 2)
    f2 = 750 + 2900 * np.exp(-((t - 0.22) / 0.085) ** 2)
    w_l = time_varying_bp(noise(n), f1, q=2.2) * env
    w_r = time_varying_bp(noise(n), f2, q=2.4) * env
    dust = chalk_grain(n, 0.04) * env * 0.32
    out["throw_whoosh"] = short_room(stereo_spread(w_l + dust, w_r + dust * 0.7, 0.8), wet=0.16, decay=0.20)

    # throw_apex: risco fino de giz no alto da curva
    t = t_axis(0.14)
    n = len(t)
    flick = bandpass(noise(n), 2800, 7400, 2) * env_ar(t, 0.005, 0.045, 1.3, 2.6)
    chalk = chalk_grain(n, 0.07) * env_ar(t, 0.004, 0.06, 1.2, 2.1) * 0.7
    out["throw_apex"] = short_room(stereo_pan(flick * 0.7 + chalk, 0.18), wet=0.15, decay=0.18)

    # land_light: pousinho de cartolina na ardósia
    t = t_axis(0.22)
    n = len(t)
    thump = pitch_sweep_sine(t, 195, 92, 22.0) * env_ar(t, 0.002, 0.055, 1.0, 3.0) * 0.85
    slap = bandpass(noise(n), 450, 2600, 2) * env_ar(t, 0.001, 0.028, 1.0, 3.2) * 0.9
    crumbs = chalk_grain(n, 0.05) * env_ar(t, 0.012, 0.085, 1.2, 2.3) * 0.45
    out["land_light"] = short_room(stereo_pan(thump + slap + crumbs, 0.0), wet=0.16, decay=0.20)

    # land_heavy: batida seca de papelao + estouro de giz na lousa
    t = t_axis(0.36)
    n = len(t)
    sub = pitch_sweep_sine(t, 165, 62, 16.0) * env_ar(t, 0.002, 0.11, 1.0, 2.8) * 1.15
    slate = modal_ring(t, [(230, 0.07, 0.35), (412, 0.045, 0.22), (890, 0.025, 0.12)]) * env_ar(t, 0.001, 0.14, 1.0, 2.0)
    slap = bandpass(noise(n), 320, 2900, 2) * env_ar(t, 0.001, 0.042, 1.0, 3.0) * 1.15
    crumbs = chalk_grain(n, 0.08) * env_ar(t, 0.014, 0.16, 1.3, 2.2) * 0.65
    out["land_heavy"] = short_room(stereo_spread(sub + slate + slap + crumbs, sub + slate * 0.8 + slap * 0.9 + chalk_grain(n, 0.07) * env_ar(t, 0.018, 0.15) * 0.55, 0.45), wet=0.22, decay=0.26)

    # land_pat: tapinha leve para assentar a carta
    t = t_axis(0.14)
    n = len(t)
    tap = pitch_sweep_sine(t, 240, 125, 28.0) * env_ar(t, 0.002, 0.036, 1.0, 3.0) * 0.65
    paper = bandpass(noise(n), 800, 3400, 2) * env_ar(t, 0.001, 0.024, 1.0, 3.0) * 0.55
    out["land_pat"] = short_room(stereo_pan(tap + paper, 0.02), wet=0.12, decay=0.14)

    # return: puxada macia de volta para a mao
    t = t_axis(0.24)
    n = len(t)
    f_curve = 2200 - 1350 * np.clip(t / 0.20, 0.0, 1.0)
    pull = time_varying_bp(noise(n), f_curve, q=1.9) * env_bell(t, 0.09, 0.048)
    end_tap = bandpass(noise(n), 1100, 3800, 2) * env_bell(t, 0.15, 0.012) * 0.45
    out["return"] = short_room(stereo_pan(pull + end_tap, -0.08), wet=0.12, decay=0.15)

    return {k: fade_edges(normalize_peak(soft_limit(v, 1.25), -3.0)) for k, v in out.items()}


# ---------------------------------------------------------------------------
# Paleta B: PEDRA & MADEIRA (taverna medieval — peso, carvalho, ardosia)
# ---------------------------------------------------------------------------

def build_b() -> dict[str, np.ndarray]:
    out = {}

    # pick: estalo grave e firme de ficha/carta pesada sobre madeira
    t = t_axis(0.12)
    n = len(t)
    knock = modal_ring(t, [(178, 0.026, 0.55), (348, 0.018, 0.28), (710, 0.010, 0.14)]) * env_ar(t, 0.001, 0.05, 1.0, 2.0)
    edge = bandpass(noise(n), 420, 1900, 2) * env_ar(t, 0.001, 0.018, 1.0, 3.0) * 0.65
    out["pick"] = short_room(stereo_pan(knock + edge, -0.06), wet=0.16, decay=0.18)

    # flip: carta grossa virando com corpo grave
    t = t_axis(0.28)
    n = len(t)
    f_curve = 380 + 980 * np.sin(np.clip(t / 0.20, 0.0, 1.0) * math.pi)
    whoosh = time_varying_bp(noise(n), f_curve, q=1.5) * env_bell(t, 0.095, 0.048) * 1.1
    wood = modal_ring(t, [(145, 0.032, 0.35), (295, 0.02, 0.16)]) * env_bell(t, 0.135, 0.015) * 0.9
    out["flip"] = short_room(stereo_pan(whoosh + wood, 0.05), wet=0.22, decay=0.26)

    # deal_slide: arraste denso de madeira/feltro escuro
    t = t_axis(0.28)
    n = len(t)
    f_curve = 280 + 720 * (1.0 - np.exp(-t * 11.0))
    rub = time_varying_bp(noise(n), f_curve, q=1.3) * env_ar(t, 0.03, 0.16, 1.5, 2.2)
    low = lowpass(noise(n), 420, 2) * env_ar(t, 0.025, 0.15, 1.4, 2.2) * 0.55
    stop = modal_ring(t, [(128, 0.03, 0.3)]) * env_bell(t, 0.18, 0.014)
    out["deal_slide"] = short_room(stereo_spread(rub + low + stop, rub * 0.85 + low + stop * 0.8, 0.45), wet=0.20, decay=0.25)

    # throw_whoosh: vento grave e largo, peso de lamina/placa
    t = t_axis(0.46)
    n = len(t)
    env = env_bell(t, 0.14, 0.075) * 1.1 + env_bell(t, 0.27, 0.065) * 0.55
    f1 = 190 + 1150 * np.exp(-((t - 0.14) / 0.105) ** 2)
    f2 = 280 + 1350 * np.exp(-((t - 0.25) / 0.10) ** 2)
    w_l = time_varying_bp(noise(n), f1, q=1.7) * env
    w_r = time_varying_bp(noise(n), f2, q=1.9) * env
    air = lowpass(noise(n), 550, 2) * env * 0.45
    out["throw_whoosh"] = short_room(stereo_spread(w_l + air, w_r + air * 0.8, 0.72), wet=0.24, decay=0.30)

    # throw_apex: estalo seco de ar virando
    t = t_axis(0.16)
    n = len(t)
    crack = bandpass(noise(n), 900, 3200, 2) * env_ar(t, 0.002, 0.032, 1.0, 3.0) * 0.8
    body = modal_ring(t, [(240, 0.025, 0.32), (510, 0.015, 0.16)]) * env_ar(t, 0.001, 0.05, 1.0, 2.0)
    out["throw_apex"] = short_room(stereo_pan(crack + body, 0.15), wet=0.22, decay=0.24)

    # land_light: toc seco em mesa de carvalho
    t = t_axis(0.28)
    n = len(t)
    wood = modal_ring(t, [(118, 0.065, 0.65), (218, 0.042, 0.38), (446, 0.024, 0.18)]) * env_ar(t, 0.001, 0.16, 1.0, 1.8)
    thud = pitch_sweep_sine(t, 155, 68, 20.0) * env_ar(t, 0.002, 0.075, 1.0, 2.6) * 0.9
    hit = bandpass(noise(n), 280, 1500, 2) * env_ar(t, 0.001, 0.024, 1.0, 3.2) * 0.75
    out["land_light"] = short_room(stereo_pan(wood + thud + hit, 0.0), wet=0.24, decay=0.30)

    # land_heavy: pancada pesada de pedra e carvalho com subgrave limpo
    t = t_axis(0.48)
    n = len(t)
    sub = pitch_sweep_sine(t, 128, 46, 12.5) * env_ar(t, 0.002, 0.16, 1.0, 2.6) * 1.4
    stone = modal_ring(t, [(96, 0.14, 0.55), (184, 0.085, 0.42), (312, 0.055, 0.25), (620, 0.028, 0.12)]) * env_ar(t, 0.001, 0.26, 1.0, 1.8)
    impact = bandpass(noise(n), 180, 1900, 2) * env_ar(t, 0.001, 0.055, 1.0, 2.9) * 1.05
    rattle = bandpass(noise(n), 600, 2400, 2) * env_bell(t, 0.095, 0.022) * 0.28
    out["land_heavy"] = short_room(stereo_spread(sub + stone + impact + rattle, sub + stone * 0.85 + impact * 0.95, 0.42), wet=0.28, decay=0.38)

    # land_pat: assentamento firme em madeira
    t = t_axis(0.18)
    n = len(t)
    wood = modal_ring(t, [(136, 0.04, 0.5), (272, 0.022, 0.24)]) * env_ar(t, 0.001, 0.09, 1.0, 2.0)
    thud = pitch_sweep_sine(t, 160, 82, 24.0) * env_ar(t, 0.002, 0.045, 1.0, 2.8) * 0.65
    out["land_pat"] = short_room(stereo_pan(wood + thud, 0.02), wet=0.18, decay=0.22)

    # return: recolher pesado e abafado
    t = t_axis(0.26)
    n = len(t)
    f_curve = 1250 - 780 * np.clip(t / 0.22, 0.0, 1.0)
    pull = time_varying_bp(noise(n), f_curve, q=1.5) * env_bell(t, 0.10, 0.055)
    knock = modal_ring(t, [(152, 0.028, 0.35), (304, 0.018, 0.16)]) * env_bell(t, 0.16, 0.016)
    out["return"] = short_room(stereo_pan(pull + knock, -0.07), wet=0.18, decay=0.22)

    return {k: fade_edges(normalize_peak(soft_limit(v, 1.45), -3.0)) for k, v in out.items()}


# ---------------------------------------------------------------------------
# Paleta C: RUNA & PERGAMINHO (arcano sutil — pergaminho + sino/cristal leve)
# ---------------------------------------------------------------------------

def build_c() -> dict[str, np.ndarray]:
    out = {}

    # pick: farfalhar de pergaminho + micro cintilacao rúnica (quinta limpa)
    t = t_axis(0.20)
    n = len(t)
    parch = bandpass(noise(n), 1200, 4800, 2) * env_ar(t, 0.003, 0.032, 1.2, 2.6) * 0.65
    chime = modal_ring(t, [(1046.5, 0.075, 0.24), (1568.0, 0.052, 0.14), (2637.0, 0.028, 0.06)]) * env_ar(t, 0.003, 0.16, 1.1, 1.8)
    out["pick"] = short_room(stereo_spread(parch + chime, parch * 0.9 + chime * 1.08, 0.6), wet=0.24, decay=0.28)

    # flip: virada de folha com sopro harmonico leve
    t = t_axis(0.32)
    n = len(t)
    f_curve = 950 + 2200 * np.sin(np.clip(t / 0.22, 0.0, 1.0) * math.pi)
    swish = time_varying_bp(noise(n), f_curve, q=2.1) * env_bell(t, 0.085, 0.042) * 0.85
    shimmer = modal_ring(t, [(659.25, 0.12, 0.18), (987.77, 0.09, 0.14), (1318.5, 0.065, 0.08)]) * env_ar(t, 0.04, 0.24, 1.5, 1.8)
    out["flip"] = short_room(stereo_spread(swish + shimmer, swish * 0.88 + shimmer * 1.06, 0.68), wet=0.28, decay=0.34)

    # deal_slide: pergaminho correndo com fiapo de ressonancia
    t = t_axis(0.30)
    n = len(t)
    f_curve = 780 + 1650 * (1.0 - np.exp(-t * 12.0))
    slide = time_varying_bp(noise(n), f_curve, q=1.8) * env_ar(t, 0.022, 0.14, 1.4, 2.1) * 0.8
    air = modal_ring(t, [(587.33, 0.11, 0.11), (880.0, 0.08, 0.08)]) * env_ar(t, 0.03, 0.18, 1.6, 1.9)
    out["deal_slide"] = short_room(stereo_spread(slide + air, slide * 0.82 + air * 1.1, 0.65), wet=0.25, decay=0.32)

    # throw_whoosh: assobio etereo girando (formante + vento)
    t = t_axis(0.48)
    n = len(t)
    env = env_bell(t, 0.14, 0.075) * 1.05 + env_bell(t, 0.28, 0.068) * 0.5
    f_sweep = 480 + 1700 * np.exp(-((t - 0.14) / 0.10) ** 2)
    wind = time_varying_bp(noise(n), f_sweep, q=3.8) * env * 0.9
    harm = time_varying_bp(noise(n), f_sweep * 2.0, q=5.5) * env * 0.45
    tone_f = 440.0 + 330.0 * np.sin(np.clip(t / 0.36, 0.0, 1.0) * math.pi)
    phase = 2.0 * math.pi * np.cumsum(tone_f) / SR
    tone = np.sin(phase) * env * 0.18
    out["throw_whoosh"] = short_room(stereo_spread(wind + tone, wind * 0.8 + harm + tone * 0.9, 0.88), wet=0.32, decay=0.38)

    # throw_apex: centelha rúnica curta (sino alto)
    t = t_axis(0.28)
    n = len(t)
    bell = modal_ring(t, [(1318.5, 0.12, 0.28), (1975.5, 0.09, 0.16), (2637.0, 0.055, 0.10)]) * env_ar(t, 0.002, 0.22, 1.0, 1.6)
    dust = bandpass(noise(n), 3200, 8200, 2) * env_ar(t, 0.003, 0.05, 1.2, 2.4) * 0.28
    out["throw_apex"] = short_room(stereo_spread(bell + dust, bell * 0.92 + dust * 1.1, 0.72), wet=0.32, decay=0.40)

    # land_light: pouso leve com nota cristalina discreta
    t = t_axis(0.34)
    n = len(t)
    thump = pitch_sweep_sine(t, 210, 95, 22.0) * env_ar(t, 0.002, 0.055, 1.0, 2.8) * 0.65
    paper = bandpass(noise(n), 600, 2800, 2) * env_ar(t, 0.001, 0.025, 1.0, 3.0) * 0.55
    rune = modal_ring(t, [(523.25, 0.15, 0.24), (783.99, 0.11, 0.16), (1568.0, 0.06, 0.08)]) * env_ar(t, 0.004, 0.28, 1.1, 1.7)
    out["land_light"] = short_room(stereo_spread(thump + paper + rune, thump + paper * 0.9 + rune * 1.05, 0.62), wet=0.30, decay=0.36)

    # land_heavy: acorde rúnico grave + impacto de pergaminho selado
    t = t_axis(0.56)
    n = len(t)
    sub = pitch_sweep_sine(t, 150, 58, 14.0) * env_ar(t, 0.002, 0.14, 1.0, 2.6) * 0.95
    slap = bandpass(noise(n), 350, 2600, 2) * env_ar(t, 0.001, 0.04, 1.0, 2.9) * 0.7
    chord = modal_ring(t, [(196.0, 0.24, 0.34), (293.66, 0.20, 0.24), (392.0, 0.16, 0.18), (587.33, 0.11, 0.14), (1174.66, 0.075, 0.09)]) * env_ar(t, 0.003, 0.42, 1.1, 1.5)
    out["land_heavy"] = short_room(stereo_spread(sub + slap + chord, sub + slap * 0.85 + chord * 1.08, 0.75), wet=0.34, decay=0.45)

    # land_pat: toque de selo leve
    t = t_axis(0.22)
    n = len(t)
    tap = pitch_sweep_sine(t, 240, 120, 25.0) * env_ar(t, 0.002, 0.036, 1.0, 3.0) * 0.5
    rune = modal_ring(t, [(659.25, 0.09, 0.20), (1318.5, 0.055, 0.08)]) * env_ar(t, 0.002, 0.16, 1.0, 1.8)
    out["land_pat"] = short_room(stereo_pan(tap + rune, 0.02), wet=0.25, decay=0.28)

    # return: recolher magico suave (quarta descendente discreta)
    t = t_axis(0.28)
    n = len(t)
    f_curve = 2100 - 1100 * np.clip(t / 0.22, 0.0, 1.0)
    pull = time_varying_bp(noise(n), f_curve, q=2.2) * env_bell(t, 0.095, 0.048) * 0.65
    chime = modal_ring(t, [(783.99, 0.10, 0.14), (587.33, 0.13, 0.16)]) * env_ar(t, 0.015, 0.22, 1.3, 1.8)
    out["return"] = short_room(stereo_spread(pull + chime, pull * 0.9 + chime * 1.06, 0.6), wet=0.26, decay=0.30)

    return {k: fade_edges(normalize_peak(soft_limit(v, 1.15), -3.0)) for k, v in out.items()}


# ---------------------------------------------------------------------------
# Paleta D: ESTALO SECO & AGIL (arcade / mobile crisp — transientes limpos)
# ---------------------------------------------------------------------------

def build_d() -> dict[str, np.ndarray]:
    out = {}

    # pick: clique tatil rapido e super legivel no alto-falante do celular
    t = t_axis(0.08)
    n = len(t)
    tick = pitch_sweep_sine(t, 1280, 520, 48.0) * env_ar(t, 0.0008, 0.018, 1.0, 3.2) * 0.72
    snap = highpass(bandpass(noise(n), 2200, 7200, 2), 1800) * env_ar(t, 0.0006, 0.011, 1.0, 3.5) * 0.75
    out["pick"] = short_room(stereo_pan(tick + snap, 0.0), wet=0.05, decay=0.08)

    # flip: riffle/estalo agil de baralho de magico
    t = t_axis(0.16)
    n = len(t)
    f_curve = 1400 + 3600 * np.sin(np.clip(t / 0.11, 0.0, 1.0) * math.pi)
    zip_n = time_varying_bp(noise(n), f_curve, q=2.6) * env_bell(t, 0.052, 0.022) * 1.1
    pop = pitch_sweep_sine(t, 760, 340, 38.0) * env_bell(t, 0.072, 0.009) * 0.45
    out["flip"] = short_room(stereo_pan(zip_n + pop, 0.05), wet=0.06, decay=0.09)

    # deal_slide: chicotinho curto e nitido
    t = t_axis(0.17)
    n = len(t)
    f_curve = 1100 + 2600 * (1.0 - np.exp(-t * 22.0))
    zip_s = time_varying_bp(noise(n), f_curve, q=2.2) * env_ar(t, 0.008, 0.075, 1.2, 2.6)
    tick = bandpass(noise(n), 2400, 6800, 2) * env_bell(t, 0.095, 0.007) * 0.5
    out["deal_slide"] = short_room(stereo_spread(zip_s + tick, zip_s * 0.9 + tick, 0.45), wet=0.06, decay=0.09)

    # throw_whoosh: zing rapido e aerodinamico
    t = t_axis(0.32)
    n = len(t)
    env = env_bell(t, 0.10, 0.048) * 1.25 + env_bell(t, 0.20, 0.036) * 0.4
    f_sweep = 950 + 3600 * np.exp(-((t - 0.10) / 0.068) ** 2)
    z_l = time_varying_bp(noise(n), f_sweep, q=3.0) * env
    z_r = time_varying_bp(noise(n), f_sweep * 1.18, q=3.0) * env
    tone = pitch_sweep_sine(t, 640, 260, 14.0) * env * 0.14
    out["throw_whoosh"] = short_room(stereo_spread(z_l + tone, z_r + tone, 0.72), wet=0.08, decay=0.11)

    # throw_apex: ping fino e agudo, resposta instantanea
    t = t_axis(0.11)
    n = len(t)
    ping = pitch_sweep_sine(t, 1680, 1220, 32.0) * env_ar(t, 0.001, 0.035, 1.0, 2.6) * 0.52
    snap = bandpass(noise(n), 3800, 8800, 2) * env_ar(t, 0.0008, 0.014, 1.0, 3.2) * 0.5
    out["throw_apex"] = short_room(stereo_pan(ping + snap, 0.12), wet=0.07, decay=0.10)

    # land_light: "thwip-pop" elastico e limpo
    t = t_axis(0.18)
    n = len(t)
    pop = pitch_sweep_sine(t, 360, 145, 34.0) * env_ar(t, 0.001, 0.048, 1.0, 2.8) * 1.0
    crack = bandpass(noise(n), 1200, 5200, 2) * env_ar(t, 0.0007, 0.016, 1.0, 3.4) * 0.85
    out["land_light"] = short_room(stereo_pan(pop + crack, 0.0), wet=0.08, decay=0.10)

    # land_heavy: punch seco e definido (corta bem em celular!)
    t = t_axis(0.28)
    n = len(t)
    punch = pitch_sweep_sine(t, 285, 78, 22.0) * env_ar(t, 0.001, 0.088, 1.0, 2.7) * 1.3
    crack = bandpass(noise(n), 950, 5800, 2) * env_ar(t, 0.0007, 0.025, 1.0, 3.2) * 1.05
    click = modal_ring(t, [(640, 0.018, 0.25), (1420, 0.012, 0.16)]) * env_ar(t, 0.0005, 0.04, 1.0, 2.5)
    out["land_heavy"] = short_room(stereo_spread(punch + crack + click, punch + crack * 0.92 + click, 0.35), wet=0.10, decay=0.13)

    # land_pat: clique suave de confirmacao
    t = t_axis(0.11)
    n = len(t)
    pop = pitch_sweep_sine(t, 480, 240, 42.0) * env_ar(t, 0.001, 0.026, 1.0, 3.0) * 0.72
    tick = bandpass(noise(n), 1800, 6200, 2) * env_ar(t, 0.0007, 0.012, 1.0, 3.4) * 0.55
    out["land_pat"] = short_room(stereo_pan(pop + tick, 0.0), wet=0.06, decay=0.09)

    # return: zip reverso bem curto
    t = t_axis(0.15)
    n = len(t)
    f_curve = 3200 - 2000 * np.clip(t / 0.12, 0.0, 1.0)
    zip_r = time_varying_bp(noise(n), f_curve, q=2.5) * env_bell(t, 0.06, 0.028) * 0.95
    tick = pitch_sweep_sine(t, 920, 560, 42.0) * env_bell(t, 0.10, 0.008) * 0.35
    out["return"] = short_room(stereo_pan(zip_r + tick, -0.05), wet=0.06, decay=0.09)

    return {k: fade_edges(normalize_peak(soft_limit(v, 1.5), -3.0)) for k, v in out.items()}


def main() -> None:
    root = Path(__file__).resolve().parent
    palettes = {
        "a_papel_giz": ("A · Papel & Giz", build_a),
        "b_pedra_madeira": ("B · Pedra & Madeira", build_b),
        "c_runa_pergaminho": ("C · Runa & Pergaminho", build_c),
        "d_estalo_agil": ("D · Estalo Seco & Ágil", build_d),
    }
    meta = {}
    for key, (label, fn) in palettes.items():
        d = root / "paletas" / key
        d.mkdir(parents=True, exist_ok=True)
        sounds = fn()
        info = {}
        for name, audio in sounds.items():
            path = d / f"{name}.wav"
            sf.write(str(path), audio, SR, subtype="PCM_16")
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
