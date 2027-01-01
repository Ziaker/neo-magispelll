# Estudo: massinha de modelar dos anos 90

Pedido do criador em 01/01/2027, para um teste: partida básica, sem magias e sem personagens, só campo, cartas na mão e posicionamento. **Nada aqui está decidido.** O primeiro teste (cenário próprio, bolinhas e placas novas) foi desaprovado: o criador quer a tela exatamente igual à de hoje, mudando só a estética (01/01/2027). As três maquetes paradas saem de `prototypes/massinha/maquete.gd`; vídeo só se ele pedir depois de escolher.

Como foi feito: busca na internet. A rede da nuvem bloqueou a leitura das páginas inteiras, então os fatos vêm dos trechos que a busca mostrou. O que é leitura do agente está marcado como tal.

## O que as fontes dizem

| Jogo | Como foi feito | O que marca |
|---|---|---|
| **The Neverhood** (1996) | Cenário e personagens de massinha: mais de 3 toneladas. Fotografado com câmera digital, a Minolta RD-175. [Wikipedia](https://en.wikipedia.org/wiki/The_Neverhood) | Até menus e textos são de massa ([Museum of Play](https://www.museumofplay.org/?p=7856)). Digitais visíveis nos prédios ([bit-tech](https://bit-tech.net/reviews/gaming/pc/the_best_games_you_ve_never_played/3/)). Música de jazz antigo, com metais e banjo ([HG101](https://www.hardcoregaming101.net/neverhood-the/)) |
| **Skullmonkeys** (1998) | Animação desenhada antes no papel; depois bonecos de massa, látex e arame, filmados em fundo verde ([AWN](https://www.awn.com/mag/issue2.9/2.9pages/2.9dietz.html)) | Luz vinda de cima ([AWN](https://www.awn.com/mag/issue2.9/2.9pages/2.9neverhood.html)). Parte das criaturas nasceu de brinquedos cobertos de massa ([Wikipedia](https://en.wikipedia.org/wiki/Skullmonkeys)) |
| **ClayFighter** (1993) | Modelos reais filmados e passados para um computador Amiga; cerca de 70 modelos só para o Blob ([Wikipedia](https://en.wikipedia.org/wiki/ClayFighter_(video_game))) | O boneco é remodelado a cada pose; humor de circo |
| **Claymates** (1993) | Figuras digitalizadas, da mesma editora | O herói é uma bola de massa que vira bicho ao tocar bolas coloridas ([Wikipedia](https://en.wikipedia.org/wiki/Claymates)) |
| **Platypus** (2002) | Um só bloco de massa cinza, remodelado, fotografado e colorido no computador ([Wikipedia](https://en.wikipedia.org/wiki/Platypus_(video_game))) | Prova que forma e cor podem ser feitas em separado |
| **Trog** (1990) e **Primal Rage** (1994) | Modelos fotografados quadro a quadro; no segundo, cerca de 400 quadros por lutador ([Trog](https://en.wikipedia.org/wiki/Trog_(video_game)), [Primal Rage](https://en.wikipedia.org/wiki/Primal_Rage)) | |
| **Harold Halibut** (2024), atual | Objetos reais digitalizados; a animação lisa foi piorada de propósito, com menos quadros ([Cartoon Brew](https://www.cartoonbrew.com/videogames/behind-the-scenes-of-harold-halibut-a-handcrafted-stop-motion-inspired-video-game-241868.html)) | Mesmo em 3D, o que convence é o movimento aos trancos |

Não foi achado jogo de cartas feito de massinha. Também não foi achada fonte com a taxa de quadros do Neverhood.

## O que faz parecer massinha

1. **Marca de mão:** digitais, amassados, emendas entre peças, borda nunca reta.
2. **Movimento aos trancos:** cada pose dura dois quadros de cinema, cerca de 12 poses por segundo.
3. **A superfície muda um pouco a cada pose,** porque alguém tocou nela.
4. **Luz de estúdio e sombra de verdade** (leitura do agente): é objeto pequeno numa mesa. Sem sombra, vira plástico ou desenho.
5. **A forma muda, não só o lugar:** estica, achata, vira bola, vira outra coisa.
6. **O velho dos anos 90** (leitura do agente): poucas cores, imagem granulada, contorno recortado. É separado da massa e pode ser ligado ou não.

## O que isso muda no Neo

- Hoje tudo é traço sem luz nem sombra (`unshaded`) sobre preto. A massinha é o oposto: volume, luz e sombra. É outro acabamento de mesa e cartas, e não um filtro por cima.
- As regras, as posições, a câmera e os toques não mudam.
- O giz já é redesenhado 7 vezes por segundo (`boil`, em `shaders/chalk.gdshaderinc`): a ideia de trocar a superfície aos poucos já existe.
- O dedo não pode andar aos trancos: a carta segurada segue o toque na hora, e só o resto anda a 12 poses (leitura do agente).
- Celular: o autor de um acabamento de massa para Unity avisa que calcular tudo a cada quadro é pesado e recomenda deixar pronto antes ([GitHub](https://github.com/joebinns/clay)). Aqui seria igual: digitais e amassados prontos em imagem.
- Se o estilo for adotado no jogo todo, os efeitos já aprovados das magias e os personagens, todos de giz, teriam de ser refeitos, ou conviver com a massinha.

## Situação: guardado (01/01/2027)

O criador achou interessante e mandou só guardar o estudo e as imagens. **Nenhuma opção foi escolhida** e nada disso está no jogo; não seguir sem ele pedir.

- **A. Cordões:** cada traço de giz vira um cordão de massa sobre massa escura, com as cores e a hachura de hoje.
- **B. Peças maciças:** mesa, cartas e painéis azuis e vermelhos, com o desenho creme colado em cima e sem hachura.
- **C. Riscado na massa:** tudo em massa creme, com o desenho riscado por dentro em azul e vermelho.

As imagens ficam em `docs/art-previews/massinha-2027-01-01/`, fora do Git. Para refazê-las: `bash prototypes/massinha/tools/refaz.sh`.
