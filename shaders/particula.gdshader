shader_type spatial;
render_mode unshaded, cull_disabled;
// Uma partícula de efeito: um quadradinho sempre virado para a câmera que escreve no passo de dados
// "material 60" (letra escolhida direto). INSTANCE_CUSTOM: r = letra (0 a 1: a letra / 127), g = tinta (0 a 1), b = brilho (0 a 1).
varying vec4 dado;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	dado = INSTANCE_CUSTOM;
}

void fragment() {
	float tinta = floor(dado.g * 63.0 + 0.5);
	float brilho = floor(clamp(dado.b, 0.0, 1.0) * 3.0 + 0.5);
	ALBEDO = vec3((64.0 + 60.0 * 3.0 + 1.0) / 255.0, clamp(dado.r, 0.0, 1.0), (tinta * 4.0 + brilho) / 255.0);
}
