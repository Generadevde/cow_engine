class_name Catalogo
## O que vem pronto: as letras da folha, os materiais e as tintas.
## Material = QUAIS letras (7, da sombra à luz forte). Tinta = QUAL cor.

## A ordem é a da folha arte/glifos.png (ferramentas/glifos.py).
const GLIFOS := " .,'\";:-~=+*^ox%#&@|/\\_Wv0HTi!M$()[]<>{}?zsnuwmcVAXYKZNEB8░▒▓█◆●"

## Limites do passo de dados (shaders/dado.gdshader): até 28 materiais e 31 tintas.
const MAX_MATERIAIS := 28
const MAX_TINTAS := 31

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


## As rampas de todos os materiais numa lista só, para o shader das letras:
## 32 linhas de 7 números (o lugar de cada letra na folha). Linha 0 = vazio.
static func rampas() -> PackedInt32Array:
	var r := PackedInt32Array()
	r.resize(32 * 7)
	r.fill(0)
	for i in MATERIAIS.size():
		var letras: String = MATERIAIS[i]["rampa"]
		for k in 7:
			r[(i + 1) * 7 + k] = maxi(GLIFOS.find(letras[k]), 0)
	return r


static func paleta() -> Array:
	var p := []
	for i in 32:
		var c: Color = TINTAS[i]["cor"] if i < TINTAS.size() else Color.BLACK
		p.append(Vector3(c.r, c.g, c.b))
	return p
