shader_type canvas_item;
// Transforma o passo de dados do mundo em letras. modo 0 = formas, 1 = letras.
// A grade de letras fica presa ao mundo: "ancora" é onde o ponto 0,0,0 aparece na tela, e o
// tamanho das letras acompanha o zoom. Passando do tamanho maior, cada letra se divide em 4
// (e abaixo do menor, 4 viram 1); perto desses limites as duas grades se misturam ("mistura").
// Cada material tem a sua grade (densidade) e o seu jeito de letra (tabela "repr", 64 x 5): tamanho,
// proporção, rotação, orientação, deslocamento, espessura, preenchimento, quanto é letra e quanto é
// superfície, cor e destaque. As letras são um campo de distância (nítidas em qualquer tamanho).
uniform sampler2D dados : filter_nearest;
uniform sampler2D repr : filter_nearest;  // 64 x 8 (veja Catalogo.tabela_representacao)
uniform float separacao = 0.5;  // escurece o chão em volta das coisas em pé (separa os planos)
uniform float halo = 0.6;  // a sombra em volta de cada letra (a letra se lê sobre o fundo)
// o céu atrás do mundo quando a câmera olha baixo (terceira e primeira pessoa, lateral): 0 = preto
uniform float ceu_forca = 0.0;
uniform vec3 ceu_alto = vec3(0.12, 0.2, 0.38);
uniform vec3 ceu_baixo = vec3(0.4, 0.46, 0.55);
uniform float ceu_linha = 0.6;  // a altura do horizonte na tela (0 = em cima): abaixo dele é o vão sob o mundo
uniform sampler2D cor_luz : filter_linear;  // a cor do mundo com a luz de verdade (passo de luz)
uniform bool com_luz = false;
uniform sampler2DArray glifos : filter_linear_mipmap;  // 128 letras em campo de distância (0.5 = borda)
uniform float tinta_glifo[128];  // quanto de cada letra é tinta (uma letra cheia não pode estourar de claro)
uniform vec2 tam = vec2(1600.0, 900.0);
uniform vec2 cel_a = vec2(7.0, 14.0);
uniform vec2 cel_b = vec2(3.5, 7.0);
uniform float mistura = 0.0;
uniform vec2 ancora = vec2(0.0);
// coisas que andam (e as que pedem outra densidade ou destaque) têm a grade delas: a letra fica presa à
// coisa quando ela anda, em vez de a coisa passar por baixo da grade do mundo.
// a: xy = onde a origem da coisa está (pixels), zw = o meio dela; b: x = raio (pixels), y = densidade, z = destaque
uniform vec4 obj_a[16];
uniform vec4 obj_b[16];
uniform int n_obj = 0;
uniform bool filtro = true;
uniform float altura_glifo = 24.0;
uniform vec3 paleta[64];
uniform int rampas[448];
uniform float brilho_mat[64];  // força das letras de cada material (Estúdio de Materiais)
uniform float dia = 1.0;  // 1 = dia claro, 0 = noite
uniform vec3 ar_cor = vec3(1.0);  // a cor da luz do lugar (bioma ou regras)
uniform float ar_forca = 0.0;
uniform vec3 nevoa_cor = vec3(0.72, 0.77, 0.8);
uniform float nevoa = 0.0;
uniform float liq_reflexo[64];  // líquidos (pela tinta): quanto refletem, espuma, rapidez das ondas e correnteza
uniform float liq_espuma[64];
uniform float liq_rapidez[64];
uniform vec2 liq_corrente[64];
uniform bool com_liquidos = false;
uniform int modo = 1;
uniform float px_por_metro = 50.0;  // quantos pixels da tela tem um metro (para o reflexo na água)
uniform float contorno = 0.13;  // quanto a luz precisa mudar entre vizinhas para virar contorno
// distorções da tela (onda de choque, calor, redemoinho, lente, tremor): o que cada letra mostra vem de
// outro lugar perto dela. a: xy = centro (0 a 1 na tela), z = raio em pixels, w = força;
// b: x = tipo (0 onda de choque, 1 calor, 2 redemoinho, 3 lente, 4 tremor), y = idade (s), z = duração (0 = sem fim)
uniform vec4 dist_a[8];
uniform vec4 dist_b[8];
uniform int n_dist = 0;
const float N_GLIFOS = 128.0;
const float ALTURA_FOLHA = 128.0;  // pixels de altura de cada letra na folha
const int CAPIM[6] = {3, 73, 66, 67, 4, 75};
const int FLORES[4] = {11, 107, 108, 96};
uniform vec3 vento = vec3(0.95, 0.3, 0.3);  // xy = para onde o vento sopra na tela, z = força (0 calmo, 1 forte)
uniform vec4 pisadas[16];  // quem anda no capim: xy = onde (pixels da tela), z = raio (pixels)
uniform int n_pisadas = 0;
uniform float chuva = 0.0;  // 0 seco, 1 chuva forte: o chão escurece e a água ganha os anéis das gotas
uniform float transicao = 0.6;
// a cor da cena (como num filme), por cima de tudo: veja graduar()
uniform float exposicao = 1.0;
uniform float temperatura = 0.0;  // -1 frio (azul), 1 quente (laranja)
uniform float saturacao_cena = 1.0;
uniform float contraste_cena = 1.0;
uniform float vinheta = 0.15;
uniform float nevoa_baixa = 0.0;  // névoa perto do chão (só com luz de verdade: a altura vem dos dados)
uniform float nevoa_baixa_alt = 1.5;
uniform vec3 sombra_tom = vec3(0.32, 0.4, 0.7);  // a cor que as sombras puxam
uniform float sombra_forca = 0.3;  // metros: a passagem entre dois chãos (terra e grama, duas tintas) é quebrada, não uma linha
const int TERRA[6] = {1, 2, 6, 97, 103, 7};

// sorteio fixo por célula, sem seno (o seno de números grandes varia de placa para placa)
float h1(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536));
	uint n = (q.x * 1597334677u) ^ (q.y * 3812015801u);
	n *= 2654435769u;
	n ^= n >> 15u;
	n *= 2246822519u;
	n ^= n >> 13u;
	return float(n) * (1.0 / 4294967296.0);
}
vec4 rp(int m, int linha) { return texelFetch(repr, ivec2(clamp(m, 0, 63), linha), 0); }
// ruído suave (manchas): valores sorteados nas casas inteiras, misturados entre elas
float vruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
// a tela de dados: R = 64 + material * 3 + 1, B = tinta * 4 + fogo (veja mundo_dado.gdshader)
int mat(vec2 uv) {
	int r = int(texture(dados, uv).r * 255.0 + 0.5);
	return r < 60 ? 0 : (r - 64) / 3;
}
void ler(vec2 uv, out int m, out int t, out float luz, out float fogo) {
	vec3 d = texture(dados, uv).rgb;
	int r = int(d.r * 255.0 + 0.5);
	m = r < 60 ? 0 : (r - 64) / 3;
	int tb = clamp(int(d.b * 255.0 + 0.5), 0, 255);
	t = tb / 4;
	fogo = float(tb - t * 4) / 3.0;
	luz = d.g;
}
// com luz de verdade, o verde do passo de dados guarda a altura do ponto (de -8 a 24 m)
float altura(vec2 uv) { return texture(dados, uv).g * 32.0 - 8.0; }
float lum(vec2 uv) { return dot(texture(cor_luz, uv).rgb, vec3(0.3, 0.55, 0.15)); }
vec3 pintar(int t, float luz, float fogo) {
	vec3 base = paleta[t];
	vec3 ceu = mix(vec3(0.62, 0.74, 1.0), vec3(1.0, 0.98, 0.92), dia);
	vec3 tinta = mix(ceu, vec3(1.0, 0.80, 0.55), fogo);
	return mix(base * 0.20, base * 1.3, pow(luz, 0.75)) * tinta;
}
// A cor de uma letra da grade "grade" (largura e altura em pixels) neste pixel.
// a cor de uma letra: da luz de verdade, se houver, ou da luz simples do passo de dados
vec3 tom(int t, float luz, float fogo, vec3 col) {
	// no escuro as letras não somem: guardam um pouco da cor do material (luar)
	return com_luz ? col * 1.3 + paleta[t] * (0.07 + 0.06 * (1.0 - dia)) : pintar(t, luz, fogo);
}
vec2 distorcer(vec2 uv) {
	vec2 p = uv * tam;
	vec2 off = vec2(0.0);
	for (int i = 0; i < n_dist; i++) {
		vec2 d = p - dist_a[i].xy * tam;
		float dist = length(d);
		float r = max(dist_a[i].z, 1.0);
		float f = dist_a[i].w;
		float idade = dist_b[i].y;
		float dur = dist_b[i].z;
		float some = dur > 0.0 ? 1.0 - smoothstep(dur * 0.55, dur, idade) : 1.0;
		int tipo = int(dist_b[i].x + 0.5);
		vec2 o = vec2(0.0);
		if (tipo == 0) {
			// anel que se abre do centro até o raio, empurrando o que passa
			float frente = r * clamp(idade / max(dur, 0.05), 0.0, 1.0);
			float k = exp(-pow((dist - frente) / (r * 0.16 + 4.0), 2.0));
			o = (dist > 0.01 ? d / dist : vec2(0.0)) * k * f * 22.0;
		} else if (tipo == 1) {
			// ar quente: tremula subindo
			float s = 1.0 - smoothstep(r * 0.4, r, dist);
			o = vec2(sin(p.y * 0.09 + TIME * 7.0) * 5.0, sin(p.x * 0.05 + TIME * 4.0) * 2.0) * f * s;
		} else if (tipo == 2) {
			// redemoinho: gira mais perto do meio (portal)
			float s = 1.0 - smoothstep(0.0, r, dist);
			float a = f * s * s * 3.0 + TIME * 0.0;
			o = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a)) - d;
		} else if (tipo == 3) {
			// lente: aumenta o que está no meio (bolha, gota, tempo parado)
			float s = 1.0 - smoothstep(0.0, r, dist);
			o = -d * s * clamp(f, -1.0, 1.0) * 0.5;
		} else {
			// tremor: tudo treme dentro do raio
			float s = 1.0 - smoothstep(r * 0.7, r, dist);
			o = vec2(sin(TIME * 41.0 + float(i) * 3.0), cos(TIME * 37.0 + float(i))) * f * 4.0 * s;
		}
		off += o * some;
	}
	return (p + off) / tam;
}

// Uma letra da folha: "dentro" vai de 0 a 1 na célula; a letra pode girar (ang), crescer (esc), esticar
// (prop), sair do meio (desl) e engrossar (esp). Devolve [cobertura, sombra em volta].
vec2 letra(int g, vec2 dentro, vec2 grade, float ang, float esc, float prop, vec2 desl, float esp) {
	if (g <= 0) return vec2(0.0);
	vec2 p = (dentro - 0.5 - desl) * grade;
	float c = cos(ang);
	float s = sin(ang);
	p = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
	vec2 caixa = grade.y * esc * vec2(0.5 * prop, 1.0);
	vec2 q = p / caixa + 0.5;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) return vec2(0.0);
	float lod = filtro ? max(log2(ALTURA_FOLHA / max(caixa.y, 1.0)) - 0.5, 0.0) : 0.0;
	float d = textureLod(glifos, vec3(q, float(g)), lod).r;
	// quanto o campo muda por pixel da tela: a borda fica com um pixel de largura em qualquer tamanho
	float w = clamp(4.0 / max(caixa.y, 1.0), 0.015, 0.3);
	float lim = 0.5 - esp;
	return vec2(smoothstep(lim - w, lim + w, d), smoothstep(lim - 0.2, lim - 0.03, d));
}

// chão em grupos: um ruído largo (preso ao mundo) junta as letras em tufos, com clareiras entre eles
float em_grupos(float cob, vec2 cel, vec2 grade, float grupos, float sem) {
	if (grupos <= 0.0) return cob;
	vec2 mt = (cel + 0.5) * grade / max(px_por_metro, 1.0);
	float nz = vruido(mt * 0.35 + sem + 7.0) * 0.75 + vruido(mt * 1.1 + sem + 19.0) * 0.25;
	return cob * smoothstep(grupos * 0.75 - 0.12, grupos * 0.75 + 0.12, nz) * (1.0 + grupos * 0.7);
}

// a cor com saturação, contraste, luminosidade e destaque do material
vec3 ajustar(vec3 c, vec4 r2, vec4 r3) {
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(vec3(l), c, r2.z);
	float l2 = max((l - 0.3) * r2.w + 0.3, 0.0);
	c *= l2 / max(l, 0.0005);
	return c * r3.x * r3.y;
}

vec3 cor_ceu(vec2 uv) {
	if (ceu_forca <= 0.0) return vec3(0.0);
	float abaixo = smoothstep(ceu_linha, ceu_linha + 0.08, uv.y);
	return mix(ceu_alto, ceu_baixo, smoothstep(0.0, max(ceu_linha, 0.05), uv.y)) * ceu_forca * (1.0 - abaixo);
}


vec3 celula(vec2 pix, vec2 grade_base) {
	// o material deste pixel escolhe a grade: cada material tem a sua densidade de letras
	vec2 uvp = pix / tam;
	if (n_dist > 0) {
		uvp = distorcer(uvp);
	}
	int mp = mat(uvp);
	if (mp == 0) {
		return cor_ceu(uvp);
	}
	if (mp == 58) {
		// partícula em traço (chuva, faísca): a cor da tinta, mais forte com o brilho
		int tq; float lq; float fq;
		ler(uvp, mp, tq, lq, fq);
		return paleta[tq] * (0.35 + 1.1 * lq);
	}
	if (mp == 59) {
		// capim de traços: a folha é o próprio traço (a cor, sem letra), por cima das letras do chão
		int tf; float lf; float ff;
		ler(uvp, mp, tf, lf, ff);
		vec3 cf = com_luz ? texture(cor_luz, uvp).rgb * 1.05 + paleta[tf] * 0.04 : pintar(tf, lf, ff);
		// um pouco menos saturado que a cor pura: o capim não grita mais que o resto da cena
		return mix(cf, vec3(dot(cf, vec3(0.3, 0.55, 0.15))), 0.2);
	}
	vec4 r0 = rp(mp, 0);
	vec4 r1 = rp(mp, 1);
	vec4 r2 = rp(mp, 2);
	vec4 r3 = rp(mp, 3);
	vec4 r4 = rp(mp, 4);
	vec4 r5 = rp(mp, 5);
	vec4 r6 = rp(mp, 6);
	vec4 r7 = rp(mp, 7);
	// a grade é a do mundo, ou a da coisa (que anda) que cobre este pixel
	vec2 anc = ancora;
	float dobj = 1.0;
	float dest = 1.0;
	if (mp < 60) {
		for (int i = 0; i < n_obj; i++) {
			if (length((pix - obj_a[i].zw) * vec2(1.0, 0.8)) < obj_b[i].x) {
				anc = obj_a[i].xy;
				dobj = obj_b[i].y;
				dest = obj_b[i].z;
				break;
			}
		}
	}
	vec2 grade = grade_base / clamp(r0.y * dobj, 0.2, 8.0);
	// correnteza: a grade deste material escorre (lava, energia); a forma fica no lugar
	vec2 fl = vec2(0.0);
	if (r7.x > 0.0) {
		fl = mod(vec2(cos(r7.y), sin(r7.y)) * r7.x * px_por_metro * TIME, grade * 4096.0);
	}
	vec2 rel = (pix - anc - fl) / grade;
	vec2 cel = floor(rel);
	vec2 dentro = rel - cel;
	vec2 passo = grade / tam;
	vec2 uvc = (anc + fl + (cel + 0.5) * grade) / tam;
	if (n_dist > 0) {
		uvc = distorcer(uvc);
	}
	int m; int t; float luz; float fogo;
	ler(uvc, m, t, luz, fogo);
	if (m != mp) {
		// o meio da célula é de outra coisa (beira de uma forma): usa um ponto da célula que seja deste
		// material (a letra fica cortada pela forma: a silhueta é a da coisa, não a da grade)
		vec2 q = passo * 0.25;
		vec2 alt[4] = {vec2(-q.x, -q.y), vec2(q.x, -q.y), vec2(-q.x, q.y), vec2(q.x, q.y)};
		vec2 achou = uvp;
		for (int k = 0; k < 4; k++) {
			if (mat(uvc + alt[k]) == mp) {
				achou = uvc + alt[k];
				break;
			}
		}
		uvc = achou;
		ler(uvc, m, t, luz, fogo);
	}
	// passagem natural entre chãos: a casa olha um ponto vizinho sorteado (ruído preso ao mundo); se lá
	// for chão também, usa o chão e a cor de lá. A beira de um chão vira um recorte, não uma reta
	if ((m == 61 || m == 62) && transicao > 0.0) {
		vec2 mt = (cel + 0.5) * grade / max(px_por_metro, 1.0);
		vec2 off = vec2(vruido(mt * 0.9 + 3.1), vruido(mt * 0.9 + 41.7)) - 0.5;
		off += (vec2(h1(cel + 13.0), h1(cel + 29.0)) - 0.5) * 0.35;
		vec2 uv2 = uvc + off * transicao * px_por_metro * 2.0 / tam;
		int m2 = mat(uv2);
		if (m2 == 61 || m2 == 62) {
			uvc = uv2;
			ler(uvc, m, t, luz, fogo);
			if (m != mp) {
				r0 = rp(m, 0); r1 = rp(m, 1); r2 = rp(m, 2); r3 = rp(m, 3);
				r4 = rp(m, 4); r5 = rp(m, 5); r6 = rp(m, 6); r7 = rp(m, 7);
			}
		}
	}
	float sem = r3.w * 17.0;
	float rnd = h1(cel + sem);
	float rnd2 = h1(cel + sem + 31.0);
	float rnd3 = h1(cel + sem + 57.0);
	// a cor da célula: a média do passo de luz dentro dela (ou a luz simples do passo de dados)
	vec3 col = vec3(0.0);
	if (com_luz) {
		vec2 q = passo * 0.25;
		col = (texture(cor_luz, uvc).rgb * 2.0 + texture(cor_luz, uvc + q).rgb + texture(cor_luz, uvc - q).rgb
			+ texture(cor_luz, uvc + vec2(q.x, -q.y)).rgb + texture(cor_luz, uvc + vec2(-q.x, q.y)).rgb) / 6.0;
		// a letra mostra a LUZ que chega (a forma), não a cor da coisa: divide pela claridade da tinta.
		// Assim uma coisa branca e uma escura usam a rampa inteira, da sombra ao sol (a cor vem da tinta)
		float la = max(dot(paleta[clamp(t, 0, 63)], vec3(0.3, 0.55, 0.15)), 0.06);
		// medido no mundo de exemplo: na sombra chega ~0,5; no sol, ~1,35; brilho (fogo, reflexo) acima de 2
		luz = pow(clamp((dot(col, vec3(0.3, 0.55, 0.15)) / la - 0.05) / 1.8, 0.0, 1.0), 0.85);
	}
	// contraste do material também na escolha da letra
	luz = clamp((luz - 0.5) * r2.w + 0.5, 0.0, 1.0);
	if (dest > 1.0) {
		luz = max(luz, clamp((dest - 1.0) * 1.3, 0.0, 0.45));
	}
	// influência da luz: 0 = a letra não muda com a luz (chapado)
	luz = mix(0.62, luz, r7.z);
	// orientação: fixa, pela forma (segue a beira da luz) ou sorteada
	float ang = r1.x;
	int ori = int(r1.y + 0.5);
	if (ori == 1) {
		float gx = lum(uvc + vec2(passo.x, 0.0)) - lum(uvc - vec2(passo.x, 0.0));
		float gy = lum(uvc + vec2(0.0, passo.y)) - lum(uvc - vec2(0.0, passo.y));
		if (!com_luz) {
			gx = float(mat(uvc + vec2(passo.x, 0.0)) == m) - float(mat(uvc - vec2(passo.x, 0.0)) == m);
			gy = float(mat(uvc + vec2(0.0, passo.y)) == m) - float(mat(uvc - vec2(0.0, passo.y)) == m);
		}
		if (abs(gx) + abs(gy) > 0.02) {
			float a = atan(gy, gx * 2.0) + 1.5708;
			// meia volta é a mesma letra de traço: fica perto de "em pé"
			a = mod(a + 1.5708, 3.14159) - 1.5708;
			ang += a * 0.85;
		}
	} else if (ori == 2) {
		ang += (rnd2 - 0.5) * 2.0 * max(abs(r1.x), 0.6);
	}
	float esc = r0.z * (1.0 + (rnd3 - 0.5) * r1.w);
	vec2 desl = (vec2(rnd2, rnd3) - 0.5) * r1.z;
	float esp = r2.x;
	// ondulação: cada letra balança no seu tempo
	if (r6.y > 0.0) {
		float w = sin(TIME * (1.2 + vento.z) + cel.x * 0.37 + cel.y * 0.23 + rnd * 6.28);
		float fv = r6.y * (0.6 + vento.z);
		ang += w * 0.45 * fv;
		desl.x += w * 0.06 * fv;
	}
	// agitação: de tempos em tempos a letra troca por uma vizinha da rampa
	float rq = rnd;
	if (r6.w > 0.0) {
		rq = h1(cel + sem + floor(TIME * (0.4 + 7.0 * r6.w) + rnd2 * 5.0) * 13.7);
	}
	int g = 0;
	vec3 cor = vec3(0.0);
	float cheio = 0.0;
	float realce_borda = 1.0;
	if (m == 60) {
		// partícula de efeito: a letra vem pronta; o brilho vem nos 2 bits do fogo
		g = int(texture(dados, uvc).g * 127.0 + 0.5);
		cor = paleta[t] * mix(0.35, 1.45, fogo);
		cheio = 0.02 + 0.07 * fogo;
	} else if (m == 62) {
		// chão de grama: um traço por célula (a mesma letra sempre), que balança com o vento
		float cob = r4.x >= 0.0 ? r4.x : 0.6;
		cob = em_grupos(cob, cel, grade, r7.w, sem);
		g = CAPIM[int(rnd * 5.99)];
		if (rnd2 > cob) g = 0;
		// o vento: cada traço balança, e rajadas atravessam o campo (ondas no capim) na direção do vento
		vec2 metros = (cel + 0.5) * grade / max(px_por_metro, 1.0);
		vec2 vd = normalize(vento.xy + vec2(0.0001));
		float raj = vruido(metros * 0.12 - vd * TIME * (0.25 + 0.6 * vento.z));
		float fv = r4.y * (0.35 + vento.z);
		ang += (sin(TIME * (1.1 + vento.z) + cel.x * 0.2 + cel.y * 0.3) * 0.35 + (raj - 0.45) * 1.2 * vento.z * sign(vd.x + 0.0001)) * fv;
		float clareia = smoothstep(0.55, 0.85, raj) * vento.z * 0.35;
		// quem passa amassa o capim: o traço deita para longe, encolhe e escurece
		vec2 meio_px = ancora + (cel + 0.5) * grade;
		for (int i = 0; i < n_pisadas; i++) {
			vec2 d = meio_px - pisadas[i].xy;
			float k = 1.0 - smoothstep(pisadas[i].z * 0.35, pisadas[i].z, length(d * vec2(1.0, 1.6)));
			if (k > 0.0) {
				ang += sign(d.x + 0.001) * k * 1.1;
				esc *= 1.0 - 0.3 * k;
				clareia -= 0.3 * k;
			}
		}
		cor = tom(t, luz, fogo, col) * (0.5 + 0.45 * rnd) * (1.0 + clareia);
		// flores no meio do capim (na segunda cor do chão, ou amarelas)
		if (r4.z > 0.0 && h1(cel + sem + 77.0) < r4.z * 0.22) {
			g = FLORES[int(rnd3 * 3.99)];
			ang = 0.0;
			vec3 fc = r5.a > 0.0 ? r5.rgb : vec3(1.0, 0.86, 0.36);
			cor = fc * (0.35 + 0.75 * luz) * (com_luz ? 1.0 : 1.2);
		}
		cheio = 0.07;
	} else if (m == 61) {
		float cob = r4.x >= 0.0 ? r4.x : 0.55;
		cob = em_grupos(cob, cel, grade, r7.w, sem);
		g = TERRA[int(rnd * 5.99)];
		if (h1(cel + 5.0 + sem) > cob) g = 0;
		cor = tom(t, luz, fogo, col) * (0.55 + 0.4 * rnd) * (com_luz ? 1.5 : 1.0);
		cheio = 0.10;
	} else if (m == 14 && com_luz) {
		// água: reflete o que está acima dela (marcha para cima na tela; no isométrico o reflexo de
		// uma coisa a "a" metros de altura aparece 2a abaixo do pé dela), com ondas e espuma
		float hw = altura(uvc);
		float k = px_por_metro * 0.8165 / tam.y;
		int ti = clamp(t, 0, 63);
		float rap = com_liquidos ? liq_rapidez[ti] : 1.0;
		vec2 corr = com_liquidos ? liq_corrente[ti] * px_por_metro / grade : vec2(0.0);
		vec2 celc = cel - vec2(corr.x, corr.y * 0.5) * TIME;
		float ond = sin(TIME * 1.4 * rap + celc.y * 0.8 + celc.x * 0.11) * 0.5 + sin(TIME * 2.3 * rap - celc.y * 1.7) * 0.25;
		vec2 tremido = vec2(ond * passo.x * 0.9, 0.0);
		vec3 refl = vec3(0.0);
		int mr = 0;
		for (int i = 1; i <= 32; i++) {
			float a = float(i) * 0.2;
			vec2 p = uvc + tremido - vec2(0.0, 2.0 * a * k);
			if (p.y < 0.0) break;
			int mpp = mat(p);
			// o chão só tapa o reflexo se for mais alto que o raio; coisas em pé têm um pouco de folga
			float folga = mpp >= 61 ? 0.0 : 0.3;
			if (mpp != 0 && mpp != 14 && mpp != 60 && altura(p) - hw >= a - folga) {
				refl = texture(cor_luz, p).rgb;
				mr = mpp;
				break;
			}
		}
		int md = mat(uvc + vec2(passo.x, 0.0));
		int me = mat(uvc - vec2(passo.x, 0.0));
		int mb = mat(uvc + vec2(0.0, passo.y));
		int mc = mat(uvc - vec2(0.0, passo.y));
		bool beira = (md != 14 && md != 0) || (me != 14 && me != 0) || (mb != 14 && mb != 0) || (mc != 14 && mc != 0);
		if (com_liquidos && liq_espuma[ti] < 0.5) beira = false;
		float onda = 0.5 + 0.5 * sin(TIME * 1.9 * rap + celc.x * 0.35 - celc.y * 0.6 + rnd * 3.0);
		if (com_liquidos && h1(cel + 3.0) >= liq_reflexo[ti]) mr = 0;
		if (mr != 0) {
			// o reflexo usa as letras do próprio material refletido, mais escuras e azuladas
			float lr = clamp(pow(dot(refl, vec3(0.3, 0.55, 0.15)), 0.6) * 1.1, 0.0, 0.999);
			// coisas refletidas usam as letras delas; o chão refletido usa as letras da água
			g = rampas[(mr >= 61 ? 14 : mr) * 7 + int(lr * 7.0)];
			if (onda > 0.88) g = 8;
			cor = mix(refl * 0.75, col, 0.25) * vec3(0.75, 0.88, 1.1) + paleta[t] * 0.05;
			cheio = 0.06;
		} else {
			int i = int(clamp(luz * 1.1 + (onda - 0.5) * 0.35, 0.0, 0.999) * 7.0);
			g = rampas[m * 7 + i];
			if (onda > 0.8 && rnd > 0.5) g = (rnd > 0.75) ? 20 : 21;
			cor = tom(t, luz, fogo, col) * (0.75 + 0.35 * onda);
			cheio = 0.08;
		}
		if (beira) {
			// espuma na beira
			g = (onda > 0.5) ? 8 : 9;
			cor = mix(cor, vec3(0.75, 0.85, 0.95) * (0.45 + 0.5 * dia), 0.55);
		}
		// chuva na água: em casas sorteadas, a cada instante, um anel abre e some (°, depois o)
		if (chuva > 0.0) {
			float fase = h1(cel + 211.0) * 9.0;
			float tq = TIME * 1.7 + fase;
			if (h1(cel + floor(tq) * 3.1 + 5.0) < chuva * 0.22) {
				float k = fract(tq);
				if (k < 0.45) {
					g = k < 0.2 ? 100 : 13;
					cor = mix(cor, vec3(0.8, 0.9, 1.0) * (0.4 + 0.5 * dia), 0.6);
				}
			}
		}
	} else {
		float lr = com_luz ? luz : pow(luz, 0.7) * 1.2;
		int i = int(clamp(lr + (rq - 0.5) * (0.12 + 0.45 * r6.w), 0.0, 0.999) * 7.0);
		g = rampas[m * 7 + i];
		float forca = 1.0;
		if (m != 14) {
			int md = mat(uvc + vec2(passo.x, 0.0));
			int me = mat(uvc - vec2(passo.x, 0.0));
			int mb = mat(uvc + vec2(0.0, passo.y));
			int mc = mat(uvc - vec2(0.0, passo.y));
			bool d_ = md == 0 || md >= 61 || md == 14;
			bool e_ = me == 0 || me >= 61 || me == 14;
			bool b_ = mb == 0 || mb >= 61 || mb == 14;
			bool c_ = mc == 0 || mc >= 61 || mc == 14;
			bool lado = d_ || e_;
			bool vert = b_ || c_;
			// silhueta pela profundidade (com a luz de verdade, o verde dos dados é a altura):
			// a beira de uma coisa mais alta que o que está em volta também ganha traço
			if (com_luz && !(lado || vert) && r3.z > 0.0) {
				float h0 = altura(uvc);
				float hd = altura(uvc + vec2(passo.x, 0.0));
				float he = altura(uvc - vec2(passo.x, 0.0));
				float hb = altura(uvc + vec2(0.0, passo.y));
				float hc = altura(uvc - vec2(0.0, passo.y));
				float degrau = 0.9;
				d_ = h0 - hd > degrau;
				e_ = h0 - he > degrau;
				b_ = h0 - hb > degrau;
				c_ = h0 - hc > degrau;
				lado = d_ || e_;
				vert = b_ || c_;
			}
			if ((lado || vert) && m != 13 && m != 17 && (m != 11 || r1.y > 0.5)) {
				if (lado && !vert) g = 19;
				else if (vert && !lado) g = 22;
				else g = (d_ == b_) ? 20 : 21;
				if (ori == 1) ang = 0.0;  // o traço da beira já segue a forma
				forca = 1.0 + 0.5 * r3.z;
				realce_borda = 1.0 + 0.4 * r3.z;
			} else if (com_luz && m != 13 && m != 17 && ori != 1) {
				// contorno pela direção da luz: onde a luz muda de repente, a letra segue a borda. A mudança é
				// medida em proporção (dobrar de claro conta igual no escuro e no sol), não em diferença
				float ld = lum(uvc + vec2(passo.x, 0.0));
				float le = lum(uvc - vec2(passo.x, 0.0));
				float lb = lum(uvc + vec2(0.0, passo.y));
				float lc2 = lum(uvc - vec2(0.0, passo.y));
				float gx = (ld - le) / max(ld + le, 0.2);
				float gy = (lb - lc2) / max(lb + lc2, 0.2);
				vec2 gr = vec2(gx * 2.0, gy);
				if (length(gr) > contorno * 2.0) {
					float an = abs(atan(gr.y, gr.x));
					if (an < 0.39 || an > 2.75) g = (rnd > 0.5) ? 19 : (gx > 0.0 ? 33 : 32);
					else if (an > 1.18 && an < 1.96) g = (gy > 0.0) ? 7 : 22;
					else g = (gx * gy > 0.0) ? 20 : 21;
					forca = 1.1;
				}
			}
		}
		cor = tom(t, luz, fogo, col) * forca;
		cheio = (m == 13 || m == 17) ? 0.45 : (m == 14 ? 0.10 : 0.18);
	}
	if (r7.z < 0.999 && m != 60) {
		cor = mix(paleta[clamp(t, 0, 63)] * (com_luz ? 1.0 : 1.05), cor, r7.z);
	}
	// a segunda cor do material: em manchas (presas ao mundo), sorteada, na luz ou na sombra
	if (r5.a > 0.0 && m != 60 && m == mp) {
		int jeito = int(r6.x + 0.5);
		float w = 0.0;
		if (jeito == 0) {
			vec2 metros = (cel + 0.5) * grade / max(px_por_metro, 1.0);
			float nz = vruido(metros * 0.7 + sem) * 0.7 + vruido(metros * 2.1 + sem + 9.0) * 0.3;
			w = smoothstep(1.0 - r5.a - 0.07, 1.0 - r5.a + 0.07, nz);
		} else if (jeito == 1) {
			w = step(h1(cel + sem + 91.0), r5.a);
		} else if (jeito == 2) {
			w = r5.a * 1.6 * smoothstep(0.4, 0.85, luz);
		} else {
			w = r5.a * 1.6 * smoothstep(0.55, 0.12, luz);
		}
		float lc = dot(cor, vec3(0.3, 0.55, 0.15));
		float l2 = max(dot(r5.rgb, vec3(0.3, 0.55, 0.15)), 0.04);
		cor = mix(cor, r5.rgb * (lc / l2), clamp(w, 0.0, 1.0));
	}
	if (dest != 1.0 && m < 60) {
		cor *= mix(1.0, dest, 0.8);
	}
	// chão molhado: mais escuro e um pouco mais frio
	if (chuva > 0.0 && m >= 61) {
		cor *= vec3(1.0 - 0.32 * chuva, 1.0 - 0.3 * chuva, 1.0 - 0.22 * chuva);
		cheio *= 1.0 - 0.3 * chuva;
	}
	// cintilar: o brilho de cada letra sobe e desce devagar
	if (r6.z > 0.0) {
		cor *= max(1.0 + r6.z * 0.7 * sin(TIME * (1.5 + rnd3 * 3.0) + rnd * 6.28), 0.0);
	}
	// o chão em volta das coisas em pé fica mais escuro (os planos se separam)
	if (m >= 61 && m != 60 && separacao > 0.0) {
		int n1 = mat(uvc + vec2(passo.x, 0.0));
		int n2 = mat(uvc - vec2(passo.x, 0.0));
		int n3 = mat(uvc - vec2(0.0, passo.y));
		bool perto = (n1 > 0 && n1 < 60 && n1 != 14) || (n2 > 0 && n2 < 60 && n2 != 14) || (n3 > 0 && n3 < 60 && n3 != 14);
		if (perto) {
			cor *= 1.0 - 0.6 * separacao;
			cheio *= 1.0 - 0.7 * separacao;
		}
	}
	// de longe as letras miúdas quase não cobrem a célula: o fundo da célula acende para o
	// conjunto parecer uma imagem cheia, sem perder as letras
	float longe = smoothstep(9.0, 3.0, grade.y);
	if (r2.y >= 0.0) {
		cheio = r2.y;
	}
	cheio = mix(cheio, 0.55, longe);
	vec2 a = letra(g, dentro, grade, ang, esc, r0.w, desl, esp);
	if (m < 60) {
		cor *= brilho_mat[m];
	}
	cor = ajustar(cor, r2, r3) * realce_borda;
	float forte = mix(1.75, 0.95, smoothstep(0.4, 1.0, tinta_glifo[clamp(g, 0, 127)]));
	vec3 c_letra = cor * a.x * forte + cor * cheio * (1.0 - halo * a.y * (1.0 - a.x));
	if (m == 60 && com_luz) {
		// partícula (névoa, fumaça, gotas): o fundo da casa é o que está atrás dela (o passo de luz não tem
		// as partículas), e não um quadrado escuro tapando a cena
		vec3 atras = texture(cor_luz, uvp).rgb * 1.1;
		c_letra = mix(atras, cor * forte, clamp(a.x, 0.0, 1.0)) + cor * cheio * 0.5;
	}
	// quanto é letra e quanto é superfície (0 = só a superfície com luz: o modo gráfico)
	float inten = clamp(r0.x, 0.0, 1.0);
	if (inten < 0.999) {
		int mt; int tt; float lt; float ft;
		ler(uvp, mt, tt, lt, ft);
		vec3 sup = com_luz ? texture(cor_luz, uvp).rgb * 1.15 : pintar(tt, lt, ft) * 1.1;
		sup = ajustar(sup, r2, r3);
		c_letra = mix(sup, c_letra, inten);
	}
	return c_letra;
}

// a luz e o ar do lugar por cima de tudo: a cor da luz tinge, a névoa clareia (de noite, menos)
vec3 com_ar(vec3 c, vec2 uv) {
	if (mat(uv) == 0) return c;  // fora do mundo fica preto
	c *= mix(vec3(1.0), ar_cor * 1.2, ar_forca);
	return mix(c, nevoa_cor * (0.25 + 0.6 * dia), nevoa * 0.6);
}

// A cor da cena por cima de tudo: névoa baixa, sombras coloridas, exposição, temperatura, saturação,
// contraste e vinheta. Fora do mundo (preto) só a vinheta.
vec3 graduar(vec3 c, vec2 uv) {
	if (mat(uv) != 0) {
		if (nevoa_baixa > 0.0 && com_luz) {
			float k = clamp((nevoa_baixa_alt - altura(uv)) / max(nevoa_baixa_alt, 0.3), 0.0, 1.0) * nevoa_baixa;
			c = mix(c, nevoa_cor * (0.2 + 0.45 * dia), k * 0.5);
		}
		float l0 = dot(c, vec3(0.3, 0.55, 0.15));
		c += sombra_tom * sombra_forca * 0.07 * (1.0 - smoothstep(0.02, 0.3, l0)) * smoothstep(0.0, 0.02, l0);
		c *= exposicao;
		c *= vec3(1.0 + 0.13 * temperatura, 1.0 + 0.02 * temperatura, 1.0 - 0.15 * temperatura);
		float l = dot(c, vec3(0.3, 0.55, 0.15));
		c = mix(vec3(l), c, saturacao_cena);
		c = max((c - 0.22) * contraste_cena + 0.22, vec3(0.0));
	}
	float d = length((uv - 0.5) * vec2(tam.x / tam.y, 1.0));
	return c * (1.0 - vinheta * smoothstep(0.35, 0.95, d));
}

void fragment() {
	vec2 pix = UV * tam;
	if (modo == 0) {
		int m; int t; float luz; float fogo;
		vec2 uvd = n_dist > 0 ? distorcer(UV) : UV;
		ler(uvd, m, t, luz, fogo);
		COLOR = vec4(graduar(com_ar(m == 0 ? cor_ceu(uvd) : (m == 58 ? paleta[t] * (0.35 + 1.1 * luz) : (com_luz ? texture(cor_luz, uvd).rgb : pintar(t, luz, fogo) * 1.3)), uvd), uvd), 1.0);
	} else {
		vec3 c = celula(pix, cel_a);
		if (mistura > 0.002) {
			c = mix(c, celula(pix, cel_b), mistura);
		}
		COLOR = vec4(graduar(com_ar(c, UV), UV), 1.0);
	}
}
