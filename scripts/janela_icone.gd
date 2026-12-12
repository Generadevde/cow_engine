class_name JanelaIcone
extends Window
## O ícone da peça no inventário (editor de cubinhos): a foto automática, a foto do seu jeito (ângulo e
## distância escolhidos na mão) ou um desenho seu, 32 × 32. Fica no arquivo da peça (Modelo.icone) e
## vale quando a peça é salva. Veja CowIcones.

const MODOS := ["auto", "manual", "desenho"]
const NOMES_MODOS := ["Foto automática", "Foto do meu jeito", "Desenho meu"]
const NOMES_FERR := {"lapis": "Lápis", "borracha": "Borracha", "balde": "Balde", "pegar": "Pegar cor"}

var editor: Control  ## o editor de cubinhos (principal.gd)
var _icones: CowIcones
var _prev: TextureRect
var _prev_peq: TextureRect
var _modo: OptionButton
var _letras: CheckBox
var _estado: Label
var _caixa_manual: VBoxContainer
var _caixa_desenho: VBoxContainer
var _s_giro: HSlider
var _s_inc: HSlider
var _s_perto: HSlider
var _s_rolar: HSlider
var _desenho: CowDesenhoIcone
var _b_ferr := {}
var _cor: ColorPickerButton
var _amostras: HFlowContainer
var _d_imagem: FileDialog
var _arrasto: Variant = null
var _montando := false


func _ready() -> void:
	title = "Ícone no inventário"
	size = Vector2i(520, 820)
	min_size = Vector2i(420, 480)
	close_requested.connect(func() -> void: hide())
	_icones = CowIcones.new()
	add_child(_icones)
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fundo.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)

	var ex := Label.new()
	ex.text = "No inventário, a casinha de um item com esta peça mostra este ícone (ou ponha o nome da peça no campo \"icone\" do item). Vale depois de salvar a peça."
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ex.custom_minimum_size.x = 380
	ex.add_theme_color_override("font_color", Color(0.75, 0.77, 0.82))
	v.add_child(ex)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	_prev = _casinha(192)
	_prev.gui_input.connect(_mouse_previa)
	_prev.tooltip_text = "Foto do meu jeito: arraste para girar; a roda aproxima"
	h.add_child(_prev.get_parent())
	var lado := VBoxContainer.new()
	lado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lado)
	lado.add_child(_titulo("COMO É"))
	_modo = OptionButton.new()
	for t: String in NOMES_MODOS:
		_modo.add_item(t)
	_modo.item_selected.connect(func(_i: int) -> void: _mudou())
	lado.add_child(_modo)
	_letras = CheckBox.new()
	_letras.text = "Foto em letras"
	_letras.tooltip_text = "A foto com as letras do jogo. Sem marcar, sai em formas, que se leem melhor pequenas."
	_letras.toggled.connect(func(_b: bool) -> void: _mudou())
	lado.add_child(_letras)
	lado.add_child(_titulo("NA CASINHA"))
	_prev_peq = _casinha(48)
	lado.add_child(_prev_peq.get_parent())
	_estado = Label.new()
	_estado.add_theme_color_override("font_color", Color(0.6, 0.62, 0.68))
	_estado.add_theme_font_size_override("font_size", 12)
	lado.add_child(_estado)

	_caixa_manual = VBoxContainer.new()
	v.add_child(_caixa_manual)
	_caixa_manual.add_child(_titulo("FOTO DO MEU JEITO"))
	_s_giro = _deslizar(_caixa_manual, "Girar", -180.0, 180.0, 1.0)
	_s_inc = _deslizar(_caixa_manual, "De cima ou de baixo", -80.0, 89.0, 1.0)
	_s_perto = _deslizar(_caixa_manual, "Aproximar", 0.3, 4.0, 0.05)
	_s_rolar = _deslizar(_caixa_manual, "Deitar na casinha", -180.0, 180.0, 1.0)
	var dica := Label.new()
	dica.text = "Ou arraste na foto (a roda aproxima)."
	dica.add_theme_color_override("font_color", Color(0.6, 0.62, 0.68))
	_caixa_manual.add_child(dica)
	var bauto := Button.new()
	bauto.text = "Começar do automático"
	bauto.pressed.connect(func() -> void:
		_montando = true
		_s_giro.value = CowIcones.GIRO_AUTO
		_s_inc.value = CowIcones.INCLINACAO_AUTO
		_s_perto.value = 1.0
		_s_rolar.value = CowIcones.rolar_auto(CowMalhas.de_cubos(_modelo().cubos, _modelo().vox).get_aabb()) if not _modelo().cubos.is_empty() else 0.0
		_montando = false
		_mudou())
	_caixa_manual.add_child(bauto)

	_caixa_desenho = VBoxContainer.new()
	v.add_child(_caixa_desenho)
	_caixa_desenho.add_child(_titulo("DESENHO MEU (32 × 32)"))
	var hf := HBoxContainer.new()
	_caixa_desenho.add_child(hf)
	for f: String in CowDesenhoIcone.FERRAMENTAS:
		var b := Button.new()
		b.text = NOMES_FERR[f]
		b.toggle_mode = true
		b.pressed.connect(_escolher_ferramenta.bind(f))
		hf.add_child(b)
		_b_ferr[f] = b
	var hc := HBoxContainer.new()
	_caixa_desenho.add_child(hc)
	_cor = ColorPickerButton.new()
	_cor.custom_minimum_size = Vector2(56, 28)
	_cor.color = Color(0.9, 0.9, 0.9)
	_cor.edit_alpha = false
	_cor.tooltip_text = "A cor do lápis e do balde"
	_cor.color_changed.connect(func(c: Color) -> void: _desenho.cor = c)
	hc.add_child(_cor)
	_amostras = HFlowContainer.new()
	_amostras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc.add_child(_amostras)
	_desenho = CowDesenhoIcone.new()
	_desenho.custom_minimum_size = Vector2(384, 384)
	_desenho.mudou.connect(_salvar_desenho)
	_desenho.cor_pegada.connect(func(c: Color) -> void:
		_cor.color = c
		_escolher_ferramenta("lapis"))
	_caixa_desenho.add_child(_desenho)
	var dd := Label.new()
	dd.text = "Botão esquerdo usa a ferramenta; o direito apaga."
	dd.add_theme_color_override("font_color", Color(0.6, 0.62, 0.68))
	_caixa_desenho.add_child(dd)
	var hb := HBoxContainer.new()
	_caixa_desenho.add_child(hb)
	for par: Array in [["Desfazer", _desfazer], ["Limpar", _limpar], ["Começar da foto", _da_foto], ["Trazer imagem…", func() -> void: _d_imagem.popup_centered_ratio(0.6)]]:
		var b2 := Button.new()
		b2.text = par[0]
		b2.pressed.connect(par[1])
		hb.add_child(b2)
	_d_imagem = FileDialog.new()
	_d_imagem.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_d_imagem.access = FileDialog.ACCESS_FILESYSTEM
	_d_imagem.title = "Uma imagem para o ícone"
	_d_imagem.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Imagens"])
	_d_imagem.file_selected.connect(_trazer)
	add_child(_d_imagem)
	_escolher_ferramenta("lapis")


func _titulo(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.95, 0.72, 0.3))
	l.add_theme_font_size_override("font_size", 12)
	return l


## Uma prévia com o fundo de uma casinha de inventário.
func _casinha(lado: float) -> TextureRect:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.16, 0.17, 0.2)
	st.border_color = Color(1, 1, 1, 0.28)
	st.set_border_width_all(1)
	st.set_content_margin_all(lado * 0.06)
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(lado, lado)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.add_child(t)
	return t


func _deslizar(pai: Control, nome: String, de: float, ate: float, passo: float) -> HSlider:
	var h := HBoxContainer.new()
	pai.add_child(h)
	var l := Label.new()
	l.text = nome
	l.custom_minimum_size.x = 150
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var n := Label.new()
	n.custom_minimum_size.x = 44
	h.add_child(n)
	s.value_changed.connect(func(x: float) -> void:
		n.text = str(snappedf(x, passo))
		if not _montando:
			_mudou())
	return s


## Abre com o ícone da peça que está no editor.
func abrir() -> void:
	var aj := CowIcones.ajustes(_modelo().icone)
	_montando = true
	_modo.select(maxi(MODOS.find(aj["modo"]), 0))
	_letras.button_pressed = bool(aj["letras"])
	_s_giro.value = float(aj["giro"])
	_s_inc.value = float(aj["inclinacao"])
	_s_perto.value = float(aj["perto"])
	_s_rolar.value = float(aj["rolar"]) if _modelo().icone.has("rolar") or _modelo().cubos.is_empty() else CowIcones.rolar_auto(CowMalhas.de_cubos(_modelo().cubos, _modelo().vox).get_aabb())
	var img := CowIcones.desenho_de(_modelo().icone)
	if img:
		_desenho.usar(img, false)
	else:
		_desenho.limpar(false)
	_montando = false
	_amostras_de_cores()
	_mostrar_partes()
	_pedir()
	popup_centered()


func _modelo() -> Modelo:
	return editor.vista.modelo


func _mostrar_partes() -> void:
	var m := str(MODOS[_modo.selected])
	_caixa_manual.visible = m == "manual"
	_caixa_desenho.visible = m == "desenho"
	_letras.disabled = m == "desenho"
	var filtro := CanvasItem.TEXTURE_FILTER_NEAREST if m == "desenho" else CanvasItem.TEXTURE_FILTER_LINEAR
	_prev.texture_filter = filtro
	_prev_peq.texture_filter = filtro


## O que está nos controles, no jeito guardado na peça (o que não mudou fica).
func _mudou() -> void:
	if _montando:
		return
	var d: Dictionary = _modelo().icone.duplicate()
	d["modo"] = MODOS[_modo.selected]
	d["letras"] = _letras.button_pressed
	if d["modo"] == "manual" or d.has("giro"):
		d["giro"] = _s_giro.value
		d["inclinacao"] = _s_inc.value
		d["perto"] = _s_perto.value
		d["rolar"] = _s_rolar.value
	if d["modo"] == "auto" and not bool(d["letras"]) and not d.has("desenho") and not d.has("giro"):
		d = {}
	_guardar(d)
	_mostrar_partes()
	_pedir()


func _guardar(d: Dictionary) -> void:
	_modelo().icone = d
	_modelo().mudou = true
	if editor.has_method("_atualizar"):
		editor.call("_atualizar")


func _pedir() -> void:
	if editor.get("projeto") == null:
		_estado.text = "Abra pelo Cow Studio para ver a foto."
		return
	_icones.projeto = editor.get("projeto")
	_estado.text = "fazendo a foto…"
	var m := _modelo()
	_icones.foto_de(m.cubos, m.vox, m.lisa, m.icone, func(t: Texture2D) -> void:
		_prev.texture = t
		_prev_peq.texture = t
		if t == null:
			_estado.text = "desenhe alguma coisa" if MODOS[_modo.selected] == "desenho" else ("sem foto aqui (sem placa de vídeo)" if not m.cubos.is_empty() else "a peça está vazia")
		else:
			_estado.text = "não salvo: salve a peça" if m.mudou else "")


func _mouse_previa(ev: InputEvent) -> void:
	if MODOS[_modo.selected] == "desenho":
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_arrasto = mb.position if mb.pressed else null
			if mb.pressed and MODOS[_modo.selected] == "auto":
				# arrastar a foto automática passa para "do meu jeito", começando dela
				_montando = true
				_modo.select(1)
				_montando = false
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if MODOS[_modo.selected] == "auto":
				_montando = true
				_modo.select(1)
				_montando = false
			_s_perto.value *= 1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
			_mudou()
	elif ev is InputEventMouseMotion and _arrasto is Vector2:
		var d: Vector2 = (ev as InputEventMouseMotion).position - (_arrasto as Vector2)
		_arrasto = (ev as InputEventMouseMotion).position
		_montando = true
		_s_giro.value = wrapf(_s_giro.value - d.x * 0.8, -180.0, 180.0)
		_s_inc.value = clampf(_s_inc.value + d.y * 0.6, -80.0, 89.0)
		_montando = false
		_mudou()


func _escolher_ferramenta(f: String) -> void:
	_desenho.ferramenta = f
	for k: String in _b_ferr:
		(_b_ferr[k] as Button).button_pressed = k == f


## As cores para clicar: as tintas da peça e as do desenho.
func _amostras_de_cores() -> void:
	for c in _amostras.get_children():
		c.queue_free()
	var cores: Array = []
	var vistas := {}
	for x: int in _modelo().cubos.values():
		@warning_ignore("integer_division")
		var t := x % 64
		if vistas.has(t):
			continue
		vistas[t] = true
		var tt := Catalogo.tinta(t)
		if tt.has("cor"):
			cores.append(tt["cor"])
		if cores.size() >= 10:
			break
	for c: Color in _desenho.cores_usadas(8):
		if not cores.any(func(o: Color) -> bool: return o.is_equal_approx(c)):
			cores.append(c)
	cores.append_array([Color(0.95, 0.95, 0.95), Color(0.08, 0.08, 0.1)])
	for c: Color in cores:
		var b := Button.new()
		b.custom_minimum_size = Vector2(22, 22)
		var st := StyleBoxFlat.new()
		st.bg_color = c
		st.border_color = Color(1, 1, 1, 0.3)
		st.set_border_width_all(1)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("pressed", st)
		b.pressed.connect(func() -> void:
			_cor.color = c
			_desenho.cor = c
			if _desenho.ferramenta in ["borracha", "pegar"]:
				_escolher_ferramenta("lapis"))
		_amostras.add_child(b)


func _salvar_desenho() -> void:
	var d: Dictionary = _modelo().icone.duplicate()
	d["modo"] = "desenho"
	if _desenho.vazio():
		d.erase("desenho")
	else:
		d["desenho"] = CowIcones.desenho_para_texto(_desenho.imagem)
	_guardar(d)
	_pedir()


func _desfazer() -> void:
	if _desenho.desfazer():
		_salvar_desenho()


func _limpar() -> void:
	_desenho.limpar()
	_salvar_desenho()


## Começa o desenho pela foto (do jeito escolhido, ou a automática), para retocar.
func _da_foto() -> void:
	if editor.get("projeto") == null:
		return
	var aj: Dictionary = _modelo().icone.duplicate()
	aj["modo"] = "manual" if aj.has("giro") else "auto"
	_estado.text = "fazendo a foto…"
	_icones.foto_de(_modelo().cubos, _modelo().vox, _modelo().lisa, aj, func(t: Texture2D) -> void:
		if t == null:
			_estado.text = "sem foto aqui (sem placa de vídeo)"
			return
		var img := t.get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(CowDesenhoIcone.LADO, CowDesenhoIcone.LADO, Image.INTERPOLATE_BILINEAR)
		# bordas firmes, como desenho de pontinhos
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(c.r / maxf(c.a, 0.01), c.g / maxf(c.a, 0.01), c.b / maxf(c.a, 0.01), 1.0) if c.a >= 0.45 else Color(0, 0, 0, 0))
		_desenho.usar(img)
		_amostras_de_cores()
		_salvar_desenho(), "desenho")


func _trazer(caminho: String) -> void:
	var img := Image.load_from_file(caminho)
	if img == null or img.is_empty():
		_estado.text = "Não consegui abrir essa imagem."
		return
	_desenho.usar(img)
	_amostras_de_cores()
	_salvar_desenho()
