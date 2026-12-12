shader_type spatial;
render_mode unshaded, cull_disabled;
// Passo de dados do capim de traços: escreve material 59 (traço de capim), a tinta da folha e a luz.
// O passo das letras desenha estes pontos como traço (a cor, sem letra). Veja capim.gdshaderinc.
#include "res://shaders/capim.gdshaderinc"
uniform vec3 sol = vec3(-0.45, 0.75, 0.5);
uniform float sol_f = 0.8;
uniform float amb = 0.25;
uniform vec4 luzes[8];
uniform int n_luzes = 0;
uniform vec3 centro = vec3(0.0);
uniform float nevoa_ini = 40.0;
uniform float nevoa_fim = 90.0;
uniform bool altura_no_g = false;

vec3 sai(float m, float t, float g, float f) {
	return vec3((64.0 + m * 3.0 + 1.0) / 255.0, clamp(g, 0.0, 1.0), (t * 4.0 + floor(clamp(f, 0.0, 0.999) * 4.0)) / 255.0);
}
void vertex() {
	vec3 p_m;
	float t_f;
	POSITION = capim_posicao(VERTEX, UV, MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, INSTANCE_CUSTOM, VIEWPORT_SIZE, TIME, p_m, t_f);
	pm = p_m;
	tt = t_f;
	tinta_v = INSTANCE_CUSTOM.w;
}
void fragment() {
	float f = 0.0;
	for (int i = 0; i < n_luzes; i++) {
		vec3 d = luzes[i].xyz - pm;
		float dist = length(d);
		f += luzes[i].w / (1.0 + dist * dist * 0.18) * 0.7;
	}
	float frente = max(normalize(sol).y, 0.0);
	// a ponta pega mais luz que o pé (o pé fica na sombra das outras folhas)
	float tot = amb * (0.6 + 0.5 * tt) + frente * sol_f * (0.45 + 0.6 * tt) + f;
	float nv = smoothstep(nevoa_ini, nevoa_fim, length(pm.xz - centro.xz));
	float parte = f / max(tot, 0.001);
	tot *= mix(1.0, 0.2, nv);
	if (altura_no_g) {
		tot = (pm.y + 8.0) / 32.0;
		parte = 0.0;
	}
	ALBEDO = sai(59.0, floor(tinta_v + 0.5), tot, parte);
}
