class_name CowExplica
extends Label
## Uma explicação. Do jeito que você escolheu nas preferências: numa linha só (clique para ler tudo),
## sempre inteira, ou escondida (aparece só ao passar o mouse no "ⓘ").

var _inteira := false


static func nova(t: String) -> CowExplica:
	var l := CowExplica.new()
	l.text = t
	return l


func _ready() -> void:
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_size_override("font_size", CowPreferencias.tam(13))
	add_theme_color_override("font_color", CowTema.APAGADO)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var modo := CowPreferencias.explicacoes()
	if modo == "abertas":
		return
	tooltip_text = text
	mouse_filter = Control.MOUSE_FILTER_STOP
	if modo == "escondidas":
		visible = false
		return
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_resumir()


func _resumir() -> void:
	max_lines_visible = -1 if _inteira else 1
	text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if _inteira else TextServer.OVERRUN_TRIM_ELLIPSIS
	add_theme_color_override("font_color", CowTema.APAGADO if _inteira else CowTema.SUAVE)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and CowPreferencias.explicacoes() == "compactas":
		_inteira = not _inteira
		_resumir()
		accept_event()
