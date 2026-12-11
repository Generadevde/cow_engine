class_name CowControles
extends RefCounted
## Controles do jogo: ações com nome (pular, atacar, abrir mochila...) ligadas a teclas, botões do
## controle de videogame e botões do mouse, e as teclas de andar. Fica em projeto.controles:
##   {"acoes": [{"nome", "entradas": ["ESPAÇO", "CONTROLE A", "MOUSE ESQUERDO"]}],
##    "andar": {"cima": [...], "baixo": [...], "esquerda": [...], "direita": [...]},
##    "zona_morta": 0.2}
## Uma ação apertada vale como uma tecla com o nome dela: "Ao apertar tecla" e "Tecla apertada"
## funcionam com o nome da ação (PULAR) e também com a tecla (ESPAÇO).
## O analógico esquerdo e o direcional do controle também andam; o analógico direito mira.
## Física do mundo fica em projeto.fisica: {"gravidade"} (m/s², o que "Pular" usa e o botão "Dar
## corpo" põe no modelo).

const BOTOES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_BACK: "SELECT",
	JOY_BUTTON_START: "START", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "CIMA", JOY_BUTTON_DPAD_DOWN: "BAIXO", JOY_BUTTON_DPAD_LEFT: "ESQUERDA",
	JOY_BUTTON_DPAD_RIGHT: "DIREITA", JOY_BUTTON_GUIDE: "GUIA"}
const MOUSE := {MOUSE_BUTTON_LEFT: "ESQUERDO", MOUSE_BUTTON_RIGHT: "DIREITO", MOUSE_BUTTON_MIDDLE: "MEIO"}
const FISICA_PADRAO := {"gravidade": 20.0}


static func padrao() -> Dictionary:
	return {"acoes": [], "andar": {"cima": ["W", "CIMA", "CONTROLE CIMA"], "baixo": ["S", "BAIXO", "CONTROLE BAIXO"],
		"esquerda": ["A", "ESQUERDA", "CONTROLE ESQUERDA"], "direita": ["D", "DIREITA", "CONTROLE DIREITA"]}, "zona_morta": 0.2}


static func acao(nome: String) -> Dictionary:
	return {"nome": nome, "entradas": []}


## O nome de um botão do controle ("CONTROLE A"), de um gatilho ("CONTROLE LT") ou do mouse ("MOUSE ESQUERDO").
static func nome_botao(indice: int) -> String:
	return "CONTROLE " + str(BOTOES.get(indice, str(indice)))


static func nome_mouse(indice: int) -> String:
	return "MOUSE " + str(MOUSE.get(indice, str(indice)))


## Entrada -> ações dela (em maiúsculas), para achar rápido quando uma tecla é apertada.
static func mapa(c: Dictionary) -> Dictionary:
	var r := {}
	for a: Dictionary in c.get("acoes", []):
		var nome := str(a.get("nome", "")).strip_edges().to_upper()
		if nome == "":
			continue
		for en: Variant in a.get("entradas", []):
			var k := str(en).to_upper()
			if not r.has(k):
				r[k] = []
			if not r[k].has(nome):
				r[k].append(nome)
	return r


## As teclas apertadas mais as ações que elas acionam (uma ação fica apertada enquanto qualquer
## entrada dela estiver).
static func com_acoes(apertadas: Dictionary, mp: Dictionary) -> Dictionary:
	var r := apertadas.duplicate()
	for k: String in apertadas:
		for a: String in mp.get(k, []):
			r[a] = true
	return r


## A direção de andar das teclas apertadas (x: direita, y: para baixo na tela), de -1 a 1.
static func andar_teclas(c: Dictionary, teclas: Dictionary) -> Vector2:
	var an: Dictionary = c.get("andar", padrao()["andar"])
	var v := Vector2.ZERO
	for par: Array in [["cima", Vector2(0, -1)], ["baixo", Vector2(0, 1)], ["esquerda", Vector2(-1, 0)], ["direita", Vector2(1, 0)]]:
		for k: Variant in an.get(par[0], []):
			if teclas.has(str(k).to_upper()):
				v += par[1]
				break
	return v.limit_length(1.0)


## Uma direção da tela (x: direita, y: para baixo) virada para o mundo, do jeito que a câmera vê.
static func para_o_mundo(v: Vector2, giro_graus: float) -> Vector3:
	var giro := deg_to_rad(giro_graus)
	var frente := Vector3(-sin(giro), 0, -cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	return lado * v.x - frente * v.y
