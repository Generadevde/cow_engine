class_name CowTema
## A aparência de todos os estúdios, num lugar só, para tudo ficar com o mesmo jeito.
## Cores com significado: verde = o que está escolhido e jogar/testar; âmbar = atenção e as condições;
## vermelho = erro e apagar; azul = informação. O resto é cinza, em tons que separam as regiões sem bordas.

const FUNDO := Color("0b0d0c")
const PAINEL := Color("141716")
const PAINEL_2 := Color("1c201e")
const PAINEL_3 := Color("252a27")
const BORDA := Color("272c29")
const BORDA_FORTE := Color("3b433e")
const TEXTO := Color("eef2ed")
const APAGADO := Color("b3bdb6")
const SUAVE := Color("848f88")
const AMBAR := Color("f2b84b")
const VERDE := Color("86d39a")
const VERMELHO := Color("e0675c")
const AZUL := Color("7fb6f2")
const ESCURO := Color("0d1510")  ## texto em cima do âmbar e do verde
const DESTAQUE := Color("5fd08a")  ## o que está escolhido (aba, ferramenta, item da lista)

## As cinco cores da lógica: cada caixinha pinta o título pelo papel dela na regra.
const PAPEIS := {
	"QUANDO": Color("5b9cf5"),  # acontecimentos e gatilhos
	"SE": Color("f2b84b"),  # condições
	"FAZER": Color("5fcf80"),  # ações
	"REPETIR": Color("a88bf0"),  # repetições
	"DADOS": Color("4fc7b8"),  # propriedades e valores
}
const NOMES_PAPEIS := {
	"QUANDO": "Acontecimentos e gatilhos: é por onde a regra começa.",
	"SE": "Condições: seguem por um caminho ou outro.",
	"FAZER": "Ações: mudam alguma coisa no jogo.",
	"REPETIR": "Repetições: fazem várias vezes.",
	"DADOS": "Propriedades e valores: só dão um valor, sem fluxo.",
}

const CORES_CATEGORIA := {
	"Eventos": Color("f2b84b"), "Controle": Color("c9d1ca"), "Dados": Color("5fc4b8"), "Entidades": Color("86d39a"),
	"Comunicação": Color("e98fb5"), "Matemática": Color("7fb6f2"), "Lógica": Color("e0675c"), "Texto": Color("e9a0c0"),
	"Coleções": Color("e8cd5a"), "Itens": Color("d8b27a"), "Espaço": Color("b392f0"), "Tempo": Color("6fd0e8"), "Caixinha": Color("f2b84b"),
	"Jogador": Color("f29c6b"), "Câmera": Color("7fb8ff"), "Turnos": Color("c79bff"), "Visual": Color("ff7ad9"), "Animação": Color("7ae0c8"), "Som": Color("f0d060"), "Cenas": Color("e8a0ff"), "IA": Color("ff9f7a"), "Missões": Color("f5c28a"), "Física": Color("8fd0e8"), "Construção": Color("d9a066"), "Terreno": Color("9bc45a"), "Regiões": Color("6fb0d0"), "Combate": Color("ff6b6b"), "Interface": Color("c9a0ff"),
}

static var _forte: FontVariation


## A letra um pouco mais grossa, para títulos e cabeçalhos.
static func fonte_forte() -> Font:
	if _forte == null:
		_forte = FontVariation.new()
		_forte.base_font = ThemeDB.fallback_font
		_forte.variation_embolden = 0.6
	return _forte


## Um ícone de arte/icones (traço branco; a cor vem de quem usa).
static func icone(nome: String) -> Texture2D:
	var c := "res://arte/icones/%s.svg" % nome
	return load(c) if ResourceLoader.exists(c) else null


static func caixa(cor: Color, borda := Color.TRANSPARENT, raio := 10, margem := 10, largura := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.set_content_margin_all(margem)
	if borda.a > 0.0:
		s.border_color = borda
		s.set_border_width_all(largura)
	return s


static func criar() -> Theme:
	var t := Theme.new()
	t.default_font_size = CowPreferencias.tam(15)
	t.set_color("font_color", "Label", TEXTO)
	for c in ["Button", "MenuButton", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_color("font_color", c, TEXTO)
		t.set_color("font_hover_color", c, Color.WHITE)
		t.set_color("font_pressed_color", c, DESTAQUE.lightened(0.35))
		t.set_color("font_hover_pressed_color", c, DESTAQUE.lightened(0.45))
		t.set_color("font_focus_color", c, TEXTO)
		t.set_color("font_disabled_color", c, Color(APAGADO, 0.45))
		t.set_color("icon_normal_color", c, APAGADO)
		t.set_color("icon_hover_color", c, Color.WHITE)
		t.set_color("icon_pressed_color", c, DESTAQUE)
		t.set_color("icon_hover_pressed_color", c, DESTAQUE.lightened(0.2))
		t.set_color("icon_focus_color", c, APAGADO)
		t.set_color("icon_disabled_color", c, Color(APAGADO, 0.35))
	# botões: fundo calmo sem borda; escolhido = âmbar (a mesma cor em todo o Studio)
	for c in ["Button", "MenuButton", "OptionButton"]:
		t.set_stylebox("normal", c, caixa(PAINEL_2, Color.TRANSPARENT, 7, 8))
		t.set_stylebox("hover", c, caixa(PAINEL_3, Color.TRANSPARENT, 7, 8))
		t.set_stylebox("pressed", c, caixa(Color(DESTAQUE, 0.22), Color.TRANSPARENT, 7, 8))
		t.set_stylebox("hover_pressed", c, caixa(Color(DESTAQUE, 0.3), Color.TRANSPARENT, 7, 8))
		t.set_stylebox("disabled", c, caixa(Color(PAINEL_2, 0.5), Color.TRANSPARENT, 7, 8))
		t.set_stylebox("focus", c, caixa(Color.TRANSPARENT, Color(DESTAQUE, 0.6), 7, 8))
		t.set_constant("h_separation", c, 6)
		t.set_constant("icon_max_width", c, 20)
	t.set_icon("unchecked", "CheckBox", _icone_caixa(false))
	t.set_icon("checked", "CheckBox", _icone_caixa(true))
	t.set_icon("unchecked_disabled", "CheckBox", _icone_caixa(false))
	t.set_icon("checked_disabled", "CheckBox", _icone_caixa(true))
	for c in ["CheckBox", "CheckButton"]:
		t.set_stylebox("normal", c, StyleBoxEmpty.new())
		t.set_stylebox("hover", c, StyleBoxEmpty.new())
		t.set_stylebox("pressed", c, StyleBoxEmpty.new())
		t.set_stylebox("hover_pressed", c, StyleBoxEmpty.new())
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
		t.set_color("font_pressed_color", c, TEXTO)
		t.set_color("font_hover_pressed_color", c, Color.WHITE)
	for c in ["LineEdit", "TextEdit", "SpinBox", "CodeEdit"]:
		t.set_stylebox("normal", c, caixa(Color("0f1211"), BORDA, 6, 7))
		t.set_stylebox("focus", c, caixa(Color("0f1211"), DESTAQUE, 6, 7))
		t.set_stylebox("read_only", c, caixa(PAINEL, Color.TRANSPARENT, 6, 7))
		t.set_color("font_color", c, TEXTO)
		t.set_color("font_placeholder_color", c, Color(APAGADO, 0.6))
		t.set_color("caret_color", c, DESTAQUE)
		t.set_color("selection_color", c, Color(DESTAQUE, 0.35))
	# painéis: separados pelo tom do fundo, sem moldura
	t.set_stylebox("panel", "PanelContainer", caixa(PAINEL, Color.TRANSPARENT, 10, 12))
	t.set_stylebox("panel", "Panel", caixa(PAINEL, Color.TRANSPARENT, 10, 0))
	var borda_janela := caixa(PAINEL, BORDA_FORTE, 10, 12)
	borda_janela.expand_margin_top = 32
	borda_janela.expand_margin_left = 6
	borda_janela.expand_margin_right = 6
	borda_janela.expand_margin_bottom = 6
	t.set_stylebox("embedded_border", "Window", borda_janela)
	t.set_stylebox("embedded_unfocused_border", "Window", borda_janela)
	t.set_color("title_color", "Window", TEXTO)
	t.set_font("title_font", "Window", fonte_forte())
	t.set_stylebox("panel", "AcceptDialog", caixa(PAINEL, Color.TRANSPARENT, 0, 14))
	t.set_stylebox("panel", "ConfirmationDialog", caixa(PAINEL, Color.TRANSPARENT, 0, 14))
	t.set_stylebox("panel", "PopupPanel", caixa(PAINEL, BORDA_FORTE, 10, 10))
	t.set_stylebox("panel", "PopupMenu", caixa(PAINEL_2, BORDA_FORTE, 8, 6))
	t.set_color("font_color", "PopupMenu", TEXTO)
	t.set_color("font_hover_color", "PopupMenu", ESCURO)
	t.set_color("font_disabled_color", "PopupMenu", Color(APAGADO, 0.45))
	t.set_color("font_separator_color", "PopupMenu", SUAVE)
	t.set_stylebox("hover", "PopupMenu", caixa(DESTAQUE, Color.TRANSPARENT, 6, 4))
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_stylebox("panel", "TooltipPanel", caixa(Color("232825"), BORDA_FORTE, 8, 9))
	t.set_color("font_color", "TooltipLabel", TEXTO)
	# listas: o escolhido fica com um fundo verde suave e uma moldura verde
	var escolhido := caixa(Color(DESTAQUE, 0.16), Color(DESTAQUE, 0.85), 5, 3)
	t.set_stylebox("panel", "Tree", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2))
	t.set_color("font_color", "Tree", TEXTO)
	t.set_color("font_selected_color", "Tree", Color.WHITE)
	t.set_color("guide_color", "Tree", Color(1, 1, 1, 0.04))
	t.set_color("relationship_line_color", "Tree", Color(1, 1, 1, 0.08))
	t.set_stylebox("selected", "Tree", escolhido)
	t.set_stylebox("selected_focus", "Tree", escolhido)
	t.set_stylebox("hovered", "Tree", caixa(Color(1, 1, 1, 0.05), Color.TRANSPARENT, 5, 3))
	t.set_stylebox("focus", "Tree", StyleBoxEmpty.new())
	t.set_stylebox("title_button_normal", "Tree", caixa(PAINEL_2, Color.TRANSPARENT, 4, 4))
	t.set_constant("v_separation", "Tree", 5)
	t.set_constant("item_margin", "Tree", 14)
	t.set_stylebox("panel", "ItemList", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("selected", "ItemList", escolhido)
	t.set_stylebox("selected_focus", "ItemList", escolhido)
	t.set_stylebox("hovered", "ItemList", caixa(Color(1, 1, 1, 0.05), Color.TRANSPARENT, 5, 3))
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_color("font_hovered_color", "ItemList", Color.WHITE)
	t.set_constant("v_separation", "ItemList", 6)
	t.set_stylebox("panel", "TabContainer", caixa(PAINEL, Color.TRANSPARENT, 10, 8))
	for c in ["TabContainer", "TabBar"]:
		var aba := caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 9)
		aba.border_color = DESTAQUE
		aba.border_width_bottom = 2
		t.set_stylebox("tab_selected", c, aba)
		t.set_stylebox("tab_unselected", c, caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 9))
		t.set_stylebox("tab_hovered", c, caixa(Color(1, 1, 1, 0.04), Color.TRANSPARENT, 4, 9))
		t.set_stylebox("tab_focus", c, StyleBoxEmpty.new())
		t.set_color("font_selected_color", c, TEXTO)
		t.set_color("font_unselected_color", c, APAGADO)
		t.set_color("font_hovered_color", c, Color.WHITE)
	t.set_stylebox("panel", "GraphEdit", caixa(Color("0f1211"), Color.TRANSPARENT, 10, 0))
	t.set_color("grid_major", "GraphEdit", Color(1, 1, 1, 0.045))
	t.set_color("grid_minor", "GraphEdit", Color(1, 1, 1, 0.018))
	t.set_color("activity", "GraphEdit", Color.WHITE)
	t.set_stylebox("panel", "GraphNode", caixa(PAINEL_2, BORDA_FORTE, 10, 8))
	t.set_stylebox("panel_selected", "GraphNode", caixa(PAINEL_2, Color.WHITE, 10, 8, 2))
	t.set_color("title_color", "GraphNode", ESCURO)
	t.set_font("title_font", "GraphNode", fonte_forte())
	t.set_constant("separation", "GraphNode", 4)
	t.set_stylebox("panel", "GraphFrame", caixa(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.12), 12, 12))
	t.set_stylebox("panel_selected", "GraphFrame", caixa(Color(1, 1, 1, 0.05), DESTAQUE, 12, 12))
	t.set_stylebox("titlebar", "GraphFrame", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6))
	t.set_stylebox("titlebar_selected", "GraphFrame", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6))
	t.set_constant("separation", "HBoxContainer", 6)
	t.set_constant("separation", "VBoxContainer", 7)
	t.set_stylebox("grabber_area", "HSplitContainer", StyleBoxEmpty.new())
	t.set_constant("separation", "HSplitContainer", 8)
	t.set_constant("separation", "VSplitContainer", 8)
	t.set_stylebox("scroll", "VScrollBar", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 4, 0))
	t.set_stylebox("grabber", "VScrollBar", caixa(Color(1, 1, 1, 0.14), Color.TRANSPARENT, 4, 3))
	t.set_stylebox("grabber_highlight", "VScrollBar", caixa(Color(1, 1, 1, 0.24), Color.TRANSPARENT, 4, 3))
	t.set_stylebox("grabber_pressed", "VScrollBar", caixa(Color(DESTAQUE, 0.6), Color.TRANSPARENT, 4, 3))
	t.set_stylebox("scroll", "HScrollBar", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 4, 0))
	t.set_stylebox("grabber", "HScrollBar", caixa(Color(1, 1, 1, 0.14), Color.TRANSPARENT, 4, 3))
	t.set_stylebox("grabber_highlight", "HScrollBar", caixa(Color(1, 1, 1, 0.24), Color.TRANSPARENT, 4, 3))
	t.set_stylebox("grabber_pressed", "HScrollBar", caixa(Color(DESTAQUE, 0.6), Color.TRANSPARENT, 4, 3))
	var sep := StyleBoxLine.new()
	sep.color = BORDA
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 10)
	return t


## A caixinha de marcar, desenhada aqui para aparecer bem no fundo escuro.
static func _icone_caixa(marcado: bool) -> ImageTexture:
	var n := 18
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in n:
		for x in n:
			var borda := x <= 1 or y <= 1 or x >= n - 2 or y >= n - 2
			if marcado:
				img.set_pixel(x, y, DESTAQUE)
			elif borda:
				img.set_pixel(x, y, APAGADO)
			else:
				img.set_pixel(x, y, Color("101312"))
	if marcado:
		var traco := [Vector2i(4, 9), Vector2i(5, 10), Vector2i(6, 11), Vector2i(7, 12), Vector2i(8, 11), Vector2i(9, 10), Vector2i(10, 9), Vector2i(11, 8), Vector2i(12, 7), Vector2i(13, 6)]
		for p in traco:
			for d in [Vector2i(0, 0), Vector2i(0, -1), Vector2i(1, 0)]:
				img.set_pixelv(p + d, Color("1a1405"))
	return ImageTexture.create_from_image(img)


static func rotulo(texto: String, tam := 15, cor := TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", CowPreferencias.tam(tam))
	l.add_theme_color_override("font_color", cor)
	return l


## O título de uma parte do painel. Numa coluna, abre e fecha o que vem embaixo dele.
static func titulo(texto: String) -> Control:
	return CowSecao.nova(texto, 1)


## Uma seção que abre e fecha (as avançadas começam fechadas).
static func secao(texto: String, aberta := true) -> CowSecao:
	return CowSecao.nova(texto, 2, aberta)


## Uma explicação: compacta, inteira ou escondida, como você escolheu nas preferências.
static func explica(texto: String) -> Label:
	return CowExplica.nova(texto)


## Um botão. Com destaque, é uma ação principal (cheio da cor); sem, é uma ação comum (fundo calmo).
static func botao(texto: String, dica := "", destaque := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 32
	if destaque.a > 0.0:
		b.add_theme_stylebox_override("normal", caixa(destaque, Color.TRANSPARENT, 7, 8))
		b.add_theme_stylebox_override("hover", caixa(destaque.lightened(0.12), Color.TRANSPARENT, 7, 8))
		b.add_theme_stylebox_override("pressed", caixa(destaque.darkened(0.1), Color.TRANSPARENT, 7, 8))
		b.add_theme_color_override("font_color", ESCURO)
		b.add_theme_color_override("font_hover_color", ESCURO)
		b.add_theme_color_override("icon_normal_color", ESCURO)
		b.add_theme_color_override("icon_hover_color", ESCURO)
		b.add_theme_font_override("font", fonte_forte())
	return b


## Um botão sem fundo (só aparece ao passar o mouse): para ações de apoio, que não chamam atenção.
static func botao_leve(texto: String, dica := "", ic := "") -> Button:
	var b := botao(texto, dica)
	b.flat = false
	b.add_theme_stylebox_override("normal", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 7, 7))
	b.add_theme_color_override("font_color", APAGADO)
	if ic != "":
		b.icon = icone(ic)
	return b


## Um botão só de ícone (a dica diz o que faz).
static func botao_icone(ic: String, dica: String, alternar := false) -> Button:
	var b := Button.new()
	b.icon = icone(ic)
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = alternar
	b.custom_minimum_size = Vector2(32, 32)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_stylebox_override("normal", caixa(Color.TRANSPARENT, Color.TRANSPARENT, 7, 6))
	b.add_theme_stylebox_override("hover", caixa(PAINEL_3, Color.TRANSPARENT, 7, 6))
	b.add_theme_stylebox_override("pressed", caixa(Color(DESTAQUE, 0.18), Color.TRANSPARENT, 7, 6))
	b.add_theme_stylebox_override("hover_pressed", caixa(Color(DESTAQUE, 0.28), Color.TRANSPARENT, 7, 6))
	b.add_theme_color_override("icon_pressed_color", DESTAQUE)
	b.add_theme_color_override("icon_hover_pressed_color", DESTAQUE)
	return b


## Um bloco que abre e fecha, para esconder o que é avançado.
static func dobravel(texto: String, aberto := false) -> Array:
	var caixa_ := VBoxContainer.new()
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = aberto
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.add_theme_color_override("font_color", APAGADO)
	b.add_theme_color_override("font_pressed_color", TEXTO)
	b.add_theme_color_override("font_hover_pressed_color", TEXTO)
	var dentro := VBoxContainer.new()
	dentro.visible = aberto
	var atualizar := func(on: bool) -> void:
		b.text = ("▾  " if on else "▸  ") + texto
		dentro.visible = on
	atualizar.call(aberto)
	b.toggled.connect(atualizar)
	caixa_.add_child(b)
	caixa_.add_child(dentro)
	return [caixa_, dentro]


static func cor_tipo(tipo: String) -> Color:
	return CowTipos.cor(tipo)


## Um texto apagado no lugar de um campo (ex.: "eu" numa entrada de entidade sem fio).
static func dica_vazia(texto: String, dica: String) -> Label:
	var l := rotulo(texto, 12, Color(APAGADO, 0.7))
	l.tooltip_text = dica
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l
