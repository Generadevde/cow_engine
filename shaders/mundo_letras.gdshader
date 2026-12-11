shader_type canvas_item;
// Transforma o passo de dados do mundo em letras. modo 0 = formas, 1 = letras.
// A grade de letras fica presa ao mundo: "ancora" é onde o ponto 0,0,0 aparece na tela, e o
// tamanho das letras acompanha o zoom. Passando do tamanho maior, cada letra se divide em 4
// (e abaixo do menor, 4 viram 1); perto desses limites as duas grades se misturam ("mistura").
// As letras vêm numa pilha com versões menores prontas: letra miúda vira a média dela mesma.
uniform sampler2D dados : filter_nearest;
uniform sampler2D cor_luz : filter_linear;  // a cor do mundo com a luz de verdade (passo de luz)
uniform bool com_luz = false;
uniform sampler2DArray glifos : filter_linear_mipmap;
uniform vec2 tam = vec2(1600.0, 900.0);
uniform vec2 cel_a = vec2(7.0, 14.0);
uniform vec2 cel_b = vec2(3.5, 7.0);
uniform float mistura = 0.0;
uniform vec2 ancora = vec2(0.0);
uniform bool filtro = true;
uniform float altura_glifo = 24.0;
uniform vec3 paleta[32];
uniform int rampas[224];
uniform float dia = 1.0;  // 1 = dia claro, 0 = noite
uniform int modo = 1;
const float N_GLIFOS = 64.0;
const int CAPIM[6] = {3, 2, 20, 21, 4, 5};
const int TERRA[6] = {1, 2, 6, 1, 5, 7};

// sorteio fixo por célula, sem seno (o seno de números grandes varia de placa para placa)
float h1(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536));
	uint n = (q.x * 1597334677u) ^ (q.y * 3812015801u);
	n *= 2654435769u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * (1.0 / 4294967296.0);
}
int mat(vec2 uv) {
	int r = int(texture(dados, uv).r * 255.0 + 0.5);
	return r < 60 ? 0 : (r - 64) / 6;
}
void ler(vec2 uv, out int m, out int t, out float luz, out float fogo) {
	vec3 d = texture(dados, uv).rgb;
	int r = int(d.r * 255.0 + 0.5);
	m = r < 60 ? 0 : (r - 64) / 6;
	int tb = max(int(d.b * 255.0 + 0.5) - 64, 0);
	t = tb / 6;
	fogo = float(clamp(tb - t * 6 - 1, 0, 3)) / 3.0;
	luz = d.g;
}
vec3 pintar(int t, float luz, float fogo) {
	vec3 base = paleta[t];
	vec3 ceu = mix(vec3(0.62, 0.74, 1.0), vec3(1.0, 0.98, 0.92), dia);
	vec3 tinta = mix(ceu, vec3(1.0, 0.80, 0.55), fogo);
	return mix(base * 0.20, base * 1.3, pow(luz, 0.75)) * tinta;
}
// A cor de uma letra da grade "grade" (largura e altura em pixels) neste pixel.
// a cor de uma letra: da luz de verdade, se houver, ou da luz simples do passo de dados
vec3 tom(int t, float luz, float fogo, vec3 col) {
	// no escuro as letras não somem: guardam um pouco da cor do material (luar)
	return com_luz ? col * 1.3 + paleta[t] * (0.07 + 0.06 * (1.0 - dia)) : pintar(t, luz, fogo);
}
vec3 celula(vec2 pix, vec2 grade) {
	vec2 rel = (pix - ancora) / grade;
	vec2 cel = floor(rel);
	vec2 dentro = rel - cel;
	vec2 passo = grade / tam;
	vec2 uvc = (ancora + (cel + 0.5) * grade) / tam;
	int m; int t; float luz; float fogo;
	ler(uvc, m, t, luz, fogo);
	if (m == 0) {
		return vec3(0.0);
	}
	float rnd = h1(cel);
	// a cor da célula: a média do passo de luz dentro dela (ou a luz simples do passo de dados)
	vec3 col = vec3(0.0);
	if (com_luz) {
		vec2 q = passo * 0.25;
		col = (texture(cor_luz, uvc).rgb * 2.0 + texture(cor_luz, uvc + q).rgb + texture(cor_luz, uvc - q).rgb
			+ texture(cor_luz, uvc + vec2(q.x, -q.y)).rgb + texture(cor_luz, uvc + vec2(-q.x, q.y)).rgb) / 6.0;
		luz = clamp(pow(dot(col, vec3(0.3, 0.55, 0.15)), 0.6) * 1.2, 0.0, 1.0);
	}
	int g = 0;
	vec3 cor = vec3(0.0);
	float cheio = 0.0;
	if (m == 28) {
		// partícula de efeito: a letra vem pronta; o brilho vem nos 2 bits do fogo
		g = int(texture(dados, uvc).g * 63.0 + 0.5);
		cor = paleta[t] * mix(0.35, 1.45, fogo);
		cheio = 0.08 + 0.3 * fogo;
	} else if (m == 30) {
		g = CAPIM[int(mod(rnd * 6.0 + floor(h1(cel + 7.0) * 2.0 + sin(TIME * 1.3 + cel.x * 0.2 + cel.y * 0.3) * 0.8), 6.0))];
		if (rnd < 0.40) g = 0;
		cor = tom(t, luz, fogo, col) * (0.5 + 0.45 * rnd);
		cheio = 0.07;
	} else if (m == 29) {
		g = TERRA[int(rnd * 5.99)];
		if (h1(cel + 5.0) < 0.45) g = 0;
		cor = tom(t, luz, fogo, col) * (0.55 + 0.4 * rnd);
		cheio = 0.10;
	} else {
		int i = int(clamp(pow(luz, 0.7) * 1.2 + (rnd - 0.5) * 0.12, 0.0, 0.999) * 7.0);
		g = rampas[m * 7 + i];
		float forca = 1.0;
		if (m != 14) {
			int md = mat(uvc + vec2(passo.x, 0.0));
			int me = mat(uvc - vec2(passo.x, 0.0));
			int mb = mat(uvc + vec2(0.0, passo.y));
			int mc = mat(uvc - vec2(0.0, passo.y));
			bool d_ = md == 0 || md >= 29 || md == 14;
			bool e_ = me == 0 || me >= 29 || me == 14;
			bool b_ = mb == 0 || mb >= 29 || mb == 14;
			bool c_ = mc == 0 || mc >= 29 || mc == 14;
			bool lado = d_ || e_;
			bool vert = b_ || c_;
			if ((lado || vert) && m != 13 && m != 17 && m != 11) {
				if (lado && !vert) g = 19;
				else if (vert && !lado) g = 22;
				else g = (d_ == b_) ? 20 : 21;
				forca = 1.2;
			}
		}
		cor = tom(t, luz, fogo, col) * forca;
		cheio = (m == 13 || m == 17) ? 0.45 : (m == 14 ? 0.10 : 0.18);
	}
	// de longe as letras miúdas quase não cobrem a célula: o fundo da célula acende para o
	// conjunto parecer uma imagem cheia, sem perder as letras
	float longe = smoothstep(9.0, 3.0, grade.y);
	cheio = mix(cheio, 0.55, longe);
	float lod = filtro ? max(log2(altura_glifo / grade.y), 0.0) : 0.0;
	float a = textureLod(glifos, vec3(dentro, float(g)), lod).r;
	return cor * a * 1.75 + cor * cheio;
}

void fragment() {
	vec2 pix = UV * tam;
	if (modo == 0) {
		int m; int t; float luz; float fogo;
		ler(UV, m, t, luz, fogo);
		COLOR = vec4(com_luz ? texture(cor_luz, UV).rgb : (m == 0 ? vec3(0.0) : pintar(t, luz, fogo) * 1.3), 1.0);
	} else {
		vec3 c = celula(pix, cel_a);
		if (mistura > 0.002) {
			c = mix(c, celula(pix, cel_b), mistura);
		}
		COLOR = vec4(c, 1.0);
	}
}
