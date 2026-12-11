shader_type spatial;
// Passo de luz: o mundo com iluminação de verdade (sol e lua com sombras, luzes das coisas,
// oclusão, reflexos, brilho). O passo das letras lê a cor daqui; o material e as bordas vêm
// do passo de dados. Cada ponto traz no UV o material (x) e a tinta (y), como no passo de dados.
uniform vec3 paleta[32];
uniform float rugosidade[32];
uniform float metal[32];
uniform float emissao[32];
uniform float transparencia[32];
uniform int troca[32];  // materiais trocados nesta entidade (0 = não troca)
uniform int tinta_troca = -1;  // >= 0: a parte inteira com esta tinta (animação, esqueleto no editor)
uniform float realce = 0.0;
uniform vec3 centro = vec3(0.0);
uniform float nevoa_ini = 40.0;
uniform float nevoa_fim = 90.0;
varying vec3 pm;
uniform vec4 dentro_a[8];  // tetos escondidos (o jogador entrou): xy = meio (x, z), zw = meia largura e meio fundo
uniform vec4 dentro_b[8];  // xy = direção do giro, z = altura do teto
uniform int n_dentro = 0;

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
float ondas(vec2 p) {
	return ruido(p * vec2(1.6, 4.0) + vec2(TIME * 0.4, TIME * 0.2)) * 0.7 + ruido(p * vec2(5.0, 9.0) - vec2(TIME * 0.6, 0.0)) * 0.3;
}

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int m = clamp(int(floor(UV.x + 0.5)), 0, 31);
	if (troca[m] > 0) {
		m = clamp(troca[m], 0, 31);
	}
	int t = clamp(int(floor(UV.y + 0.5)), 0, 31);
	if (tinta_troca >= 0) {
		t = clamp(tinta_troca, 0, 31);
	}
	vec3 cor = pow(paleta[t], vec3(2.2));
	float nv = 1.0 - 0.8 * smoothstep(nevoa_ini, nevoa_fim, length(pm.xz - centro.xz));
	// dentro de uma construção (teto escondido): menos luz do céu (o teto faz sombra de verdade também)
	nv *= n_dentro > 0 ? 1.0 - 0.5 * interior(pm) : 1.0;
	ALBEDO = cor * nv;
	ROUGHNESS = rugosidade[m];
	METALLIC = metal[m];
	SPECULAR = 0.5;
	float e = emissao[m];
	if (m == 14) {
		// água: as ondas mexem a normal, e o reflexo do céu e das coisas aparece mexendo junto
		float a = ondas(pm.xz);
		float dx = ondas(pm.xz + vec2(0.08, 0.0)) - a;
		float dz = ondas(pm.xz + vec2(0.0, 0.08)) - a;
		vec3 nw = normalize(vec3(-dx * 6.0, 1.0, -dz * 6.0));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		SPECULAR = 0.9;
		ALBEDO = cor * nv * (0.55 + 0.6 * a);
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
