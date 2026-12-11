class_name CowTema
## A aparência de todos os estúdios, num lugar só, para tudo ficar com o mesmo jeito.

const FUNDO := Color("0c0e0d")
const PAINEL := Color("141716")
const PAINEL_2 := Color("1a1e1c")
const BORDA := Color("262b28")
const BORDA_FORTE := Color("3a413c")
const TEXTO := Color("e8ece7")
const APAGADO := Color("a3ada6")
const AMBAR := Color("f2b84b")
const VERDE := Color("86d39a")
const VERMELHO := Color("e0675c")
const AZUL := Color("7fb6f2")

const CORES_CATEGORIA := {
	"Eventos": Color("f2b84b"), "Controle": Color("c9d1ca"), "Dados": Color("5fc4b8"), "Entidades": Color("86d39a"),
	"Comunicação": Color("e98fb5"), "Matemática": Color("7fb6f2"), "Lógica": Color("e0675c"), "Texto": Color("e9a0c0"),
	"Coleções": Color("e8cd5a"), "Itens": Color("d8b27a"), "Espaço": Color("b392f0"), "Tempo": Color("6fd0e8"), "Caixinha": Color("f2b84b"),
	"Jogador": Color("f29c6b"), "Visual": Color("ff7ad9"), "Animação": Color("7ae0c8"), "Som": Color("f0d060"), "Cenas": Color("e8a0ff"), "IA": Color("ff9f7a"), "Missões": Color("f5c28a"), "Física": Color("8fd0e8"), "Construção": Color("d9a066"), "Terreno": Color("9bc45a"), "Regiões": Color("6fb0d0"), "Combate": Color("ff6b6b"), "Interface": Color("c9a0ff"),
}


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
	t.default_font_size = 15
	t.set_color("font_color", "Label", TEXTO)
	for c in ["Button", "MenuButton", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_color("font_color", c, TEXTO)
		t.set_color("font_hover_color", c, Color.WHITE)
		t.set_color("font_pressed_color", c, Color("1a1405"))
		t.set_color("font_hover_pressed_color", c, Color("1a1405"))
		t.set_color("font_focus_color", c, TEXTO)
		t.set_color("font_disabled_color", c, Color(APAGADO, 0.5))
	for c in ["Button", "MenuButton", "OptionButton"]:
		t.set_stylebox("normal", c, caixa(PAINEL_2, BORDA, 8, 8))
		t.set_stylebox("hover", c, caixa(Color("232825"), BORDA_FORTE, 8, 8))
		t.set_stylebox("pressed", c, caixa(AMBAR, AMBAR, 8, 8))
		t.set_stylebox("hover_pressed", c, caixa(AMBAR.lightened(0.1), AMBAR, 8, 8))
		t.set_stylebox("disabled", c, caixa(PAINEL, BORDA, 8, 8))
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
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
	for c in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", c, caixa(Color("0f1211"), BORDA, 6, 6))
		t.set_stylebox("focus", c, caixa(Color("0f1211"), AMBAR, 6, 6))
		t.set_stylebox("read_only", c, caixa(PAINEL, BORDA, 6, 6))
		t.set_color("font_color", c, TEXTO)
		t.set_color("font_placeholder_color", c, Color(APAGADO, 0.6))
		t.set_color("caret_color", c, AMBAR)
		t.set_color("selection_color", c, Color(AMBAR, 0.35))
	t.set_stylebox("panel", "PanelContainer", caixa(PAINEL, BORDA, 12, 12))
	var borda_janela := caixa(PAINEL, BORDA_FORTE, 10, 12)
	borda_janela.expand_margin_top = 32
	borda_janela.expand_margin_left = 6
	borda_janela.expand_margin_right = 6
	borda_janela.expand_margin_bottom = 6
	t.set_stylebox("embedded_border", "Window", borda_janela)
	t.set_stylebox("embedded_unfocused_border", "Window", borda_janela)
	t.set_color("title_color", "Window", TEXTO)
	t.set_stylebox("panel", "AcceptDialog", caixa(PAINEL, Color.TRANSPARENT, 0, 12))
	t.set_stylebox("panel", "ConfirmationDialog", caixa(PAINEL, Color.TRANSPARENT, 0, 12))
	t.set_stylebox("panel", "PopupPanel", caixa(PAINEL, BORDA_FORTE, 10, 10))
	t.set_stylebox("panel", "PopupMenu", caixa(PAINEL, BORDA_FORTE, 8, 6))
	t.set_color("font_color", "PopupMenu", TEXTO)
	t.set_color("font_hover_color", "PopupMenu", Color("1a1405"))
	t.set_stylebox("hover", "PopupMenu", caixa(AMBAR, Color.TRANSPARENT, 6, 4))
	t.set_stylebox("panel", "TooltipPanel", caixa(Color("202522"), BORDA_FORTE, 8, 8))
	t.set_color("font_color", "TooltipLabel", TEXTO)
	t.set_stylebox("panel", "Tree", caixa(Color("101312"), BORDA, 8, 6))
	t.set_color("font_color", "Tree", TEXTO)
	t.set_color("font_selected_color", "Tree", Color("1a1405"))
	t.set_stylebox("selected", "Tree", caixa(AMBAR, Color.TRANSPARENT, 6, 2))
	t.set_stylebox("selected_focus", "Tree", caixa(AMBAR, Color.TRANSPARENT, 6, 2))
	t.set_stylebox("focus", "Tree", StyleBoxEmpty.new())
	t.set_stylebox("panel", "ItemList", caixa(Color("101312"), BORDA, 8, 6))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("selected", "ItemList", caixa(AMBAR, Color.TRANSPARENT, 6, 2))
	t.set_stylebox("selected_focus", "ItemList", caixa(AMBAR, Color.TRANSPARENT, 6, 2))
	t.set_color("font_selected_color", "ItemList", Color("1a1405"))
	t.set_stylebox("panel", "TabContainer", caixa(PAINEL, BORDA, 10, 8))
	t.set_stylebox("tab_selected", "TabContainer", caixa(PAINEL_2, BORDA, 8, 8))
	t.set_stylebox("tab_unselected", "TabContainer", caixa(PAINEL, Color.TRANSPARENT, 8, 8))
	t.set_stylebox("tab_hovered", "TabContainer", caixa(PAINEL_2, Color.TRANSPARENT, 8, 8))
	t.set_color("font_selected_color", "TabContainer", AMBAR)
	t.set_color("font_unselected_color", "TabContainer", APAGADO)
	t.set_color("font_hovered_color", "TabContainer", TEXTO)
	t.set_stylebox("panel", "GraphEdit", caixa(Color("101312"), BORDA, 12, 0))
	t.set_color("grid_major", "GraphEdit", Color(1, 1, 1, 0.05))
	t.set_color("grid_minor", "GraphEdit", Color(1, 1, 1, 0.02))
	t.set_stylebox("panel", "GraphNode", caixa(PAINEL_2, BORDA_FORTE, 10, 8))
	t.set_stylebox("panel_selected", "GraphNode", caixa(PAINEL_2, AMBAR, 10, 8, 2))
	t.set_color("title_color", "GraphNode", Color("1a1405"))
	t.set_constant("separation", "GraphNode", 4)
	t.set_constant("separation", "HBoxContainer", 6)
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_stylebox("grabber_area", "HSplitContainer", StyleBoxEmpty.new())
	t.set_constant("separation", "HSplitContainer", 10)
	t.set_constant("separation", "VSplitContainer", 10)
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
				img.set_pixel(x, y, AMBAR)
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
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


static func titulo(texto: String) -> Label:
	var l := rotulo(texto.to_upper(), 12, APAGADO)
	return l


static func explica(texto: String) -> Label:
	var l := rotulo(texto, 13, APAGADO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func botao(texto: String, dica := "", destaque := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 34
	if destaque.a > 0.0:
		b.add_theme_stylebox_override("normal", caixa(destaque, destaque, 8, 8))
		b.add_theme_stylebox_override("hover", caixa(destaque.lightened(0.1), destaque, 8, 8))
		b.add_theme_color_override("font_color", Color("0c0e0d"))
		b.add_theme_color_override("font_hover_color", Color("0c0e0d"))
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
