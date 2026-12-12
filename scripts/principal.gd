extends Control
## Cow Engine — editor de cubinhos.
## Monta a tela (barra de cima, ferramentas à esquerda, a vista no meio,
## materiais e tintas à direita) e liga os botões à Vista e ao Modelo.

const OURO := Color("f0b34a")
const TEXTO := Color("d8cfbd")
const FRACO := Color("8d826f")
const PAINEL := Color("15120f")
const BORDA := Color("3a3025")
const FERRAMENTAS := ["Pôr", "Tirar", "Pintar", "Pegar", "Balde"]
const DICAS := [
	"Clique põe cubinho; arrastar espalha na mesma camada",
	"Clique tira cubinho; arrastar tira vários",
	"Clique troca material e tinta do cubinho",
	"Clique num cubinho pega o material e a tinta dele (ou Alt + clique com qualquer ferramenta)",
	"Clique troca todos os cubinhos iguais e encostados",
]
const CUBINHOS_CM := [10.0, 6.0, 5.0, 4.0, 3.0]

var vista: Vista
var _nome: LineEdit
var _b_ferr: Array[Button] = []
var _b_mat: Array[Button] = []
var _b_tinta: Array[Button] = []
var _caixa_mat: VBoxContainer
var _grade_tintas: GridContainer
var _b_letras: Button
var _b_formas: Button
var _b_palco: Button
var _b_espelho: CheckBox
var _janela_peca: JanelaPeca
var _b_bola: CheckBox
var _s_pincel: HSlider
var _l_pincel: Label
var _s_camada: SpinBox
var _s_foto: HSlider
var _conta: Label
var _o_lisa: OptionButton
var _pe: Label
var _onde := ""
var _recado := ""
var _recado_ate := 0.0
var _d_abrir: FileDialog
var _d_foto: FileDialog
var _d_novo: ConfirmationDialog
var _o_cubinho: OptionButton
var _teste := ""
var _quadro := 0
var pasta_pecas := ""  ## quando roda dentro do Cow Studio: a pasta "pecas" do projeto
var projeto: CowProjeto  ## dentro do Cow Studio: o projeto aberto (para a foto do ícone)
var _janela_icone: JanelaIcone
var embutido := false  ## dentro do Cow Studio (sem o nome grande na barra)
var area: CowArea  ## dentro do Studio: as regiões (o explorador à esquerda, o material à direita)


func _ready() -> void:
	theme = CowTema.criar() if embutido else _tema()
	if not embutido:
		var fundo := ColorRect.new()
		fundo.color = Color("0c0b0a")
		fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fundo)

	var tudo := VBoxContainer.new()
	tudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tudo.add_theme_constant_override("separation", 0 if not embutido else 6)
	add_child(tudo)
	tudo.add_child(_barra_de_cima())
	var meio := HBoxContainer.new()
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_theme_constant_override("separation", 0 if not embutido else 8)
	tudo.add_child(meio)
	meio.add_child(_painel_esquerdo())
	vista = Vista.new()
	vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(vista)
	var direito := _painel_direito()
	meio.add_child(direito)
	tudo.add_child(_barra_de_baixo())
	if embutido:
		# dentro do Cow Studio: as mesmas regiões dos outros estúdios (explorador, trabalho, inspetor)
		meio.remove_child(direito)
		remove_child(tudo)
		area = CowArea.montar(self, "Peças", Control.new(), tudo, direito, null, "", {"dir": 270.0, "titulo_dir": "Material e tinta"})

	vista.pegou.connect(func(m: int, t: int) -> void:
		_escolher_material(m)
		_escolher_tinta(t)
		_avisar("Pegou %s, %s" % [Catalogo.material(m).get("nome", "?"), Catalogo.tinta(t).get("nome", "?")]))
	vista.alterou.connect(_atualizar)
	vista.apontou.connect(func(t: String) -> void: _onde = t)
	_fazer_dialogos()
	_ver_letras(true)
	_escolher_ferramenta(0)
	_escolher_material(1)
	_escolher_tinta(5)
	_atualizar()
	_teste = OS.get_environment("COW_TESTE")


func _process(_d: float) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	var dica: String = "Palco: o modelo gira com luz de fogo e de lua. Aperte P para voltar a editar." if vista.palco else DICAS[vista.ferramenta]
	if agora < _recado_ate:
		dica = _recado
	_pe.text = "  %s      Botão direito gira · Roda aproxima · Botão do meio arrasta      %s" % [dica, _onde]
	if _teste != "":
		_quadro += 1
		_rodar_teste()


# --- montagem da tela ------------------------------------------------------------------

func _tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_stylebox("normal", "Button", _caixa(Color("221b14"), Color("4a3d2c")))
	t.set_stylebox("hover", "Button", _caixa(Color("2e251b"), Color("6b5230")))
	t.set_stylebox("pressed", "Button", _caixa(OURO, OURO))
	t.set_stylebox("hover_pressed", "Button", _caixa(OURO, OURO))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color("1a1408"))
	t.set_color("font_hover_pressed_color", "Button", Color("1a1408"))
	t.set_color("font_color", "Label", TEXTO)
	for estado in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(estado, "CheckBox", StyleBoxEmpty.new())
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(cor, "CheckBox", TEXTO)
	return t


func _caixa(cor: Color, borda: Color, largura := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(5)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


func _botao(texto: String, dica := "", alterna := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = dica
	b.toggle_mode = alterna
	b.focus_mode = Control.FOCUS_NONE
	return b


func _titulo(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", CowTema.APAGADO if embutido else OURO)
	l.add_theme_font_size_override("font_size", 12 if embutido else 13)
	if embutido:
		l.add_theme_font_override("font", CowTema.fonte_forte())
	return l


func _painel(largura: float) -> Array:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = largura
	var s := StyleBoxFlat.new()
	s.bg_color = CowTema.PAINEL if embutido else PAINEL
	s.border_color = BORDA
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	if embutido:
		s.set_corner_radius_all(10)
	p.add_theme_stylebox_override("panel", s)
	var rola := ScrollContainer.new()
	rola.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(rola)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	rola.add_child(v)
	return [p, v]


func _barra_de_cima() -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = CowTema.PAINEL if embutido else PAINEL
	s.border_color = BORDA
	s.border_width_bottom = 0 if embutido else 1
	if embutido:
		s.set_corner_radius_all(10)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	var logo := Label.new()
	logo.text = "COW ENGINE"
	logo.add_theme_color_override("font_color", OURO)
	logo.add_theme_font_size_override("font_size", 18)
	if embutido:
		logo.visible = false  # o caminho no alto do Studio já diz onde você está
	h.add_child(logo)
	var esp := Control.new()
	esp.custom_minimum_size.x = 14
	h.add_child(esp)
	var novo := _botao("Novo", "Começa um modelo vazio")
	novo.pressed.connect(func() -> void: _d_novo.popup_centered())
	h.add_child(novo)
	var abrir := _botao("Abrir", "Abre um modelo salvo")
	abrir.pressed.connect(func() -> void: _d_abrir.popup_centered_ratio(0.6))
	h.add_child(abrir)
	var salvar := _botao("Salvar", "Salva na pasta modelos (Ctrl + S)")
	salvar.pressed.connect(_salvar)
	h.add_child(salvar)
	_nome = LineEdit.new()
	_nome.custom_minimum_size.x = 220
	_nome.placeholder_text = "nome do modelo"
	_nome.text_submitted.connect(func(_t: String) -> void: _nome.release_focus())
	h.add_child(_nome)
	_conta = Label.new()
	_conta.add_theme_color_override("font_color", FRACO)
	h.add_child(_conta)
	var mola := Control.new()
	mola.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mola)
	_b_letras = _botao("Letras", "Como aparece no jogo (Tab troca)", true)
	_b_letras.pressed.connect(func() -> void: _ver_letras(true))
	h.add_child(_b_letras)
	_b_formas = _botao("Formas", "Os cubinhos lisos, mais fácil de montar (Tab troca)", true)
	_b_formas.pressed.connect(func() -> void: _ver_letras(false))
	h.add_child(_b_formas)
	_b_palco = _botao("▶ Palco", "Mostra o modelo girando, com luz de fogo e lua (P)", true)
	_b_palco.pressed.connect(func() -> void: _ver_palco(_b_palco.button_pressed))
	h.add_child(_b_palco)
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0"))
	ver.add_theme_color_override("font_color", FRACO)
	ver.visible = not embutido
	h.add_child(ver)
	return p


func _painel_esquerdo() -> Control:
	var pv := _painel(214)
	var v: VBoxContainer = pv[1]
	v.add_child(_titulo("FERRAMENTA"))
	for i in FERRAMENTAS.size():
		var b := _botao("%d  %s" % [i + 1, FERRAMENTAS[i]], DICAS[i], true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_escolher_ferramenta.bind(i))
		v.add_child(b)
		_b_ferr.append(b)

	var bfm := _botao("Formas e mudanças…", "Formas prontas (bola, cilindro, cone...), girar, espelhar, dobrar, torcer, afinar, curvar, cortar, juntar outra peça e variações")
	bfm.pressed.connect(func() -> void:
		if _janela_peca == null:
			_janela_peca = JanelaPeca.new()
			_janela_peca.editor = self
			add_child(_janela_peca)
		_janela_peca.abrir())
	v.add_child(bfm)

	v.add_child(_titulo("PINCEL"))
	_l_pincel = Label.new()
	v.add_child(_l_pincel)
	_s_pincel = HSlider.new()
	_s_pincel.min_value = 1
	_s_pincel.max_value = 8
	_s_pincel.step = 1
	_s_pincel.focus_mode = Control.FOCUS_NONE
	_s_pincel.value_changed.connect(func(x: float) -> void:
		vista.pincel = int(x)
		_atualizar())
	v.add_child(_s_pincel)
	_b_bola = CheckBox.new()
	_b_bola.text = "Pincel redondo (bola)"
	_b_bola.focus_mode = Control.FOCUS_NONE
	_b_bola.toggled.connect(func(x: bool) -> void: vista.bola = x)
	v.add_child(_b_bola)
	_b_espelho = CheckBox.new()
	_b_espelho.text = "Espelho (M)"
	_b_espelho.tooltip_text = "O que você faz de um lado aparece do outro"
	_b_espelho.button_pressed = true
	_b_espelho.focus_mode = Control.FOCUS_NONE
	_b_espelho.toggled.connect(func(x: bool) -> void: vista.espelho = x)
	v.add_child(_b_espelho)
	var bez := CheckBox.new()
	bez.text = "Espelho frente e trás"
	bez.tooltip_text = "O que você faz na frente aparece atrás"
	bez.focus_mode = Control.FOCUS_NONE
	bez.toggled.connect(func(x: bool) -> void: vista.espelho_z = x)
	v.add_child(bez)
	var hr := HBoxContainer.new()
	var lr := Label.new()
	lr.text = "Em volta (cópias)"
	lr.tooltip_text = "Simetria em volta do eixo de pé: 0 desliga; 3 a 8 cópias (flor, estrela, aranha)"
	lr.mouse_filter = Control.MOUSE_FILTER_PASS
	lr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(lr)
	var sr := SpinBox.new()
	sr.min_value = 0
	sr.max_value = 12
	sr.tooltip_text = lr.tooltip_text
	sr.value_changed.connect(func(x: float) -> void: vista.radial = int(x) if x >= 2 else 0)
	sr.get_line_edit().focus_mode = Control.FOCUS_CLICK
	hr.add_child(sr)
	v.add_child(hr)

	v.add_child(_titulo("ALTURA DO CHÃO DE TRABALHO"))
	_s_camada = SpinBox.new()
	_s_camada.min_value = 0
	_s_camada.max_value = Modelo.ALTURA - 1
	_s_camada.tooltip_text = "Sobe o chão onde o primeiro cubinho pousa, para começar no ar (PgUp / PgDn)"
	_s_camada.value_changed.connect(func(x: float) -> void: vista.camada = int(x))
	_s_camada.get_line_edit().focus_mode = Control.FOCUS_CLICK
	v.add_child(_s_camada)

	v.add_child(_titulo("VER DE"))
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for par: Array in [["Frente", 0.0, 0.0], ["Lado", PI / 2.0, 0.0], ["Cima", 0.0, 1.5], ["Livre", 0.7, 0.45]]:
		var b := _botao(par[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: vista.olhar(par[1], par[2]))
		g.add_child(b)
	var enq := _botao("Enquadrar o modelo", "Ajusta a câmera para o modelo caber na tela (F)")
	enq.pressed.connect(func() -> void: vista.enquadrar())
	v.add_child(enq)

	v.add_child(_titulo("SUPERFÍCIE"))
	_o_lisa = OptionButton.new()
	for t: String in ["Cubinhos", "Lisa", "Bem lisa"]:
		_o_lisa.add_item(t)
	_o_lisa.tooltip_text = "Lisa: no jogo, a peça é uma casca que passa entre os cubinhos (bola redonda, rampa, curva), com as letras por cima. Você continua editando em cubinhos; o Palco (P) mostra como fica."
	_o_lisa.item_selected.connect(func(i: int) -> void:
		vista.modelo.lisa = i
		vista.modelo.mudou = true
		vista.redesenhar()
		_atualizar()
		if i > 0 and not vista.palco:
			_avisar("Superfície lisa: veja no Palco (P). Para editar, continua em cubinhos."))
	v.add_child(_o_lisa)
	var bic := _botao("Ícone no inventário…", "Como a peça aparece na casinha do inventário: foto automática, foto do seu jeito ou um desenho seu")
	bic.pressed.connect(abrir_icone)
	v.add_child(bic)

	v.add_child(_titulo("FOTO DE REFERÊNCIA"))
	var f1 := _botao("Carregar foto", "Uma imagem por cima da vista, para montar olhando para ela")
	f1.pressed.connect(func() -> void: _d_foto.popup_centered_ratio(0.6))
	v.add_child(f1)
	_s_foto = HSlider.new()
	_s_foto.min_value = 0.05
	_s_foto.max_value = 0.9
	_s_foto.step = 0.05
	_s_foto.value = 0.4
	_s_foto.focus_mode = Control.FOCUS_NONE
	_s_foto.tooltip_text = "Quanto a foto aparece"
	_s_foto.value_changed.connect(func(x: float) -> void: vista.foto_opacidade(x))
	v.add_child(_s_foto)
	var f2 := _botao("Tirar foto")
	f2.pressed.connect(func() -> void: vista.foto(""))
	v.add_child(f2)

	v.add_child(_titulo("VOLTAR"))
	var h := HBoxContainer.new()
	v.add_child(h)
	var d := _botao("Desfazer", "Ctrl + Z")
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.pressed.connect(_desfazer)
	h.add_child(d)
	var r := _botao("Refazer", "Ctrl + Y")
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.pressed.connect(_refazer)
	h.add_child(r)
	return pv[0]


func abrir_icone() -> void:
	if _janela_icone == null:
		_janela_icone = JanelaIcone.new()
		_janela_icone.editor = self
		add_child(_janela_icone)
	_janela_icone.abrir()


func _painel_direito() -> Control:
	var pv := _painel(250)
	var v: VBoxContainer = pv[1]
	v.add_child(_titulo("MATERIAL  (quais letras)"))
	_caixa_mat = VBoxContainer.new()
	v.add_child(_caixa_mat)
	v.add_child(_titulo("TINTA  (qual cor)"))
	_grade_tintas = GridContainer.new()
	_grade_tintas.columns = 6
	_grade_tintas.add_theme_constant_override("h_separation", 4)
	_grade_tintas.add_theme_constant_override("v_separation", 4)
	v.add_child(_grade_tintas)
	_montar_materiais()
	return pv[0]


## Os botões de material e de tinta, do catálogo (com o que o projeto criou ou mudou).
func _montar_materiais() -> void:
	for b in _b_mat + _b_tinta:
		b.queue_free()
	_b_mat.clear()
	_b_tinta.clear()
	for id: int in Catalogo.ids():
		var m := Catalogo.material(id)
		var b := _botao("%-8s  %s" % [m["nome"], m["rampa"]], "", true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("id", id)
		b.pressed.connect(_escolher_material.bind(id))
		_caixa_mat.add_child(b)
		_b_mat.append(b)
	for i: int in Catalogo.indices_tintas():
		var b := Button.new()
		b.custom_minimum_size = Vector2(33, 30)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = Catalogo.tinta(i)["nome"]
		b.set_meta("id", i)
		b.pressed.connect(_escolher_tinta.bind(i))
		_grade_tintas.add_child(b)
		_b_tinta.append(b)


## Chamado pelo Studio quando o projeto muda materiais ou cores.
func atualizar_materiais() -> void:
	_montar_materiais()
	vista.atualizar_letras()
	_escolher_material(vista.mat)
	_escolher_tinta(vista.tinta)


func _barra_de_baixo() -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = CowTema.FUNDO if embutido else PAINEL
	s.border_color = BORDA
	s.border_width_top = 0 if embutido else 1
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	_pe = Label.new()
	_pe.add_theme_color_override("font_color", FRACO)
	_pe.add_theme_font_size_override("font_size", 13)
	_pe.clip_text = true
	p.add_child(_pe)
	return p


func _fazer_dialogos() -> void:
	DirAccess.make_dir_recursive_absolute(_pasta())
	_d_abrir = FileDialog.new()
	_d_abrir.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_d_abrir.access = FileDialog.ACCESS_FILESYSTEM
	_d_abrir.title = "Abrir modelo"
	_d_abrir.filters = PackedStringArray(["*.cow.json ; Modelo de cubinhos"])
	_d_abrir.current_dir = _pasta()
	_d_abrir.file_selected.connect(_abrir)
	add_child(_d_abrir)
	_d_foto = FileDialog.new()
	_d_foto.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_d_foto.access = FileDialog.ACCESS_FILESYSTEM
	_d_foto.title = "Foto de referência"
	_d_foto.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Imagens"])
	_d_foto.file_selected.connect(func(c: String) -> void:
		_avisar("Foto carregada. Use Frente ou Lado para montar por cima." if vista.foto(c) else "Não consegui abrir essa imagem."))
	add_child(_d_foto)
	_d_novo = ConfirmationDialog.new()
	_d_novo.title = "Novo modelo"
	_d_novo.ok_button_text = "Começar"
	_d_novo.cancel_button_text = "Cancelar"
	var v := VBoxContainer.new()
	var l := Label.new()
	l.text = "Tamanho do cubinho.\nMenor dá mais detalhe e mais trabalho.\nO modelo aberto e não salvo se perde."
	v.add_child(l)
	_o_cubinho = OptionButton.new()
	for cm: float in CUBINHOS_CM:
		_o_cubinho.add_item("%d cm" % int(cm))
	_o_cubinho.select(3)
	v.add_child(_o_cubinho)
	_d_novo.add_child(v)
	_d_novo.confirmed.connect(func() -> void: _novo(CUBINHOS_CM[_o_cubinho.selected] / 100.0))
	add_child(_d_novo)


# --- ações -----------------------------------------------------------------------------

func _pasta() -> String:
	if pasta_pecas != "":
		DirAccess.make_dir_recursive_absolute(pasta_pecas)
		return pasta_pecas
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://modelos")
	return OS.get_executable_path().get_base_dir().path_join("modelos")


func _avisar(texto: String) -> void:
	_recado = texto
	_recado_ate = Time.get_ticks_msec() / 1000.0 + 4.0


func _atualizar() -> void:
	_conta.text = "%d cubinhos de %s cm%s" % [vista.modelo.cubos.size(), str(snappedf(vista.modelo.vox * 100.0, 0.1)).trim_suffix(".0"), "  •  não salvo" if vista.modelo.mudou else ""]
	if _o_lisa:
		_o_lisa.select(clampi(vista.modelo.lisa, 0, 2))
	_l_pincel.text = "Tamanho: %d" % vista.pincel
	_s_pincel.set_value_no_signal(vista.pincel)


func _escolher_ferramenta(i: int) -> void:
	vista.ferramenta = i
	for k in _b_ferr.size():
		_b_ferr[k].button_pressed = k == i


func _escolher_material(m: int) -> void:
	vista.mat = m
	for b in _b_mat:
		b.button_pressed = int(b.get_meta("id")) == m


func _escolher_tinta(t: int) -> void:
	vista.tinta = t
	for b in _b_tinta:
		var k := int(b.get_meta("id"))
		var cor: Color = Catalogo.tinta(k)["cor"]
		var s := _caixa(cor, OURO if k == t else cor.darkened(0.4), 3 if k == t else 1)
		for nome in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(nome, s)


func _ver_letras(sim: bool) -> void:
	vista.letras = sim
	_b_letras.button_pressed = sim
	_b_formas.button_pressed = not sim


func _ver_palco(sim: bool) -> void:
	vista.palco = sim
	_b_palco.button_pressed = sim
	vista.redesenhar()


func _novo(vox: float) -> void:
	var m := Modelo.new()
	m.vox = vox
	vista.trocar_modelo(m)
	_nome.text = ""
	_s_camada.value = 0
	_ver_palco(false)
	_atualizar()
	_avisar("Modelo novo, cubinho de %d cm. Clique no chão para pôr o primeiro." % int(vox * 100.0))


func _abrir(caminho: String) -> void:
	var m := Modelo.abrir(caminho)
	if m == null:
		_avisar("Não consegui abrir esse arquivo.")
		return
	vista.trocar_modelo(m)
	_nome.text = m.nome
	_s_camada.value = 0
	_atualizar()
	_avisar("Aberto: %s" % m.nome)


func _salvar() -> void:
	var nome := _nome.text.strip_edges().validate_filename().replace(" ", "_")
	if nome == "":
		_avisar("Dê um nome ao modelo antes de salvar (caixa ao lado do botão Salvar).")
		_nome.grab_focus()
		return
	vista.modelo.nome = nome
	var caminho := _pasta().path_join(nome + ".cow.json")
	if vista.modelo.salvar(caminho):
		_avisar("Salvo em modelos/%s.cow.json" % nome)
	else:
		_avisar("Não consegui salvar em %s" % caminho)
	_atualizar()


func _desfazer() -> void:
	if vista.modelo.desfazer():
		vista.redesenhar()
		_atualizar()


func _refazer() -> void:
	if vista.modelo.refazer():
		vista.redesenhar()
		_atualizar()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed:
		return
	if k.ctrl_pressed:
		match k.keycode:
			KEY_Z:
				_desfazer()
			KEY_Y:
				_refazer()
			KEY_S:
				_salvar()
		return
	if _nome.has_focus():
		return
	match k.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_escolher_ferramenta(k.keycode - KEY_1)
		KEY_TAB:
			_ver_letras(not vista.letras)
		KEY_P:
			_ver_palco(not vista.palco)
		KEY_M:
			_b_espelho.button_pressed = not _b_espelho.button_pressed
		KEY_F:
			vista.enquadrar()
		KEY_BRACKETLEFT, KEY_MINUS:
			_s_pincel.value = maxf(_s_pincel.value - 1, 1)
		KEY_BRACKETRIGHT, KEY_EQUAL:
			_s_pincel.value = minf(_s_pincel.value + 1, 8)
		KEY_PAGEUP:
			_s_camada.value += 1
		KEY_PAGEDOWN:
			_s_camada.value -= 1
	accept_event()


# --- teste automático (só com COW_TESTE no ambiente) ---------------------------------------

func _rodar_teste() -> void:
	var c := vista.size * 0.5
	match _teste:
		"exemplo":
			if _quadro == 3:
				_abrir(_pasta().path_join("exemplo_guerreiro.cow.json"))
			if _quadro == 12:
				_ver_letras(false)
			if _quadro == 20:
				_ver_letras(true)
				_ver_palco(true)
		"montar":
			if _quadro == 3:
				_novo(0.05)
				_escolher_material(7)
				_escolher_tinta(18)
				_s_pincel.value = 3
				_ver_letras(false)
			if _quadro == 6:
				vista.comecar_traco(c + Vector2(40, 60))
				vista.arrastar_traco(c + Vector2(90, 80))
				vista.arrastar_traco(c + Vector2(140, 100))
				vista.soltar_traco()
			if _quadro == 9:
				_escolher_tinta(14)
				_s_pincel.value = 2
				vista.comecar_traco(c + Vector2(90, 60))
				vista.soltar_traco()
				vista.comecar_traco(c + Vector2(90, 40))
				vista.soltar_traco()
			if _quadro == 12:
				_escolher_ferramenta(2)
				_escolher_tinta(6)
				_s_pincel.value = 1
				vista.comecar_traco(c + Vector2(140, 95))
				vista.soltar_traco()
			if _quadro == 14:
				_escolher_ferramenta(1)
				vista.comecar_traco(c + Vector2(45, 62))
				vista.soltar_traco()
				print("cubinhos depois de tirar: ", vista.modelo.cubos.size())
			if _quadro == 16:
				_desfazer()
				print("depois de desfazer: ", vista.modelo.cubos.size())
				_nome.text = "_teste"
				_salvar()
				var m := Modelo.abrir(_pasta().path_join("_teste.cow.json"))
				print("relido do arquivo: ", m.cubos.size() if m else -1)
				_s_camada.value = 6
				_escolher_ferramenta(0)
				vista._mostrar_cursor(c + Vector2(-120, 40))
			if _quadro == 22:
				_ver_letras(true)


## O nome da peça aberta (para o caminho no alto do Studio).
func elemento_atual() -> String:
	return _nome.text if _nome and _nome.text != "" else "(peça nova)"
