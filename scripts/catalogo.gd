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
static var _tinta_glifos := PackedFloat32Array()
static var _folha_propria: Image = null  ## as letras feitas com uma fonte do projeto (null = as do Studio)
static var versao_folha := 0  ## muda quando a folha muda (as vistas põem a nova nos shaders)


## Usa outra folha de letras (do mesmo jeito da do Studio: 16 x 8 letras em campo de distância), ou a do
## Studio de novo com null.
static func usar_folha(img: Image) -> void:
	if img == null and _folha_propria == null:
		return
	_folha_propria = img
	_folha = null
	_tinta_glifos = PackedFloat32Array()
	versao_folha += 1


## A folha das letras do projeto: a gerada com a fonte escolhida em Letras e zoom (fontes/letras_*.png).
static func folha_do_projeto(p: CowProjeto) -> void:
	var arq := str(p.letras.get("fonte_letras_folha", "")) if p else ""
	if arq != "" and p.pasta != "" and FileAccess.file_exists(p.pasta.path_join("fontes").path_join(arq)):
		var img := Image.load_from_file(p.pasta.path_join("fontes").path_join(arq))
		if img and img.get_width() == 1024 and img.get_height() == 1024:
			usar_folha(img)
			return
	usar_folha(null)


static func _imagem_folha() -> Image:
	var img: Image = _folha_propria.duplicate() if _folha_propria else Image.load_from_file(ProjectSettings.globalize_path("res://arte/glifos_sdf.png"))
	img.convert(Image.FORMAT_L8)
	return img


## Quanto de cada letra é tinta (0 a 1): "." quase nada, "@" um terço, "█" tudo. Os shaders usam para
## uma letra cheia (bloco) não estourar de claro.
static func tinta_glifos() -> PackedFloat32Array:
	if _tinta_glifos.is_empty():
		var img := _imagem_folha()
		var l := img.get_width() / 16
		var a := img.get_height() / 8
		_tinta_glifos.resize(128)
		for i in 128:
			var dentro := 0
			var total := 0
			for y in range(0, a, 2):
				for x in range(0, l, 2):
					total += 1
					if img.get_pixel((i % 16) * l + x, (i / 16) * a + y).r > 0.5:
						dentro += 1
			_tinta_glifos[i] = float(dentro) / float(maxi(total, 1))
	return _tinta_glifos


## A folha das letras (128, em campo de distância), pronta para os shaders.
static func folha_letras() -> Texture2DArray:
	if _folha == null:
		var img := _imagem_folha()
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
	"vento": [0.3, 0.0, 1.0, "Balanço no vento", "Só no chão de grama: quanto os traços balançam com o vento (a força do vento vem do clima, do bioma e da caixinha \"Vento\")"],
	"flores": [0.0, 0.0, 1.0, "Flores", "Só no chão de grama: flores no meio do capim, na segunda cor (ou amarelas)"],
	"tracos": [0.0, 0.0, 1.0, "Capim de traços", "Só no chão de grama: 0 = desligado (o capim é de letras no chão); mais = folhas de capim em pé, em traços, com altura de verdade (quanto mais, mais folhas)"],
	"tracos_altura": [0.5, 0.1, 1.5, "Altura do capim", "Em metros: cada folha sorteia entre metade disto e isto (a grama escura sai mais alta, o musgo baixinho)"],
	"tracos_grossura": [2.0, 1.0, 6.0, "Grossura do traço", "Em pixels da tela (fica igual com qualquer zoom)"],
	"tracos_ponta": [1.0, 0.0, 2.0, "Ponta da folha", "O quadradinho na ponta de cada folha (0 = sem ponta)"],
	"fios": [0.0, 0.0, 1.0, "Fios", "Nas peças: 0 = desligado; mais = fios em traços saindo da superfície deste material (pelo, cabelo, barba, juba, musgo). Eles acompanham as partes que a animação mexe"],
	"fios_comprimento": [0.06, 0.01, 0.6, "Comprimento dos fios", "Em metros: cada fio sorteia entre 70% e 130% disto (pelo curto 0,03; cabelo 0,2)"],
	"fios_grossura": [1.5, 0.75, 5.0, "Grossura dos fios", "Em pixels da tela (fica igual com qualquer zoom)"],
	"fios_ponta": [0.7, 0.0, 1.0, "Ponta fina", "0 = o fio é igual do pé à ponta; 1 = afina até a ponta"],
	"fios_cair": [0.0, 0.0, 1.0, "Cair", "0 = o fio sai reto da superfície (pelo eriçado); 1 = cai para baixo, como cabelo comprido"],
	"fios_espalhar": [0.35, 0.0, 1.0, "Bagunça", "O quanto cada fio sai torto, cada um para um lado (0 = penteado)"],
	# cor
	"cor2": ["", 0, 0, "Segunda cor", "Uma cor que aparece junto com a da tinta: musgo na pedra, folhas amarelas na copa, ferrugem no ferro"],
	"cor2_quanto": [0.0, 0.0, 1.0, "Quanto da segunda cor", "0 = nada; 1 = muito"],
	"cor2_jeito": ["manchas", 0, 0, "Onde ela aparece", "Em manchas (musgo, ferrugem), sorteada letra a letra, só na parte iluminada ou só na sombra"],
	# movimento
	"ondulacao": [0.0, 0.0, 1.0, "Ondulação", "As letras balançam, cada uma no seu tempo (folhas, pano, bandeira, cabelo)"],
	"cintilar": [0.0, 0.0, 1.0, "Cintilar", "O brilho de cada letra sobe e desce devagar (cristal, brasa, magia, estrelas)"],
	"agitacao": [0.0, 0.0, 1.0, "Agitação", "As letras trocam sozinhas por vizinhas da rampa (fogo, energia, estática). 0 = paradas"],
	"fluxo": [0.0, 0.0, 3.0, "Correnteza", "As letras escorrem pela superfície, em metros por segundo (lava, energia, cachoeira, esteira)"],
	"fluxo_direcao": [90.0, -180.0, 180.0, "Direção da correnteza", "Para onde as letras escorrem, em graus na tela: 90 = para baixo, -90 = para cima, 0 = para a direita"],
	# luz e chão
	"influencia": [1.0, 0.0, 1.0, "Influência da luz", "1 = a luz e as sombras mudam as letras e a cor (volume); 0 = sempre igual, chapado como um desenho (placa, ícone, runa mágica)"],
	"grupos": [0.0, 0.0, 1.0, "Em grupos", "Só nos chãos: as letras juntam em tufos e deixam clareiras (capim em moitas, terra em manchas)"],
}
const JEITOS_COR2 := ["manchas", "sorteio", "luz", "sombra"]
const NOMES_JEITOS_COR2 := {"manchas": "Em manchas", "sorteio": "Sorteada", "luz": "Na luz", "sombra": "Na sombra"}
## Campos da representação que dá para mudar aos poucos (números).
static func campos_numericos() -> Array:
	var r := []
	for k: String in REPRESENTACAO:
		if REPRESENTACAO[k][0] is float:
			r.append(k)
	return r


## Jeitos prontos (biblioteca de materiais): um clique aplica no material escolhido. Levam campos da
## representação e, às vezes, as letras e a luz do material.
const JEITOS_PRONTOS := [
	["Folhagem viva", "Copa que segue a forma, balança um pouco e acende amarelada na luz", {"orientacao": "forma", "variacao": 0.3, "desvio": 0.12, "silhueta": 0.9, "contraste": 1.25, "ondulacao": 0.2, "cor2": "#c9d65f", "cor2_jeito": "luz", "cor2_quanto": 0.35}],
	["Folhagem densa", "Copa fechada e escura por dentro, com a beira marcada", {"rampa": ".,;*&%@", "orientacao": "forma", "densidade": 1.6, "variacao": 0.35, "desvio": 0.15, "preenchimento": 0.25, "contraste": 1.3, "silhueta": 1.0, "ondulacao": 0.15, "cor2": "#2f5a2a", "cor2_jeito": "sombra", "cor2_quanto": 0.4}],
	["Folhagem estilizada", "A copa em pontos e trevos (Unicode)", {"rampa": "˙∙◦•♣♠●", "orientacao": "fixa", "variacao": 0.25, "desvio": 0.15, "densidade": 1.3, "ondulacao": 0.15, "cor2": "#c9d65f", "cor2_jeito": "luz", "cor2_quanto": 0.3}],
	["Grama natural", "Para o Chão de grama: capim em tufos, com manchas secas, poucas flores e vento", {"cobertura": 0.45, "vento": 0.45, "flores": 0.06, "grupos": 0.35, "destaque": 0.75, "cor2": "#9aa65a", "cor2_jeito": "manchas", "cor2_quanto": 0.25}],
	["Capim de traços", "Para o Chão de grama: folhas de capim em pé, em traços, que balançam no vento e cobrem o pé de quem anda", {"tracos": 0.4, "tracos_altura": 0.55, "tracos_grossura": 1.8, "tracos_ponta": 1.0, "vento": 0.5, "cobertura": 0.3, "destaque": 0.6}],
	["Pelo de traços", "Para peças: pelo curto em fios de verdade (bicho, tapete, roupa de pele). Os fios acompanham a animação", {"fios": 0.6, "fios_comprimento": 0.05, "fios_grossura": 1.5, "fios_ponta": 0.7, "fios_cair": 0.15, "fios_espalhar": 0.4}],
	["Cabelo de traços", "Para peças: fios compridos que caem (cabelo, barba, juba, crina)", {"fios": 0.7, "fios_comprimento": 0.18, "fios_grossura": 1.5, "fios_ponta": 0.6, "fios_cair": 0.85, "fios_espalhar": 0.2}],
	["Tronco de árvore", "Casca em traços de pé, com manchas escuras", {"rampa": ".:¦|│┃H", "orientacao": "fixa", "densidade": 1.3, "contraste": 1.2, "silhueta": 0.9, "cor2": "#3d2a1a", "cor2_jeito": "manchas", "cor2_quanto": 0.2}],
	["Madeira", "Tábuas e vigas, com veios", {"rampa": ".:i||!H", "silhueta": 0.7, "cor2": "#5a3a20", "cor2_jeito": "manchas", "cor2_quanto": 0.25}],
	["Pedra", "Pedra comum, bem marcada", {"rampa": ".:oc08@", "silhueta": 0.8, "contraste": 1.2}],
	["Rocha úmida", "Pedra molhada: escura, fria e com brilhos", {"rampa": ".:oc08@", "contraste": 1.35, "luminosidade": 0.85, "saturacao": 0.8, "cintilar": 0.08, "rugosidade": 0.25, "cor2": "#3c5a5c", "cor2_jeito": "sombra", "cor2_quanto": 0.3}],
	["Pedra com musgo", "Pedra marcada, com manchas verdes", {"silhueta": 0.9, "contraste": 1.3, "cor2": "#5f7d48", "cor2_jeito": "manchas", "cor2_quanto": 0.35}],
	["Blocos", "Superfície em blocos de sombra (░▒▓█): mais forma, menos texto", {"rampa": " ░░▒▒▓█", "densidade": 1.0, "silhueta": 0.6, "preenchimento": 0.05}],
	["Metal polido", "Aço denso e marcado, com um brilho que corre", {"rampa": ".-=+#HM", "densidade": 1.6, "contraste": 1.4, "destaque": 1.2, "silhueta": 0.8, "cintilar": 0.12, "metal": 0.8, "rugosidade": 0.25}],
	["Ferrugem", "Metal velho com manchas cor de ferrugem", {"contraste": 1.2, "cor2": "#a65a2a", "cor2_jeito": "manchas", "cor2_quanto": 0.5, "metal": 0.4, "rugosidade": 0.8}],
	["Couro", "Couro denso, um pouco brilhante", {"rampa": ".:+xx%&", "densidade": 1.6, "destaque": 1.15, "contraste": 1.1, "rugosidade": 0.6}],
	["Tecido macio", "Pano que segue a forma e balança de leve", {"rampa": ".,;~~x%", "orientacao": "forma", "densidade": 1.6, "contraste": 0.9, "ondulacao": 0.12}],
	["Pano ao vento", "Bandeira, capa, vela de barco", {"orientacao": "forma", "ondulacao": 0.55, "densidade": 1.4}],
	["Brasa", "Carvão em brasa: pisca e troca de letra", {"rampa": ".,:;*%@", "agitacao": 0.3, "cintilar": 0.6, "cor2": "#ffcf5a", "cor2_jeito": "luz", "cor2_quanto": 0.5, "emissao": 1.5}],
	["Energia mágica", "Brilho que sobe, troca de letra e pulsa", {"rampa": "˙∙✧✦✶*@", "agitacao": 0.6, "cintilar": 0.5, "fluxo": 0.6, "fluxo_direcao": -90.0, "emissao": 2.5, "destaque": 1.3}],
	["Lava", "Escorre devagar, brilha e borbulha", {"rampa": ".~≈≋%#@", "fluxo": 0.3, "fluxo_direcao": 90.0, "cintilar": 0.3, "agitacao": 0.2, "cor2": "#ffe27a", "cor2_jeito": "luz", "cor2_quanto": 0.5, "emissao": 2.0}],
	["Água cristalina", "Clara, transparente, com a superfície aparecendo por baixo das letras", {"intensidade": 0.55, "transparencia": 0.35, "luminosidade": 1.15, "saturacao": 1.1, "cintilar": 0.15, "rugosidade": 0.05}],
	["Água escura", "Funda e parada (lago escuro, pântano, poço)", {"intensidade": 0.85, "luminosidade": 0.6, "saturacao": 0.7, "contraste": 1.2, "rugosidade": 0.2}],
	["Névoa", "Para uma peça de névoa (nuvem, fumaça parada, espírito): transparente, clara e correndo devagar", {"rampa": " ˙∙.:∴∵", "intensidade": 0.6, "transparencia": 0.7, "saturacao": 0.3, "luminosidade": 1.3, "ondulacao": 0.3, "fluxo": 0.15, "fluxo_direcao": 0.0}],
	["Água caindo", "Para a parede de uma cachoeira: traços que escorrem para baixo e espumam", {"rampa": " .:¦│|│", "fluxo": 1.6, "fluxo_direcao": 90.0, "agitacao": 0.25, "cintilar": 0.2, "orientacao": "fixa", "densidade": 1.3, "transparencia": 0.15}],
	["Cristal", "Facetas que cintilam, um pouco transparente", {"rampa": ".∙◦◆♦✦●", "cintilar": 0.4, "contraste": 1.3, "transparencia": 0.3, "silhueta": 0.9, "rugosidade": 0.1}],
	["Desenho a traço", "Como gravura: traços que seguem a forma, fundo escuro", {"rampa": " ˙╱╱╳╳▓", "orientacao": "forma", "preenchimento": 0.03, "silhueta": 1.0, "contraste": 1.2}],
	["Fantasma", "Transparente, desbotado e cintilando", {"transparencia": 0.6, "intensidade": 0.85, "cintilar": 0.25, "saturacao": 0.4, "luminosidade": 1.2}],
	["Híbrido", "A superfície com luz e as letras juntas", {"intensidade": 0.55}],
	["Gráfico", "Só a superfície com luz, sem letras", {"intensidade": 0.0}],
]
## O que um jeito pode mudar além da representação.
const CAMPOS_MATERIAL := ["rampa", "rugosidade", "metal", "emissao", "transparencia", "brilho"]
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
	11: {"orientacao": "forma", "variacao": 0.3, "desvio": 0.12, "silhueta": 0.9, "contraste": 1.25, "ondulacao": 0.12, "cor2": "#c9d65f", "cor2_jeito": "luz", "cor2_quanto": 0.15},  # Folha
	14: {"intensidade": 0.75, "destaque": 0.95},  # Água: um pouco de superfície por baixo das letras
	13: {"espessura": 0.05, "destaque": 1.2, "agitacao": 0.35, "cintilar": 0.3},  # Chama
	17: {"destaque": 1.2, "cintilar": 0.15},  # Luz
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
	return representacao_base(id, nome)


## O valor sem o que as regras mudaram durante o jogo (o do projeto, o do pronto ou o padrão).
static func representacao_base(id: int, nome: String) -> Variant:
	var d: Dictionary = do_projeto.get(id, {})
	if d.has(nome):
		return d[nome]
	var p: Dictionary = REPRESENTACAO_PRONTOS.get(id, {})
	if p.has(nome):
		return p[nome]
	return REPRESENTACAO[nome][0]


## Mudanças aos poucos pedidas pelas regras: [id, campo, de, para, começo (s), duração (s)].
static var transicoes: Array = []


## Começa uma mudança aos poucos (ou na hora, com segundos 0). "agora" é o relógio de quem chama.
static func mudar_aos_poucos(id: int, nome: String, valor: Variant, segundos: float, agora: float) -> void:
	transicoes = transicoes.filter(func(t: Array) -> bool: return not (t[0] == id and t[1] == nome))
	if not por_cima.has(id):
		por_cima[id] = {}
	var de: Variant = representacao(id, nome)
	if segundos <= 0.0 or not (de is float or de is int) or not (valor is float or valor is int):
		por_cima[id][nome] = valor
		return
	transicoes.append([id, nome, float(de), float(valor), agora, segundos])


## Volta um material ao que ele é no projeto (aos poucos, ou na hora).
static func voltar_aos_poucos(id: int, segundos: float, agora: float) -> void:
	var c: Dictionary = por_cima.get(id, {})
	if segundos <= 0.0:
		por_cima.erase(id)
		transicoes = transicoes.filter(func(t: Array) -> bool: return t[0] != id)
		return
	for k: String in c.keys():
		mudar_aos_poucos(id, k, representacao_base(id, k), segundos, agora)


## Anda as mudanças aos poucos até "agora". Devolve se mudou alguma coisa (para refazer a tabela).
static func avancar_transicoes(agora: float) -> bool:
	if transicoes.is_empty():
		return false
	var ficam: Array = []
	for t: Array in transicoes:
		var k := clampf((agora - float(t[4])) / maxf(float(t[5]), 0.001), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		if not por_cima.has(t[0]):
			por_cima[t[0]] = {}
		por_cima[t[0]][t[1]] = lerpf(t[2], t[3], k)
		if k < 1.0:
			ficam.append(t)
		elif is_equal_approx(float(t[3]), float(representacao_base(t[0], t[1]))):
			(por_cima[t[0]] as Dictionary).erase(t[1])
	transicoes = ficam
	return true


## Aplica um jeito (pronto ou guardado) num material do projeto: o dicionário de materiais recebe os
## campos do jeito. Devolve quantos campos mudaram.
static func aplicar_jeito(materiais: Dictionary, id: int, jeito: Dictionary) -> int:
	if not materiais.has(id):
		var base := material(id).duplicate()
		base.erase("pronto")
		materiais[id] = base if id < 61 else {}
	var n := 0
	for k: String in jeito:
		if REPRESENTACAO.has(k) or (k in CAMPOS_MATERIAL and id < 61):
			materiais[id][k] = jeito[k]
			n += 1
	return n


## O jeito de um material (para guardar na biblioteca do Studio): a representação e a luz, sem o nome.
static func jeito_de(id: int) -> Dictionary:
	var r := {}
	var d: Dictionary = do_projeto.get(id, {})
	for k: String in REPRESENTACAO:
		var v: Variant = representacao(id, k)
		if d.has(k) or REPRESENTACAO_PRONTOS.get(id, {}).has(k) or v != REPRESENTACAO[k][0]:
			r[k] = v
	if id < 61:
		var m := material(id)
		for k: String in CAMPOS_MATERIAL:
			if m.has(k):
				r[k] = m[k]
	return r


## A tabela da representação de todos os materiais (64 x 8, para a placa de vídeo):
## linha 0: intensidade, densidade, escala, proporção; 1: rotação (rad), orientação, deslocamento,
## variação; 2: espessura, fundo, saturação, contraste; 3: luminosidade, destaque, silhueta, semente;
## 4: cobertura do chão, vento, flores; 5: segunda cor (rgb) e quanto; 6: onde ela aparece, ondulação,
## cintilar, agitação; 7: correnteza (m/s), a direção dela (rad), influência da luz, em grupos (chãos).
static func tabela_representacao() -> ImageTexture:
	var img := Image.create(64, 8, false, Image.FORMAT_RGBAF)
	var f := func(id: int, n: String) -> float: return float(representacao(id, n))
	for id in 64:
		img.set_pixel(id, 0, Color(f.call(id, "intensidade"), f.call(id, "densidade"), f.call(id, "escala"), f.call(id, "proporcao")))
		img.set_pixel(id, 1, Color(deg_to_rad(f.call(id, "rotacao")), float(maxi(ORIENTACOES.find(str(representacao(id, "orientacao"))), 0)), f.call(id, "desvio"), f.call(id, "variacao")))
		img.set_pixel(id, 2, Color(f.call(id, "espessura"), f.call(id, "preenchimento"), f.call(id, "saturacao"), f.call(id, "contraste")))
		img.set_pixel(id, 3, Color(f.call(id, "luminosidade"), f.call(id, "destaque"), f.call(id, "silhueta"), f.call(id, "semente")))
		img.set_pixel(id, 4, Color(f.call(id, "cobertura"), f.call(id, "vento"), f.call(id, "flores"), 0.0))
		var c2 := str(representacao(id, "cor2"))
		var cc := Color.from_string(c2, Color.BLACK) if c2 != "" else Color.BLACK
		img.set_pixel(id, 5, Color(cc.r, cc.g, cc.b, f.call(id, "cor2_quanto") if c2 != "" else 0.0))
		img.set_pixel(id, 6, Color(float(maxi(JEITOS_COR2.find(str(representacao(id, "cor2_jeito"))), 0)), f.call(id, "ondulacao"), f.call(id, "cintilar"), f.call(id, "agitacao")))
		img.set_pixel(id, 7, Color(f.call(id, "fluxo"), deg_to_rad(f.call(id, "fluxo_direcao")), f.call(id, "influencia"), f.call(id, "grupos")))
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
