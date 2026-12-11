class_name CowCamera
## A câmera universal. Uma câmera é só uma configuração (um dicionário) — isométrica, de cima, terceira
## pessoa, primeira pessoa, lateral, estratégica, cinematográfica, fixa, livre ou a sua — e o jogo passa de
## uma para outra aos poucos, com a curva que você escolher.
##
## O estado fica em sim.camera:
##   "seguir" (entidade), "zoom", "giro" (como sempre),
##   "cfg"  — a configuração em uso (os campos abaixo),
##   "pilha" — as câmeras pedidas pelas regras: [{"cfg", "prioridade", "nome"}]; a de maior prioridade vale,
##   "transicao" — {"de": valores de antes, "t0", "dur", "curva"},
##   "foco" — olhar para um ponto ou entidade por um tempo ({"ponto" | "entidade", "ate"}).
## Quem desenha (o espaço de jogo) lê CowCamera.agora(sim) a cada quadro.

const PADRAO := {
	"projecao": "orto",  # "orto" (isométrico, tudo do mesmo tamanho) ou "perspectiva"
	"inclinacao": 35.264,  # graus: o quanto olha de cima (90 = de cima, 5 = de lado)
	"giro": 45.0,  # graus: de que lado olha (no jogo, as regras podem girar)
	"zoom": 16.0,  # metros que a tela mostra (de altura)
	"distancia": 0.0,  # perspectiva: metros até o alvo (0 = o que o zoom pede; primeira pessoa = 0 e "primeira_pessoa")
	"fov": 45.0,  # campo de visão (perspectiva), graus
	"altura": 0.0,  # o ponto olhado fica tantos metros acima do alvo (1,6 = a cabeça)
	"deslocamento_x": 0.0,  # metros para o lado (câmera de ombro)
	"deslocamento_z": 0.0,  # metros para a frente
	"suavidade": 0.6,  # 0 = gruda no alvo; 1 = vem bem devagar
	"vel_giro": 90.0,  # graus por segundo (teclas e mouse)
	"zoom_min": 0.0,  # limites do zoom no jogo (0 = os de Letras e zoom)
	"zoom_max": 0.0,
	"limites": [],  # [x0, z0, x1, z1]: a câmera não sai deste retângulo do mundo ([] = sem limite)
	"mouse_girar": false,  # o botão direito (ou o mouse, na primeira pessoa) gira a câmera
	"sensibilidade": 1.0,
	"roda_zoom": true,  # a roda do mouse aproxima e afasta
	"giro_segue": false,  # o giro vai sozinho para trás de quem é seguido (atrás dele)
	"primeira_pessoa": false,  # a câmera fica na cabeça de quem é seguido (ele não é desenhado)
	"prender_mouse": false,  # clicar no jogo prende o mouse e ele olha em volta sem botão (Esc solta)
	"sens_h": 1.0,  # sensibilidade do mouse para os lados e para cima e baixo (vezes "sensibilidade")
	"sens_v": 1.0,
	"inverter_x": false,
	"inverter_y": false,
	"incl_min": 0.0,  # limites da inclinação pelo mouse (0 e 0 = os de sempre: -85 a 85 na primeira pessoa, 1 a 89,9)
	"incl_max": 0.0,
	"suavizar_mouse": 0.0,  # 0 = na hora; até 1 = o giro vem atrás do mouse, macio
	"tecla_mouse": "",  # tecla que prende e solta o mouse (além do clique e do Esc)
	"soltar_com_telas": true,  # menu, inventário ou conversa abertos soltam o mouse; fechou, prende de novo
	# o que fazer quando algo fica entre a câmera e quem ela segue: "nada", "aproximar" (chega mais perto),
	# "subir" (olha mais de cima), "desviar" (gira para o lado livre) ou "subir_aproximar" (tenta subir, senão aproxima)
	"colisao": "nada",
	"obstaculos": "nada",  # "nada", "transparente", "contorno" ou "esconder": o que fica entre a câmera e o alvo
	"obstaculos_modelos": "",  # só estes modelos (nomes separados por vírgula) somem; vazio = tudo
	"colisao_volta": 1.0,  # quão depressa a câmera volta ao lugar quando o caminho fica livre (vezes)
	"fixa": false,  # não segue ninguém: olha para "ponto"
	"ponto": [0.0, 0.0, 0.0],
	"livre": false,  # não segue ninguém: as setas e o mouse andam com ela
}

## Os campos que andam aos poucos numa transição (os outros trocam na metade).
const NUMEROS := ["inclinacao", "giro", "zoom", "distancia", "fov", "altura", "deslocamento_x", "deslocamento_z", "suavidade"]

const CURVAS := ["suave", "linear", "acelerando", "freando", "elastica"]
const NOMES_CURVAS := {"suave": "Suave (acelera e freia)", "linear": "Linear", "acelerando": "Acelerando", "freando": "Freando", "elastica": "Elástica (passa e volta)"}

## As prontas: [nome, explicação, campos].
const PRONTAS := [
	["Isométrica", "A de sempre: de cima e de lado, sem perspectiva, seguindo o jogador", {}],
	["Vista superior", "De cima, como um mapa", {"inclinacao": 89.0, "giro": 0.0, "zoom": 20.0}],
	["Terceira pessoa", "Atrás e acima do personagem, com perspectiva; o mouse (botão direito) gira", {"projecao": "perspectiva", "inclinacao": 16.0, "distancia": 5.0, "altura": 1.6, "fov": 60.0, "deslocamento_x": 0.5, "suavidade": 0.4, "mouse_girar": true, "colisao": "aproximar", "obstaculos": "transparente", "zoom_min": 2.0, "zoom_max": 12.0}],
	["Retrato", "De frente e de perto, com perspectiva: para ver o personagem (criação de personagem, inventário)", {"projecao": "perspectiva", "inclinacao": 8.0, "distancia": 4.6, "altura": 1.2, "fov": 36.0, "giro": 0.0, "suavidade": 0.0, "giro_segue": true, "roda_zoom": false}],
	["Primeira pessoa", "Nos olhos do personagem; o mouse olha em volta", {"projecao": "perspectiva", "inclinacao": 2.0, "distancia": 0.0, "altura": 1.65, "fov": 75.0, "primeira_pessoa": true, "suavidade": 0.0, "mouse_girar": true, "prender_mouse": true, "roda_zoom": false}],
	["Lateral", "De lado, como num jogo de plataforma", {"inclinacao": 6.0, "giro": 0.0, "zoom": 14.0}],
	["Estratégica", "Bem alta e afastada, com perspectiva leve; a roda aproxima e afasta muito", {"projecao": "perspectiva", "inclinacao": 55.0, "fov": 38.0, "zoom": 50.0, "zoom_min": 15.0, "zoom_max": 160.0, "suavidade": 0.8, "mouse_girar": true}],
	["Cinematográfica", "Baixa, lenta e com lente fechada (cenas, chegadas, diálogos)", {"projecao": "perspectiva", "inclinacao": 12.0, "fov": 32.0, "distancia": 9.0, "altura": 1.3, "giro": 30.0, "suavidade": 0.9}],
	["Fixa", "Parada num ponto (sala, câmera de segurança, enigma); não segue ninguém", {"fixa": true, "inclinacao": 40.0}],
	["Livre", "Não segue ninguém: as setas andam e o botão direito gira", {"livre": true, "mouse_girar": true}],
]


static func nova(nome := "Câmera", pronta := "Isométrica") -> Dictionary:
	var c := PADRAO.duplicate(true)
	for p: Array in PRONTAS:
		if p[0] == pronta:
			c.merge((p[2] as Dictionary).duplicate(true), true)
	c["nome"] = nome
	return c


## A configuração completa (o que faltar vem do padrão).
static func completa(c: Dictionary) -> Dictionary:
	var r := PADRAO.duplicate(true)
	for k: String in c:
		r[k] = c[k].duplicate(true) if (c[k] is Array or c[k] is Dictionary) else c[k]
	return r


## Acha uma câmera do projeto pelo id ou pelo nome (ou uma pronta pelo nome). {} se não achou.
static func achar(projeto: CowProjeto, texto: String) -> Dictionary:
	if texto == "":
		return {}
	if projeto and projeto.cameras.has(texto):
		return completa(projeto.cameras[texto])
	var s := Catalogo.simples(texto)
	if projeto:
		for k: String in projeto.cameras:
			if Catalogo.simples(str(projeto.cameras[k].get("nome", k))) == s:
				return completa(projeto.cameras[k])
	for p: Array in PRONTAS:
		if Catalogo.simples(str(p[0])) == s:
			return nova(str(p[0]), str(p[0]))
	return {}


## A curva de uma transição (u de 0 a 1).
static func curva(u: float, tipo: String) -> float:
	u = clampf(u, 0.0, 1.0)
	match tipo:
		"linear":
			return u
		"acelerando":
			return u * u
		"freando":
			return 1.0 - (1.0 - u) * (1.0 - u)
		"elastica":
			return 1.0 - cos(u * PI * 2.5) * exp(-5.0 * u) if u < 1.0 else 1.0
	return u * u * (3.0 - 2.0 * u)


## A câmera que vale agora (a de maior prioridade da pilha, ou a base), sem a transição.
static func alvo(sim: CowSim) -> Dictionary:
	var pilha: Array = sim.camera.get("pilha", [])
	var melhor: Dictionary = {}
	var pr := -INF
	for p: Dictionary in pilha:
		if float(p.get("prioridade", 0.0)) >= pr:
			pr = float(p.get("prioridade", 0.0))
			melhor = p["cfg"]
	if not melhor.is_empty():
		return melhor
	var base: Variant = sim.camera.get("cfg")
	if base is Dictionary and not (base as Dictionary).is_empty():
		return base
	return completa({"zoom": float(sim.camera.get("zoom", 16.0)), "giro": float(sim.camera.get("giro", 45.0))})


## Os valores de agora (com a transição no meio do caminho). zoom e giro vêm de sim.camera (as regras de
## sempre — "Zoom da câmera", "Girar a câmera" — continuam mexendo neles).
static func agora(sim: CowSim) -> Dictionary:
	var a := alvo(sim).duplicate()
	a["zoom"] = float(sim.camera.get("zoom", a.get("zoom", 16.0)))
	a["giro"] = float(sim.camera.get("giro", a.get("giro", 45.0)))
	var tr: Variant = sim.camera.get("transicao")
	if not (tr is Dictionary):
		return a
	var t: Dictionary = tr
	var u := (sim.tempo - float(t["t0"])) / maxf(float(t["dur"]), 0.001)
	if u >= 1.0:
		sim.camera.erase("transicao")
		return a
	var k := curva(u, str(t.get("curva", "suave")))
	var de: Dictionary = t["de"]
	for n: String in NUMEROS:
		if not de.has(n):
			continue
		if n == "giro":
			a[n] = rad_to_deg(lerp_angle(deg_to_rad(float(de[n])), deg_to_rad(float(a[n])), k))
		else:
			a[n] = lerpf(float(de[n]), float(a[n]), k)
	if u < 0.5:
		for n2: String in ["projecao", "primeira_pessoa", "fixa", "livre"]:
			if de.has(n2):
				a[n2] = de[n2]
	return a


## Começa a passar para a câmera "cfg" (zoom e giro andam pelas regras de sempre: o jogo os leva aos poucos).
## "guardar": a de agora fica guardada embaixo ("Voltar à câmera anterior" volta para ela); sem guardar,
## esta toma o lugar da de agora (trocar de câmera por uma tecla, sem empilhar).
static func usar(sim: CowSim, cfg: Dictionary, segundos := 1.0, tipo_curva := "suave", prioridade := 0.0, nome := "", guardar := true) -> void:
	var de := agora(sim)
	var c := completa(cfg)
	var pilha: Array = sim.camera.get("pilha", [])
	if guardar:
		pilha.append({"cfg": c, "prioridade": prioridade, "nome": nome if nome != "" else str(c.get("nome", ""))})
		sim.camera["pilha"] = pilha
	else:
		trocar_alvo(sim, c)
	transicao(sim, de, segundos, tipo_curva)


## Sai da câmera de cima da pilha (a mais importante) e volta para a de antes.
static func voltar(sim: CowSim, segundos := 1.0, tipo_curva := "suave") -> void:
	var pilha: Array = sim.camera.get("pilha", [])
	if pilha.is_empty():
		return
	var de := agora(sim)
	var idx := 0
	var pr := -INF
	for i in pilha.size():
		if float(pilha[i].get("prioridade", 0.0)) >= pr:
			pr = float(pilha[i].get("prioridade", 0.0))
			idx = i
	pilha.remove_at(idx)
	transicao(sim, de, segundos, tipo_curva)


## Esquece todas as câmeras pedidas e volta para a do começo.
static func voltar_tudo(sim: CowSim, segundos := 1.0, tipo_curva := "suave") -> void:
	var de := agora(sim)
	sim.camera["pilha"] = []
	transicao(sim, de, segundos, tipo_curva)


## Muda um campo da câmera que está valendo (aos poucos).
static func mudar(sim: CowSim, campo: String, valor: Variant, segundos := 1.0, tipo_curva := "suave") -> void:
	if not PADRAO.has(campo):
		return
	var de := agora(sim)
	var alvo_cfg := alvo(sim).duplicate(true)
	alvo_cfg[campo] = valor
	trocar_alvo(sim, alvo_cfg)
	if campo == "zoom":
		sim.camera["zoom"] = float(valor)
	elif campo == "giro":
		sim.camera["giro"] = fposmod(float(valor), 360.0)
	transicao(sim, de, segundos, tipo_curva)


## Põe "cfg" no lugar da câmera que está valendo (a de cima da pilha, ou a do começo), sem transição.
static func trocar_alvo(sim: CowSim, cfg: Dictionary) -> void:
	var pilha: Array = sim.camera.get("pilha", [])
	if pilha.is_empty():
		sim.camera["cfg"] = cfg
		return
	var idx := 0
	var pr := -INF
	for i in pilha.size():
		if float(pilha[i].get("prioridade", 0.0)) >= pr:
			pr = float(pilha[i].get("prioridade", 0.0))
			idx = i
	pilha[idx]["cfg"] = cfg


## Os nomes que a gente escreve para cada campo (com e sem acento) -> o campo.
const NOMES_CAMPOS := {
	"projecao": "Projeção (orto ou perspectiva)", "inclinacao": "Inclinação (graus)", "giro": "Giro (graus)",
	"zoom": "Zoom (metros na tela)", "distancia": "Distância (metros)", "fov": "Campo de visão (graus)",
	"altura": "Altura do olhar (acima de quem segue)", "deslocamento_x": "Deslocamento para o lado", "deslocamento_z": "Deslocamento para a frente",
	"suavidade": "Suavidade (0 a 1)", "vel_giro": "Velocidade do giro", "zoom_min": "Zoom mínimo", "zoom_max": "Zoom máximo",
	"limites": "Limites [x0, z0, x1, z1]", "mouse_girar": "Girar com o mouse", "sensibilidade": "Sensibilidade do mouse",
	"roda_zoom": "Roda do mouse dá zoom", "giro_segue": "Fica atrás de quem segue", "primeira_pessoa": "Primeira pessoa", "prender_mouse": "Prende o mouse", "sens_h": "Sensibilidade para os lados", "sens_v": "Sensibilidade para cima e baixo",
	"inverter_x": "Inverter para os lados", "inverter_y": "Inverter para cima e baixo", "incl_min": "Inclinação mínima", "incl_max": "Inclinação máxima",
	"suavizar_mouse": "Suavizar o mouse", "tecla_mouse": "Tecla de prender o mouse", "soltar_com_telas": "Telas soltam o mouse", "obstaculos_modelos": "Só estes modelos somem",
	"colisao_volta": "Volta depois de desviar",
	"colisao": "Colisão (nada, aproximar, subir, desviar, subir_aproximar)", "obstaculos": "O que tapa a vista (nada, transparente, contorno, esconder)",
	"fixa": "Fixa num ponto", "ponto": "Ponto da câmera fixa", "livre": "Livre (anda com as setas)",
}


## O campo da câmera pelo nome escrito ("inclinação", "Campo de visão", "fov"...); "" se não tem.
static func campo(texto: String) -> String:
	var s := Catalogo.simples(texto)
	if s == "":
		return ""
	var t := s.replace(" ", "_")
	if PADRAO.has(t):
		return t
	for k: String in NOMES_CAMPOS:
		if Catalogo.simples(str(NOMES_CAMPOS[k])).begins_with(s):
			return k
	return str({"visao": "fov", "perspectiva": "projecao", "obstaculo": "obstaculos", "para_o_lado": "deslocamento_x", "lado": "deslocamento_x",
		"ombro": "deslocamento_x", "para_a_frente": "deslocamento_z", "frente": "deslocamento_z", "segue_atras": "giro_segue"}.get(t, ""))


## O valor escrito numa caixinha, do jeito que o campo guarda (número, sim/não, texto, lista).
static func valor_do_campo(c: String, v: Variant) -> Variant:
	var p: Variant = PADRAO.get(c)
	if p is float:
		return float(v) if (v is float or v is int) else str(v).to_float()
	if p is bool:
		return (v is bool and v) or str(v).to_lower() in ["sim", "true", "1", "verdadeiro"]
	if p is Array:
		if v is Vector3:
			return [v.x, v.y, v.z]
		return v if v is Array else []
	if c == "projecao":
		return "perspectiva" if str(v).to_lower().begins_with("persp") or (v is bool and v) else "orto"
	return str(v)


static func transicao(sim: CowSim, de: Dictionary, segundos: float, tipo_curva: String) -> void:
	var a := alvo(sim)
	# zoom e giro vão pelas chaves de sempre: o jogo os leva ao alvo (aos poucos, se pedir)
	sim.camera["zoom"] = float(a.get("zoom", sim.camera.get("zoom", 16.0)))
	if not bool(a.get("giro_segue", false)):
		sim.camera["giro"] = fposmod(float(a.get("giro", sim.camera.get("giro", 45.0))), 360.0)
	if segundos <= 0.0:
		sim.camera.erase("transicao")
		sim.camera.erase("de_zoom")
		return
	sim.camera["transicao"] = {"de": de, "t0": sim.tempo, "dur": segundos, "curva": tipo_curva}
	sim.camera["de_zoom"] = [float(de.get("zoom", 16.0)), float(de.get("giro", 45.0))]


## A transparência (0 a 1) de quem está sumindo, aparecendo ou ficando transparente agora.
## visao = {"modo": "escondido" | "transparente" | "contorno" | "normal", "forca", "t0", "dur", "de"}
static func transparencia(visao: Variant, tempo: float) -> float:
	if not (visao is Dictionary):
		return 0.0
	var v: Dictionary = visao
	var para := 0.0
	match str(v.get("modo", "normal")):
		"escondido":
			para = 1.0
		"transparente":
			para = clampf(float(v.get("forca", 0.7)), 0.0, 0.95)
	var dur := float(v.get("dur", 0.0))
	if dur <= 0.0:
		return para
	var u := clampf((tempo - float(v.get("t0", 0.0))) / dur, 0.0, 1.0)
	return lerpf(float(v.get("de", 0.0)), para, u * u * (3.0 - 2.0 * u))
