shader_type spatial;
render_mode unshaded, cull_disabled;
// Uma partícula de efeito: um quadradinho sempre virado para a câmera que escreve no passo de dados
// "material 28" (letra escolhida direto). INSTANCE_CUSTOM: r = letra (0 a 1), g = tinta (0 a 1), b = brilho (0 a 1).
varying vec4 dado;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	dado = INSTANCE_CUSTOM;
}

void fragment() {
	float tinta = floor(dado.g * 31.0 + 0.5);
	float brilho = floor(clamp(dado.b, 0.0, 1.0) * 3.0 + 0.5);
	vec3 v = vec3((64.0 + 28.0 * 6.0 + 3.0) / 255.0, clamp(dado.r, 0.0, 1.0), (64.0 + tinta * 6.0 + 1.0 + brilho) / 255.0);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	v = mix(pow((v + 0.055) / 1.055, vec3(2.4)), v / 12.92, vec3(lessThan(v, vec3(0.04045))));
#endif
	ALBEDO = v;
}
