class_name Catalogo
## O que vem pronto: as letras da folha, os materiais e as tintas.
## Material = QUAIS letras (7, da sombra à luz forte). Tinta = QUAL cor.

## A ordem é a da folha arte/glifos.png (ferramentas/glifos.py).
const GLIFOS := " .,'\";:-~=+*^ox%#&@|/\\_Wv0HTi!M$()[]<>{}?zsnuwmcVAXYKZNEB8░▒▓█◆●"

## Limites do passo de dados (shaders/dado.gdshader): 64 lugares de material (59 para os seus) e 64 tintas.
const MAX_MATERIAIS := 60
const MAX_TINTAS := 64

const MATERIAIS := [
	{"nome": "Aço", "rampa": ".-=+#HM"},
	{"nome": "Pano", "rampa": ".,;~~x%"},
	{"nome": "Pele", "rampa": ".::oo00"},
	{"nome": "Couro", "rampa": ".:+xx%&"},
	{"nome": "Madeira", "rampa": ".:i||!H"},
	{"nome": "Pelo", "rampa": ".'\"\";vW"},
	{"nome": "Pena", "rampa": ".'\"vvVW"},
	{"nome": "Bico", "rampa": ".-=<>#8"},
	{"nome": "Escama", "rampa": ".:xzx%&"},
	{"nome": "Pedra", "rampa": ".:oc08@"},
	{"nome": "Folha", "rampa": ".,;*&%@"},
	{"nome": "Osso", "rampa": ".-:=+T#"},
	{"nome": "Chama", "rampa": ".'^*^W@"},
	{"nome": "Água", "rampa": " .--~~="},
	{"nome": "Telha", "rampa": ".-=zz%#"},
	{"nome": "Palha", "rampa": ".,;vvVW"},
	{"nome": "Luz", "rampa": "=+*#%@@"},
]

const TINTAS := [
	{"nome": "Branco", "cor": Color(0.92, 0.92, 0.90)},
	{"nome": "Cinza claro", "cor": Color(0.70, 0.71, 0.74)},
	{"nome": "Cinza", "cor": Color(0.48, 0.50, 0.54)},
	{"nome": "Cinza escuro", "cor": Color(0.28, 0.29, 0.33)},
	{"nome": "Preto", "cor": Color(0.09, 0.08, 0.09)},
	{"nome": "Aço", "cor": Color(0.78, 0.82, 0.90)},
	{"nome": "Ouro", "cor": Color(0.96, 0.76, 0.30)},
	{"nome": "Amarelo", "cor": Color(0.95, 0.88, 0.40)},
	{"nome": "Creme", "cor": Color(0.90, 0.84, 0.66)},
	{"nome": "Osso", "cor": Color(0.84, 0.80, 0.70)},
	{"nome": "Pele clara", "cor": Color(0.94, 0.78, 0.66)},
	{"nome": "Pele", "cor": Color(0.86, 0.64, 0.50)},
	{"nome": "Pele escura", "cor": Color(0.55, 0.38, 0.28)},
	{"nome": "Rosa", "cor": Color(0.90, 0.55, 0.60)},
	{"nome": "Vermelho vivo", "cor": Color(0.90, 0.16, 0.14)},
	{"nome": "Vermelho", "cor": Color(0.72, 0.14, 0.13)},
	{"nome": "Vinho", "cor": Color(0.46, 0.08, 0.10)},
	{"nome": "Laranja", "cor": Color(0.92, 0.50, 0.16)},
	{"nome": "Marrom claro", "cor": Color(0.68, 0.50, 0.30)},
	{"nome": "Marrom", "cor": Color(0.50, 0.33, 0.19)},
	{"nome": "Marrom escuro", "cor": Color(0.30, 0.20, 0.13)},
	{"nome": "Verde claro", "cor": Color(0.50, 0.66, 0.26)},
	{"nome": "Verde", "cor": Color(0.28, 0.50, 0.22)},
	{"nome": "Verde escuro", "cor": Color(0.14, 0.32, 0.16)},
	{"nome": "Azul claro", "cor": Color(0.50, 0.70, 0.90)},
	{"nome": "Azul", "cor": Color(0.25, 0.40, 0.78)},
	{"nome": "Azul escuro", "cor": Color(0.14, 0.20, 0.46)},
	{"nome": "Roxo", "cor": Color(0.48, 0.28, 0.66)},
]


## Como cada material pronto reage à luz: [rugosidade, metal, emissão]. O índice é o id (material + 1).
const LUZ := {1: [0.28, 0.9, 0.0], 2: [0.9, 0.0, 0.0], 3: [0.6, 0.0, 0.0], 4: [0.7, 0.0, 0.0], 5: [0.8, 0.0, 0.0],
	6: [0.9, 0.0, 0.0], 7: [0.85, 0.0, 0.0], 8: [0.5, 0.0, 0.0], 9: [0.4, 0.2, 0.0], 10: [0.9, 0.0, 0.0], 11: [0.75, 0.0, 0.0],
	12: [0.6, 0.0, 0.0], 13: [0.9, 0.0, 3.2], 14: [0.04, 0.0, 0.0], 15: [0.7, 0.0, 0.0], 16: [0.9, 0.0, 0.0], 17: [0.5, 0.0, 4.0],
	61: [0.95, 0.0, 0.0], 62: [0.9, 0.0, 0.0]}
const ULTIMO_MATERIAL := 59  ## ids 1 a 59; 60 = partícula de efeito, 61 = terra, 62 = grama (63 = cursor nas Peças)
const PRIMEIRA_COR_LIVRE := 28  ## tintas 28 a 63 ficam para cores do projeto

## Materiais e cores do projeto aberto (o Studio põe aqui ao abrir um projeto).
## materiais: id -> {"nome", "rampa", "rugosidade", "metal", "emissao", "transparencia", "brilho"}
## cores: índice -> {"nome", "cor": Color}
static var do_projeto := {}
static var cores_do_projeto := {}


## O material de um id, com tudo preenchido (o do projeto por cima do pronto). Vazio se não existe.
static func material(id: int) -> Dictionary:
	var base := {}
	if id >= 1 and id <= MATERIAIS.size():
		var l: Array = LUZ.get(id, [0.85, 0.0, 0.0])
		base = {"nome": MATERIAIS[id - 1]["nome"], "rampa": MATERIAIS[id - 1]["rampa"], "rugosidade": l[0], "metal": l[1],
			"emissao": l[2], "transparencia": 0.0, "brilho": 1.0, "pronto": true}
	if do_projeto.has(id):
		if base.is_empty():
			base = {"nome": "Material %d" % id, "rampa": ".:-=+*#", "rugosidade": 0.8, "metal": 0.0, "emissao": 0.0, "transparencia": 0.0, "brilho": 1.0, "pronto": false}
		base.merge(do_projeto[id], true)
	return base


## Todos os ids de material que existem agora, em ordem.
static func ids() -> Array:
	var r := []
	for id in range(1, ULTIMO_MATERIAL + 1):
		if id <= MATERIAIS.size() or do_projeto.has(id):
			r.append(id)
	return r


## O id de um material pelo nome (sem ligar para maiúsculas e acentos), ou 0.
static func id_de(nome: String) -> int:
	var a := simples(nome)
	for id in ids():
		if simples(str(material(id)["nome"])) == a:
			return id
	return int(nome) if nome.is_valid_int() else 0


static func simples(t: String) -> String:
	var r := t.strip_edges().to_lower()
	for par in [["á", "a"], ["à", "a"], ["ã", "a"], ["â", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["õ", "o"], ["ô", "o"], ["ú", "u"], ["ç", "c"]]:
		r = r.replace(par[0], par[1])
	return r


## Uma tinta com o que o projeto mudou.
static func tinta(i: int) -> Dictionary:
	if cores_do_projeto.has(i):
		return cores_do_projeto[i]
	if i < TINTAS.size():
		return TINTAS[i]
	return {}


## Os índices de tinta que existem agora.
static func indices_tintas() -> Array:
	var r := []
	for i in MAX_TINTAS:
		if i < TINTAS.size() or cores_do_projeto.has(i):
			r.append(i)
	return r


## Uma lista por id (64) de um campo dos materiais, para os shaders.
static func campo(nome: String, padrao: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(64)
	r.fill(padrao)
	for id in ids():
		r[id] = float(material(id).get(nome, padrao))
	var k := ["rugosidade", "metal", "emissao"].find(nome)
	if k >= 0:
		for id in [61, 62]:
			r[id] = LUZ[id][k]
	return r


## As rampas de todos os materiais numa lista só, para o shader das letras:
## 64 linhas de 7 números (o lugar de cada letra na folha). Linha 0 = vazio.
static func rampas() -> PackedInt32Array:
	var r := PackedInt32Array()
	r.resize(64 * 7)
	r.fill(0)
	for id in ids():
		var letras: String = str(material(id)["rampa"]).rpad(7, " ").substr(0, 7)
		for k in 7:
			r[id * 7 + k] = maxi(GLIFOS.find(letras[k]), 0)
	return r


static func paleta() -> Array:
	var p := []
	for i in 64:
		var tt := tinta(i)
		var c: Color = tt["cor"] if not tt.is_empty() else Color.BLACK
		p.append(Vector3(c.r, c.g, c.b))
	return p
