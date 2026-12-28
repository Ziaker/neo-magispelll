// O que o Anjo e o Mosqueteiro tem em comum, antes das formas de cada um. O resto esta em drawn_foe.gdshaderinc.
#include "res://shaders/chalk.gdshaderinc"

const int BONES = 24;

uniform sampler2D dots : filter_nearest, repeat_disable;  // 4 linhas: lugar e raio; pesos; ossos; tremor, semente e dois numeros de cada personagem
uniform vec4 pose[72];        // 3 linhas de matriz por osso, a partir do repouso
uniform float unit = 1.0;     // tamanho de uma unidade do desenho no mundo
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 paper : source_color = vec4(0.03, 0.035, 0.043, 1.0);
uniform float reveal = 1.0;   // apagado e redesenhado, como a Besta
uniform float flash = 0.0;
uniform float front = 99.0;

varying vec2 p;
varying flat float drawn;     // 1 = giz, 0 = o vazio que separa as pecas
