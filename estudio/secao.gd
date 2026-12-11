class_name CowSecao
extends Button
## O cabeçalho de uma seção que abre e fecha. Fechado, esconde o que vem embaixo dele (os irmãos da
## mesma coluna) até o próximo cabeçalho do mesmo nível ou maior. Cada estúdio lembra o que você deixou
## aberto. As seções de coisas avançadas começam fechadas.

const PALAVRAS_AVANCADAS := ["avançad", "mais opç", "detalhes", "técnic", "outras opç"]

var nivel := 2  ## 1 = título de parte do painel, 2 = seção
var texto := ""
var aberta := true
var _escondidos: Array = []
var _chave := ""


static func nova(t: String, n := 2, aberta_padrao := true) -> CowSecao:
	var s := CowSecao.new()
	s.texto = t
	s.nivel = n
	s.aberta = aberta_padrao and not CowSecao.e_avancada(t)
	return s


static func e_avancada(t: String) -> bool:
	var b := t.to_lower()
	for p: String in PALAVRAS_AVANCADAS:
		if b.contains(p):
			return true
	return false


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	clip_text = true
	var cor := CowTema.APAGADO if nivel == 1 else CowTema.TEXTO
	add_theme_font_size_override("font_size", CowPreferencias.tam(12 if nivel == 1 else 14))
	add_theme_font_override("font", CowTema.fonte_forte())
	for k in ["font_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(k, cor)
	for k in ["font_hover_color", "font_hover_pressed_color"]:
		add_theme_color_override(k, Color.WHITE)
	var vazio := StyleBoxEmpty.new()
	vazio.content_margin_top = 8 if nivel == 2 else 4
	vazio.content_margin_bottom = 2
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(k, vazio)
	if not (get_parent() is VBoxContainer):
		# fora de uma coluna é só um título
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		text = texto.to_upper() if nivel == 1 else texto
		return
	_chave = CowPreferencias.espaco_atual + "/" + texto
	aberta = CowPreferencias.secao_aberta(_chave, aberta)
	_escrever()
	pressed.connect(func() -> void:
		aberta = not aberta
		CowPreferencias.lembrar_secao(_chave, aberta)
		_escrever()
		_aplicar())
	if not aberta:
		_aplicar.call_deferred()


func _escrever() -> void:
	var t := texto.to_upper() if nivel == 1 else texto
	text = ("▾  " if aberta else "▸  ") + t
	tooltip_text = "Clique para %s esta parte" % ("fechar" if aberta else "abrir")


## Esconde (ou mostra de volta) o que vem embaixo até o próximo cabeçalho.
func _aplicar() -> void:
	var pai := get_parent()
	if pai == null:
		return
	if aberta:
		for n: Variant in _escondidos:
			if is_instance_valid(n):
				(n as CanvasItem).visible = true
		_escondidos.clear()
		return
	var depois := false
	for c in pai.get_children():
		if c == self:
			depois = true
			continue
		if not depois:
			continue
		if c is CowSecao and (c as CowSecao).nivel <= nivel:
			break
		if c is CanvasItem and (c as CanvasItem).visible:
			(c as CanvasItem).visible = false
			_escondidos.append(c)
