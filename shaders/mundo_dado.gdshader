shader_type spatial;
render_mode unshaded;
// Passo de dados do mundo: cada ponto escreve o que é (material, tinta) e quanta luz recebe.
//   R = 64 + material * 3 + 1 (0 a 63), G = luz, B = tinta * 4 + parte da luz que é de fogo (0 a 3)
//   A tela de dados é de 16 bits (use_hdr_2d), sem conversão de cor: os números chegam exatos.
uniform vec3 sol = vec3(-0.45, 0.75, 0.5);  // de onde vem a luz do céu (sol ou lua)
uniform float sol_f = 0.8;
uniform float amb = 0.25;
uniform vec4 luzes[8];  // xyz = onde, w = força
uniform int n_luzes = 0;
uniform vec4 sombras[64];  // xy = onde (x, z), z = raio, w = força
uniform int n_sombras = 0;
uniform vec3 centro = vec3(0.0);
uniform float liq_ondas[64];  // líquidos (pela tinta): força das ondas, rapidez, correnteza e brilho próprio
uniform float liq_rapidez[64];
uniform vec2 liq_corrente[64];
uniform float liq_brilho[64];
uniform float liq_fundo[64];
uniform bool com_liquidos = false;
uniform vec4 ondulacoes[16];  // quem anda na água: xy = onde (x, z), z = quando começou, w = força
uniform int n_ondulacoes = 0;
uniform float agora_s = 0.0;
uniform float nevoa_ini = 40.0;
uniform float nevoa_fim = 90.0;
uniform float realce = 0.0;
uniform bool altura_no_g = false;
uniform float transparencia[64];  // material que deixa ver através (com luz de verdade)
uniform int tinta_troca = -1;
uniform int troca_tinta[64];  // cores trocadas nesta entidade (a tinta + 1; 0 = não troca): cabelo, roupa, pele  // >= 0: a parte inteira com esta tinta (animação, esqueleto no editor)
uniform int troca[64];  // materiais trocados nesta entidade (0 = não troca)  // com luz de verdade, o verde guarda a altura (de -8 a 24 m)  // > 0 deixa este objeto mais claro (escolhido no editor)
uniform vec4 dentro_a[8];  // tetos escondidos (o jogador entrou): xy = meio (x, z), zw = meia largura e meio fundo
uniform vec4 dentro_b[8];  // xy = direção do giro, z = altura do teto
uniform int n_dentro = 0;
uniform vec4 corte = vec4(0.0);  // ver por dentro: xy = onde (x, z), z = raio (0 = sem corte), w = altura do mundo acima da qual some
// esta coisa: transparente (0 a 1, pontilhado) ou só o contorno (a beira, de lado para a câmera)
uniform float transp_obj = 0.0;
uniform bool contorno_obj = false;
// linha de visão: o que fica entre a câmera e o alvo some (pontilhado) ou vira contorno
uniform vec4 ver_por = vec4(0.0);  // xyz = o alvo (o peito de quem a câmera segue), w = raio (0 = desligado)
uniform vec3 ver_cam = vec3(0.0);
uniform int ver_modo = 0;  // 1 = transparente, 2 = contorno, 3 = esconder

// 1 debaixo de um teto escondido (dentro de uma construção), 0 fora.
float interior(vec3 p) {
	float r = 0.0;
	for (int i = 0; i < n_dentro; i++) {
		vec2 d = p.xz - dentro_a[i].xy;
		vec2 l = vec2(dot(d, dentro_b[i].xy), dot(d, vec2(-dentro_b[i].y, dentro_b[i].x)));
		vec2 q = abs(l) - dentro_a[i].zw;
		float xz = 1.0 - smoothstep(-0.95, -0.55, max(q.x, q.y));  // começa meio metro para dentro: o beiral passa das paredes, e o lado de fora delas continua no sol
		r = max(r, xz * step(p.y, dentro_b[i].z));
	}
	return r;
}
#include "res://shaders/fio.gdshaderinc"
varying vec3 pm;
varying vec3 nm;
varying float fio_t;  // fio de pelo ou cabelo: 0 no pé, 1 na ponta (-1 = não é fio)

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}
vec3 sai(float m, float t, float g, float f) {
	return vec3((64.0 + m * 3.0 + 1.0) / 255.0, clamp(g, 0.0, 1.0), (t * 4.0 + floor(clamp(f, 0.0, 0.999) * 4.0)) / 255.0);
}
void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	fio_t = UV2.y > 0.5 ? UV2.y - 1.0 : -1.0;
	POSITION = fio_posicao(VERTEX, TANGENT, UV2, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE);
}
void fragment() {
	if (corte.z > 0.0 && pm.y > corte.w) {
		float dc = length(pm.xz - corte.xy);
		if (dc < corte.z && h(floor(FRAGCOORD.xy)) > smoothstep(corte.z * 0.7, corte.z, dc)) discard;
	}
	if (transp_obj > 0.0 && h(floor(FRAGCOORD.xy) + 0.37) < transp_obj) discard;
	if (contorno_obj && abs(dot(normalize(nm), normalize(ver_cam - pm))) > 0.32) discard;
	if (ver_modo > 0 && ver_por.w > 0.0) {
		vec3 dd = ver_por.xyz - ver_cam;
		float tt = dot(pm - ver_cam, dd) / max(dot(dd, dd), 0.0001);
		if (tt > 0.0 && tt < 0.97 && pm.y > ver_por.y - 0.75) {
			float dist = length(pm - (ver_cam + dd * tt));
			float kk = 1.0 - smoothstep(ver_por.w * 0.55, ver_por.w, dist);
			if (ver_modo == 1 && h(floor(FRAGCOORD.xy) + 0.71) < kk * 0.85) discard;
			if (ver_modo == 2 && kk > 0.5 && abs(dot(normalize(nm), normalize(ver_cam - pm))) > 0.32) discard;
			if (ver_modo == 3 && kk > 0.35) discard;
		}
	}
	float m = floor(UV.x + 0.5);
	int mi = clamp(int(m), 0, 63);
	if (troca[mi] > 0) {
		m = float(troca[mi]);
		mi = troca[mi];
	}
	if (altura_no_g && transparencia[mi] > 0.0 && h(floor(FRAGCOORD.xy)) < transparencia[mi]) {
		discard;
	}
	float t = floor(UV.y + 0.5);
	if (troca_tinta[clamp(int(t), 0, 63)] > 0) {
		t = float(troca_tinta[clamp(int(t), 0, 63)] - 1);
	}
	if (tinta_troca >= 0) {
		t = float(tinta_troca);
	}
	vec3 n = normalize(nm);
	vec3 L = normalize(sol);
	float ao = 1.0;
	if (m == 61.0 || m == 62.0 || m == 14.0 || m == 10.0) {
		for (int i = 0; i < n_sombras; i++) {
			vec2 c = sombras[i].xy - L.xz * sombras[i].z * 0.8;
			ao *= 1.0 - sombras[i].w * smoothstep(sombras[i].z * 1.2, sombras[i].z * 0.25, length(pm.xz - c));
		}
	}
	float f = 0.0;
	for (int i = 0; i < n_luzes; i++) {
		vec3 d = luzes[i].xyz - pm;
		float dist = length(d);
		float tremor = 0.85 + 0.15 * sin(TIME * 9.0 + float(i) * 3.7) * sin(TIME * 5.3 + float(i));
		f += luzes[i].w * tremor / (1.0 + dist * dist * 0.18) * (0.25 + 0.75 * max(dot(n, d / max(dist, 0.001)), 0.0));
	}
	float tot;
	if (m == 14.0) {
		int ti = clamp(int(t), 0, 63);
		float forca_o = com_liquidos ? liq_ondas[ti] : 1.0;
		float rap = com_liquidos ? liq_rapidez[ti] : 1.0;
		vec2 corr = com_liquidos ? liq_corrente[ti] : vec2(0.0);
		// a correnteza leva o desenho das ondas junto (em metros por segundo)
		vec2 q = pm.xz - corr * TIME;
		float onda = ruido(q * vec2(1.6, 4.0) + vec2(TIME * 0.4, TIME * 0.2) * rap) * 0.7 + ruido(q * vec2(5.0, 9.0) - vec2(TIME * 0.6, 0.0) * rap) * 0.3;
		onda = mix(0.5, onda, clamp(forca_o, 0.0, 2.0) * 0.5 + 0.5 * min(forca_o, 1.0));
		// anéis na água em volta de quem anda nela
		for (int i = 0; i < n_ondulacoes; i++) {
			float idade = agora_s - ondulacoes[i].z;
			if (idade >= 0.0 && idade < 2.5) {
				float r = length(pm.xz - ondulacoes[i].xy);
				float anel = exp(-pow((r - 0.3 - idade * 1.8) * 2.5, 2.0)) * (1.0 - idade / 2.5) * ondulacoes[i].w;
				onda += anel * 1.4;
			}
		}
		tot = (amb + sol_f * 0.55) * (0.3 + 1.0 * onda * onda) * (0.5 + 0.5 * ao) + f * (0.4 + onda);
		// fundo: a beira mais clara, o meio mais escuro
		tot *= mix(1.0, mix(1.3, 0.62, COLOR.g), com_liquidos ? liq_fundo[ti] / 0.6 : 1.0);
		if (com_liquidos && liq_brilho[ti] > 0.0) {
			// líquido que brilha sozinho (lava): acende com as ondas e conta como luz quente
			tot += liq_brilho[ti] * (0.55 + 0.6 * onda);
			f = max(f, liq_brilho[ti] * (0.5 + 0.5 * onda));
		}
	} else if (m == 13.0 || m == 17.0) {
		tot = 0.62 + 0.38 * h(floor(pm.xy * 14.0) + floor(TIME * 8.0));
		f = tot;
	} else {
		float frente = max(dot(n, L), 0.0);
		float ceu = 0.5 + 0.5 * n.y;
		float di = n_dentro > 0 ? interior(pm) : 0.0;
		// COLOR.r: quanto do céu este ponto da peça vê (1 se a peça não diz; 0 no fundo de uma caverna)
		float aberto = COLOR.r;
		tot = amb * (0.55 + 0.45 * ceu) * (0.55 + 0.45 * ao) * (1.0 - 0.45 * di) * (0.15 + 0.85 * aberto) + frente * sol_f * ao * (1.0 - 0.88 * di) * aberto + f;
	}
	if (fio_t >= 0.0) {
		// fio: o pé fica na sombra dos outros fios, a ponta pega mais luz; desenhado como traço (material 59)
		tot *= 0.7 + 0.45 * fio_t;
		m = 59.0;
	}
	tot += realce;
	float nv = smoothstep(nevoa_ini, nevoa_fim, length(pm.xz - centro.xz));
	float parte = f / max(tot, 0.001);
	tot *= mix(1.0, 0.2, nv);
	if (altura_no_g) {
		tot = (pm.y + 8.0) / 32.0;
		parte = 0.0;
	}
	ALBEDO = sai(m, t, tot, parte);
}
