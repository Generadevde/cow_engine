class_name CowEfeito
## Efeitos visuais feitos de camadas. Cada camada solta letras que nascem num lugar, mudam de letra,
## de cor e de tamanho ao longo da vida, e se movem (para cima, espalhando, girando, caindo).
## Uma linha do tempo diz quando cada camada começa e para: assim se faz "o fogo pegando".
##
## Efeito: {"id", "nome", "descricao", "duracao" (0 = sem fim), "luz" (força), "luz_altura", "camadas": [camada]}

const CAMADA := {
	"nome": "Camada", "inicio": 0.0, "fim": 0.0, "subida": 0.0,
	"forma": "ponto", "raio": 0.2, "origem": [0.0, 0.1, 0.0],
	"quantidade": 20.0, "max": 300.0, "vida": 1.0, "vida_var": 0.3,
	"letras": "*+.", "cores": [7, 17, 14], "brilho": 1.0, "brilho_fim": 0.6,
	"velocidade": [0.0, 1.0, 0.0], "espalhar": 0.3, "gravidade": 0.0, "giro": 0.0, "puxar": 0.0,
	"tamanho": 0.28, "tamanho_fim": 0.2,
	"bate": "nao", "quique": 0.4, "respingo": "", "respingo_n": 3.0,
}
## O que a letra faz quando bate no chão (ou no alto de uma peça com forma sólida).
const BATER := ["nao", "para", "quica", "some"]
const NOMES_BATER := {"nao": "Atravessa o chão", "para": "Para no chão (fica lá até sumir)", "quica": "Quica", "some": "Some ao bater"}
const FORMAS := ["ponto", "disco", "anel", "esfera", "quadrado", "casca", "caminho"]
const NOMES_FORMAS := {"ponto": "Um ponto", "disco": "Um disco no chão", "anel": "Um anel", "esfera": "Uma bola", "quadrado": "Uma área quadrada (chuva, neve)", "casca": "A casca de uma bola (bolha, campo de força)", "caminho": "Ao longo de um caminho (desenhado no Mundo)"}

const PRONTOS := ["Vazio", "Fogo", "Fogo pegando", "Fumaça", "Faíscas", "Magia", "Chuva", "Explosão", "Cachoeira", "Neve", "Névoa rasteira",
	"Folhas ao vento", "Vagalumes", "Poeira", "Raio", "Portal", "Campo de força", "Sangue", "Areia soprada", "Tornado", "Chuva em traços"]


static func camada(d := {}) -> Dictionary:
	var c := CAMADA.duplicate(true)
	c.merge(d, true)
	return c


static func novo(id: String, nome: String, pronto := "Vazio") -> Dictionary:
	var e := {"id": id, "nome": nome, "descricao": "", "duracao": 0.0, "luz": 0.0, "luz_altura": 0.6, "camadas": []}
	match pronto:
		"Vazio":
			e["camadas"] = [camada({"nome": "Camada 1"})]
		"Fogo":
			e["descricao"] = "Uma chama que não apaga, com faíscas e fumaça."
			e["luz"] = 2.6
			e["camadas"] = [_chama(1.0), _faiscas(), _fumaca(0.0)]
		"Fogo pegando":
			e["descricao"] = "Começa com faíscas, vira uma chama pequena, cresce e solta fumaça."
			e["luz"] = 2.6
			var pequena := _chama(0.45)
			pequena["nome"] = "Chama pequena"
			pequena["inicio"] = 0.6
			pequena["fim"] = 2.6
			pequena["subida"] = 0.8
			var cheia := _chama(1.0)
			cheia["nome"] = "Chama cheia"
			cheia["inicio"] = 2.0
			cheia["subida"] = 2.0
			var fa := _faiscas()
			fa["quantidade"] = 14.0
			fa["fim"] = 2.5
			e["camadas"] = [fa, pequena, cheia, _fumaca(2.5)]
		"Fumaça":
			e["camadas"] = [_fumaca(0.0)]
			e["camadas"][0]["quantidade"] = 10.0
		"Faíscas":
			var f := _faiscas()
			f["quantidade"] = 24.0
			e["camadas"] = [f]
			e["luz"] = 0.8
		"Magia":
			e["descricao"] = "Um anel de brilho girando e subindo."
			e["luz"] = 1.6
			e["camadas"] = [camada({"nome": "Anel", "forma": "anel", "raio": 0.7, "origem": [0.0, 0.2, 0.0], "quantidade": 40.0, "vida": 1.4,
				"letras": "*+o.", "cores": [0, 24, 27, 26], "velocidade": [0.0, 0.7, 0.0], "espalhar": 0.05, "giro": 3.0, "tamanho": 0.26, "tamanho_fim": 0.14}),
				camada({"nome": "Brilho do meio", "forma": "esfera", "raio": 0.15, "origem": [0.0, 0.9, 0.0], "quantidade": 15.0, "vida": 0.6,
				"letras": "@*.", "cores": [0, 24], "velocidade": [0.0, 0.2, 0.0], "espalhar": 0.6, "tamanho": 0.3})]
		"Chuva":
			e["descricao"] = "Chuva caindo numa área de 16 por 16 metros; as gotas respingam no chão."
			e["camadas"] = [camada({"nome": "Gotas", "forma": "quadrado", "raio": 8.0, "origem": [0.0, 7.0, 0.0], "quantidade": 160.0, "max": 400.0, "vida": 1.6, "vida_var": 0.1,
				"letras": "|", "cores": [24, 25], "brilho": 0.7, "brilho_fim": 0.5, "velocidade": [0.6, -7.0, 0.0], "espalhar": 0.1, "tamanho": 0.25, "tamanho_fim": 0.25,
				"bate": "some", "respingo": "Respingo", "respingo_n": 2.0}),
				camada({"nome": "Respingo", "quantidade": 0.0, "max": 300.0, "vida": 0.25, "vida_var": 0.3, "letras": "'.", "cores": [24],
				"brilho": 0.6, "brilho_fim": 0.3, "velocidade": [0.0, 1.2, 0.0], "espalhar": 1.0, "gravidade": 8.0, "tamanho": 0.16, "tamanho_fim": 0.1})]
		"Chuva em traços":
			e["descricao"] = "Chuva de riscos finos (não letras), numa área de 16 por 16 metros; respinga no chão."
			e["camadas"] = [camada({"nome": "Gotas", "forma": "quadrado", "raio": 8.0, "origem": [0.0, 7.0, 0.0], "quantidade": 420.0, "max": 900.0, "vida": 1.1, "vida_var": 0.1,
				"desenho": "traços", "rastro": 0.05, "grossura": 1.3, "cores": [24, 1], "brilho": 0.75, "brilho_fim": 0.6, "velocidade": [1.0, -10.0, 0.0], "espalhar": 0.1,
				"tamanho": 0.25, "tamanho_fim": 0.25, "bate": "some", "respingo": "Respingo", "respingo_n": 1.0}),
				camada({"nome": "Respingo", "quantidade": 0.0, "max": 300.0, "vida": 0.25, "vida_var": 0.3, "letras": "'.", "cores": [24],
				"brilho": 0.6, "brilho_fim": 0.3, "velocidade": [0.0, 1.2, 0.0], "espalhar": 1.0, "gravidade": 8.0, "tamanho": 0.16, "tamanho_fim": 0.1})]
		"Explosão":
			e["descricao"] = "Um estouro rápido. Use com \"Mostrar efeito\"."
			e["duracao"] = 1.6
			e["distorcao"] = {"tipo": "onda de choque", "raio": 4.0, "forca": 1.0}
			e["luz"] = 6.0
			e["camadas"] = [camada({"nome": "Estouro", "forma": "esfera", "raio": 0.15, "origem": [0.0, 0.6, 0.0], "fim": 0.12, "quantidade": 1500.0, "max": 220.0, "vida": 0.6,
				"letras": "@#*+.", "cores": [0, 7, 17, 14, 3], "brilho": 1.0, "brilho_fim": 0.3, "velocidade": [0.0, 0.5, 0.0], "espalhar": 6.0, "gravidade": 3.0, "tamanho": 0.34, "tamanho_fim": 0.18}),
				camada({"nome": "Fumaça", "forma": "esfera", "raio": 0.5, "origem": [0.0, 0.7, 0.0], "inicio": 0.1, "fim": 0.5, "quantidade": 60.0, "vida": 1.4,
				"letras": "O()o.", "cores": [2, 3, 4], "brilho": 0.35, "brilho_fim": 0.0, "velocidade": [0.0, 0.8, 0.0], "espalhar": 1.0, "tamanho": 0.35, "tamanho_fim": 0.5})]
		"Cachoeira":
			e["descricao"] = "Água caindo de 4 metros, com espuma e névoa embaixo. Ponha na beira de um penhasco (ou numa peça de pedra) e mude a altura em \"Onde nascem\"."
			e["camadas"] = [camada({"nome": "Água caindo", "forma": "quadrado", "raio": 0.6, "origem": [0.0, 4.0, 0.0], "quantidade": 140.0, "max": 400.0, "vida": 1.1, "vida_var": 0.1,
				"letras": "│¦|:", "cores": [24, 25, 0], "brilho": 0.9, "brilho_fim": 0.7, "velocidade": [0.0, -2.5, 0.0], "espalhar": 0.05, "gravidade": 4.0,
				"tamanho": 0.26, "tamanho_fim": 0.3, "bate": "some", "respingo": "Espuma", "respingo_n": 1.0}),
				camada({"nome": "Espuma", "quantidade": 0.0, "max": 260.0, "vida": 0.6, "vida_var": 0.4, "letras": "°˚∙o.", "cores": [0, 24],
				"brilho": 0.8, "brilho_fim": 0.2, "velocidade": [0.0, 1.4, 0.0], "espalhar": 1.6, "gravidade": 4.0, "tamanho": 0.2, "tamanho_fim": 0.14}),
				camada({"nome": "Névoa", "forma": "disco", "raio": 0.9, "origem": [0.0, 0.2, 0.0], "quantidade": 8.0, "vida": 2.4, "letras": "∙.:", "cores": [0, 1],
				"brilho": 0.35, "brilho_fim": 0.0, "velocidade": [0.0, 0.4, 0.0], "espalhar": 0.6, "tamanho": 0.3, "tamanho_fim": 0.6})]
		"Neve":
			e["descricao"] = "Neve caindo devagar numa área de 16 por 16 metros; os flocos param no chão e somem."
			e["camadas"] = [camada({"nome": "Flocos", "forma": "quadrado", "raio": 8.0, "origem": [0.0, 7.0, 0.0], "quantidade": 60.0, "max": 500.0, "vida": 7.0, "vida_var": 0.2,
				"letras": "*∙.˚", "cores": [0, 1], "brilho": 0.85, "brilho_fim": 0.6, "velocidade": [0.3, -1.1, 0.0], "espalhar": 0.35, "giro": 0.5,
				"tamanho": 0.17, "tamanho_fim": 0.15, "bate": "para"})]
		"Névoa rasteira":
			e["descricao"] = "Névoa baixa que corre devagar perto do chão (pântano, cemitério, manhã fria)."
			e["camadas"] = [camada({"nome": "Névoa", "forma": "quadrado", "raio": 6.0, "origem": [0.0, 0.3, 0.0], "quantidade": 12.0, "max": 120.0, "vida": 6.0, "vida_var": 0.3,
				"letras": "∙.˙~", "cores": [1, 2], "brilho": 0.25, "brilho_fim": 0.0, "velocidade": [0.3, 0.04, 0.0], "espalhar": 0.15, "tamanho": 0.5, "tamanho_fim": 0.8})]
		"Folhas ao vento":
			e["descricao"] = "Folhas secas atravessando o ar e parando no chão."
			e["camadas"] = [camada({"nome": "Folhas", "forma": "quadrado", "raio": 6.0, "origem": [0.0, 3.0, 0.0], "quantidade": 6.0, "max": 80.0, "vida": 5.0, "vida_var": 0.3,
				"letras": "♣♠,'", "cores": [21, 7, 17, 18], "brilho": 0.8, "brilho_fim": 0.5, "velocidade": [1.2, -0.5, 0.3], "espalhar": 0.5, "giro": 1.5,
				"tamanho": 0.2, "tamanho_fim": 0.18, "bate": "para"})]
		"Vagalumes":
			e["descricao"] = "Pontinhos de luz que acendem e apagam no escuro."
			e["luz"] = 0.4
			e["camadas"] = [camada({"nome": "Vagalumes", "forma": "quadrado", "raio": 5.0, "origem": [0.0, 0.8, 0.0], "quantidade": 4.0, "max": 40.0, "vida": 3.0, "vida_var": 0.4,
				"letras": "∙•", "cores": [7, 21], "brilho": 1.0, "brilho_fim": 0.0, "velocidade": [0.0, 0.1, 0.0], "espalhar": 0.4, "tamanho": 0.18, "tamanho_fim": 0.14})]
		"Poeira":
			e["descricao"] = "Poeira levantando do chão (passos, cascos, freada, queda). Use com \"Mostrar efeito\"."
			e["duracao"] = 0.8
			e["camadas"] = [camada({"nome": "Poeira", "forma": "disco", "raio": 0.6, "origem": [0.0, 0.1, 0.0], "fim": 0.3, "quantidade": 60.0, "max": 60.0, "vida": 1.0, "vida_var": 0.3,
				"letras": ".,∙", "cores": [8, 18, 9], "brilho": 0.4, "brilho_fim": 0.0, "velocidade": [0.0, 0.6, 0.0], "espalhar": 1.2, "gravidade": 0.5, "tamanho": 0.2, "tamanho_fim": 0.35})]
		"Raio":
			e["descricao"] = "Um raio que cai do céu num ponto, com clarão e faíscas. Use com \"Mostrar efeito\"."
			e["duracao"] = 0.7
			e["luz"] = 7.0
			e["luz_altura"] = 3.0
			e["distorcao"] = {"tipo": "tremor", "raio": 3.0, "forca": 0.6}
			e["camadas"] = [camada({"nome": "Raio", "forma": "quadrado", "raio": 0.15, "origem": [0.0, 9.0, 0.0], "fim": 0.12, "quantidade": 900.0, "max": 160.0, "vida": 0.35, "vida_var": 0.2,
				"letras": "│╱╲┃", "cores": [0, 24, 27], "brilho": 1.0, "brilho_fim": 0.6, "velocidade": [0.0, -30.0, 0.0], "espalhar": 1.2, "tamanho": 0.32, "tamanho_fim": 0.3, "bate": "some", "respingo": "Faíscas", "respingo_n": 1.0}),
				camada({"nome": "Faíscas", "quantidade": 0.0, "max": 120.0, "vida": 0.5, "letras": "*'.", "cores": [0, 7], "brilho": 1.0, "brilho_fim": 0.2,
				"velocidade": [0.0, 2.0, 0.0], "espalhar": 3.0, "gravidade": 6.0, "tamanho": 0.2, "tamanho_fim": 0.1})]
		"Portal":
			e["descricao"] = "Um portal girando, puxando as letras para o meio. Use com \"Prender efeito\" numa entidade de portal."
			e["luz"] = 2.0
			e["luz_altura"] = 1.2
			e["distorcao"] = {"tipo": "redemoinho", "raio": 1.6, "forca": 1.0}
			e["camadas"] = [camada({"nome": "Anel", "forma": "anel", "raio": 1.1, "origem": [0.0, 1.2, 0.0], "quantidade": 70.0, "max": 260.0, "vida": 1.2,
				"letras": "@*o.", "cores": [27, 24, 0], "velocidade": [0.0, 0.0, 0.0], "espalhar": 0.05, "giro": 3.5, "puxar": 1.0, "tamanho": 0.26, "tamanho_fim": 0.12}),
				camada({"nome": "Miolo", "forma": "esfera", "raio": 0.5, "origem": [0.0, 1.2, 0.0], "quantidade": 25.0, "vida": 0.8, "letras": "∙•◦", "cores": [27, 0],
				"brilho": 0.9, "brilho_fim": 0.1, "espalhar": 0.2, "puxar": 2.0, "tamanho": 0.22})]
		"Campo de força":
			e["descricao"] = "Uma bolha de proteção cintilando em volta de quem tem. Use com \"Prender efeito\"."
			e["luz"] = 0.8
			e["camadas"] = [camada({"nome": "Casca", "forma": "casca", "raio": 1.1, "origem": [0.0, 0.9, 0.0], "quantidade": 60.0, "max": 200.0, "vida": 0.9, "vida_var": 0.4,
				"letras": "◦○∙", "cores": [24, 0], "brilho": 0.7, "brilho_fim": 0.0, "velocidade": [0.0, 0.0, 0.0], "espalhar": 0.0, "tamanho": 0.2, "tamanho_fim": 0.24})]
		"Sangue":
			e["descricao"] = "Gotas que espirram de um golpe e mancham o chão. Use com \"Mostrar efeito\" na entidade atingida."
			e["duracao"] = 0.4
			e["camadas"] = [camada({"nome": "Gotas", "forma": "esfera", "raio": 0.1, "origem": [0.0, 1.0, 0.0], "fim": 0.15, "quantidade": 200.0, "max": 40.0, "vida": 1.6, "vida_var": 0.3,
				"letras": "•∙.", "cores": [15, 16], "brilho": 0.8, "brilho_fim": 0.5, "velocidade": [0.0, 1.5, 0.0], "espalhar": 2.4, "gravidade": 9.0, "tamanho": 0.16, "tamanho_fim": 0.14, "bate": "para"})]
		"Areia soprada":
			e["descricao"] = "Areia correndo rente ao chão com o vento (deserto, tempestade de areia)."
			e["camadas"] = [camada({"nome": "Areia", "forma": "quadrado", "raio": 7.0, "origem": [-6.0, 0.25, 0.0], "quantidade": 60.0, "max": 400.0, "vida": 2.5, "vida_var": 0.3,
				"letras": "∙.,~", "cores": [8, 18, 9], "brilho": 0.5, "brilho_fim": 0.0, "velocidade": [4.5, 0.1, 0.5], "espalhar": 0.5, "tamanho": 0.18, "tamanho_fim": 0.24})]
		"Tornado":
			e["descricao"] = "Um funil girando e subindo, levantando poeira."
			e["camadas"] = [camada({"nome": "Funil", "forma": "anel", "raio": 0.4, "origem": [0.0, 0.1, 0.0], "quantidade": 90.0, "max": 500.0, "vida": 3.0,
				"letras": "~()≈", "cores": [2, 1, 9], "brilho": 0.6, "brilho_fim": 0.2, "velocidade": [0.0, 2.6, 0.0], "espalhar": 0.4, "giro": 5.0, "tamanho": 0.24, "tamanho_fim": 0.55}),
				camada({"nome": "Poeira", "forma": "disco", "raio": 1.4, "origem": [0.0, 0.1, 0.0], "quantidade": 30.0, "vida": 1.5, "letras": ".,∙", "cores": [8, 18],
				"brilho": 0.4, "brilho_fim": 0.0, "velocidade": [0.0, 0.5, 0.0], "espalhar": 1.5, "giro": 2.0, "tamanho": 0.2, "tamanho_fim": 0.35})]
	return e


static func _chama(forca: float) -> Dictionary:
	return camada({"nome": "Chama", "forma": "disco", "raio": 0.25 * maxf(forca, 0.4), "origem": [0.0, 0.08, 0.0], "quantidade": 45.0 * forca, "vida": 0.75 * maxf(forca, 0.6), "vida_var": 0.3,
		"letras": "@#*^'.", "cores": [8, 7, 17, 14, 15], "brilho": 1.0, "brilho_fim": 0.5, "velocidade": [0.0, 1.5 * maxf(forca, 0.6), 0.0],
		"espalhar": 0.22, "puxar": 1.2, "tamanho": 0.28, "tamanho_fim": 0.16})


static func _faiscas() -> Dictionary:
	return camada({"nome": "Faíscas", "forma": "ponto", "origem": [0.0, 0.25, 0.0], "quantidade": 4.0, "vida": 1.3,
		"letras": "'.", "cores": [7, 17], "brilho": 1.0, "brilho_fim": 0.4, "velocidade": [0.0, 2.2, 0.0], "espalhar": 0.9, "gravidade": 0.6, "tamanho": 0.18, "tamanho_fim": 0.14})


static func _fumaca(inicio: float) -> Dictionary:
	return camada({"nome": "Fumaça", "forma": "disco", "raio": 0.15, "origem": [0.0, 0.9, 0.0], "inicio": inicio, "subida": 1.0, "quantidade": 5.0, "vida": 2.6,
		"letras": "oO()~.", "cores": [1, 2, 3], "brilho": 0.35, "brilho_fim": 0.0, "velocidade": [0.25, 0.8, 0.0], "espalhar": 0.2, "tamanho": 0.3, "tamanho_fim": 0.55})


## O lugar (dentro da letra) de cada caractere da lista de letras. Caractere que não existe vira "*".
static func indices_de_letras(t: String) -> PackedInt32Array:
	var r := PackedInt32Array()
	for ch in t:
		var i := Catalogo.GLIFOS.find(ch)
		r.append(i if i >= 0 else Catalogo.GLIFOS.find("*"))
	if r.is_empty():
		r.append(Catalogo.GLIFOS.find("*"))
	return r


## Proteção: soma de partículas vivas que um efeito pode ter.
static func peso(e: Dictionary) -> float:
	var s := 0.0
	for c: Dictionary in e.get("camadas", []):
		s += minf(float(c.get("quantidade", 0.0)) * float(c.get("vida", 1.0)), float(c.get("max", 300.0)))
	return s
