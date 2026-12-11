class_name CowEspacoMundo
extends HBoxContainer
## O espaço Mundo: pintar o chão, subir e descer o terreno, carimbar entidades e arrumar o lugar.
## Tudo o que se põe aqui existe quando o jogo começa (aperte ▶ Testar para andar dentro).

signal mudou
signal recado(texto: String)

enum F { ESCOLHER, PINTAR, TERRENO, CARIMBAR, APAGAR }
const NOMES := ["Escolher e mover", "Pintar o chão", "Subir e descer", "Carimbar", "Apagar"]
const DICAS := [
	"Clique numa coisa para escolher. Arraste para mudar de lugar. Delete apaga. R gira.",
	"Clique e arraste para pintar o chão do tipo escolhido.",
	"Botão esquerdo sobe, botão direito desce. Com Shift, alisa.",
	"Clique para pôr uma entidade do modelo escolhido. Ela gira um pouco ao acaso, para ficar natural.",
	"Clique numa coisa para tirar ela do mundo.",
]

var painel_letras: CowPainelLetras
var projeto: CowProjeto
var mundo_id := ""
var vista: CowVistaMundo
var ferramenta: int = F.ESCOLHER
var tipo_chao := 0
var pincel := 3.0
var modelo_carimbo := ""

var _terreno: CowTerreno
var _b_ferr: Array[Button] = []
var _dir: VBoxContainer
var _esq_extra: VBoxContainer
var _pe: Label
var _seletor: OptionButton
var _arrastando := false
var _botao := 0
var _escolhido := -1
var _t_malha := 0.0
var _malha_suja := false
var _desfazer: Array = []
var _refazer: Array = []
var _girar_ao_acaso: CheckBox
var _panando := false


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 230
	add_child(esq)
	var ev := VBoxContainer.new()
	esq.add_child(ev)
	ev.add_child(CowTema.titulo("Mundo"))
	_seletor = OptionButton.new()
	_seletor.tooltip_text = "Qual mundo você está editando. Um projeto pode ter vários (fases, cidades, masmorras)."
	_seletor.item_selected.connect(func(i: int) -> void: abrir_mundo(_seletor.get_item_metadata(i)))
	ev.add_child(_seletor)
	var hm := HBoxContainer.new()
	ev.add_child(hm)
	var bn := CowTema.botao("+ Mundo", "Cria outro mundo, com chão vazio")
	bn.pressed.connect(_novo_mundo)
	hm.add_child(bn)
	var bi := CowTema.botao("Começa aqui", "O jogo começa neste mundo")
	bi.pressed.connect(func() -> void:
		projeto.mundo_inicial = mundo_id
		_atualizar_seletor()
		mudou.emit()
		recado.emit("O jogo agora começa em \"%s\"." % projeto.mundos[mundo_id].get("nome", mundo_id)))
	hm.add_child(bi)
	ev.add_child(CowTema.titulo("Ferramentas"))
	for i in NOMES.size():
		var b := CowTema.botao("%d  %s" % [i + 1, NOMES[i]], DICAS[i])
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: escolher_ferramenta(i))
		ev.add_child(b)
		_b_ferr.append(b)
	_esq_extra = VBoxContainer.new()
	ev.add_child(_esq_extra)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(sp)
	ev.add_child(CowTema.titulo("Ver"))
	var hl := HBoxContainer.new()
	ev.add_child(hl)
	var bl := CowTema.botao("Letras", "Ver em letras, como no jogo")
	bl.toggle_mode = true
	bl.button_pressed = true
	var bf := CowTema.botao("Formas", "Ver as formas lisas, para enxergar melhor enquanto edita")
	bf.toggle_mode = true
	bl.pressed.connect(func() -> void:
		vista.letras = true
		bl.button_pressed = true
		bf.button_pressed = false)
	bf.pressed.connect(func() -> void:
		vista.letras = false
		bf.button_pressed = true
		bl.button_pressed = false)
	hl.add_child(bl)
	hl.add_child(bf)
	var bz := CowTema.botao("Letras e zoom…", "Quanto as letras crescem e diminuem quando a câmera chega perto ou se afasta")
	bz.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bz.pressed.connect(func() -> void:
		painel_letras.visible = not painel_letras.visible
		painel_letras.atualizar())
	ev.add_child(bz)
	var hh := HBoxContainer.new()
	ev.add_child(hh)
	hh.add_child(CowTema.rotulo("Hora", 13, CowTema.APAGADO))
	var sh := HSlider.new()
	sh.min_value = 0
	sh.max_value = 24
	sh.step = 0.25
	sh.value = 10
	sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.tooltip_text = "Só para ver como fica de dia e de noite. No jogo, a hora anda sozinha."
	sh.value_changed.connect(func(v: float) -> void: vista.hora = v)
	hh.add_child(sh)

	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	vista = CowVistaMundo.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.focus_mode = Control.FOCUS_CLICK
	vista.gui_input.connect(_mouse)
	meio.add_child(vista)
	painel_letras = CowPainelLetras.new()
	painel_letras.vista = vista
	painel_letras.visible = false
	painel_letras.mudou.connect(func() -> void: mudou.emit())
	vista.add_child(painel_letras)
	painel_letras.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	painel_letras.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_pe = CowTema.rotulo("", 13, CowTema.APAGADO)
	meio.add_child(_pe)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = 300
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(pc)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(_dir)
	add_child(sc)
	escolher_ferramenta(F.ESCOLHER)


func usar_projeto(p: CowProjeto, mid := "") -> void:
	projeto = p
	vista.projeto = p
	vista.config = p.letras
	painel_letras.atualizar()
	CowMalhas.esquecer()
	if mid == "" or not p.mundos.has(mid):
		mid = p.mundo_inicial
	if mid == "" or not p.mundos.has(mid):
		for k in p.mundos:
			mid = k
			break
	if mid == "":
		mid = "inicio"
		p.mundos[mid] = {"id": mid, "nome": "Início", "entidades": []}
	abrir_mundo(mid)


func abrir_mundo(mid: String) -> void:
	mundo_id = mid
	var w: Dictionary = projeto.mundos[mid]
	if not w.has("terreno"):
		w["terreno"] = CowTerreno.novo(48, 1.0).para_json()
	_terreno = CowTerreno.de_json(w["terreno"])
	vista.usar_terreno(_terreno)
	vista.alvo = Vector3.ZERO
	_escolhido = -1
	_desfazer.clear()
	_refazer.clear()
	_atualizar_seletor()
	_sincronizar()
	_mostrar_dir()


func _atualizar_seletor() -> void:
	_seletor.clear()
	var i := 0
	for k in projeto.mundos:
		_seletor.add_item(str(projeto.mundos[k].get("nome", k)) + ("  ★" if k == projeto.mundo_inicial else ""))
		_seletor.set_item_metadata(i, k)
		if k == mundo_id:
			_seletor.selected = i
		i += 1


func _novo_mundo() -> void:
	var id := CowProjeto.id_de("Mundo novo", projeto.mundos)
	projeto.mundos[id] = {"id": id, "nome": "Mundo novo", "entidades": [], "terreno": CowTerreno.novo(48, 1.0).para_json()}
	abrir_mundo(id)
	mudou.emit()
	recado.emit("Mundo novo criado. Pinte o chão e carimbe coisas nele.")


func _entidades() -> Array:
	return projeto.mundos[mundo_id]["entidades"]


func _sincronizar() -> void:
	var lista := []
	var ents := _entidades()
	for i in ents.size():
		var e: Dictionary = ents[i]
		lista.append({"chave": i, "modelo": projeto.resolver_modelo(str(e.get("modelo", ""))), "props": e.get("props", {})})
	vista.escolhido = _escolhido
	vista.sincronizar(lista)


func escolher_ferramenta(f: int) -> void:
	ferramenta = f
	for i in _b_ferr.size():
		_b_ferr[i].button_pressed = i == f
	for c in _esq_extra.get_children():
		c.queue_free()
	match f:
		F.PINTAR:
			_esq_extra.add_child(CowTema.titulo("Tipo de chão"))
			var g := GridContainer.new()
			g.columns = 2
			_esq_extra.add_child(g)
			for i in CowTerreno.TIPOS.size():
				var tp: Dictionary = CowTerreno.TIPOS[i]
				var b := CowTema.botao(tp["nome"], "Pintar com " + tp["nome"].to_lower(), tp["cor"])
				if tp["cor"].get_luminance() < 0.45:
					b.add_theme_color_override("font_color", Color.WHITE)
					b.add_theme_color_override("font_hover_color", Color.WHITE)
				if i == tipo_chao:
					b.text = "● " + tp["nome"]
				b.pressed.connect(func() -> void:
					tipo_chao = i
					escolher_ferramenta(F.PINTAR))
				g.add_child(b)
			_controle_pincel()
		F.TERRENO:
			_controle_pincel()
		F.CARIMBAR:
			_girar_ao_acaso = CheckBox.new()
			_girar_ao_acaso.text = "Girar ao acaso"
			_girar_ao_acaso.button_pressed = true
			_esq_extra.add_child(_girar_ao_acaso)
	_pe.text = "  " + DICAS[f] + "      Botão do meio (ou espaço + arrastar) move a vista · roda aproxima · Q e E giram"
	_mostrar_dir()


func _controle_pincel() -> void:
	var h := HBoxContainer.new()
	h.add_child(CowTema.rotulo("Pincel", 13, CowTema.APAGADO))
	var s := HSlider.new()
	s.min_value = 1
	s.max_value = 10
	s.step = 0.5
	s.value = pincel
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.tooltip_text = "Tamanho do pincel, em metros ( [ e ] também mudam)"
	s.value_changed.connect(func(v: float) -> void: pincel = v)
	h.add_child(s)
	_esq_extra.add_child(h)


# --- mouse e teclado no mundo --------------------------------------------------------

func _mouse(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			vista.aproximar(0.85, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			vista.aproximar(1.0 / 0.85, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_MIDDLE:
			_panando = ev.pressed
			return
		if ev.pressed and (ev.button_index == MOUSE_BUTTON_LEFT or (ev.button_index == MOUSE_BUTTON_RIGHT and ferramenta == F.TERRENO)):
			_botao = ev.button_index
			_arrastando = true
			_comecar(ev.position)
		elif not ev.pressed and _arrastando:
			_arrastando = false
			_terminar()
	elif ev is InputEventMouseMotion:
		if _panando or (Input.is_key_pressed(KEY_SPACE) and ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
			var g := deg_to_rad(vista.giro)
			var lado := Vector3(cos(g), 0, -sin(g))
			var frente := Vector3(-sin(g), 0, -cos(g))
			var k := vista.zoom / maxf(vista.size.y, 1.0)
			vista.alvo -= lado * ev.relative.x * k + frente * (-ev.relative.y) * k / 0.577
			return
		if _arrastando:
			_continuar(ev.position)
		var p: Variant = vista.chao_em(ev.position)
		if p != null:
			_pe.text = "  %s      x %.1f · z %.1f · altura %.1f      Q/E giram · roda aproxima · botão do meio move" % [DICAS[ferramenta], p.x, p.z, p.y]


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit:
		return
	match ev.keycode:
		KEY_Q:
			vista.giro = fposmod(vista.giro - 90.0, 360.0)
		KEY_E:
			vista.giro = fposmod(vista.giro + 90.0, 360.0)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			escolher_ferramenta(ev.keycode - KEY_1)
		KEY_BRACKETLEFT:
			pincel = maxf(pincel - 0.5, 1.0)
		KEY_BRACKETRIGHT:
			pincel = minf(pincel + 0.5, 10.0)
		KEY_DELETE:
			if _escolhido >= 0:
				_lembrar()
				_entidades().remove_at(_escolhido)
				_escolhido = -1
				_sincronizar()
				_mostrar_dir()
				mudou.emit()
		KEY_R:
			if _escolhido >= 0:
				_lembrar()
				var pr: Dictionary = _entidades()[_escolhido]["props"]
				pr["giro"] = fposmod(float(pr.get("giro", 0.0)) + 45.0, 360.0)
				_sincronizar()
				mudou.emit()
		KEY_Z:
			if ev.ctrl_pressed:
				desfazer()
		KEY_Y:
			if ev.ctrl_pressed:
				refazer()
		_:
			return
	get_viewport().set_input_as_handled()


func _comecar(pos: Vector2) -> void:
	_lembrar()
	match ferramenta:
		F.ESCOLHER:
			var k: Variant = vista.entidade_em(pos)
			_escolhido = k if k != null else -1
			_sincronizar()
			_mostrar_dir()
		F.APAGAR:
			var k: Variant = vista.entidade_em(pos)
			if k != null:
				_entidades().remove_at(k)
				_escolhido = -1
				_sincronizar()
				mudou.emit()
		F.CARIMBAR:
			var p: Variant = vista.chao_em(pos)
			if p == null:
				return
			if modelo_carimbo == "" or not projeto.modelos.has(modelo_carimbo):
				recado.emit("Escolha no painel da direita o que carimbar.")
				return
			var props := {"posicao": Vector3(snappedf(p.x, 0.1), 0, snappedf(p.z, 0.1))}
			if _girar_ao_acaso and _girar_ao_acaso.button_pressed:
				props["giro"] = randf() * 360.0
				props["tamanho"] = randf_range(0.9, 1.1)
			_entidades().append({"modelo": modelo_carimbo, "nome": "", "props": props})
			_sincronizar()
			mudou.emit()
		_:
			_continuar(pos)


func _continuar(pos: Vector2) -> void:
	var p: Variant = vista.chao_em(pos)
	if p == null:
		return
	match ferramenta:
		F.ESCOLHER:
			if _escolhido >= 0 and _escolhido < _entidades().size():
				var pr: Dictionary = _entidades()[_escolhido]["props"]
				var y: float = pr.get("posicao", Vector3.ZERO).y
				pr["posicao"] = Vector3(snappedf(p.x, 0.1), y, snappedf(p.z, 0.1))
				_sincronizar()
		F.PINTAR:
			_terreno.pintar(p, pincel, tipo_chao)
			_malha_suja = true
		F.TERRENO:
			if Input.is_key_pressed(KEY_SHIFT):
				_terreno.alisar(p, pincel)
			else:
				_terreno.elevar(p, pincel, 0.12 if _botao == MOUSE_BUTTON_LEFT else -0.12)
			_malha_suja = true


func _terminar() -> void:
	if _malha_suja:
		vista.usar_terreno(_terreno)
		_malha_suja = false
	projeto.mundos[mundo_id]["terreno"] = _terreno.para_json()
	_sincronizar()
	_mostrar_dir()
	mudou.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t_malha -= delta
	if _malha_suja and _t_malha <= 0.0:
		_t_malha = 0.08
		vista.usar_terreno(_terreno)
		_sincronizar()
		_malha_suja = false
	# andar a vista com as setas
	var mv := Vector2(float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP)))
	if mv.length() > 0.0:
		var g := deg_to_rad(vista.giro)
		vista.alvo += (Vector3(cos(g), 0, -sin(g)) * mv.x - Vector3(-sin(g), 0, -cos(g)) * mv.y) * vista.zoom * delta * 0.6


# --- desfazer ----------------------------------------------------------------------

func _lembrar() -> void:
	var w: Dictionary = projeto.mundos[mundo_id]
	w["terreno"] = _terreno.para_json()
	_desfazer.append(CowTipos.para_json(w).duplicate(true))
	if _desfazer.size() > 60:
		_desfazer.pop_front()
	_refazer.clear()


func desfazer() -> void:
	if _desfazer.is_empty():
		recado.emit("Nada para desfazer.")
		return
	_refazer.append(CowTipos.para_json(projeto.mundos[mundo_id]).duplicate(true))
	_restaurar(_desfazer.pop_back())


func refazer() -> void:
	if _refazer.is_empty():
		return
	_desfazer.append(CowTipos.para_json(projeto.mundos[mundo_id]).duplicate(true))
	_restaurar(_refazer.pop_back())


func _restaurar(d: Dictionary) -> void:
	projeto.mundos[mundo_id] = CowTipos.de_json(d)
	_terreno = CowTerreno.de_json(projeto.mundos[mundo_id]["terreno"])
	vista.usar_terreno(_terreno)
	_escolhido = -1
	_sincronizar()
	_mostrar_dir()
	mudou.emit()


# --- painel da direita -------------------------------------------------------------

func _mostrar_dir() -> void:
	if _dir == null or projeto == null:
		return
	for c in _dir.get_children():
		_dir.remove_child(c)
		c.queue_free()
	var w: Dictionary = projeto.mundos[mundo_id]
	if ferramenta == F.CARIMBAR:
		_dir.add_child(CowTema.titulo("O que carimbar"))
		_dir.add_child(CowTema.explica("Os modelos do projeto. A aparência é a peça de cubinhos escolhida no modelo (espaço Lógica, clique no modelo)."))
		for k in projeto.modelos:
			if k == CowProjeto.MUNDO:
				continue
			var m: Dictionary = projeto.modelos[k]
			var tem: bool = str(vista._herdado(k, "aparencia")) != ""
			var b := CowTema.botao(("● " if k == modelo_carimbo else "") + m["nome"] + ("" if tem else "   (sem aparência)"), "Carimbar " + m["nome"])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if not tem:
				b.add_theme_color_override("font_color", CowTema.APAGADO)
			b.pressed.connect(func() -> void:
				modelo_carimbo = k
				_mostrar_dir())
			_dir.add_child(b)
		return
	if _escolhido >= 0 and _escolhido < _entidades().size():
		var e: Dictionary = _entidades()[_escolhido]
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		_dir.add_child(CowTema.titulo("Escolhido"))
		_dir.add_child(CowTema.rotulo(projeto.modelos[mid]["nome"] if projeto.modelos.has(mid) else str(e.get("modelo")), 19))
		_dir.add_child(CowTema.rotulo("Nome (opcional)", 13, CowTema.APAGADO))
		_dir.add_child(CowPainelModelo._campo_texto(str(e.get("nome", "")), func(t: String) -> void:
			e["nome"] = t
			mudou.emit(), 200))
		var pr: Dictionary = e["props"]
		var pos: Vector3 = pr.get("posicao", Vector3.ZERO)
		_dir.add_child(CowTema.explica("Em x %.1f, z %.1f. Arraste para mudar; R gira; Delete apaga." % [pos.x, pos.z]))
		_dir.add_child(CowTema.titulo("Valores só desta"))
		_dir.add_child(CowTema.explica("Por padrão ela começa com os valores do modelo. Escreva aqui para esta ser diferente."))
		for pdef: Dictionary in projeto.propriedades_de(mid):
			if not (pdef.get("tipo") in ["num", "texto"]):
				continue
			var nome: String = pdef["nome"]
			var h := HBoxContainer.new()
			var l := CowTema.rotulo(nome, 13, CowTema.TEXTO if pr.has(nome) else CowTema.APAGADO)
			l.custom_minimum_size.x = 110
			h.add_child(l)
			var cam := CowPainelModelo._campo_texto(CowTipos.texto(pr[nome]) if pr.has(nome) else "", func(t: String) -> void:
				if t.strip_edges() == "":
					pr.erase(nome)
				else:
					pr[nome] = t.replace(",", ".").to_float() if pdef.get("tipo") == "num" else t
				mudou.emit(), 90)
			cam.placeholder_text = CowTipos.texto(pdef.get("inicial"))
			h.add_child(cam)
			_dir.add_child(h)
		return
	_dir.add_child(CowTema.titulo("Mundo"))
	_dir.add_child(CowPainelModelo._campo_texto(str(w.get("nome", mundo_id)), func(t: String) -> void:
		if t.strip_edges() != "":
			w["nome"] = t.strip_edges()
			_atualizar_seletor()
			mudou.emit(), 200, "O nome deste mundo"))
	var conta := {}
	for e: Dictionary in _entidades():
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		var n: String = projeto.modelos[mid]["nome"] if projeto.modelos.has(mid) else "?"
		conta[n] = conta.get(n, 0) + int(e.get("quantidade", 1))
	var linhas := []
	for k in conta:
		linhas.append("%d %s" % [conta[k], k])
	_dir.add_child(CowTema.explica("Aqui existem: " + (", ".join(linhas) if not linhas.is_empty() else "nada ainda") + "."))
	_dir.add_child(CowTema.explica("Escolha uma ferramenta à esquerda. Para andar dentro do mundo, aperte ▶ Testar lá em cima.\n\nO que não tem lugar (sem posição) também existe no jogo, só não aparece: edite em Lógica › Quem existe no começo."))
	_dir.add_child(CowTema.titulo("Tamanho do chão"))
	var ht := HBoxContainer.new()
	for n in [32, 48, 64, 96]:
		var b := CowTema.botao("%d m" % n, "Faz o chão ter %d por %d metros. Diminuir corta as beiras." % [n, n])
		b.pressed.connect(func() -> void:
			_lembrar()
			var novo := CowTerreno.novo(n, 1.0)
			for j in n + 1:
				for i in n + 1:
					var x: float = i - n * 0.5
					var z: float = j - n * 0.5
					novo.alturas[j * (n + 1) + i] = _terreno.altura_em(x, z) if absf(x) <= _terreno.meio() and absf(z) <= _terreno.meio() else 0.0
			for j in n:
				for i in n:
					novo.chao[j * n + i] = _terreno.tipo_em(i - n * 0.5 + 0.5, j - n * 0.5 + 0.5) if absf(i - n * 0.5) < _terreno.meio() and absf(j - n * 0.5) < _terreno.meio() else 0
			_terreno = novo
			_terminar())
		ht.add_child(b)
	_dir.add_child(ht)
