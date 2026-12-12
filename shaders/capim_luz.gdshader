shader_type spatial;
render_mode cull_disabled;
// Passo de luz do capim de traços: a cor da folha com a luz de verdade (sol, sombras, luzes).
#include "res://shaders/capim.gdshaderinc"
uniform vec3 paleta[64];
uniform vec3 centro = vec3(0.0);
uniform float nevoa_ini = 40.0;
uniform float nevoa_fim = 90.0;

void vertex() {
	vec3 p_m;
	float t_f;
	POSITION = capim_posicao(VERTEX, UV, MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, INSTANCE_CUSTOM, VIEWPORT_SIZE, TIME, p_m, t_f);
	pm = p_m;
	tt = t_f;
	tinta_v = INSTANCE_CUSTOM.w;
}
void fragment() {
	int t = clamp(int(floor(tinta_v + 0.5)), 0, 63);
	float nv = 1.0 - 0.8 * smoothstep(nevoa_ini, nevoa_fim, length(pm.xz - centro.xz));
	ALBEDO = pow(paleta[t], vec3(2.2)) * (0.5 + 0.65 * tt) * nv;
	// a folha recebe a luz como o chão (de cima), não pela fita fina
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
