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
	"fundo": [0.85, 0.8],
}
const NOMES_CLASSES := {"personagem": "Personagem", "interativo": "Interativo (porta, baú, alavanca)", "cenario": "Cenário", "fundo": "Fundo (longe, decoração)"}

## As letras Unicode dos materiais prontos (o estilo "Unicode").
const RAMPAS_UNICODE := {1: "˙∙─━≡▓█", 2: "˙∙∼≈≋▒▓", 3: "˙∙◦○○●●", 4: "˙∙∴∵≋▒▓", 5: "˙¦│┃▌▐█", 6: "˙ʹǀǁ╱╲╳", 7: "˙ʹʻ⌒∩∪◆",
	8: "˙∙▲◆♦▓█", 9: "˙∙∩∪⊂⊃●", 10: "˙∙◦○▒▓█", 11: "˙∙◦•♣♠●", 12: "˙∙─━≡▀█", 13: "˙ˆ^∴✦✶●", 14: " ˜∼≈≈≋≋", 15: "˙∙▀▄▒▓█",
	16: "˙ʹǀǁ╱╲▓", 17: "∙•◦○✧✦✶"}

## [nome, explicação, opções de letras e luz, jeito dos materiais prontos: "ascii" | "unicode" | intensidade (número) | ""]
const ESTILOS := [
	["ASCII clássico", "Só letras do teclado, cor limpa, sem vinheta nem cor de filme", {"halo": 0.35, "separacao": 0.3, "sombra_forca": 0.0, "cor_hora": 0.3, "saturacao": 1.0, "contraste": 1.05, "vinheta": 0.0, "exposicao": 1.0, "preenchimento": 0.3}, "ascii"],
	["Cinematográfico", "Contraste, cantos escuros, sombras azuladas e a cor da hora forte", {"halo": 0.7, "separacao": 0.6, "sombra_forca": 0.5, "cor_hora": 1.0, "saturacao": 0.92, "contraste": 1.15, "vinheta": 1.8, "exposicao": 1.0, "preenchimento": 0.25}, ""],
	["Unicode", "Os materiais prontos em pontos, traços, curvas e blocos", {"halo": 0.6, "separacao": 0.5, "sombra_forca": 0.3, "cor_hora": 0.6, "saturacao": 1.0, "contraste": 1.0, "vinheta": 1.0, "exposicao": 1.0, "preenchimento": 0.3}, "unicode"],
	["Híbrido", "As letras por cima da superfície com luz", {"halo": 0.5, "separacao": 0.5, "sombra_forca": 0.3, "cor_hora": 0.6, "saturacao": 1.0, "contraste": 1.0, "vinheta": 1.0, "exposicao": 1.0, "preenchimento": 0.3}, 0.55],
	["Sombrio", "Escuro, desbotado e frio; os cantos fecham", {"halo": 0.7, "separacao": 0.7, "sombra_forca": 0.6, "sombra_cor": "#3a4a7a", "cor_hora": 0.4, "saturacao": 0.65, "contraste": 1.25, "vinheta": 2.2, "exposicao": 0.82, "preenchimento": 0.15}, ""],
	["Minimalista", "Pouca letra no chão, muito espaço escuro, formas limpas", {"halo": 0.8, "separacao": 0.8, "sombra_forca": 0.2, "cor_hora": 0.5, "saturacao": 0.85, "contraste": 0.95, "vinheta": 0.5, "exposicao": 1.0, "preenchimento": 0.3}, "minimo"],
	["Gráfico", "Quase sem letras: a superfície com luz (bom para ver a forma)", {"halo": 0.3, "separacao": 0.4, "sombra_forca": 0.3, "cor_hora": 0.6, "saturacao": 1.0, "contraste": 1.0, "vinheta": 1.0, "exposicao": 1.0, "preenchimento": 0.3}, 0.12],
]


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
static func aplicar(projeto: CowProjeto, nome: String) -> String:
	var e: Array = []
	for x: Array in ESTILOS:
		if x[0] == nome:
			e = x
	if e.is_empty():
		return ""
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
