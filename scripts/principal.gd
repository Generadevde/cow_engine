extends Control
## Cow Engine — editor de cubinhos.
## Monta a tela (em cima: a peça e uma barra de ferramentas com ícones; no meio, a vista com uma pessoa
## de 1,8 m para comparar o tamanho; à direita, o inspetor: material, cor e o resto) e liga os botões à
## Vista e ao Modelo. A peça se salva sozinha (com o Studio, ao trocar de peça e ao sair).

signal salvou(caminho: String)  ## a peça foi gravada na pasta (o Studio atualiza a lista)

const OURO := Color("f0b34a")
const TEXTO := Color("d8cfbd")
const FRACO := Color("8d826f")
const PAINEL := Color("15120f")
const BORDA := Color("3a3025")
const FERRAMENTAS := ["Lápis", "Borracha", "Pintar", "Conta-gotas", "Balde"]
const ICONES_FERR := ["lapis", "borracha", "pintar", "conta_gotas", "balde"]
const DICAS := [
	"Lápis: clique põe cubinho; arraste para pôr vários na mesma camada",
	"Borracha: clique tira cubinho; arraste para tirar vários",
	"Pintar: troca a cor de cubinhos que já existem (para pôr cubinhos, use o Lápis)",
	"Conta-gotas: clique num cubinho para pegar o material e a cor dele (Alt + clique faz o mesmo com qualquer ferramenta)",
	"Balde: troca a cor de um grupo de cubinhos iguais e encostados (clique num deles)",
]
const DICAS_FERR := [
	"Lápis (1): põe cubinhos. Arraste para pôr vários na mesma camada.",
	"Borracha (2): tira cubinhos.",
	"Pintar (3): troca a cor dos cubinhos em que você passa.",
	"Conta-gotas (4): pega o material e a cor de um cubinho.",
	"Balde (5): troca a cor de um grupo de cubinhos iguais e encostados.",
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
var _b_espelho: Button
var _b_espelho_z: Button
var _b_pessoa: Button
var _o_ver: OptionButton
var _d_nome: ConfirmationDialog
var _e_nome: LineEdit
var _salvo_como := ""  ## o nome com que esta peça está salva na pasta ("" = ainda não foi salva)
var _janela_peca: JanelaPeca
var _b_bola: Button
var _s_pincel: HSlider
var _l_pincel: Label
var _s_camada: SpinBox
var _s_foto: HSlider
var _conta: Label  ## o tamanho da peça, em cima da vista
var _estado: Label  ## salva ou não
var _o_lisa: OptionButton
var _pe: Label
var _onde := ""
var _recado := ""
var _recado_ate := 0.0
var _d_abrir: FileDialog
var _d_foto: FileDialog
var _d_novo: ConfirmationDialog
var _o_cubinho: OptionButton
var _o_nome_novo: LineEdit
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
	tudo.add_child(_barra_ferramentas())
	var meio := HBoxContainer.new()
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_theme_constant_override("separation", 0 if not embutido else 8)
	tudo.add_child(meio)
	vista = Vista.new()
	vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(vista)
	_conta = Label.new()
	_conta.position = Vector2(12, 8)
	_conta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conta.add_theme_color_override("font_color", Color(TEXTO, 0.85))
	_conta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_conta.add_theme_constant_override("shadow_offset_x", 1)
	_conta.add_theme_constant_override("shadow_offset_y", 1)
	vista.add_child(_conta)
	var direito := _painel_direito()
	meio.add_child(direito)
	tudo.add_child(_barra_de_baixo())
	if embutido:
		# dentro do Cow Studio: as mesmas regiões dos outros estúdios (explorador, trabalho, inspetor)
		meio.remove_child(direito)
		remove_child(tudo)
		area = CowArea.montar(self, "Peças", Control.new(), tudo, direito, null, "", {"dir": 280.0, "titulo_dir": "Inspetor"})

	vista.pegou.connect(func(m: int, t: int) -> void:
		_escolher_material(m)
		_escolher_tinta(t)
		_avisar("Pegou %s, %s" % [Catalogo.material(m).get("nome", "?"), Catalogo.tinta(t).get("nome", "?")]))
	vista.alterou.connect(func() -> void:
		if _nome.text.strip_edges() == "" and not vista.modelo.cubos.is_empty():
			_dar_nome_automatico()
		_atualizar())
	vista.apontou.connect(func(t: String) -> void: _onde = t)
	vista.aviso.connect(_avisar)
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
	var lp := Label.new()
	lp.text = "Peça"
	lp.add_theme_color_override("font_color", FRACO)
	h.add_child(lp)
	_nome = LineEdit.new()
	_nome.custom_minimum_size.x = 200
	_nome.placeholder_text = "nome da peça"
	_nome.tooltip_text = "O nome do arquivo da peça. A peça se salva sozinha; mudar o nome aqui e salvar troca o nome do arquivo."
	_nome.text_submitted.connect(func(_t: String) -> void:
		_nome.release_focus()
		_salvar())
	h.add_child(_nome)
	var salvar := _com_texto(_botao_icone("salvar", "Salvar a peça (Ctrl + S). Ela também se salva sozinha com o projeto."), "Salvar")
	salvar.pressed.connect(_salvar)
	h.add_child(salvar)
	var novo := _botao_icone("novo", "Peça nova")
	novo.pressed.connect(func() -> void:
		_o_nome_novo.text = _nome_livre()
		_d_novo.popup_centered())
	h.add_child(novo)
	var abrir := _botao_icone("pasta", "Abrir uma peça salva")
	abrir.pressed.connect(func() -> void: _d_abrir.popup_centered_ratio(0.6))
	h.add_child(abrir)
	_estado = Label.new()
	_estado.add_theme_color_override("font_color", FRACO)
	h.add_child(_estado)
	var mola := Control.new()
	mola.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mola)
	_b_letras = _botao("Letras", "Como aparece no jogo (Tab troca)", true)
	_b_letras.pressed.connect(func() -> void: _ver_letras(true))
	h.add_child(_b_letras)
	_b_formas = _botao("Formas", "Os cubinhos lisos, mais fácil de montar (Tab troca)", true)
	_b_formas.pressed.connect(func() -> void: _ver_letras(false))
	h.add_child(_b_formas)
	_b_palco = _com_texto(_botao_icone("palco", "Palco: a peça girando, com luz de fogo e lua, como no jogo (P)", true), "Palco")
	_b_palco.pressed.connect(func() -> void: _ver_palco(_b_palco.button_pressed))
	h.add_child(_b_palco)
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0"))
	ver.add_theme_color_override("font_color", FRACO)
	ver.visible = not embutido
	h.add_child(ver)
	return p


## A barra de ferramentas: ícones (lápis, borracha, pintar, conta-gotas, balde), o tamanho do pincel,
## o espelho, formas prontas, desfazer e de onde olhar.
func _barra_ferramentas() -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = CowTema.PAINEL if embutido else PAINEL
	if embutido:
		s.set_corner_radius_all(10)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	p.add_child(h)
	for i in FERRAMENTAS.size():
		var b := _botao_icone(ICONES_FERR[i], DICAS_FERR[i], true)
		b.pressed.connect(_escolher_ferramenta.bind(i))
		h.add_child(b)
		_b_ferr.append(b)
	h.add_child(_separador())
	var lt := Label.new()
	lt.text = "Tamanho"
	lt.add_theme_color_override("font_color", FRACO)
	h.add_child(lt)
	_s_pincel = HSlider.new()
	_s_pincel.min_value = 1
	_s_pincel.max_value = 8
	_s_pincel.step = 1
	_s_pincel.custom_minimum_size.x = 80
	_s_pincel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_s_pincel.focus_mode = Control.FOCUS_NONE
	_s_pincel.tooltip_text = "Tamanho do pincel, em cubinhos ( [ e ] também mudam)"
	_s_pincel.value_changed.connect(func(x: float) -> void:
		vista.pincel = int(x)
		_atualizar())
	h.add_child(_s_pincel)
	_l_pincel = Label.new()
	_l_pincel.custom_minimum_size.x = 18
	h.add_child(_l_pincel)
	_b_bola = _botao_icone("bola", "Pincel redondo (bola) em vez de cubo", true)
	_b_bola.toggled.connect(func(x: bool) -> void: vista.bola = x)
	h.add_child(_b_bola)
	h.add_child(_separador())
	_b_espelho = _botao_icone("espelho", "Espelho (M): o que você faz de um lado aparece do outro", true)
	_b_espelho.button_pressed = true
	_b_espelho.toggled.connect(func(x: bool) -> void: vista.espelho = x)
	h.add_child(_b_espelho)
	_b_espelho_z = _botao_icone("espelho_frente", "Espelho de frente e trás: o que você faz na frente aparece atrás", true)
	_b_espelho_z.toggled.connect(func(x: bool) -> void: vista.espelho_z = x)
	h.add_child(_b_espelho_z)
	var bfm := _com_texto(_botao_icone("formas", "Formas e mudanças: formas prontas (bola, cilindro, cone...), girar, espelhar, dobrar, torcer, afinar, curvar, cortar, juntar outra peça e variações"), "Formas prontas")
	bfm.pressed.connect(func() -> void:
		if _janela_peca == null:
			_janela_peca = JanelaPeca.new()
			_janela_peca.editor = self
			add_child(_janela_peca)
		_janela_peca.abrir())
	h.add_child(bfm)
	h.add_child(_separador())
	var d := _botao_icone("desfazer", "Desfazer (Ctrl + Z)")
	d.pressed.connect(_desfazer)
	h.add_child(d)
	var r := _botao_icone("refazer", "Refazer (Ctrl + Y)")
	r.pressed.connect(_refazer)
	h.add_child(r)
	var mola := Control.new()
	mola.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mola)
	_b_pessoa = _botao_icone("pessoa", "Mostra uma pessoa de 1,8 m do lado, para comparar o tamanho (não faz parte da peça)", true)
	_b_pessoa.button_pressed = true
	_b_pessoa.toggled.connect(func(x: bool) -> void: vista.mostrar_pessoa = x)
	h.add_child(_b_pessoa)
	_o_ver = OptionButton.new()
	_o_ver.focus_mode = Control.FOCUS_NONE
	_o_ver.tooltip_text = "De onde olhar. Botão direito gira; roda aproxima; botão do meio arrasta."
	for t: String in ["Ver de: livre", "Ver de: frente", "Ver de: lado", "Ver de: cima"]:
		_o_ver.add_item(t)
	_o_ver.item_selected.connect(func(i: int) -> void:
		var vv: Array = [[0.7, 0.45], [0.0, 0.0], [PI / 2.0, 0.0], [0.0, 1.5]][i]
		vista.olhar(vv[0], vv[1]))
	h.add_child(_o_ver)
	var enq := _botao_icone("enquadrar", "Enquadrar: a peça cabe na tela (F)")
	enq.pressed.connect(func() -> void: vista.enquadrar())
	h.add_child(enq)
	return p


func _com_texto(b: Button, texto: String) -> Button:
	b.text = texto
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 32)
	return b


func _separador() -> Control:
	var v := VSeparator.new()
	v.custom_minimum_size.x = 10
	return v


func _botao_icone(ic: String, dica: String, alterna := false) -> Button:
	if embutido:
		return CowTema.botao_icone(ic, dica, alterna)
	var b := _botao("", dica, alterna)
	b.icon = CowTema.icone(ic)
	return b



## O resto do que monta a peça, no inspetor (dobrável): a superfície, o ícone, cópias em volta, o
## chão de trabalho e a foto de referência.
func _inspetor_mais(v: VBoxContainer) -> void:
	var dp: Array = CowTema.dobravel("Peça", true)
	v.add_child(dp[0])
	var vp: VBoxContainer = dp[1]
	var hl := HBoxContainer.new()
	var ls := Label.new()
	ls.text = "Superfície"
	ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_child(ls)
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
	hl.add_child(_o_lisa)
	vp.add_child(hl)
	var bic := _botao("Ícone no inventário…", "Como a peça aparece na casinha do inventário: foto automática, foto do seu jeito ou um desenho seu")
	bic.pressed.connect(abrir_icone)
	vp.add_child(bic)

	var dm: Array = CowTema.dobravel("Para montar")
	v.add_child(dm[0])
	var vm: VBoxContainer = dm[1]
	var hr := HBoxContainer.new()
	var lr := Label.new()
	lr.text = "Cópias em volta"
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
	vm.add_child(hr)
	var hc := HBoxContainer.new()
	var lc := Label.new()
	lc.text = "Chão de trabalho"
	lc.tooltip_text = "Sobe o chão onde o primeiro cubinho pousa, para começar no ar (PgUp / PgDn)"
	lc.mouse_filter = Control.MOUSE_FILTER_PASS
	lc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc.add_child(lc)
	_s_camada = SpinBox.new()
	_s_camada.min_value = 0
	_s_camada.max_value = Modelo.ALTURA - 1
	_s_camada.tooltip_text = lc.tooltip_text
	_s_camada.value_changed.connect(func(x: float) -> void: vista.camada = int(x))
	_s_camada.get_line_edit().focus_mode = Control.FOCUS_CLICK
	hc.add_child(_s_camada)
	vm.add_child(hc)
	var lf := Label.new()
	lf.text = "Foto de referência"
	lf.add_theme_color_override("font_color", FRACO)
	vm.add_child(lf)
	var hf := HBoxContainer.new()
	var f1 := _botao("Carregar…", "Uma imagem por cima da vista, para montar olhando para ela")
	f1.pressed.connect(func() -> void: _d_foto.popup_centered_ratio(0.6))
	f1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hf.add_child(f1)
	var f2 := _botao("Tirar", "Tira a foto de referência")
	f2.pressed.connect(func() -> void: vista.foto(""))
	hf.add_child(f2)
	vm.add_child(hf)
	_s_foto = HSlider.new()
	_s_foto.min_value = 0.05
	_s_foto.max_value = 0.9
	_s_foto.step = 0.05
	_s_foto.value = 0.4
	_s_foto.focus_mode = Control.FOCUS_NONE
	_s_foto.tooltip_text = "Quanto a foto aparece"
	_s_foto.value_changed.connect(func(x: float) -> void: vista.foto_opacidade(x))
	vm.add_child(_s_foto)



func abrir_icone() -> void:
	if _janela_icone == null:
		_janela_icone = JanelaIcone.new()
		_janela_icone.editor = self
		add_child(_janela_icone)
	_janela_icone.abrir()


func _painel_direito() -> Control:
	var pv := _painel(270)
	var v: VBoxContainer = pv[1]
	v.add_child(_titulo("MATERIAL  (quais letras)"))
	_caixa_mat = VBoxContainer.new()
	v.add_child(_caixa_mat)
	v.add_child(_titulo("COR"))
	_grade_tintas = GridContainer.new()
	_grade_tintas.columns = 6
	_grade_tintas.add_theme_constant_override("h_separation", 4)
	_grade_tintas.add_theme_constant_override("v_separation", 4)
	v.add_child(_grade_tintas)
	_montar_materiais()
	_inspetor_mais(v)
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
	var ln := Label.new()
	ln.text = "Nome da peça"
	v.add_child(ln)
	_o_nome_novo = LineEdit.new()
	_o_nome_novo.custom_minimum_size.x = 260
	v.add_child(_o_nome_novo)
	var l := Label.new()
	l.text = "Tamanho do cubinho.\nMenor dá mais detalhe e mais trabalho.\nA peça aberta agora é salva antes."
	v.add_child(l)
	_o_cubinho = OptionButton.new()
	for cm: float in CUBINHOS_CM:
		_o_cubinho.add_item("%d cm" % int(cm))
	_o_cubinho.select(3)
	v.add_child(_o_cubinho)
	_d_novo.add_child(v)
	_d_novo.confirmed.connect(func() -> void:
		_novo(CUBINHOS_CM[_o_cubinho.selected] / 100.0)
		var nn := _o_nome_novo.text.strip_edges()
		if nn != "":
			_nome.text = nn)
	add_child(_d_novo)
	# o nome, quando falta na hora de salvar
	_d_nome = ConfirmationDialog.new()
	_d_nome.title = "Nome da peça"
	_d_nome.ok_button_text = "Salvar"
	_d_nome.cancel_button_text = "Cancelar"
	var vn := VBoxContainer.new()
	var ll := Label.new()
	ll.text = "Que nome esta peça vai ter?"
	vn.add_child(ll)
	_e_nome = LineEdit.new()
	_e_nome.custom_minimum_size.x = 260
	_e_nome.text_submitted.connect(func(_t: String) -> void:
		_d_nome.hide()
		_nome.text = _e_nome.text
		_salvar())
	vn.add_child(_e_nome)
	_d_nome.add_child(vn)
	_d_nome.confirmed.connect(func() -> void:
		_nome.text = _e_nome.text
		_salvar())
	add_child(_d_nome)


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
	var cx := vista.modelo.caixa()
	var cm := str(snappedf(vista.modelo.vox * 100.0, 0.1)).trim_suffix(".0")
	if vista.modelo.cubos.is_empty():
		_conta.text = "Peça vazia · cubinho de %s cm · clique no chão com o Lápis" % cm
	else:
		_conta.text = "Altura %s · largura %s · fundo %s\n%d cubinhos de %s cm · a pessoa ao lado tem 1,8 m" % [_metros(cx.size.y), _metros(cx.size.x), _metros(cx.size.z), vista.modelo.cubos.size(), cm]
	_estado.text = "● não salva" if vista.modelo.mudou and not vista.modelo.cubos.is_empty() else ("salva" if _salvo_como != "" else "")
	_estado.add_theme_color_override("font_color", OURO if vista.modelo.mudou else FRACO)
	if _o_lisa:
		_o_lisa.select(clampi(vista.modelo.lisa, 0, 2))
	_l_pincel.text = "%d" % vista.pincel
	_s_pincel.set_value_no_signal(vista.pincel)


## "1,25 m" ou "40 cm".
static func _metros(m: float) -> String:
	if m < 1.0:
		return "%d cm" % roundi(m * 100.0)
	return ("%.2f m" % m).replace(".", ",")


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
	salvar_se_mudou()
	_salvo_como = ""
	var m := Modelo.new()
	m.vox = vox
	vista.trocar_modelo(m)
	_nome.text = ""
	_s_camada.value = 0
	_ver_palco(false)
	_atualizar()
	_avisar("Peça nova, cubinho de %d cm. Clique no chão com o Lápis para pôr o primeiro." % int(vox * 100.0))


func _abrir(caminho: String) -> void:
	var m := Modelo.abrir(caminho)
	if m == null:
		_avisar("Não consegui abrir esse arquivo.")
		return
	salvar_se_mudou()
	vista.trocar_modelo(m)
	_salvo_como = caminho.get_file().trim_suffix(".cow.json")
	_nome.text = _salvo_como
	_s_camada.value = 0
	_atualizar()
	_avisar("Aberto: %s" % m.nome)


## Salva a peça. Sem nome, pergunta. Se o nome mudou desde a última vez, o arquivo troca de nome (o
## velho sai, se nenhum modelo usa ele; senão fica, e a peça nova é uma cópia).
func _salvar() -> bool:
	var nome := _nome.text.strip_edges().validate_filename().replace(" ", "_")
	if nome == "":
		_e_nome.text = _nome_livre()
		_d_nome.popup_centered()
		_e_nome.grab_focus()
		_e_nome.select_all()
		return false
	return _gravar(nome, false)


func _gravar(nome: String, quieto: bool) -> bool:
	_nome.text = nome
	vista.modelo.nome = nome
	var caminho := _pasta().path_join(nome + ".cow.json")
	if not vista.modelo.salvar(caminho):
		_avisar("Não consegui salvar em %s" % caminho)
		_atualizar()
		return false
	var nota := ""
	if _salvo_como != "" and _salvo_como != nome:
		var velho := _pasta().path_join(_salvo_como + ".cow.json")
		if _usada(_salvo_como):
			nota = " (a \"%s\" continua: tem modelo usando ela)" % _salvo_como
		elif FileAccess.file_exists(velho):
			DirAccess.remove_absolute(velho)
			nota = " (era \"%s\")" % _salvo_como
	_salvo_como = nome
	if projeto:
		projeto.atualizar_pecas()
	salvou.emit(caminho)
	if not quieto or nota != "":
		_avisar("Salva: %s%s" % [nome, nota])
	_atualizar()
	return true


## Se a peça tem o que salvar (mudou e não está vazia).
func tem_mudancas() -> bool:
	return vista != null and vista.modelo.mudou and not vista.modelo.cubos.is_empty()


## Salva sem perguntar nada (com o Studio, ao trocar de peça, ao sair). Sem nome, ganha um.
func salvar_se_mudou() -> bool:
	if not tem_mudancas():
		return false
	if _nome.text.strip_edges().validate_filename().replace(" ", "_") == "":
		_dar_nome_automatico()
	return _gravar(_nome.text.strip_edges().validate_filename().replace(" ", "_"), true)


func _dar_nome_automatico() -> void:
	_nome.text = _nome_livre()
	_avisar("Esta peça se chama \"%s\" e se salva sozinha. Mude o nome lá em cima quando quiser." % _nome.text)


## Um nome que ainda não existe na pasta: peca_1, peca_2...
func _nome_livre() -> String:
	var k := 1
	while FileAccess.file_exists(_pasta().path_join("peca_%d.cow.json" % k)):
		k += 1
	return "peca_%d" % k


## Se algum modelo ou coisa do mundo usa a peça com este nome (fora do Studio, por via das dúvidas, sim).
func _usada(nome: String) -> bool:
	if projeto == null:
		return true
	for m: Dictionary in projeto.modelos.values():
		if str(m.get("aparencia", "")) == nome:
			return true
	for w: Dictionary in projeto.mundos.values():
		for e: Dictionary in w.get("entidades", []):
			if str(e.get("props", {}).get("aparencia", "")) == nome:
				return true
	return false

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
