shader_type spatial;
// Passo de luz: o mundo com iluminação de verdade (sol e lua com sombras, luzes das coisas,
// oclusão, reflexos, brilho). O passo das letras lê a cor daqui; o material e as bordas vêm
// do passo de dados. Cada ponto traz no UV o material (x) e a tinta (y), como no passo de dados.
uniform vec3 paleta[64];
uniform float rugosidade[64];
uniform float metal[64];
uniform float emissao[64];
uniform float transparencia[64];
uniform int troca[64];
uniform float liq_ondas[64];  // líquidos (pela tinta): ondas, rapidez, correnteza e brilho próprio (lava)
uniform float liq_rapidez[64];
uniform vec2 liq_corrente[64];
uniform float liq_brilho[64];
uniform float liq_fundo[64];  // quanto a água escurece no meio e clareia na beira (COLOR.g do chão = fundo)
uniform bool com_liquidos = false;
uniform vec4 ondulacoes[16];  // quem anda na água: xy = onde (x, z), z = quando começou, w = força
uniform int n_ondulacoes = 0;
uniform float agora_s = 0.0;  // materiais trocados nesta entidade (0 = não troca)
uniform int tinta_troca = -1;
uniform int troca_tinta[64];  // cores trocadas nesta entidade (veja mundo_dado)  // >= 0: a parte inteira com esta tinta (animação, esqueleto no editor)
uniform float realce = 0.0;
uniform vec3 centro = vec3(0.0);
uniform float nevoa_ini = 40.0;
uniform float nevoa_fim = 90.0;
#include "res://shaders/fio.gdshaderinc"
varying vec3 pm;
varying float fio_t;
uniform vec4 dentro_a[8];  // tetos escondidos (o jogador entrou): xy = meio (x, z), zw = meia largura e meio fundo
uniform vec4 dentro_b[8];  // xy = direção do giro, z = altura do teto
uniform int n_dentro = 0;
uniform vec4 corte = vec4(0.0);
uniform float transp_obj = 0.0;  // esta coisa: transparente (pontilhado) ou só o contorno (veja mundo_dado)
uniform bool contorno_obj = false;
uniform vec4 ver_por = vec4(0.0);  // linha de visão (veja mundo_dado)
uniform vec3 ver_cam = vec3(0.0);
uniform int ver_modo = 0;  // ver por dentro: xy = onde (x, z), z = raio (0 = sem corte), w = altura do mundo acima da qual some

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


float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}
// os anéis de quem anda na água, no ponto p do mundo
float aneis(vec2 p) {
	float s = 0.0;
	for (int i = 0; i < n_ondulacoes; i++) {
		float idade = agora_s - ondulacoes[i].z;
		if (idade >= 0.0 && idade < 2.5) {
			float r = length(p - ondulacoes[i].xy);
			s += exp(-pow((r - 0.3 - idade * 1.8) * 2.5, 2.0)) * (1.0 - idade / 2.5) * ondulacoes[i].w;
		}
	}
	return s;
}
float ondas(vec2 p, float rap) {
	return ruido(p * vec2(1.6, 4.0) + vec2(TIME * 0.4, TIME * 0.2) * rap) * 0.7 + ruido(p * vec2(5.0, 9.0) - vec2(TIME * 0.6, 0.0) * rap) * 0.3;
}

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fio_t = UV2.y > 0.5 ? UV2.y - 1.0 : -1.0;
	POSITION = fio_posicao(VERTEX, TANGENT, UV2, MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	// o que está cortado some da vista, mas continua fazendo sombra (a caverna fica escura por dentro)
	if (!IN_SHADOW_PASS && corte.z > 0.0 && pm.y > corte.w) {
		float dc = length(pm.xz - corte.xy);
		if (dc < corte.z && h(floor(FRAGCOORD.xy)) > smoothstep(corte.z * 0.7, corte.z, dc)) discard;
	}
	if (!IN_SHADOW_PASS) {
		// só a aparência: a sombra continua (o telhado escondido ainda faz sombra, a parede transparente também)
		vec3 nw0 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		if (transp_obj > 0.0 && h(floor(FRAGCOORD.xy) + 0.37) < transp_obj) discard;
		if (contorno_obj && abs(dot(nw0, normalize(ver_cam - pm))) > 0.32) discard;
		if (ver_modo > 0 && ver_por.w > 0.0) {
			vec3 dd = ver_por.xyz - ver_cam;
			float tt = dot(pm - ver_cam, dd) / max(dot(dd, dd), 0.0001);
			if (tt > 0.0 && tt < 0.97 && pm.y > ver_por.y - 0.75) {
				float dist = length(pm - (ver_cam + dd * tt));
				float kk = 1.0 - smoothstep(ver_por.w * 0.55, ver_por.w, dist);
				if (ver_modo == 1 && h(floor(FRAGCOORD.xy) + 0.71) < kk * 0.85) discard;
				if (ver_modo == 2 && kk > 0.5 && abs(dot(nw0, normalize(ver_cam - pm))) > 0.32) discard;
				if (ver_modo == 3 && kk > 0.35) discard;
			}
		}
	}
	int m = clamp(int(floor(UV.x + 0.5)), 0, 63);
	if (troca[m] > 0) {
		m = clamp(troca[m], 0, 63);
	}
	int t = clamp(int(floor(UV.y + 0.5)), 0, 63);
	if (troca_tinta[t] > 0) {
		t = clamp(troca_tinta[t] - 1, 0, 63);
	}
	if (tinta_troca >= 0) {
		t = clamp(tinta_troca, 0, 63);
	}
	vec3 cor = pow(paleta[t], vec3(2.2));
	float nv = 1.0 - 0.8 * smoothstep(nevoa_ini, nevoa_fim, length(pm.xz - centro.xz));
	// dentro de uma construção (teto escondido): menos luz do céu (o teto faz sombra de verdade também)
	nv *= n_dentro > 0 ? 1.0 - 0.5 * interior(pm) : 1.0;
	ALBEDO = cor * nv * (fio_t >= 0.0 ? 0.75 + 0.4 * fio_t : 1.0);
	AO = 0.15 + 0.85 * COLOR.r;  // onde o céu não chega (caverna, debaixo da ponte): menos luz ambiente
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = rugosidade[m];
	METALLIC = metal[m];
	SPECULAR = 0.5;
	float e = emissao[m];
	if (m == 14) {
		// água: as ondas mexem a normal, e o reflexo do céu e das coisas aparece mexendo junto
		float rap = com_liquidos ? liq_rapidez[t] : 1.0;
		float forca = com_liquidos ? liq_ondas[t] : 1.0;
		vec2 q = pm.xz - (com_liquidos ? liq_corrente[t] : vec2(0.0)) * TIME;
		float an = n_ondulacoes > 0 ? aneis(pm.xz) : 0.0;
		float a = ondas(q, rap) + an;
		float dx = ondas(q + vec2(0.08, 0.0), rap) + (n_ondulacoes > 0 ? aneis(pm.xz + vec2(0.08, 0.0)) : 0.0) - a;
		float dz = ondas(q + vec2(0.0, 0.08), rap) + (n_ondulacoes > 0 ? aneis(pm.xz + vec2(0.0, 0.08)) : 0.0) - a;
		vec3 nw = normalize(vec3(-dx * 6.0 * forca, 1.0, -dz * 6.0 * forca));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		SPECULAR = 0.9;
		// fundo: na beira clara e esverdeada (dá para ver o raso), no meio escura
		float fd = COLOR.g * (com_liquidos ? liq_fundo[t] : 0.6);
		vec3 raso = mix(cor, vec3(0.45, 0.62, 0.5) * 0.6 + cor * 0.6, 0.45) * 1.35;
		vec3 base_agua = mix(raso, cor * 0.42, clamp(COLOR.g * 1.2, 0.0, 1.0));
		ALBEDO = mix(cor, base_agua, clamp(fd / 0.6, 0.0, 1.0)) * nv * (0.55 + 0.6 * a);
		if (com_liquidos && liq_brilho[t] > 0.0) {
			// líquido que brilha sozinho (lava): acende com as ondas
			e = max(e, liq_brilho[t] * (1.1 + 0.9 * a));
			SPECULAR = 0.3;
		}
	}
	if (e > 0.0) {
		float tremor = 0.75 + 0.25 * h(floor(pm.xy * 14.0) + floor(TIME * 8.0));
		EMISSION = cor * e * tremor * nv;
	}
	EMISSION += vec3(realce);
	if (transparencia[m] > 0.0) {
		ALPHA = 1.0 - transparencia[m];
		ALPHA_HASH_SCALE = 1.0;
	}
}
