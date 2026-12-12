// Capim de traços: cada folha é uma fita fina em pé (instância de um MultiMesh), com um quadradinho na
// ponta. A largura é em pixels da tela (fica nítida em qualquer zoom); a folha balança com o vento, deita
// quando alguém passa e encolhe. Usado pelo passo de dados (capim_dado) e pelo de luz (capim_luz).
// INSTANCE_CUSTOM: xy = inclinação da folha (x, z, em metros), z = altura (m), w = a tinta.
// VERTEX: x = lado (-1 ou 1), y = de 0 (pé) a 1 (ponta), z = na ponta, para cima ou para baixo (-1 ou 1).
// UV.x: 0 = a folha, 1 = o quadradinho da ponta.
uniform vec3 vento_m = vec3(1.0, 0.0, 0.3);  // xy = para onde sopra (x, z do mundo), z = força (0 a 1)
uniform float balanco = 0.4;  // quanto este capim balança (o "Balanço no vento" do material)
uniform vec4 pisadas_m[16];  // quem anda no capim: xy = onde (x, z), z = raio (m)
uniform int n_pisadas_m = 0;
uniform float grossura_px = 2.0;
uniform float ponta_px = 3.0;
varying vec3 pm;
varying float tt;
varying flat float tinta_v;

float hc(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec4 capim_posicao(vec3 v, vec2 uv, mat4 modelo, mat4 vista, mat4 proj, vec4 extra, vec2 tela, float tempo, out vec3 p_mundo, out float t_folha) {
	vec3 raiz = modelo[3].xyz;
	float h = max(extra.z, 0.01);
	float t = clamp(v.y, 0.0, 1.0);
	float ph = hc(raiz.xz);
	// rajadas que atravessam o campo na direção do vento, e um tremor de cada folha
	float rajada = sin(tempo * 1.7 - dot(raiz.xz, vento_m.xy) * 0.45) * 0.5 + 0.5;
	float tremor = sin(tempo * 3.3 + ph * 6.283) * 0.12;
	vec2 sway = vento_m.xy * vento_m.z * balanco * (0.2 + 0.8 * rajada * rajada) * h * 1.1
		+ vec2(-vento_m.y, vento_m.x) * tremor * h * (0.3 + vento_m.z) * balanco;
	vec2 deita = vec2(0.0);
	float encolhe = 1.0;
	for (int i = 0; i < n_pisadas_m; i++) {
		vec2 d = raiz.xz - pisadas_m[i].xy;
		float dist = length(d);
		float k = 1.0 - smoothstep(pisadas_m[i].z * 0.35, pisadas_m[i].z, dist);
		if (k > 0.0) {
			deita += (dist > 0.001 ? d / dist : vec2(1.0, 0.0)) * k * h * 1.2;
			encolhe = min(encolhe, 1.0 - 0.6 * k);
		}
	}
	vec2 off = extra.xy + sway + deita;
	// a folha dobra, não estica: quanto mais deitada, mais baixa
	float dobra = length(off) / h;
	float hh = h * encolhe / sqrt(1.0 + dobra * dobra * 0.6);
	vec3 p = raiz + vec3(off.x * t * t, hh * t, off.y * t * t);
	vec3 tg = vec3(2.0 * off.x * t, hh, 2.0 * off.y * t);
	vec4 pv = vista * vec4(p, 1.0);
	vec2 tv = (vista * vec4(tg, 0.0)).xy;
	tv = length(tv) > 0.00001 ? normalize(tv) : vec2(0.0, 1.0);
	vec2 perp = vec2(-tv.y, tv.x);
	bool orto = proj[3][3] > 0.5;
	float px = (orto ? 2.0 : 2.0 * max(-pv.z, 0.01)) / (proj[1][1] * tela.y);
	if (uv.x < 0.5) {
		pv.xy += perp * v.x * 0.5 * grossura_px * mix(1.0, 0.5, t) * px;
	} else {
		pv.xy += (perp * v.x + tv * v.z) * 0.5 * ponta_px * px;
	}
	p_mundo = p;
	t_folha = t;
	return proj * pv;
}
