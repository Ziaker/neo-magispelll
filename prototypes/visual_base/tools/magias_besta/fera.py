"""O movimento do Roubo Brutal (K da Besta) = Naco e da Furia Selvagem (o Monstro dela) = Rugido, Juba e Cisao. A maquina de animar e exportar e a de magias_anjo_blender/magias.py.
Rodar no Blender aberto: runpy.run_path(P)["roda"](). Grava assets/spells/fera.json. Os canais de cada peca estao em scripts/debug/magias/naco.gd, rugido.gd, juba.gd e cisao.gd.
A medicao usa o Motion Lens 2.0: a nota antiga, os principios de animacao (antecipacao, pausas e arcos) e a balistica das quedas."""
import bpy, importlib.util, json, os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, *[".."] * 4))

GARRADA = "0 z 0 x 0 | .08 z 0 x 0 | .20 z 1 entra | .17 x 0 | .36 x 1 sai"
FEITICOS = {
    # Garras cortam a mesa em volta das duas cartas, agarram o pedaco, arrancam depois de dois puxoes, giram meia-volta e o cravam no buraco.
    # C = corte (z ponta, x cauda). G = garras (sy saem, sx fecham). T = o pedaco (z mesa->palco, y puxao, r giro, sx tamanho). R = os reforcos no ar.
    "naco": (2.85, -1, {
        "S1": GARRADA,
        "C": "0 z 0 x 0 | .20 z 0 | .52 z 1 vai | .40 x 0 | .70 x 1 sai",
        "G": "0 sy 0 sx 0 | .48 sy 0 sx 0 | .58 sy 1.15 sai | .64 sy 1 sx 0 | .71 sx 1 entra | 1.96 sx 1 sy 1 | 2.02 sx .2 sai | 2.12 sy 0 entra",
        "T": "0 z 0 y 0 r 0 sx 1 | .70 y 0 r 0 | .78 y .15 r 2.5 sai | .85 y .02 r -1 entra | .93 y .24 r -3 sai | .98 y .10 r 0 entra | 1.00 z 0 sx 1 | 1.07 z .20 entra | 1.23 z 1.05 y 0 r -16 sx 1.05 sai | 1.28 z 1 r -21 sx 1 | 1.58 r 192 vai | 1.70 r 178 sai | 1.80 r 180 z 1 sx 1 | 1.90 z 1.10 sx 1.09 vai | 2.02 z 0 sx 1 entra",
        "R": "0 y 0 r 0 sx 1 | .98 y 0 r 0 | 1.18 y 1.15 r 14 sai | 1.45 y 1 r 4 | 1.78 y 1.10 r -6 | 2.08 y 0 r 0 entra"}),
    # O Coringa da uma garrada na carta. Ela sobe com o corte aberto, bate como um coracao duas vezes, o corte vira boca e ruge x2; a boca se fecha e a carta volta.
    # J = Coringa (z vai a carta, x volta para a Zona). K = garrada. A = subida. B = corpo (sx tamanho, r giro). M = boca (sy abre). G = garras dos lados. N = o x2 (sx tamanho). V = volta.
    "rugido": (2.70, -1, {
        "J": "0 z 0 r 0 x 0 sx 1 | .07 z -.10 r -10 | .19 z 1 r 16 entra | .30 z .96 r 10 sai | .34 x 0 | .60 x 1 entra",
        "K": "0 z 0 x 0 | .12 z 0 x 0 | .23 z 1 entra | .21 x 0 | .40 x 1 sai",
        "A": "0 z 0 r 0 | .30 z 0 r 0 | .56 z 1 r -8 sai | .62 r 5 sai | .72 r 0",
        "B": "0 sx 1 r 0 | .66 sx 1 | .73 sx 1.13 sai | .84 sx 1.02 | .92 sx 1.03 | .99 sx 1.22 sai | 1.08 sx 1.10 | 1.20 sx .97 r 4 vai | 1.29 sx 1.36 r -3 sai | 1.40 sx 1.28 r 1 | 1.64 sx 1.33 r -1 | 1.70 sx 1.40 | 1.76 sx 1.12 r 0 entra | 1.84 sx 1.24 sai | 1.94 sx 1.18",
        "M": "0 sy 0 | .66 sy .04 | .73 sy .20 sai | .84 sy .09 | .92 sy .09 | .99 sy .30 sai | 1.08 sy .16 | 1.20 sy .02 vai | 1.29 sy 1.14 sai | 1.38 sy .92 | 1.52 sy 1.02 | 1.66 sy 1.10 | 1.72 sy 1.12 | 1.76 sy 0 entra",
        "G": "0 sy 0 | .97 sy 0 | 1.04 sy .55 sai | 1.20 sy .40 | 1.29 sy 1.15 sai | 1.40 sy 1 | 1.72 sy 1.05 | 1.80 sy .7 | 2.00 sy .6 | 2.10 sy 0 entra",
        "N": "0 sx 0 r 0 | 1.24 sx 0 r -14 | 1.38 sx 1.18 r 5 sai | 1.48 sx 1 r 0 | 1.70 sx 1.07 r 1 | 1.76 sx .8 r 0 entra | 1.84 sx .92 sai | 2.10 sx .9 | 2.40 sx .9",
        "V": "0 z 0 r 0 sx 1 | 1.92 z 0 r 0 | 2.00 z -.07 r -5 | 2.18 z 1 r 0 entra"}),
    # O Coringa ronda a carta e risca a mesa; os riscos se enrolam nela e a apertam ate ela estourar numa juba, que fica depois do efeito.
    # J = Coringa (z chega, r graus da ronda, x volta). K = o risco da ronda. A = subida. B = corpo (sx tamanho, sy largura, r giro). W = lacos (z riscados, sx folga). M = juba (sy). N = x2 (z riscado, sx tamanho). V = volta.
    "juba": (2.80, -1, {
        "J": "0 z 0 r 0 x 0 sx 1 | .13 z 1 sai | .11 r 0 | .56 r 470 vai | .58 x 0 | .84 x 1 entra",
        "K": "0 z 0 x 0 | .12 z 0 | .56 z 1 vai | .30 x 0 | .82 x 1 entra",
        "A": "0 z 0 r 0 | .52 z 0 r 0 | .80 z 1 r -7 sai | .88 r 0",
        "B": "0 sx 1 sy 1 r 0 | .86 sx 1 sy 1 | .94 sy .93 sai | 1.02 sy .96 | 1.10 sy .86 sai | 1.22 sx .94 sy .84 r 2 | 1.31 sx 1.38 sy 1.06 r -3 sai | 1.42 sx 1.24 sy 1 r 0 | 1.62 sx 1.28 r 1 | 1.88 sx 1.24 r 0 | 1.98 sx 1.30",
        "W": "0 z 0 sx 1.6 | .58 z 0 sx 1.6 | .92 z 1 sx 1.32 vai | 1.00 sx 1.10 sai | 1.05 sx 1.18 | 1.14 sx 1.02 sai | 1.24 sx .98",
        "M": "0 sy 0 | 1.23 sy 0 | 1.33 sy 1.26 sai | 1.46 sy 1.02 | 1.62 sy 1.18 | 1.80 sy 1.06 | 1.98 sy 1.22 | 2.20 sy .80 entra",
        "N": "0 z 0 sx 1 | 1.40 z 0 | 1.66 z 1 lin | 1.64 sx 1 | 1.70 sx 1.16 sai | 1.80 sx 1 | 2.20 sx 1",
        "V": "0 z 0 r 0 sx 1 | 1.94 z 0 r 0 | 2.02 z -.07 r -5 | 2.20 z 1 r 0 entra"}),
    # O Coringa racha a carta; garras puxam as metades; cada uma cria o lado que falta e as duas batem uma na outra e viram uma.
    # J = Coringa (z chega, y golpe, r perfil, x volta). K = o talho. A = subida. H = metades (z afastamento, y altura, r inclinacao, sx tamanho). G = garras da fenda. R = o lado novo (z). M = a carta unida (sx tamanho, z as duas atras, r giro). N = x2. V = volta.
    "cisao": (2.80, -1, {
        "J": "0 z 0 y 0 r 0 x 0 sx 1 | .14 z 1 r 78 sai | .13 y 0 | .16 y -.10 | .23 y 1 entra | .34 x 0 | .60 x 1 entra",
        "K": "0 z 0 x 0 | .16 z 0 x 0 | .24 z 1 entra | .23 x 0 | .42 x 1 sai",
        "A": "0 z 0 r 0 | .28 z 0 r 0 | .52 z 1 r -6 sai | .56 r 0",
        "H": "0 z 0 y 0 r 0 sx 1 | .56 z 0 r 0 | .64 z .085 r 2 sai | .71 z .035 r .5 | .81 z .20 r 6 sai | .88 z .13 r 4 | .94 z .17 r 5 | 1.04 z .82 y .05 r 15 sai | 1.14 z .70 y 0 r 7 | 1.34 z .70 r 5 sx 1 | 1.40 sx 1.08 sai | 1.54 z .84 r 13 sx 1.02 vai | 1.64 z .02 r 0 sx 1.1 entra",
        "G": "0 sy 0 | .50 sy 0 | .57 sy 1.15 sai | .64 sy 1 | .94 sy 1.08 | 1.04 sy 0 entra",
        "R": "0 z 0 | 1.06 z 0 | 1.36 z .56 vai",
        "M": "0 sx 1 z 1 r 0 | 1.64 sx 1 z 1 r 0 | 1.72 sx 1.42 z 1 r -3 sai | 1.84 sx 1.26 r 0 | 1.88 z .85 | 2.00 z 0 sx 1.30 entra",
        "N": "0 z 0 sx 1 | 1.68 z 0 | 1.88 z 1 lin | 1.90 sx 1.15 | 1.98 sx 1 sai | 2.20 sx 1",
        "V": "0 z 0 r 0 sx 1 | 1.96 z 0 r 0 | 2.04 z -.07 r -5 | 2.20 z 1 r 0 entra"}),
}
MEDIR = {"naco": "T R", "rugido": "J B M N", "juba": "J B M W", "cisao": "J H M"}
CAI = {"naco": "R", "rugido": "V", "juba": "V", "cisao": "V"}  # as que caem de verdade: a balistica as mede


def maquina():
    s = importlib.util.spec_from_file_location("magias_base_fera", os.path.join(RAIZ, "prototypes", "visual_base", "tools", "magias_anjo_blender", "magias.py"))
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    m.FEITICOS, m.MEDIR = FEITICOS, MEDIR
    m.SAIDA = os.path.join(RAIZ, "assets", "spells", "fera.json")
    return m


def principios(m, dados):
    """Os principios de animacao do Motion Lens 2.0, peca por peca, no trecho em que ela esta viva. So le."""
    from motion_lens_parts import principles_cli, v2_blender
    antes = set(bpy.data.actions)
    sc, um = m.cena(["Hips"], "FeraPrincipios")
    janela, aberta = bpy.context.window, bpy.context.window.scene
    fora = {}
    try:
        janela.scene = sc
        for n in FEITICOS:
            for peca in sorted(set(MEDIR[n].split()) | {CAI[n]}):
                linhas = dados[n]["pecas"][peca]
                if peca == "V":  # z e quanto da descida ja foi: para a balistica, vira a altura da carta
                    linhas = [[x, y, (1 - z) * 1.6, sx, sy, g] for x, y, z, sx, sy, g in linhas]
                ad = um.animation_data or um.animation_data_create()
                ad.action = act = bpy.data.actions.new("fera_" + n + "_" + peca)
                mexe = [q for q in range(1, len(linhas)) if linhas[q] != linhas[q - 1]]
                a, b = max(mexe[0] - 6, 0), min(mexe[-1] + 8, len(linhas) - 1)
                m.posa(um.pose.bones["Hips"], linhas[a:b + 1])
                act.frame_range = (1, b - a + 1)
                sc.frame_start, sc.frame_end = 1, b - a + 1
                r = principles_cli.measure(bpy.context, um.name, act.name, only=("antecipacao", "pausas", "arcos"), declared={"acao": True, "vivo": True})[0]
                fora[n + "." + peca] = {"desde": a, "alertas": r["alertas"], "sem_medida": r["nao_avaliado"]}
                if peca == CAI[n]:
                    try:
                        v = v2_blender.audit_ballistics_blender(bpy.context, um.name)
                        fora[n + "." + peca]["balistica"] = v
                    except Exception as e:
                        fora[n + "." + peca]["balistica"] = repr(e)
    finally:
        janela.scene = aberta
        m.apaga(sc, um)
        for x in set(bpy.data.actions) - antes:
            bpy.data.actions.remove(x)
    return fora


def roda(medir=True):
    m = maquina()
    notas = m.tudo(medir)
    with open(m.SAIDA, encoding="utf-8") as h:
        dados = json.load(h)
    return notas, principios(m, dados) if medir else None
