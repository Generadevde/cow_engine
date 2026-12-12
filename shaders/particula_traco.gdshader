shader_type spatial;
render_mode unshaded, cull_disabled;
// Uma partícula desenhada como traço (chuva, faísca riscando, estrela cadente): uma fita fina do lugar dela
// para trás, na direção em que ela anda. A largura é em pixels da tela. Escreve no passo de dados o
// "material 58" (traço com a cor da tinta): as letras desenham a cor, sem letra.
// O eixo x da instância é o traço (de onde ela estava até onde está, em metros);
// INSTANCE_CUSTOM: r = largura (pixels / 16), g = tinta (0 a 1), b = brilho (0 a 1).
// VERTEX: x = lado (-1 ou 1), y = de 0 (o rabo) a 1 (a ponta).
varying vec4 dado;

void vertex() {
	vec3 ponta = MODEL_MATRIX[3].xyz;
	vec3 tr = MODEL_MATRIX[0].xyz;
	float t = clamp(VERTEX.y, 0.0, 1.0);
	vec3 p = ponta - tr * (1.0 - t);
	vec4 pv = VIEW_MATRIX * vec4(p, 1.0);
	vec2 tv = (VIEW_MATRIX * vec4(tr, 0.0)).xy;
	tv = length(tv) > 0.00001 ? normalize(tv) : vec2(0.0, 1.0);
	bool orto = PROJECTION_MATRIX[3][3] > 0.5;
	float px = (orto ? 2.0 : 2.0 * max(-pv.z, 0.01)) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float larg = max(INSTANCE_CUSTOM.r * 16.0, 0.75) * mix(0.55, 1.0, t);
	pv.xy += vec2(-tv.y, tv.x) * VERTEX.x * 0.5 * larg * px;
	POSITION = PROJECTION_MATRIX * pv;
	dado = INSTANCE_CUSTOM;
	dado.a = t;
}

void fragment() {
	float tinta = floor(dado.g * 63.0 + 0.5);
	// o rabo some aos poucos
	float b = clamp(dado.b, 0.0, 1.0) * mix(0.35, 1.0, dado.a);
	ALBEDO = vec3((64.0 + 58.0 * 3.0 + 1.0) / 255.0, b, (tinta * 4.0) / 255.0);
}
