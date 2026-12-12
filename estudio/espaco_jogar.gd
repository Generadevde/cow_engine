class_name CowJogar
extends Control
## O espaço Jogar: o jogo do projeto rodando de verdade, no mundo escolhido, com as regras do
## espaço Lógica. Esc ou "Parar" volta para onde você estava.

signal parou
signal recomecar  ## o jogo pediu "Novo jogo" (caixinha ou botão de tela)

var projeto: CowProjeto
var sim: CowSim
var vista: CowVistaMundo
var mundo_id := ""
var _registro: Label
var _dica: Label
var _topo: Label
var _linhas: Array = []
var _apertadas := {}
var _versao_chao := 0
var _alvo_base := Vector3.ZERO
var _dist_col := 0.0  ## a distância da câmera depois de desviar do que está no meio
var _giro_desvio := 0.0  ## graus que a câmera girou para desviar
var _giro_trilho := NAN  ## o giro da câmera andando num caminho (NAN = não está)
var _incl_desvio := 0.0  ## graus que a câmera subiu para desviar
var _mouse_falta := Vector2.ZERO  ## o giro do mouse que ainda vai acontecer (suavizado)
var _mouse_soltou_por_tela := false
var _mouse_por_regra := false  ## uma caixinha prendeu o mouse (fica preso mesmo com câmera que não prende)  ## o mouse estava preso e uma tela o soltou (volta a prender ao fechar)
var _ocultos_cam := {}  ## id -> true: as coisas destes modelos que estão no caminho da câmera (somem)
var _t_ocultos := 0.0
var _marcas: Control  ## desenha as áreas, trajetórias e números (F3)
var telas: CowTelasJogo  ## as telas do projeto (HUD, menus), avisos, balões e conversas
var som: CowSomJogo  ## os sons e a música
var _t_chao := 0.0
var com_painel_teste := false  ## no Studio: F4 abre o painel de teste (no jogo exportado não)
var painel: CowPainelTeste
var pausado := false
var velocidade := 1.0


func _ready() -> void:
	vista = CowVistaMundo.new()
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vista)
	var fundo := PanelContainer.new()
	fundo.add_theme_stylebox_override("panel", CowTema.caixa(Color(0, 0, 0, 0.55), Color.TRANSPARENT, 8, 6))
	fundo.position = Vector2(12, 10)
	add_child(fundo)
	_topo = CowTema.rotulo("", 13)
	fundo.add_child(_topo)
	_topo.add_theme_color_override("font_shadow_color", Color.BLACK)
	_topo.add_theme_constant_override("shadow_offset_x", 1)
	_topo.add_theme_constant_override("shadow_offset_y", 1)
	_registro = CowTema.rotulo("", 15)
	_registro.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_registro.position = Vector2(18, 0)
	_registro.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_registro.add_theme_color_override("font_shadow_color", Color.BLACK)
	_registro.add_theme_constant_override("shadow_offset_x", 1)
	_registro.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_registro)
	telas = CowTelasJogo.new()
	telas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	telas.vista = vista
	add_child(telas)
	som = CowSomJogo.new()
	som.vista = vista
	add_child(som)
	_marcas = Control.new()
	_marcas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marcas.draw.connect(_desenhar_marcas)
	add_child(_marcas)
	if com_painel_teste:
		painel = CowPainelTeste.new()
		painel.jogar = self
		painel.visible = false
		painel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		painel.offset_left = -400
		painel.offset_top = 8
		painel.offset_bottom = -8
		painel.offset_right = -8
		add_child(painel)
	_dica = CowTema.rotulo("", 15, CowTema.AMBAR)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_color_override("font_shadow_color", Color.BLACK)
	_dica.add_theme_constant_override("shadow_offset_x", 1)
	_dica.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_dica)


## "so_regiao": testar só esta região (o resto do mundo fica de fora); com "tipo", é uma parte qualquer
## com as condições do teste (CowSim.so_parte).
func comecar(p: CowProjeto, mid: String, so_regiao := {}) -> void:
	projeto = p
	CowRocha.jogo_limpar()  # a rocha cavada na partida anterior não vale nesta
	mundo_id = mid if p.mundos.has(mid) else p.mundo_inicial
	vista.projeto = p
	vista.config = p.letras
	vista.inclinacao = float(p.letras.get("camera_inclinacao", 35.264))
	vista.perspectiva = bool(p.letras.get("camera_perspectiva", false))
	vista.fov = float(p.letras.get("camera_fov", 45.0))
	CowMalhas.esquecer()
	CowVolume.esquecer()
	var w: Dictionary = p.mundos.get(mundo_id, {})
	vista.bordas_organicas = str(w.get("bordas_chao", "organica")) != "quadrada"
	vista.usar_terreno(CowTerreno.de_json(w.get("terreno")))
	sim = CowSim.new(p, randi())
	# a câmera do começo: a escolhida em Mundo › Câmeras, ou o ângulo de Letras e zoom
	var c0 := CowCamera.achar(p, p.camera_inicial)
	if c0.is_empty():
		c0 = CowCamera.completa({"projecao": "perspectiva" if bool(p.letras.get("camera_perspectiva", false)) else "orto", "inclinacao": float(p.letras.get("camera_inclinacao", 35.264)), "fov": float(p.letras.get("camera_fov", 45.0))})
	else:
		sim.camera["zoom"] = float(c0.get("zoom", 16.0))
		sim.camera["giro"] = float(c0.get("giro", 45.0))
	sim.camera["cfg"] = c0
	sim.registrou.connect(_novo_registro)
	if so_regiao.has("tipo") and float(so_regiao.get("hora", -1.0)) >= 0.0:
		sim.tempo = float(so_regiao["hora"]) * float(p.calendario["segundos_por_hora"])
	sim.iniciar(mundo_id)
	if so_regiao.has("tipo"):
		sim.so_parte(so_regiao)
	elif not so_regiao.is_empty():
		sim.so_regiao(so_regiao)
	telas.sim = sim
	som.parar_tudo()
	som.sim = sim
	if sim.terreno:
		vista.usar_terreno(sim.terreno)
	_versao_chao = sim.terreno_versao
	pausado = false
	velocidade = 1.0
	if painel:
		painel.ao_comecar()
	_linhas.clear()
	_registro.text = ""
	vista.alvo = Vector3.ZERO
	_alvo_base = Vector3.ZERO
	vista.pular_zoom(_limitar_zoom(float(sim.camera.get("zoom", 16.0))))
	vista.ocultar_chave = null
	vista.linha_visao = {}
	focus_mode = Control.FOCUS_ALL
	if is_visible_in_tree():
		grab_focus()


func parar() -> void:
	sim = null
	_mouse_soltou_por_tela = false
	_mouse_falta = Vector2.ZERO
	_ocultos_cam.clear()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if vista and projeto:
		vista.config = projeto.letras
		vista.ocultar_chave = null
		vista.linha_visao = {}
		vista.primeira_pessoa = false
		vista.distancia_cam = 0.0
	Catalogo.transicoes.clear()
	if not Catalogo.por_cima.is_empty():
		Catalogo.por_cima.clear()
		if vista:
			vista.atualizar_materiais()
	if som:
		som.parar_tudo()
		som.sim = null
	_apertadas.clear()


func _novo_registro(l: String) -> void:
	var limpa := l.substr(l.find("]") + 2) if l.begins_with("[") else l
	var rx := RegEx.create_from_string(" #\\d+:")
	limpa = rx.sub(limpa, ":")
	_linhas.append([limpa, 6.0])
	if _linhas.size() > 6:
		_linhas.pop_front()


static func nome_da_tecla(ev: InputEventKey) -> String:
	match ev.keycode:
		KEY_SPACE:
			return "ESPAÇO"
		KEY_UP:
			return "CIMA"
		KEY_DOWN:
			return "BAIXO"
		KEY_LEFT:
			return "ESQUERDA"
		KEY_RIGHT:
			return "DIREITA"
		KEY_SHIFT:
			return "SHIFT"
		KEY_CTRL:
			return "CTRL"
		KEY_ENTER, KEY_KP_ENTER:
			return "ENTER"
		KEY_TAB:
			return "TAB"
	return OS.get_keycode_string(ev.keycode).to_upper()


func _gui_input(ev: InputEvent) -> void:
	if painel and painel.visible and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and painel.clicou(ev.position):
		accept_event()
		return
	var cam := CowCamera.alvo(sim) if sim else {}
	if sim and ev is InputEventMouseButton and ev.pressed and bool(projeto.letras.get("rodinha", true)) and bool(cam.get("roda_zoom", true)):
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var f := 0.88 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88
			if str(cam.get("projecao", "")) == "perspectiva" and float(cam.get("distancia", 0.0)) > 0.0 and not bool(cam.get("primeira_pessoa", false)):
				# terceira pessoa: a roda aproxima e afasta a câmera do personagem
				var a := float(cam.get("zoom_min", 0.0))
				var b := float(cam.get("zoom_max", 0.0))
				CowCamera.mudar(sim, "distancia", clampf(float(cam["distancia"]) * f, a if a > 0.0 else 0.8, b if b > 0.0 else 60.0), 0.0)
			else:
				sim.camera["zoom"] = _limitar_zoom(float(sim.camera.get("zoom", 16.0)) * f)
			accept_event()
			return
	# a câmera que prende o mouse: o primeiro clique prende (Esc solta)
	if sim and bool(cam.get("prender_mouse", false)) and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		accept_event()
		return
	# o botão direito arrastando gira a câmera (e inclina) quando a câmera deixa
	if sim and ev is InputEventMouseMotion and bool(cam.get("mouse_girar", false)) and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		_girar_mouse((ev as InputEventMouseMotion).relative, cam)
		accept_event()
		return
	_tecla(ev)


## Com o mouse preso, ele olha em volta sem botão; Esc solta (o segundo Esc para o jogo). A tecla da câmera
## ("Tecla de prender o mouse") prende e solta.
func _input(ev: InputEvent) -> void:
	if sim == null:
		return
	if ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo:
		var tecla := str(CowCamera.alvo(sim).get("tecla_mouse", ""))
		if tecla != "" and OS.get_keycode_string((ev as InputEventKey).keycode).to_lower() == tecla.to_lower():
			prender_mouse(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
			get_viewport().set_input_as_handled()
			return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if ev is InputEventMouseMotion:
		_girar_mouse((ev as InputEventMouseMotion).relative, CowCamera.alvo(sim))
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and (ev as InputEventKey).pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		prender_mouse(false)
		get_viewport().set_input_as_handled()


func _girar_mouse(rel: Vector2, cam: Dictionary) -> void:
	var sens := float(cam.get("sensibilidade", 1.0))
	var r := Vector2(rel.x * sens * float(cam.get("sens_h", 1.0)) * (-1.0 if bool(cam.get("inverter_x", false)) else 1.0),
		rel.y * sens * float(cam.get("sens_v", 1.0)) * (-1.0 if bool(cam.get("inverter_y", false)) else 1.0))
	if float(cam.get("suavizar_mouse", 0.0)) > 0.001:
		_mouse_falta += r  # o giro vem aos poucos (_passo_mouse)
	else:
		_aplicar_mouse(r, cam)


func _aplicar_mouse(r: Vector2, cam: Dictionary) -> void:
	sim.camera["giro"] = fposmod(float(sim.camera.get("giro", 45.0)) - r.x * 0.3, 360.0)
	var pp1 := bool(cam.get("primeira_pessoa", false))
	var a := float(cam.get("incl_min", 0.0))
	var b := float(cam.get("incl_max", 0.0))
	if a == 0.0 and b == 0.0:
		a = -85.0 if pp1 else 1.0
		b = 85.0 if pp1 else 89.9
	cam["inclinacao"] = clampf(float(cam.get("inclinacao", 35.0)) + r.y * 0.2 * (-1.0 if pp1 else 1.0), a, b)


## O mouse suavizado: a cada quadro vai uma parte do que falta girar.
func _passo_mouse(delta: float, cam: Dictionary) -> void:
	if _mouse_falta.length() < 0.01:
		_mouse_falta = Vector2.ZERO
		return
	var s := clampf(float(cam.get("suavizar_mouse", 0.0)), 0.0, 1.0)
	var parte := _mouse_falta * clampf(delta * lerpf(40.0, 5.0, s), 0.0, 1.0)
	_mouse_falta -= parte
	_aplicar_mouse(parte, cam)


## Prende ou solta o mouse (Esc, a tecla da câmera, as caixinhas, as telas que abrem).
func prender_mouse(prender: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if prender else Input.MOUSE_MODE_VISIBLE
	_mouse_soltou_por_tela = false
	if not prender:
		_mouse_por_regra = false


## Uma tela que segura os cliques (menu, inventário) ou uma conversa estão abertos.
func _interface_aberta() -> bool:
	if not sim.conversa.is_empty():
		return true
	for k: String in sim.telas_abertas:
		if bool((projeto.telas.get(k, {}) as Dictionary).get("bloqueia", false)):
			return true
	return false


func _unhandled_key_input(ev: InputEvent) -> void:
	if is_visible_in_tree():
		_tecla(ev)


func _unhandled_input(ev: InputEvent) -> void:
	if is_visible_in_tree() and ev is InputEventJoypadButton:
		_tecla(ev)


func _tecla(ev: InputEvent) -> void:
	if sim == null:
		return
	# as telas primeiro: atalhos dos elementos e navegação nos menus que bloqueiam
	if telas and not (ev is InputEventKey and (ev as InputEventKey).keycode == KEY_ESCAPE) and sim.conversa.is_empty() and telas.tecla(ev):
		accept_event()
		return
	if ev is InputEventJoypadButton or (ev is InputEventMouseButton and ev.button_index in CowControles.MOUSE):
		_botao(ev)
		return
	if not (ev is InputEventKey) or ev.echo:
		return
	if ev.keycode == KEY_ESCAPE and ev.pressed:
		parou.emit()
		accept_event()
		return
	if ev.pressed and not sim.conversa.is_empty():
		# conversa aberta: números escolhem a resposta; Enter, Espaço ou E continuam
		if ev.keycode >= KEY_1 and ev.keycode <= KEY_9:
			CowConversa.escolher(sim, ev.keycode - KEY_1)
			accept_event()
			return
		if ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] and CowConversa.respostas(sim).is_empty():
			CowConversa.escolher(sim, 0)
			accept_event()
			return
	# numa cena que segura o jogador: Enter pula (se a cena deixa); as outras teclas não chegam no jogo
	if sim.em_cena() and sim.conversa.is_empty():
		var c: Dictionary = projeto.cenas.get(sim.cena.get("id", ""), {})
		if bool(c.get("bloqueia", true)):
			if ev.pressed and ev.keycode in [KEY_ENTER, KEY_KP_ENTER] and bool(c.get("pular", true)):
				sim.parar_cena(true)
			accept_event()
			return
	if ev.keycode == KEY_F4 and ev.pressed and painel:
		painel.visible = not painel.visible
		accept_event()
		return
	if ev.keycode == KEY_F3 and ev.pressed:
		sim.depurar = not sim.depurar
		sim.marcas.clear()
		accept_event()
		return
	_apertar(nome_da_tecla(ev), ev.pressed)
	accept_event()


## Botões do controle de videogame e do mouse: viram teclas com nome (CONTROLE A, MOUSE ESQUERDO).
func _botao(ev: InputEvent) -> void:
	var nome := CowControles.nome_botao(ev.button_index) if ev is InputEventJoypadButton else CowControles.nome_mouse(ev.button_index)
	if ev.pressed and not sim.conversa.is_empty() and ev is InputEventJoypadButton:
		# conversa: A continua quando não há respostas; o direcional e A escolhem pelo número
		if nome == "CONTROLE A" and CowConversa.respostas(sim).is_empty():
			CowConversa.escolher(sim, 0)
			accept_event()
			return
	if sim.em_cena() and sim.conversa.is_empty():
		var c: Dictionary = projeto.cenas.get(sim.cena.get("id", ""), {})
		if bool(c.get("bloqueia", true)):
			if ev.pressed and nome in ["CONTROLE START", "CONTROLE A"] and bool(c.get("pular", true)):
				sim.parar_cena(true)
			accept_event()
			return
	_apertar(nome, ev.pressed)
	accept_event()


func _apertar(nome: String, apertou: bool) -> void:
	if apertou:
		_apertadas[nome] = true
		sim.definir_teclas(_apertadas)
		sim.tecla(nome)
	else:
		_apertadas.erase(nome)
		sim.definir_teclas(_apertadas)


static func _zona(v: Vector2, zm: float) -> Vector2:
	var l := minf(v.length(), 1.0)
	if l < zm:
		return Vector2.ZERO
	return v.normalized() * inverse_lerp(zm, 1.0, l)


## Analógicos, gatilhos, mouse e vibração, a cada quadro.
func _controle_e_mouse(segura: bool) -> void:
	var zm := float(projeto.controles.get("zona_morta", 0.2))
	var ja := Input.get_connected_joypads()
	var j: int = ja[0] if not ja.is_empty() else 0
	if segura or ja.is_empty():
		sim.eixos["andar"] = Vector2.ZERO
		sim.eixos["mirar"] = Vector2.ZERO
	else:
		sim.eixos["andar"] = _zona(Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y)), zm)
		sim.eixos["mirar"] = _zona(Vector2(Input.get_joy_axis(j, JOY_AXIS_RIGHT_X), Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y)), zm)
		for par: Array in [[JOY_AXIS_TRIGGER_LEFT, "CONTROLE LT"], [JOY_AXIS_TRIGGER_RIGHT, "CONTROLE RT"]]:
			var on := Input.get_joy_axis(j, par[0]) > 0.5
			if on != _apertadas.has(par[1]):
				_apertar(par[1], on)
	var mp := vista.get_local_mouse_position()
	var mm: Variant = vista.chao_em(mp) if Rect2(Vector2.ZERO, vista.size).has_point(mp) else null
	if mm is Vector3:
		mm.y = 0.0  # como as posições das entidades: altura acima do chão
		if not sim._volumes.is_empty():  # o mouse em cima de uma ponte, um piso, uma ilha: aquele ponto
			var toque: Variant = vista.pisavel_em(mp, sim._volumes.values())
			if toque is Array:
				mm = Vector3(toque[0].x, toque[1], toque[0].z)
	sim.mouse["mundo"] = mm
	sim.mouse["esquerdo"] = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	sim.mouse["direito"] = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not sim.vibrar.is_empty():
		if not ja.is_empty():
			Input.start_joy_vibration(j, float(sim.vibrar["fraca"]), float(sim.vibrar["forte"]), float(sim.vibrar["segundos"]))
		sim.vibrar = {}


func _process(delta: float) -> void:
	if sim == null:
		return
	var segura := sim.em_cena() and bool(projeto.cenas.get(sim.cena.get("id", ""), {}).get("bloqueia", true))
	if segura:
		sim.teclas = {}
	else:
		sim.definir_teclas(_apertadas)
	_controle_e_mouse(segura)
	var t0 := Time.get_ticks_usec()
	if not pausado and not sim.jogo_pausado and not _tela_que_pausa():
		sim.avancar(minf(delta, 0.1) * velocidade * clampf(sim.velocidade_jogo, 0.0, 10.0))
	if sim.pedido != "":
		var ped := sim.pedido
		sim.pedido = ""
		if ped == "sair":
			parou.emit()
		elif ped == "recomecar":
			recomecar.emit()
		return
	if painel:
		painel.medir(delta, (Time.get_ticks_usec() - t0) / 1000.0)
	# o chão mudou pelas regras (cavar, construir terreno...): refaz a malha, no máximo 10 vezes por segundo
	_t_chao -= delta
	if sim.terreno and sim.terreno_versao != _versao_chao and _t_chao <= 0.0:
		_versao_chao = sim.terreno_versao
		_t_chao = 0.1
		vista.bordas_organicas = str(sim.projeto.mundos.get(sim.mundo_id, {}).get("bordas_chao", "organica")) != "quadrada"
		vista.usar_terreno(sim.terreno)
	var quem: Variant = sim.camera.get("seguir")
	vista.esconder_por = quem.props.get("posicao") if (quem is CowEntidade and quem.viva) else null
	vista.foco_pos = vista.esconder_por
	vista.tempo_anim = sim.tempo
	vista.sincronizar_sim(sim)
	# efeitos pedidos pelas regras (caixinha Mostrar efeito)
	for r: Dictionary in sim.visuais:
		var pos: Vector3 = r.get("ponto", Vector3.ZERO)
		var onde := Vector3(pos.x, (vista.terreno.altura_em(pos.x, pos.z) if vista.terreno else 0.0) + pos.y, pos.z)
		vista.soltar_efeito(projeto.resolver_efeito(str(r["efeito"])), onde, float(r.get("duracao", 0.0)), r.get("entidade") if r.get("seguir", false) else null)
	sim.visuais.clear()
	vista.hora = sim.hora_exata()
	vista.ar = sim.ar
	var seg: Variant = sim.camera.get("seguir")
	_aplicar_camera(delta, seg)
	# numa cena, a câmera segue a linha do tempo dela
	var cam_cena := sim.camera_da_cena()
	if not cam_cena.is_empty():
		var ca: Vector3 = cam_cena["alvo"]
		vista.alvo = Vector3(ca.x, (vista.terreno.altura_em(ca.x, ca.z) if vista.terreno else 0.0) + ca.y, ca.z)
		_alvo_base = vista.alvo
	for dz: Dictionary in sim.distorcoes:
		if dz.has("parar"):
			vista.parar_distorcao(dz["parar"])
			continue
		var onde: Vector3 = dz["ponto"] if dz["ponto"] is Vector3 else Vector3.ZERO
		if dz["ponto"] is Vector3 and vista.terreno:
			onde.y += vista.terreno.altura_em(onde.x, onde.z)
		vista.distorcer(str(dz["tipo"]), onde, float(dz["raio"]), float(dz["forca"]), float(dz["segundos"]), dz["entidade"])
	sim.distorcoes.clear()
	# a grade das letras pedida pelas regras
	if not sim.letras_regra.is_empty():
		if vista.config == projeto.letras and is_same(vista.config, projeto.letras):
			vista.config = projeto.letras.duplicate()
		for chave: String in sim.letras_regra:
			vista.config[chave] = sim.letras_regra[chave]
		sim.letras_regra.clear()
	if not sim.materiais_jeito.is_empty():
		for mj: Array in sim.materiais_jeito:
			var demora := float(mj[3]) if mj.size() > 3 else 0.0
			if str(mj[1]) == "":
				Catalogo.voltar_aos_poucos(int(mj[0]), demora, sim.tempo)
			else:
				Catalogo.mudar_aos_poucos(int(mj[0]), str(mj[1]), mj[2], demora, sim.tempo)
		sim.materiais_jeito.clear()
		Catalogo.avancar_transicoes(sim.tempo)
		vista.atualizar_representacao()
	elif Catalogo.avancar_transicoes(sim.tempo):
		vista.atualizar_representacao()
	var tr: Variant = sim.camera.get("tremor")
	if tr is Array and sim.tempo < float(tr[1]):
		var forca := float(tr[0]) * clampf((float(tr[1]) - sim.tempo) / 0.4, 0.0, 1.0)
		vista.alvo += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * forca
	_previa_construcao()
	if sim.depurar or not sim.previa_construcao.is_empty():
		_marcas.queue_redraw()
	sim.camera["zoom"] = _limitar_zoom(float(sim.camera.get("zoom", 16.0)))
	var cz := CowCamera.agora(sim)
	if sim.camera.has("transicao"):
		vista.pular_zoom(_limitar_zoom(float(cz["zoom"])))
	else:
		vista.zoom_alvo = sim.camera["zoom"]
	vista.giro = (float(cz["giro"]) + _giro_desvio) if is_nan(_giro_trilho) else _giro_trilho
	if not cam_cena.is_empty():
		vista.zoom_alvo = vista.limitar(float(cam_cena["zoom"]))
		vista.pular_zoom(vista.zoom_alvo)
		vista.giro = float(cam_cena["giro"])
	_topo.text = "Dia %d · %02d h · %s        Esc para parar · F3 %s áreas e números%s%s" % [sim.dia(), sim.hora(), sim.estacao(), "esconde" if sim.depurar else "mostra", " · F4 teste" if painel else "", "  · PAUSADO" if pausado else ""]
	_topo.visible = not sim.em_cena()
	var txt := []
	for l: Array in _linhas:
		l[1] -= delta
		if l[1] > 0.0:
			txt.append(l[0])
	_linhas = _linhas.filter(func(l: Array) -> bool: return l[1] > 0.0)
	_registro.text = "\n".join(txt)
	# a linha de informação fica embaixo, pequena, para o HUD do jogo ter a tela toda
	(_topo.get_parent() as Control).position = Vector2(12, size.y - 34)
	_registro.position = Vector2(18, size.y - 46 - 22 * txt.size())
	# quem está perto de quem o jogador controla e pode ser usado com E
	_dica.text = ""
	if seg is CowEntidade and seg.viva:
		var perto: Array = sim.perto(seg.props.get("posicao", Vector3.ZERO), 2.5, "", seg)
		for e: CowEntidade in perto:
			if e.ouvintes.has("_interagir"):
				var nm: String = e.nome if e.nome != "" else projeto.modelos.get(e.modelo, {}).get("nome", e.modelo)
				_dica.text = "E  ·  " + nm
				var p := vista.posicao_na_tela(Vector3(e.props["posicao"].x, vista.terreno.altura_em(e.props["posicao"].x, e.props["posicao"].z) + 2.6, e.props["posicao"].z))
				_dica.position = p - Vector2(80, 10)
				_dica.size = Vector2(160, 20)
				break



## A câmera universal (CowCamera): quem ela segue, de que jeito, com que suavidade, até onde, e o que a vista
## faz com a perspectiva, a distância, a primeira pessoa e o que tapa a vista.
func _aplicar_camera(delta: float, seg: Variant) -> void:
	_giro_trilho = NAN
	if sim.camera.get("trilho") is Dictionary and _camera_no_trilho(seg):
		return
	var c := CowCamera.agora(sim)
	var vivo := seg is CowEntidade and (seg as CowEntidade).viva
	var alt := func(p: Vector3) -> float: return vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
	# o que a câmera olha
	var g := deg_to_rad(float(c["giro"]))
	var frente := Vector3(-sin(g), 0, -cos(g))
	var lado := Vector3(cos(g), 0, -sin(g))
	var olhar := _alvo_base
	var segue := false
	if bool(c.get("fixa", false)):
		var pv: Variant = c.get("ponto", [0.0, 0.0, 0.0])
		var pt := Vector3(float(pv[0]), float(pv[1]), float(pv[2])) if pv is Array and (pv as Array).size() >= 3 else Vector3.ZERO
		olhar = Vector3(pt.x, alt.call(pt) + pt.y, pt.z)
	elif bool(c.get("livre", false)):
		var v := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
		olhar = _alvo_base + CowControles.para_o_mundo(v, float(c["giro"])) * float(c["zoom"]) * 0.6 * delta
		olhar.y = alt.call(olhar)
	elif vivo:
		var pos: Vector3 = (seg as CowEntidade).props.get("posicao", Vector3.ZERO)
		olhar = Vector3(pos.x, alt.call(pos) + maxf(pos.y, 0.0), pos.z)
		segue = true
	olhar += Vector3(0, float(c.get("altura", 0.0)), 0) + lado * float(c.get("deslocamento_x", 0.0)) + frente * float(c.get("deslocamento_z", 0.0))
	# atrás de quem segue (o giro vai sozinho)
	if segue and bool(c.get("giro_segue", false)) and not sim.camera.has("transicao"):
		var ge := float((seg as CowEntidade).props.get("giro", 0.0)) if (seg as CowEntidade).props.get("giro") is float else 0.0
		var gc := deg_to_rad(float(sim.camera.get("giro", 45.0)))
		sim.camera["giro"] = fposmod(rad_to_deg(lerp_angle(gc, deg_to_rad(ge + 180.0), clampf(delta * 2.5, 0.0, 1.0))), 360.0)
	# suavidade: 0 gruda, 1 vem bem devagar
	var s := clampf(float(c.get("suavidade", 0.6)), 0.0, 1.0)
	var k := 1.0 if s <= 0.001 or bool(c.get("primeira_pessoa", false)) else clampf(delta * (2.0 + 28.0 * (1.0 - s) * (1.0 - s)), 0.0, 1.0)
	var novo := _alvo_base.lerp(olhar, k) if (segue or bool(c.get("fixa", false))) else olhar
	# olhar para outra coisa por um tempo (e voltar)
	var f: Variant = sim.camera.get("foco")
	if f is Dictionary:
		var fd: Dictionary = f
		var fp: Variant = null
		if fd.get("entidade") is CowEntidade and (fd["entidade"] as CowEntidade).viva:
			var pe: Vector3 = (fd["entidade"] as CowEntidade).props.get("posicao", Vector3.ZERO)
			fp = Vector3(pe.x, alt.call(pe) + maxf(pe.y, 0.0) + float(c.get("altura", 0.0)), pe.z)
		elif fd.get("ponto") is Vector3:
			var pp: Vector3 = fd["ponto"]
			fp = Vector3(pp.x, alt.call(pp) + pp.y, pp.z)
		if fp == null or sim.tempo >= float(fd.get("ate", INF)):
			sim.camera["voltando"] = {"t0": sim.tempo, "dur": float(fd.get("ida", 0.8)), "de": sim.camera.get("olhando", novo)}
			sim.camera.erase("foco")
		else:
			var u := clampf((sim.tempo - float(fd["t0"])) / maxf(float(fd.get("ida", 0.8)), 0.001), 0.0, 1.0)
			novo = olhar.lerp(fp, CowCamera.curva(u, "suave"))
			sim.camera["olhando"] = novo
	var vt: Variant = sim.camera.get("voltando")
	if vt is Dictionary and not sim.camera.has("foco"):
		var u2 := (sim.tempo - float(vt["t0"])) / maxf(float(vt["dur"]), 0.001)
		if u2 >= 1.0:
			sim.camera.erase("voltando")
		else:
			var de_v: Variant = vt.get("de")
			novo = (de_v as Vector3).lerp(olhar, CowCamera.curva(u2, "suave")) if de_v is Vector3 else olhar
	# limites do mundo
	var lim: Variant = c.get("limites", [])
	if lim is Array and (lim as Array).size() >= 4:
		novo.x = clampf(novo.x, float(lim[0]), float(lim[2]))
		novo.z = clampf(novo.z, float(lim[1]), float(lim[3]))
	_alvo_base = novo
	vista.alvo = novo
	# como a vista desenha
	var persp := str(c.get("projecao", "orto")) == "perspectiva"
	var pp1 := persp and bool(c.get("primeira_pessoa", false))
	vista.perspectiva = persp
	vista.fov = clampf(float(c.get("fov", 45.0)), 15.0, 110.0)
	vista.inclinacao = clampf(float(c.get("inclinacao", 35.264)), -85.0 if pp1 else 1.0, 89.9 if not pp1 else 85.0)
	vista.primeira_pessoa = pp1
	var dist := float(c.get("distancia", 0.0)) if persp and not pp1 else 0.0
	# quando o chão, uma parede ou um sólido fica entre a câmera e o alvo: chegar mais perto, subir, girar
	# para o lado livre, ou subir e, se não der, chegar perto. Tudo aos poucos, e volta quando o caminho
	# fica livre
	var modo_col := str(c.get("colisao", "nada"))
	var volta := maxf(float(c.get("colisao_volta", 1.0)), 0.05)
	var quem_col: Variant = seg if vivo else null
	var quer_giro := 0.0
	var quer_incl := 0.0
	var quer_dist := dist
	if dist > 0.0 and modo_col != "nada":
		var inc0 := deg_to_rad(vista.inclinacao)
		if _distancia_livre(novo, g, inc0, dist, quem_col) < dist - 0.05:
			if modo_col == "subir" or modo_col == "subir_aproximar":
				for extra: float in [8.0, 16.0, 26.0, 38.0, 52.0]:
					if vista.inclinacao + extra < 89.0 and _distancia_livre(novo, g, deg_to_rad(vista.inclinacao + extra), dist, quem_col) >= dist - 0.05:
						quer_incl = extra
						break
			elif modo_col == "desviar":
				for ang: float in [12.0, -12.0, 25.0, -25.0, 40.0, -40.0, 60.0, -60.0]:
					if _distancia_livre(novo, g + deg_to_rad(ang), inc0, dist, quem_col) >= dist - 0.05:
						quer_giro = ang
						break
			if quer_incl == 0.0 and quer_giro == 0.0 and modo_col != "subir" and modo_col != "desviar":
				quer_dist = _distancia_livre(novo, g, inc0, dist, quem_col)
			elif quer_incl == 0.0 and quer_giro == 0.0:
				quer_dist = _distancia_livre(novo, g, inc0, dist, quem_col)  # sem lugar livre: chega perto
	# perto na hora (não atravessa), longe devagar
	_giro_desvio = move_toward(_giro_desvio, quer_giro, delta * 90.0 * (volta if absf(quer_giro) < absf(_giro_desvio) else 2.0))
	_incl_desvio = move_toward(_incl_desvio, quer_incl, delta * 70.0 * (volta if quer_incl < _incl_desvio else 2.0))
	if dist > 0.0 and modo_col != "nada":
		_dist_col = quer_dist if (quer_dist < _dist_col or _dist_col <= 0.0) else move_toward(_dist_col, quer_dist, delta * maxf(dist, 2.0) * 1.5 * volta)
		dist = minf(dist, _dist_col)
	else:
		_dist_col = 0.0
	if _incl_desvio > 0.01:
		vista.inclinacao = clampf(vista.inclinacao + _incl_desvio, 1.0, 89.0)
	vista.distancia_cam = dist
	# o mouse: solto quando a câmera não prende; uma tela que segura os cliques ou a conversa soltam, e
	# fechou, prende de novo; as caixinhas pedem
	_passo_mouse(delta, c)
	var pedido: Variant = sim.camera.get("mouse_pedido")
	if pedido != null:
		sim.camera.erase("mouse_pedido")
		prender_mouse(pedido == "prender" or (pedido == "alternar" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED))
		_mouse_por_regra = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	sim.camera["mouse_preso"] = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not bool(c.get("prender_mouse", false)) and not _mouse_por_regra:
		prender_mouse(false)
	elif bool(c.get("prender_mouse", false)) and bool(c.get("soltar_com_telas", true)):
		var aberta := _interface_aberta()
		if aberta and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_mouse_soltou_por_tela = true
		elif not aberta and _mouse_soltou_por_tela:
			prender_mouse(true)
	# quem a câmera segue não aparece na primeira pessoa (ela está na cabeça dele)
	var oc: Variant = (seg as CowEntidade).id if pp1 and vivo else null
	if oc != vista.ocultar_chave:
		if vista.ocultar_chave != null:
			sim.mudados[vista.ocultar_chave] = true
		if oc != null:
			sim.mudados[oc] = true
		vista.ocultar_chave = oc
	var obs := str(c.get("obstaculos", "nada"))
	var so_modelos := str(c.get("obstaculos_modelos", "")).strip_edges()
	var olho := novo + Vector3(0, 0.9 - float(c.get("altura", 0.0)) * 0.4, 0)
	var usa := obs in ["transparente", "contorno", "esconder"] and not pp1 and vivo
	vista.linha_visao = {"modo": obs, "alvo": olho, "raio": 1.3} if usa and so_modelos == "" else {}
	# só alguns modelos somem (as árvores, os telhados): as coisas deles que estão no caminho, uma a uma
	_t_ocultos -= delta
	if _t_ocultos <= 0.0:
		_t_ocultos = 0.12
		_ocultar_no_caminho(olho, vista.posicao_camera(), so_modelos if usa else "", obs)


## As coisas dos modelos "modelos" (vírgulas) entre a câmera e o olho ficam com "modo" (transparente,
## contorno ou escondido) enquanto estão no caminho; saindo, voltam.
func _ocultar_no_caminho(olho: Vector3, cam: Vector3, modelos: String, modo: String) -> void:
	var agora := {}
	if modelos != "":
		var nomes := []
		for n: String in modelos.split(","):
			if n.strip_edges() != "":
				nomes.append(n.strip_edges())
		var meio := (olho + cam) * 0.5
		var raio := olho.distance_to(cam) * 0.5 + 2.0
		for e: CowEntidade in sim.perto(meio, raio):
			if not nomes.any(func(nm: String) -> bool: return sim.do_modelo(e, nm)):
				continue
			var p: Vector3 = e.props.get("posicao", Vector3.ZERO)
			var pm := Vector3(p.x, (vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0) + p.y + 1.0, p.z)
			var d := cam - olho
			var t := clampf((pm - olho).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
			if t > 0.05 and pm.distance_to(olho + d * t) < 1.6:
				agora[e.id] = true
	var m := str({"transparente": "transparente", "contorno": "contorno", "esconder": "escondido"}.get(modo, "transparente"))
	for id: Variant in _ocultos_cam:
		if not agora.has(id):
			var e1: CowEntidade = sim.entidades.get(id)
			if e1:
				sim.mudar(e1, "visao", {"modo": "normal", "forca": 0.0, "t0": sim.tempo, "dur": 0.3, "de": CowCamera.transparencia(e1.props.get("visao"), sim.tempo)})
	for id2: Variant in agora:
		if not _ocultos_cam.has(id2):
			var e2: CowEntidade = sim.entidades.get(id2)
			sim.mudar(e2, "visao", {"modo": m, "forca": 0.7, "t0": sim.tempo, "dur": 0.25, "de": 0.0})
	_ocultos_cam = agora


## Até onde a câmera pode ficar, saindo do alvo para trás dela, sem entrar no chão, numa parede, numa
## coisa sólida ou num volume (andando de 25 em 25 cm).
func _distancia_livre(alvo: Vector3, g: float, inc: float, dist: float, quem: Variant) -> float:
	# a cabeça e o peito: os dois precisam aparecer
	return minf(_distancia_livre_de(alvo, g, inc, dist, quem), _distancia_livre_de(alvo - Vector3(0, 0.7, 0), g, inc, dist, quem))


func _distancia_livre_de(alvo: Vector3, g: float, inc: float, dist: float, quem: Variant) -> float:
	var dir := Vector3(sin(g) * cos(inc), sin(inc), cos(g) * cos(inc))
	var passos := clampi(int(dist / 0.25), 4, 48)
	var ter := vista.terreno
	for i in range(1, passos + 1):
		var q := alvo + dir * dist * float(i) / float(passos)
		var chao := ter.altura_em(q.x, q.z) if ter else 0.0
		var bateu := chao + 0.35 > q.y
		if not bateu:
			var rel := q.y - chao
			bateu = sim.bloqueio(quem as CowEntidade if quem is CowEntidade else null, Vector3(q.x, rel, q.z), 0.2, rel) != null
		if bateu:
			return maxf(dist * float(i - 1) / float(passos) - 0.1, 0.5)
	return dist


## "Câmera pelo caminho": a câmera anda no caminho olhando para alguém, um ponto ou quem ela segue.
## Devolve false quando acabou (a câmera volta a ser a de sempre).
func _camera_no_trilho(seg: Variant) -> bool:
	var tr: Dictionary = sim.camera["trilho"]
	var c: Dictionary = tr["c"]
	var u := (sim.tempo - float(tr["t0"])) / float(tr["dur"])
	if u >= 1.0 and not bool(tr.get("repetir", false)):
		sim.camera.erase("trilho")
		return false
	var L := CowCaminho.comprimento(c)
	var pc := CowCaminho.ponto(c, fposmod(u, 1.0) * L if bool(tr.get("repetir", false)) else clampf(u, 0.0, 1.0) * L)
	var chao := func(p: Vector3) -> float: return vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
	var cam := Vector3(pc.x, chao.call(pc) + pc.y, pc.z) if bool(c.get("no_chao", true)) else pc
	var ol: Variant = tr.get("olhar")
	var alvo := _alvo_base
	if ol is CowEntidade and (ol as CowEntidade).viva:
		var po: Vector3 = (ol as CowEntidade).props.get("posicao", Vector3.ZERO)
		alvo = Vector3(po.x, chao.call(po) + po.y + 1.0, po.z)
	elif ol is Vector3:
		alvo = Vector3((ol as Vector3).x, chao.call(ol) + (ol as Vector3).y, (ol as Vector3).z)
	elif seg is CowEntidade and (seg as CowEntidade).viva:
		var ps: Vector3 = (seg as CowEntidade).props.get("posicao", Vector3.ZERO)
		alvo = Vector3(ps.x, chao.call(ps) + ps.y + 1.0, ps.z)
	var d := cam - alvo
	var dist := maxf(d.length(), 0.5)
	vista.alvo = alvo
	vista.perspectiva = true
	vista.primeira_pessoa = false
	vista.distancia_cam = dist
	vista.inclinacao = clampf(rad_to_deg(asin(clampf(d.y / dist, -1.0, 1.0))), 1.0, 89.9)
	_giro_trilho = rad_to_deg(atan2(d.x, d.z))
	vista.linha_visao = {}
	return true


## O zoom dentro dos limites da câmera em uso (ou dos de Letras e zoom).
func _limitar_zoom(z: float) -> float:
	if sim:
		var c := CowCamera.alvo(sim)
		var a := float(c.get("zoom_min", 0.0))
		var b := float(c.get("zoom_max", 0.0))
		if a > 0.0 or b > 0.0:
			return clampf(z, a if a > 0.0 else 1.0, b if b > 0.0 else 1000.0)
	return vista.limitar(z)


## A peça fantasma de "Prévia de construção" (na vista, realçada) e o círculo verde ou vermelho no chão.
var _previa_vista := {}
func _previa_construcao() -> void:
	var pv := sim.previa_construcao
	var quer := {} if pv.is_empty() or not (pv.get("ponto") is Vector3) else {"chave": "_previa_construcao", "modelo": pv["modelo"],
		"props": {"posicao": pv["ponto"], "giro": float(pv.get("giro", 0.0))}}
	if quer == _previa_vista:
		return
	_previa_vista = quer
	if quer.is_empty():
		vista._tirar("_previa_construcao")
		vista.escolhido = null
	else:
		vista.escolhido = "_previa_construcao"
		vista._aplicar(quer)


func _desenhar_previa_construcao() -> void:
	var pv := sim.previa_construcao
	if pv.is_empty() or not (pv.get("ponto") is Vector3):
		return
	var p: Vector3 = pv["ponto"]
	var raio := maxf(vista._raio_de(CowConstrucao.peca_de(projeto, str(pv["modelo"])), null), 0.5)
	var y := vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
	var pts := PackedVector2Array()
	for k in 33:
		var a := k / 32.0 * TAU
		pts.append(vista.posicao_na_tela(Vector3(p.x + cos(a) * raio, y + p.y + 0.05, p.z + sin(a) * raio)))
	_marcas.draw_polyline(pts, Color(0.45, 0.95, 0.5, 0.9) if bool(pv.get("pode", true)) else Color(1.0, 0.35, 0.3, 0.9), 3.0, true)


## F3: o que as regras de combate e poderes fazem, desenhado por cima (áreas, trajetórias, números).
func _desenhar_marcas() -> void:
	if sim == null:
		return
	_desenhar_previa_construcao()
	if not sim.depurar:
		return
	var fonte := get_theme_default_font()
	for m: Dictionary in sim.marcas:
		var falta := float(m["ate"]) - sim.tempo
		match str(m["tipo"]):
			"rastro":
				var a := _tela(m["de"])
				var b := _tela(m["para"])
				_marcas.draw_line(a, b, Color(1, 0.85, 0.3, clampf(falta, 0.1, 1.0)), 2.0)
			"numero":
				var p0: Vector3 = m["onde"]
				var subida := (1.2 - falta) * 0.8
				var sp := _tela(Vector3(p0.x, p0.y + 2.2 + subida, p0.z))
				var cor := Color(1, 0.4, 0.35) if str(m["texto"]).contains("-") else Color(0.5, 1, 0.6)
				cor.a = clampf(falta / 0.6, 0.0, 1.0)
				_marcas.draw_string(fonte, sp - Vector2(30, 0), str(m["texto"]), HORIZONTAL_ALIGNMENT_CENTER, 60, 15, cor)
			"area":
				var c: Vector3 = m["centro"]
				var d: Vector2 = m["dir"]
				var alc := float(m["alcance"])
				var pts := PackedVector2Array()
				match str(m["forma"]):
					"cone":
						var meio := float(m["angulo"]) * 0.5
						pts.append(_tela(c))
						for k in 13:
							var ang := deg_to_rad(-meio + meio * 2.0 * k / 12.0)
							var v := d.rotated(ang) * alc
							pts.append(_tela(c + Vector3(v.x, 0, v.y)))
						pts.append(_tela(c))
					"linha":
						var lado := Vector2(-d.y, d.x) * float(m["largura"]) * 0.5
						for q: Vector2 in [lado, lado + d * alc, -lado + d * alc, -lado, lado]:
							pts.append(_tela(c + Vector3(q.x, 0, q.y)))
					"quadrado":
						for q2: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
							pts.append(_tela(c + Vector3(q2.x * alc, 0, q2.y * alc)))
					_:
						for k2 in 33:
							var a2 := k2 / 32.0 * TAU
							pts.append(_tela(c + Vector3(cos(a2) * alc, 0, sin(a2) * alc)))
				_marcas.draw_polyline(pts, Color(1, 0.3, 0.3, clampf(falta / 0.6, 0.15, 1.0)), 2.0, true)


func _tela(p: Vector3) -> Vector2:
	var y := vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
	return vista.posicao_na_tela(Vector3(p.x, y + p.y, p.z))


## Alguma tela aberta com "Pausa o jogo enquanto aberta" (menu, inventário)?
func _tela_que_pausa() -> bool:
	for id: String in sim.telas_abertas:
		if bool(projeto.telas.get(id, {}).get("pausa", false)):
			return true
	return false
