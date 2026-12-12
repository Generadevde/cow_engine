shader_type spatial;
// Passo de dados. Nada aqui é cor de verdade: cada ponto do mundo escreve o
// que ele é, e o shader das letras (letras.gdshader) transforma isso em glifos.
//   R = 64 + material * 3 + 1        (material 0 a 63)
//   G = luz (0 a 1)
//   B = tinta * 4 + fogo             (tinta 0 a 63; fogo 0 a 3 = quanto da luz é de fogo)
// A tela de dados é de 16 bits (use_hdr_2d), sem conversão de cor: os números chegam exatos.
// Materiais reservados: 60 = a pessoa de comparação, 61 = plano de trabalho, 62 = chão, 63 = cursor.
render_mode unshaded;

uniform int tipo = 0;  // 0 modelo, 1 chão, 2 plano de trabalho, 3 cursor, 4 a pessoa de comparação
uniform float vox = 0.04;
uniform bool palco = false;
uniform bool espelho = true;
uniform bool quadricula = false;  // risca cada cubinho (vista de formas)
uniform float limite = 64.0;  // até onde dá para construir, em cubinhos
uniform vec3 meia = vec3(0.02);  // metade do tamanho do cursor
uniform vec3 lua = vec3(-0.55, 0.75, 0.35);
uniform vec4 fogo = vec4(1.1, 0.5, 0.9, 1.3);  // xyz = onde está, w = força
uniform vec3 centro = vec3(0.0);  // onde o modelo pisa no palco; z = raio da sombra

varying vec3 pm;
varying vec3 nm;
varying vec3 pl;
varying vec3 nl;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}

vec3 sai(float m, float t, float g, float f) {
	return vec3((64.0 + m * 3.0 + 1.0) / 255.0, clamp(g, 0.0, 1.0), (t * 4.0 + floor(clamp(f, 0.0, 0.999) * 4.0)) / 255.0);
}

// Luz do palco: lua de um lado, fogo do outro. Devolve (luz total, parte do fogo).
vec2 luz_do_palco(vec3 n, float ao) {
	float amb = 0.09;
	float lu = max(dot(n, normalize(lua)), 0.0) * 0.5 * ao;
	vec3 d = fogo.xyz - pm;
	float dist = length(d);
	float f = fogo.w / (1.0 + dist * dist * 0.22) * (0.15 + 0.85 * max(dot(n, d / dist), 0.0)) * ao;
	float tot = amb + lu + f;
	return vec2(tot, f / tot);
}

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pl = VERTEX;
	nl = NORMAL;
}

void fragment() {
	if (tipo == 1) {
		if (palco) {
			float ao = 1.0 - 0.75 * smoothstep(centro.z, centro.z * 0.25, length(pm.xz - centro.xy));
			vec2 l = luz_do_palco(vec3(0.0, 1.0, 0.0), ao);
			ALBEDO = sai(62.0, ruido(pm.xz * 1.3) > 0.52 ? 21.0 : 22.0, l.x, l.y);
		} else {
			vec2 q = pm.xz / vox;
			float g = 0.20 + 0.10 * mod(floor(q.x / 8.0) + floor(q.y / 8.0), 2.0);
			if (quadricula) {
				vec2 fr = abs(fract(q + 0.5) - 0.5);
				vec2 gr = abs(fract(q / 8.0 + 0.5) - 0.5) * 8.0;
				if (min(fr.x, fr.y) < 0.06) g *= 0.8;
				if (min(gr.x, gr.y) < 0.10) g = 0.36;
			}
			// uma linha a cada metro (para ter noção do tamanho)
			// nas formas, uma linha a cada metro; nas letras, só um ponto em cada cruzamento (o chão fica
			// limpo, sem cara de mapa)
			vec2 fm = abs(fract(pm.xz + 0.5) - 0.5);
			float px = max(fwidth(pm.x), fwidth(pm.z));
			if (quadricula ? min(fm.x, fm.y) < px * 1.2 : max(fm.x, fm.y) < px * 6.0) g = 0.55;
			if (max(abs(q.x), abs(q.y)) > limite) g = 0.07;
			else if (espelho && abs(q.x) < 0.5) g = 0.95;
			ALBEDO = sai(62.0, 2.0, g, 0.0);
		}
	} else if (tipo == 2) {
		// plano de trabalho: pontilhado, para dar para ver o que está embaixo
		vec2 q = pm.xz / vox;
		vec2 fr = fract(q);
		if (mod(floor(q.x), 2.0) > 0.5 || mod(floor(q.y), 2.0) > 0.5 || fr.x < 0.34 || fr.x > 0.66 || fr.y < 0.34 || fr.y > 0.66) discard;
		if (max(abs(q.x), abs(q.y)) > limite) discard;
		ALBEDO = sai(61.0, 24.0, 0.8, 0.0);
	} else if (tipo == 4) {
		float l = 0.35 + 0.45 * max(dot(normalize(nm), normalize(vec3(-0.45, 0.80, 0.50))), 0.0);
		ALBEDO = sai(60.0, 2.0, l, 0.0);
	} else if (tipo == 3) {
		// cursor: só as arestas da caixa
		vec3 falta = meia - abs(pl);
		float fio = max(vox * 0.22, 0.004);
		int perto = int(falta.x < fio) + int(falta.y < fio) + int(falta.z < fio);
		if (perto < 2) discard;
		ALBEDO = sai(63.0, 7.0, 1.0, 0.0);
	} else {
		float m = floor(UV.x + 0.5);
		float t = floor(UV.y + 0.5);
		vec3 n = normalize(nm);
		float tot;
		float f = 0.0;
		if (palco) {
			vec2 l = luz_do_palco(n, 1.0);
			tot = l.x;
			f = l.y;
		} else {
			// luz de estúdio: uma principal e uma de enchimento, para nenhum lado ficar preto
			tot = 0.26 + 0.56 * max(dot(n, normalize(vec3(-0.45, 0.80, 0.50))), 0.0) + 0.24 * max(dot(n, normalize(vec3(0.60, 0.15, -0.70))), 0.0);
		}
		if (quadricula) {
			vec3 q = abs(fract(pl / vox + 0.5) - 0.5);  // 0 na borda do cubinho
			vec3 livre = step(0.5, abs(nl));  // o eixo da face não conta
			if (min(min(q.x + livre.x, q.y + livre.y), q.z + livre.z) < 0.07) tot *= 0.6;
		}
		ALBEDO = sai(m, t, tot, f);
	}
}
