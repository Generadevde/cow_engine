class_name CowEstilos
## Estilos prontos da cena inteira (Mundo › Letras e zoom › Estilo). Cada estilo muda as opções de letras,
## luz e cor do projeto e, em alguns, o jeito dos materiais prontos (as letras Unicode, letras com a
## superfície). Os seus materiais não mudam. Tudo desfaz com Ctrl + Z.
##
## E as classes visuais (propriedade "classe_visual" de uma coisa): personagem, interativo, cenário e
## fundo, cada uma com a sua densidade de letras e o seu destaque (a hierarquia da cena).

const CLASSES := {
	"personagem": [1.35, 1.25],  # [densidade, destaque]
	"interativo": [1.15, 1.12],
	"cenario": [1.0, 1.0],
	"vegetacao": [1.0, 0.95],
	"decorativo": [0.95, 0.9],
	"efeito": [1.0, 1.1],
	"fundo": [0.85, 0.8],
}
const NOMES_CLASSES := {"personagem": "Personagem", "interativo": "Interativo (porta, baú, alavanca)", "cenario": "Cenário", "vegetacao": "Vegetação",
	"decorativo": "Decorativo", "efeito": "Efeito", "fundo": "Fundo (longe)"}

## As letras Unicode dos materiais prontos (o estilo "Unicode").
const RAMPAS_UNICODE := {1: "˙∙─━≡▓█", 2: "˙∙∼≈≋▒▓", 3: "˙∙◦○○●●", 4: "˙∙∴∵≋▒▓", 5: "˙¦│┃▌▐█", 6: "˙ʹǀǁ╱╲╳", 7: "˙ʹʻ⌒∩∪◆",
	8: "˙∙▲◆♦▓█", 9: "˙∙∩∪⊂⊃●", 10: "˙∙◦○▒▓█", 11: "˙∙◦•♣♠●", 12: "˙∙─━≡▀█", 13: "˙ˆ^∴✦✶●", 14: " ˜∼≈≈≋≋", 15: "˙∙▀▄▒▓█",
	16: "˙ʹǀǁ╱╲▓", 17: "∙•◦○✧✦✶"}

## As opções de letras, luz e cor que um estilo muda (as outras ficam como estão).
const CHAVES := ["exposicao", "saturacao", "contraste", "vinheta", "cor_hora", "preenchimento", "sombra_cor", "sombra_forca", "halo", "separacao", "temperatura", "brilho"]

## [nome, explicação, opções de letras e luz, jeito dos materiais prontos: "ascii" | "unicode" | "minimo" | intensidade (número) | ""]
const ESTILOS := [
	["ASCII clássico", "Só letras do teclado, cor limpa, sem vinheta nem cor de filme", {"halo": 0.35, "separacao": 0.3, "sombra_forca": 0.0, "cor_hora": 0.3, "vinheta": 0.0, "contraste": 1.05, "brilho": 0.6}, "ascii"],
	["ASCII tridimensional", "O jeito de fábrica: volume pela luz, silhuetas, chão calmo e sombras azuladas", {}, "ascii"],
	["ASCII cinematográfico", "Contraste, cantos escuros, sombras azuladas e a cor da hora forte", {"halo": 0.7, "separacao": 0.6, "sombra_forca": 0.5, "cor_hora": 1.0, "saturacao": 0.92, "contraste": 1.15, "vinheta": 1.8, "preenchimento": 0.25}, ""],
	["Unicode artístico", "Os materiais prontos em pontos, traços, curvas e blocos", {}, "unicode"],
	["Híbrido natural", "As letras por cima da superfície com luz", {"halo": 0.5}, 0.55],
	["Sombrio", "Escuro, desbotado e frio; os cantos fecham", {"halo": 0.7, "separacao": 0.7, "sombra_forca": 0.6, "sombra_cor": "#3a4a7a", "cor_hora": 0.4, "saturacao": 0.65, "contraste": 1.25, "vinheta": 2.2, "exposicao": 0.82, "preenchimento": 0.15}, ""],
	["Minimalista", "Pouca letra no chão, muito espaço escuro, formas limpas", {"halo": 0.8, "separacao": 0.8, "sombra_forca": 0.2, "cor_hora": 0.5, "saturacao": 0.85, "contraste": 0.95, "vinheta": 0.5}, "minimo"],
	["Gráfico convencional", "Quase sem letras: a superfície com luz (bom para ver a forma)", {"halo": 0.3, "separacao": 0.4}, 0.12],
	["Fantástico e colorido", "Cores vivas, brilho forte e sombras arroxeadas", {"saturacao": 1.35, "contraste": 1.05, "cor_hora": 0.8, "vinheta": 0.6, "sombra_cor": "#7a4fb3", "sombra_forca": 0.45, "brilho": 1.4, "exposicao": 1.05}, ""],
	["Medieval", "Quente e terroso, como luz de vela e pedra velha", {"saturacao": 0.85, "temperatura": 0.25, "contraste": 1.1, "vinheta": 1.2, "sombra_cor": "#4a3a2a", "sombra_forca": 0.25}, ""],
	["Futurista", "Frio, limpo e brilhante; sombras ciano", {"saturacao": 1.1, "temperatura": -0.35, "contraste": 1.15, "sombra_cor": "#2a6a9a", "sombra_forca": 0.5, "brilho": 1.6, "vinheta": 0.8}, ""],
	["Pós-apocalíptico", "Desbotado, poeirento e amarelado", {"saturacao": 0.55, "temperatura": 0.35, "contraste": 1.2, "exposicao": 0.95, "vinheta": 1.6, "sombra_cor": "#5a4a3a", "sombra_forca": 0.4}, ""],
	["Sobrenatural", "Frio, escuro e roxo; o brilho se espalha", {"saturacao": 0.7, "temperatura": -0.5, "sombra_cor": "#4a2a7a", "sombra_forca": 0.7, "vinheta": 2.0, "exposicao": 0.85, "brilho": 1.5}, ""],
]


## Só as opções de letras, luz e cor (para guardar um estilo seu): as CHAVES do projeto agora.
static func estilo_de(projeto: CowProjeto) -> Dictionary:
	var r := {}
	for k: String in CHAVES:
		r[k] = projeto.letras.get(k, CowProjeto.LETRAS_PADRAO.get(k))
	return r



## A classe pelo texto (aceita o nome com acento e maiúscula); "" se não é uma classe.
static func classe_de(v: Variant) -> String:
	if not (v is String):
		return ""
	var s := Catalogo.simples(str(v))
	for k: String in CLASSES:
		if s == k or s.begins_with(k):
			return k
	return ""


static func nomes() -> Array:
	return ESTILOS.map(func(e: Array) -> String: return str(e[0]))


## Aplica um estilo no projeto. Devolve uma frase do que mudou ("" se o estilo não existe).
static func aplicar(projeto: CowProjeto, nome: String, seus: Array = []) -> String:
	var e: Array = []
	for x: Array in ESTILOS + seus:
		if x[0] == nome:
			e = x
	if e.is_empty():
		return ""
	# primeiro tudo volta ao padrão; depois o estilo muda o que é dele
	for k: String in CHAVES:
		projeto.letras[k] = CowProjeto.LETRAS_PADRAO.get(k)
	for k: String in e[2]:
		projeto.letras[k] = e[2][k]
	var mats := 0
	var jeito: Variant = e[3]
	for id in range(1, Catalogo.MATERIAIS.size() + 1):
		var d: Dictionary = projeto.materiais.get(id, {})
		match jeito:
			"ascii":
				# volta às letras e à intensidade de fábrica
				if d.has("rampa") and RAMPAS_UNICODE.get(id, "") == d["rampa"]:
					d.erase("rampa")
				d.erase("intensidade")
			"unicode":
				d["rampa"] = RAMPAS_UNICODE.get(id, d.get("rampa", ""))
				d.erase("intensidade")
			"minimo":
				d.erase("intensidade")
			"":
				pass
			_:
				d["intensidade"] = float(jeito)
		if d.is_empty():
			projeto.materiais.erase(id)
		else:
			projeto.materiais[id] = d
			mats += 1
	# os chãos: o minimalista tira letras do chão; os outros voltam ao normal
	for id in [61, 62]:
		var c: Dictionary = projeto.materiais.get(id, {})
		if str(jeito) == "minimo":
			c["cobertura"] = 0.22
		else:
			c.erase("cobertura")
		if c.is_empty():
			projeto.materiais.erase(id)
		else:
			projeto.materiais[id] = c
	Catalogo.do_projeto = projeto.materiais
	return "Estilo \"%s\": letras, luz e cor da cena%s." % [nome, (" e o jeito de %d materiais prontos" % mats) if mats > 0 and str(jeito) != "" else ""]
