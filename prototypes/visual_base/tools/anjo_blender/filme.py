"""Filma os gestos no Blender aberto (Blender MCP), entrando e saindo do Parado como o jogo toca:
mistura de .05 s para entrar no gesto, .15 s para voltar, e o Parado recomeca do zero depois dele.

    import filme; filme.linha("laugh"); filme.filma("laugh", 1, 300)"""
import os

import bpy

import anima as A

ANTES, DEPOIS = 33, 66                          # quadros de Parado antes e depois


def linha(nome):
    """Linha do tempo no editor NLA. Devolve quantos quadros tem; o fim emenda no comeco."""
    a, sc = A.arm(), bpy.context.scene
    ad = a.animation_data
    ad.action = None
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    acoes = bpy.data.actions
    n0 = int(acoes["idle"].frame_range[1]) - 1

    def faixa(t, acao, ini, de, quantos, entra=0, sai=0, modo="NOTHING"):
        s = t.strips.new(acao, int(ini), acoes[acao])
        s.action_slot = acoes[acao].slots[0]
        s.use_auto_blend = False
        s.action_frame_start, s.action_frame_end = de, de + quantos
        s.frame_start = ini
        s.extrapolation, s.blend_type = modo, "REPLACE"
        s.blend_in, s.blend_out = entra, sai
        return s

    if nome == "idle":
        t = ad.nla_tracks.new()
        faixa(t, "idle", 1, 1, n0, modo="HOLD")
        total = n0
    else:
        act = acoes[nome]
        voltas = 2 if act["laco"] else 1
        dur = (int(act.frame_range[1]) - 1) * voltas
        p, q, r = ad.nla_tracks.new(), ad.nla_tracks.new(), ad.nla_tracks.new()
        faixa(p, "idle", 1, 1 + DEPOIS, ANTES + 9, modo="HOLD")           # o Parado segue vivo por baixo da entrada
        faixa(q, "idle", 1 + ANTES + dur, 1, DEPOIS)
        faixa(r, nome, 1 + ANTES, 1, dur + 9, 9 if act["laco"] else 3, 9)  # o ultimo quadro segura enquanto mistura
        total = ANTES + dur + DEPOIS
    sc.frame_start, sc.frame_end = 1, total
    return total


def filma(nome, de, ate, pasta=None):
    """Grava os quadros de..ate da linha do tempo, com fundo transparente."""
    sc = bpy.context.scene
    pasta = pasta or os.path.join(A.SAIDA, "q", nome)
    os.makedirs(pasta, exist_ok=True)
    antes = sc.render.filepath, sc.frame_start, sc.frame_end
    cam, alto = sc.camera.data, 1930 if nome.startswith("throw") else 960      # o lancamento desce ate a mesa
    sc.render.resolution_percentage, sc.render.resolution_y = 100, alto
    cam.sensor_fit, cam.shift_y = "HORIZONTAL", -(alto - 960) / 2 / 960
    sc.render.filepath, sc.frame_start, sc.frame_end = os.path.join(pasta, ""), de, ate
    bpy.ops.render.render(animation=True)
    sc.render.filepath, sc.frame_start, sc.frame_end = antes
    sc.render.resolution_y, cam.sensor_fit, cam.shift_y = 960, "AUTO", 0
