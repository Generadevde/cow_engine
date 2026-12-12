// Fios das peças (pelo, cabelo; veja CowMalhas.com_fios): a fita do fio abre na tela, com a largura
// em pixels, de lado para a direção do fio (TANGENT). O resto da malha (UV2.y = 0) fica como sempre.
// UV2 = (lado * largura em pixels, 1 + quanto do fio: 0 no pé, 1 na ponta).
vec4 fio_posicao(vec3 v, vec3 tangente, vec2 uv2, mat4 modelview, mat4 proj, vec2 tela) {
	vec4 pv = modelview * vec4(v, 1.0);
	if (uv2.y > 0.5) {
		vec2 dv = (modelview * vec4(tangente, 0.0)).xy;
		dv = length(dv) > 0.00001 ? normalize(dv) : vec2(0.0, 1.0);
		bool orto = proj[3][3] > 0.5;
		float px = (orto ? 2.0 : 2.0 * max(-pv.z, 0.01)) / (proj[1][1] * tela.y);
		pv.xy += vec2(-dv.y, dv.x) * uv2.x * 0.5 * px;
	}
	return proj * pv;
}
