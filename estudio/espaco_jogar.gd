class_name CowJogar
extends Control
## O espaço Jogar: o jogo do projeto rodando de verdade, no mundo escolhido, com as regras do
## espaço Lógica. Esc ou "Parar" volta para onde você estava.

signal parou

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
var _t_chao := 0.0


func _ready() -> void:
	vista = CowVistaMundo.new()
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vista)
	var fundo := PanelContainer.new()
	fundo.add_theme_stylebox_override("panel", CowTema.caixa(Color(0, 0, 0, 0.55), Color.TRANSPARENT, 8, 6))
	fundo.position = Vector2(12, 10)
	add_child(fundo)
	_topo = CowTema.rotulo("", 16)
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
	_dica = CowTema.rotulo("", 15, CowTema.AMBAR)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_color_override("font_shadow_color", Color.BLACK)
	_dica.add_theme_constant_override("shadow_offset_x", 1)
	_dica.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_dica)


func comecar(p: CowProjeto, mid: String) -> void:
	projeto = p
	mundo_id = mid if p.mundos.has(mid) else p.mundo_inicial
	vista.projeto = p
	vista.config = p.letras
	CowMalhas.esquecer()
	var w: Dictionary = p.mundos.get(mundo_id, {})
	vista.usar_terreno(CowTerreno.de_json(w.get("terreno")))
	sim = CowSim.new(p, randi())
	sim.registrou.connect(_novo_registro)
	sim.iniciar(mundo_id)
	if sim.terreno:
		vista.usar_terreno(sim.terreno)
	_versao_chao = sim.terreno_versao
	_linhas.clear()
	_registro.text = ""
	vista.alvo = Vector3.ZERO
	vista.pular_zoom(16.0)
	focus_mode = Control.FOCUS_ALL
	if is_visible_in_tree():
		grab_focus()


func parar() -> void:
	sim = null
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
	if sim and ev is InputEventMouseButton and ev.pressed and bool(projeto.letras.get("rodinha", true)):
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var f := 0.88 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88
			sim.camera["zoom"] = vista.limitar(float(sim.camera.get("zoom", 16.0)) * f)
			accept_event()
			return
	_tecla(ev)


func _unhandled_key_input(ev: InputEvent) -> void:
	if is_visible_in_tree():
		_tecla(ev)


func _tecla(ev: InputEvent) -> void:
	if sim == null or not (ev is InputEventKey) or ev.echo:
		return
	if ev.keycode == KEY_ESCAPE and ev.pressed:
		parou.emit()
		accept_event()
		return
	var nome := nome_da_tecla(ev)
	if ev.pressed:
		_apertadas[nome] = true
		sim.teclas = _apertadas.duplicate()
		sim.tecla(nome)
	else:
		_apertadas.erase(nome)
		sim.teclas = _apertadas.duplicate()
	accept_event()


func _process(delta: float) -> void:
	if sim == null:
		return
	sim.teclas = _apertadas.duplicate()
	sim.avancar(minf(delta, 0.1))
	# o chão mudou pelas regras (cavar, construir terreno...): refaz a malha, no máximo 10 vezes por segundo
	_t_chao -= delta
	if sim.terreno and sim.terreno_versao != _versao_chao and _t_chao <= 0.0:
		_versao_chao = sim.terreno_versao
		_t_chao = 0.1
		vista.usar_terreno(sim.terreno)
	var quem: Variant = sim.camera.get("seguir")
	vista.esconder_por = quem.props.get("posicao") if (quem is CowEntidade and quem.viva) else null
	vista.sincronizar(sim.entidades.values())
	# efeitos pedidos pelas regras (caixinha Mostrar efeito)
	for r: Dictionary in sim.visuais:
		var pos: Vector3 = r.get("ponto", Vector3.ZERO)
		var onde := Vector3(pos.x, (vista.terreno.altura_em(pos.x, pos.z) if vista.terreno else 0.0) + pos.y, pos.z)
		vista.soltar_efeito(projeto.resolver_efeito(str(r["efeito"])), onde, float(r.get("duracao", 0.0)), r.get("entidade") if r.get("seguir", false) else null)
	sim.visuais.clear()
	vista.hora = fposmod(sim.tempo / float(projeto.calendario["segundos_por_hora"]), float(projeto.calendario["horas_por_dia"]))
	var seg: Variant = sim.camera.get("seguir")
	var foco := Vector3.ZERO
	if seg is CowEntidade and seg.viva:
		var pos: Vector3 = seg.props.get("posicao", Vector3.ZERO)
		foco = Vector3(pos.x, vista.terreno.altura_em(pos.x, pos.z) if vista.terreno else 0.0, pos.z)
		vista.alvo = vista.alvo.lerp(foco, clampf(delta * 6.0, 0.0, 1.0))
	sim.camera["zoom"] = vista.limitar(float(sim.camera.get("zoom", 16.0)))
	vista.zoom_alvo = sim.camera["zoom"]
	vista.giro = float(sim.camera.get("giro", 45.0))
	_topo.text = "Dia %d · %02d h · %s        Esc para parar" % [sim.dia(), sim.hora(), sim.estacao()]
	var txt := []
	for l: Array in _linhas:
		l[1] -= delta
		if l[1] > 0.0:
			txt.append(l[0])
	_linhas = _linhas.filter(func(l: Array) -> bool: return l[1] > 0.0)
	_registro.text = "\n".join(txt)
	_registro.position = Vector2(18, size.y - 30 - 22 * txt.size())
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
