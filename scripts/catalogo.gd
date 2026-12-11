class_name Catalogo
## O que vem pronto: as letras da folha, os materiais e as tintas.
## Material = QUAIS letras (7, da sombra à luz forte). Tinta = QUAL cor.

## A ordem é a da folha arte/glifos_sdf.png (ferramentas/glifos_sdf.py): as 64 primeiras são as de sempre;
## as 64 novas são traços, curvas, pontos e blocos (Unicode).
const GLIFOS := " .,'\";:-~=+*^ox%#&@|/\\_Wv0HTi!M$()[]<>{}?zsnuwmcVAXYKZNEB8░▒▓█◆●" + "│─╱╲╳┃━¦ıǀǁʹ¸ʻ˜ˆ╭╮╯╰⌒‿∩∪⊂⊃≈∼≋ʃζξ•∙◦○°˚¨˙…∴∵✶✦✧♣♠♦§¶ƒψφθΩλ∫≡▀▄▌▐▲"
## As letras de cada grupo, para escolher no Estúdio de Materiais.
const GRUPOS_LETRAS := [
	["Texto e símbolos (ASCII)", " .,'\";:-~=+*^ox%#&@|/\\_Wv0HTi!M$()[]<>{}?zsnuwmcVAXYKZNEB8"],
	["Traços (grama, contornos)", "│─╱╲╳┃━¦ıǀǁʹ¸ʻ˜ˆ|/\\-_"],
	["Curvas (folhagem, água)", "╭╮╯╰⌒‿∩∪⊂⊃≈∼≋ʃζξ~()"],
	["Pontos e texturas", "•∙◦○°˚¨˙…∴∵✶✦✧♣♠.,:'"],
	["Blocos e formas", "░▒▓█▀▄▌▐▲◆●♦§¶ƒψφθΩλ∫≡"],
]

static var _folha: Texture2DArray


## A folha das letras (128, em campo de distância), pronta para os shaders.
static func folha_letras() -> Texture2DArray:
	if _folha == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://arte/glifos_sdf.png"))
		img.convert(Image.FORMAT_L8)
		var l := img.get_width() / 16
		var a := img.get_height() / 8
		var camadas: Array[Image] = []
		for i in 128:
			var g := img.get_region(Rect2i((i % 16) * l, (i / 16) * a, l, a))
			g.generate_mipmaps()
			camadas.append(g)
		_folha = Texture2DArray.new()
		_folha.create_from_images(camadas)
	return _folha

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


## A representação de cada material (o jeito das letras): campo -> [padrão, menor, maior, nome, explicação].
## Ficam no próprio material (no projeto); o que não estiver lá vem do padrão (ou do pronto, abaixo).
const REPRESENTACAO := {
	"intensidade": [1.0, 0.0, 1.0, "Letras ↔ superfície", "1 = só letras; 0 = a superfície com luz, sem letras (modo gráfico); no meio, os dois juntos (híbrido)"],
	"densidade": [1.0, 0.25, 4.0, "Densidade", "Quantas letras por metro neste material, em relação à grade da cena (2 = o dobro: letras menores e mais detalhe)"],
	"escala": [1.0, 0.4, 1.8, "Tamanho da letra", "O tamanho da letra dentro da sua casa"],
	"proporcao": [1.0, 0.4, 2.5, "Largura da letra", "Estica (mais de 1) ou aperta (menos de 1) a letra de lado"],
	"rotacao": [0.0, -180.0, 180.0, "Rotação (graus)", "Gira todas as letras; com \"sorteada\", é até quanto cada uma gira"],
	"orientacao": ["fixa", 0, 0, "Orientação", "Fixa: todas do mesmo jeito. Pela forma: as letras seguem a beira da luz e da forma (folhagem, pelo). Sorteada: cada uma girada de um jeito (sempre o mesmo)"],
	"desvio": [0.0, 0.0, 0.5, "Deslocamento", "Tira cada letra do meio da casa (sorteado e fixo): menos cara de grade"],
	"variacao": [0.0, 0.0, 0.8, "Variação de tamanho", "Cada letra um pouco maior ou menor (sorteado e fixo)"],
	"espessura": [0.0, -0.25, 0.25, "Espessura", "Engrossa (mais) ou afina (menos) o traço das letras"],
	"preenchimento": [-1.0, -1.0, 1.0, "Fundo da casa", "O quanto o fundo de cada casa acende com a cor (-1 = automático). Pouco: letras soltas no escuro; muito: parece uma superfície cheia"],
	"saturacao": [1.0, 0.0, 2.0, "Saturação", "Cores mais vivas (mais de 1) ou mais acinzentadas"],
	"contraste": [1.0, 0.3, 2.0, "Contraste", "Diferença entre a parte iluminada e a sombreada"],
	"luminosidade": [1.0, 0.2, 2.0, "Luminosidade", "Mais claro ou mais escuro"],
	"destaque": [1.0, 0.3, 2.0, "Destaque", "A importância na cena: mais alto chama atenção (personagens, o que se usa); mais baixo recua (chão, fundo)"],
	"silhueta": [0.5, 0.0, 1.0, "Silhueta", "Força do traço na beira da forma (contra o fundo e contra o que está mais baixo)"],
	"semente": [0.0, 0.0, 999.0, "Semente", "Muda o sorteio das letras deste material (sempre o mesmo para a mesma semente: não pisca)"],
	"cobertura": [-1.0, -1.0, 1.0, "Cobertura do chão", "Só nos chãos de terra e grama: quantas casas têm letra (-1 = automático). Menos = chão mais calmo"],
	"vento": [0.3, 0.0, 1.0, "Vento", "Só no chão de grama: quanto os traços balançam"],
}
const ORIENTACOES := ["fixa", "forma", "sorteada"]
const NOMES_ORIENTACOES := {"fixa": "Fixa", "forma": "Pela forma", "sorteada": "Sorteada"}
## O que muda nos materiais prontos (pelo id), para cada coisa ter a sua cara. O resto vem do padrão.
const REPRESENTACAO_PRONTOS := {
	1: {"densidade": 1.6, "destaque": 1.2, "contraste": 1.3, "silhueta": 0.8},  # Aço
	2: {"densidade": 1.6, "destaque": 1.15, "orientacao": "forma"},  # Pano
	3: {"densidade": 2.0, "destaque": 1.25, "espessura": 0.04},  # Pele
	4: {"densidade": 1.6, "destaque": 1.15},  # Couro
	5: {"silhueta": 0.7},  # Madeira
	6: {"densidade": 1.8, "orientacao": "forma", "destaque": 1.1},  # Pelo
	7: {"densidade": 1.8, "orientacao": "forma", "destaque": 1.1},  # Pena
	9: {"densidade": 1.6, "destaque": 1.1},  # Escama
	10: {"silhueta": 0.8, "contraste": 1.2},  # Pedra
	11: {"orientacao": "forma", "variacao": 0.3, "desvio": 0.12, "silhueta": 0.9, "contraste": 1.25},  # Folha
	13: {"espessura": 0.05, "destaque": 1.2},  # Chama
	14: {"intensidade": 0.75, "destaque": 0.95},  # Água: um pouco de superfície por baixo das letras
	17: {"destaque": 1.2},  # Luz
	61: {"destaque": 0.85, "cobertura": 0.4, "preenchimento": 0.1, "saturacao": 0.9, "contraste": 0.9},  # chão de terra (os caminhos aparecem)
	62: {"destaque": 0.7, "cobertura": 0.4, "preenchimento": 0.04, "saturacao": 0.85, "contraste": 0.9, "vento": 0.3},  # chão de grama
}


## Um campo da representação de um material (o do projeto, o do pronto ou o padrão).
## O que as regras mudaram durante o jogo (caixinha "Mudar o jeito de um material"): id -> {campo: valor}.
## Fica por cima do projeto e some quando o jogo para (o projeto não muda).
static var por_cima := {}


static func representacao(id: int, nome: String) -> Variant:
	var c: Dictionary = por_cima.get(id, {})
	if c.has(nome):
		return c[nome]
	var d: Dictionary = do_projeto.get(id, {})
	if d.has(nome):
		return d[nome]
	var p: Dictionary = REPRESENTACAO_PRONTOS.get(id, {})
	if p.has(nome):
		return p[nome]
	return REPRESENTACAO[nome][0]


## A tabela da representação de todos os materiais (64 x 5, para a placa de vídeo):
## linha 0: intensidade, densidade, escala, proporção; 1: rotação (rad), orientação, deslocamento,
## variação; 2: espessura, fundo, saturação, contraste; 3: luminosidade, destaque, silhueta, semente;
## 4: cobertura do chão, vento.
static func tabela_representacao() -> ImageTexture:
	var img := Image.create(64, 5, false, Image.FORMAT_RGBAF)
	var f := func(id: int, n: String) -> float: return float(representacao(id, n))
	for id in 64:
		img.set_pixel(id, 0, Color(f.call(id, "intensidade"), f.call(id, "densidade"), f.call(id, "escala"), f.call(id, "proporcao")))
		img.set_pixel(id, 1, Color(deg_to_rad(f.call(id, "rotacao")), float(maxi(ORIENTACOES.find(str(representacao(id, "orientacao"))), 0)), f.call(id, "desvio"), f.call(id, "variacao")))
		img.set_pixel(id, 2, Color(f.call(id, "espessura"), f.call(id, "preenchimento"), f.call(id, "saturacao"), f.call(id, "contraste")))
		img.set_pixel(id, 3, Color(f.call(id, "luminosidade"), f.call(id, "destaque"), f.call(id, "silhueta"), f.call(id, "semente")))
		img.set_pixel(id, 4, Color(f.call(id, "cobertura"), f.call(id, "vento"), 0.0, 0.0))
	return ImageTexture.create_from_image(img)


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
