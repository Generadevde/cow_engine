shader_type canvas_item;
// Transforma o passo de dados em letras. O material escolhe QUAIS letras
// (7, da sombra à luz forte); a tinta escolhe a COR.
// modo 0 = formas (os cubinhos lisos), modo 1 = letras.
uniform sampler2D dados : filter_nearest;
uniform float tinta_glifo[128];  // quanto de cada letra é tinta (bloco cheio não estoura)
uniform sampler2DArray glifos : filter_linear_mipmap;  // 128 letras em campo de distância (Catalogo.folha_letras)
uniform vec2 tam = vec2(1600.0, 900.0);
uniform int modo = 1;
uniform bool palco = false;
uniform vec2 grade = vec2(6.0, 12.0);
uniform vec3 paleta[64];
uniform int rampas[448];  // 64 materiais x 7 letras
uniform vec3 fundo = vec3(0.047, 0.043, 0.039);

const int CAPIM[6] = {3, 73, 66, 67, 4, 75};

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// material no ponto (0 = nada)
int mat(vec2 uv) {
	int r = int(texture(dados, uv).r * 255.0 + 0.5);
	return r < 60 ? 0 : (r - 64) / 3;
}

void ler(vec2 uv, out int m, out int t, out float luz, out float fogo) {
	vec3 d = texture(dados, uv).rgb;
	int r = int(d.r * 255.0 + 0.5);
	m = r < 60 ? 0 : (r - 64) / 3;
	int tb = clamp(int(d.b * 255.0 + 0.5), 0, 255);
	t = tb / 4;
	fogo = float(tb - t * 4) / 3.0;
	luz = d.g;
}

vec3 pintar(int t, float luz, float fogo) {
	vec3 base = paleta[t];
	vec3 tinta = palco ? mix(vec3(0.74, 0.84, 1.0), vec3(1.0, 0.86, 0.66), fogo) : vec3(1.0);
	return mix(base * 0.22, base * 1.25, pow(luz, 0.75)) * tinta;
}

float glifo(int g, vec2 dentro) {
	if (g <= 0) return 0.0;
	float lod = max(log2(128.0 / max(grade.y, 1.0)) - 0.5, 0.0);
	float d = textureLod(glifos, vec3(dentro, float(g)), lod).r;
	float w = clamp(4.0 / max(grade.y, 1.0), 0.015, 0.3);
	return smoothstep(0.5 - w, 0.5 + w, d);
}

void fragment() {
	vec2 pix = UV * tam;
	vec3 preto = palco ? vec3(0.0) : fundo;
	int m; int t; float luz; float fogo;
	if (modo == 0) {
		ler(UV, m, t, luz, fogo);
		vec3 cor = preto;
		if (m == 63) cor = vec3(1.0, 0.85, 0.3);
		else if (m == 62) cor = palco ? pintar(t, luz, fogo) * 1.35 : (luz > 0.9 ? vec3(0.95, 0.70, 0.29) * 0.8 : vec3(0.60, 0.61, 0.66) * luz);
		else if (m == 61) cor = vec3(0.25, 0.55, 0.68);
		else if (m == 60) cor = vec3(0.30, 0.33, 0.40) * (0.6 + 0.6 * luz);
		else if (m > 0) cor = pintar(t, luz, fogo) * 1.35;
		COLOR = vec4(cor, 1.0);
	} else {
		vec2 cel = floor(pix / grade);
		vec2 uvc = (cel + 0.5) * grade / tam;
		ler(uvc, m, t, luz, fogo);
		vec2 dentro = fract(pix / grade);
		float rnd = h1(cel);
		// o cursor e o plano de trabalho são finos: procura em mais pontos da casa
		bool cursor = m == 63;
		bool plano = m == 61;
		for (int k = 0; k < 4; k++) {
			vec2 o = vec2(k < 2 ? 0.2 : 0.8, (k == 0 || k == 2) ? 0.2 : 0.8);
			int mk = mat((cel + o) * grade / tam);
			if (mk == 63) cursor = true;
			if (mk == 61) plano = true;
		}
		int g = 0;
		vec3 cor = vec3(0.0);
		float cheio = 0.0;
		if (cursor) {
			g = 16;
			cor = vec3(1.0, 0.85, 0.3);
		} else if (m == 62) {
			if (palco) {
				float vento = sin(TIME * 1.4 + cel.x * 0.2 + cel.y * 0.3);
				g = CAPIM[int(mod(rnd * 6.0 + floor(vento * 1.2 + rnd * 2.0), 6.0))];
				if (rnd < 0.3) g = 0;
				cor = pintar(t, luz, fogo) * (0.7 + 0.6 * rnd);
				cheio = 0.04;
			} else {
				// chão de trabalho limpo: só uma linha a cada metro; a faixa clara é o eixo do espelho
				g = luz > 0.8 ? 19 : (luz > 0.5 ? 6 : 0);
				cor = luz > 0.8 ? vec3(0.95, 0.70, 0.29) * 0.42 : vec3(0.42, 0.44, 0.50);
				if (plano) { g = 10; cor = vec3(0.2, 0.45, 0.55); }
			}
		} else if (plano) {
			g = 10;
			cor = vec3(0.3, 0.7, 0.85);
		} else if (m == 60) {
			// a pessoa de comparação: um vulto cinza-azulado, com as letras da pedra
			int ip = int(clamp(pow(luz, 0.7) * 1.2, 0.0, 0.999) * 7.0);
			g = rampas[9 * 7 + ip];
			cor = vec3(0.40, 0.45, 0.56) * (0.45 + 0.7 * luz);
		} else if (m >= 1) {
			int i = int(clamp(pow(luz, 0.7) * 1.2 + (rnd - 0.5) * 0.10, 0.0, 0.999) * 7.0);
			g = rampas[m * 7 + i];
			float forca = 1.0;
			// contorno só na silhueta: onde o modelo encosta no chão ou no vazio
			int md = mat((cel + vec2(1.5, 0.5)) * grade / tam);
			int me = mat((cel + vec2(-0.5, 0.5)) * grade / tam);
			int mb = mat((cel + vec2(0.5, 1.5)) * grade / tam);
			int mc = mat((cel + vec2(0.5, -0.5)) * grade / tam);
			bool d_ = md == 0 || md >= 60;
			bool e_ = me == 0 || me >= 60;
			bool b_ = mb == 0 || mb >= 60;
			bool c_ = mc == 0 || mc >= 60;
			bool lado = d_ || e_;
			bool vert = b_ || c_;
			if (lado || vert) {
				if (lado && !vert) g = 19;
				else if (vert && !lado) g = 22;
				else g = (d_ == b_) ? 20 : 21;
				forca = 1.2;
			}
			cor = pintar(t, luz, fogo) * forca;
			cheio = 0.20;
		}
		float a = glifo(g, dentro);
		vec3 saida = preto + cor * a * mix(1.75, 0.95, smoothstep(0.4, 1.0, tinta_glifo[clamp(g, 0, 127)])) + cor * cheio;
		COLOR = vec4(saida, 1.0);
	}
}
