shader_type canvas_item;
// Transforma o passo de dados do mundo em letras. modo 0 = formas, 1 = letras.
uniform sampler2D dados : filter_nearest;
uniform sampler2D glifos : filter_linear;
uniform vec2 tam = vec2(1600.0, 900.0);
uniform vec2 grade = vec2(7.0, 14.0);
uniform vec3 paleta[32];
uniform int rampas[224];
uniform float dia = 1.0;  // 1 = dia claro, 0 = noite
uniform int modo = 1;
const float N_GLIFOS = 64.0;
const int CAPIM[6] = {3, 2, 20, 21, 4, 5};
const int TERRA[6] = {1, 2, 6, 1, 5, 7};

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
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
float glifo(int g, vec2 dentro) {
	return texture(glifos, vec2((float(g) + clamp(dentro.x, 0.03, 0.97)) / N_GLIFOS, dentro.y)).r;
}
void fragment() {
	vec2 pix = UV * tam;
	int m; int t; float luz; float fogo;
	if (modo == 0) {
		ler(UV, m, t, luz, fogo);
		COLOR = vec4(m == 0 ? vec3(0.0) : pintar(t, luz, fogo) * 1.3, 1.0);
	} else {
		vec2 cel = floor(pix / grade);
		vec2 uvc = (cel + 0.5) * grade / tam;
		ler(uvc, m, t, luz, fogo);
		vec2 dentro = fract(pix / grade);
		float rnd = h1(cel);
		int g = 0;
		vec3 cor = vec3(0.0);
		float cheio = 0.0;
		if (m == 0) {
			g = 0;
		} else if (m == 30) {
			g = CAPIM[int(mod(rnd * 6.0 + floor(h1(cel + 7.0) * 2.0 + sin(TIME * 1.3 + cel.x * 0.2 + cel.y * 0.3) * 0.8), 6.0))];
			if (rnd < 0.40) g = 0;
			cor = pintar(t, luz, fogo) * (0.5 + 0.45 * rnd);
			cheio = 0.07;
		} else if (m == 29) {
			g = TERRA[int(rnd * 5.99)];
			if (h1(cel + 5.0) < 0.45) g = 0;
			cor = pintar(t, luz, fogo) * (0.55 + 0.4 * rnd);
			cheio = 0.10;
		} else {
			int i = int(clamp(pow(luz, 0.7) * 1.2 + (rnd - 0.5) * 0.12, 0.0, 0.999) * 7.0);
			g = rampas[m * 7 + i];
			float forca = 1.0;
			if (m != 14) {
				int md = mat((cel + vec2(1.5, 0.5)) * grade / tam);
				int me = mat((cel + vec2(-0.5, 0.5)) * grade / tam);
				int mb = mat((cel + vec2(0.5, 1.5)) * grade / tam);
				int mc = mat((cel + vec2(0.5, -0.5)) * grade / tam);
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
			cor = pintar(t, luz, fogo) * forca;
			cheio = (m == 13 || m == 17) ? 0.45 : (m == 14 ? 0.10 : 0.18);
		}
		float a = glifo(g, dentro);
		COLOR = vec4(cor * a * 1.75 + cor * cheio, 1.0);
	}
}
