class_name CowCapturaTecla
extends Button
## Um botão "+ entrada": clicado, espera a próxima tecla, botão do controle de videogame ou botão do
## mouse e devolve o nome dela (ESPAÇO, CONTROLE A, MOUSE DIREITO). Esc desiste.

signal capturou(nome: String)

var esperando := false


func _ready() -> void:
	text = "+ entrada"
	tooltip_text = "Clique e aperte a tecla, o botão do controle ou o botão do mouse"
	focus_mode = Control.FOCUS_NONE
	pressed.connect(func() -> void:
		esperando = true
		text = "aperte…")


func _input(ev: InputEvent) -> void:
	if not esperando:
		return
	var nome := ""
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE:
			_parar()
			get_viewport().set_input_as_handled()
			return
		nome = CowJogar.nome_da_tecla(ev)
	elif ev is InputEventJoypadButton and ev.pressed:
		nome = CowControles.nome_botao(ev.button_index)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index in CowControles.MOUSE:
		# o próprio clique que ligou a espera não conta
		if get_global_rect().has_point(ev.position) and ev.button_index == MOUSE_BUTTON_LEFT:
			return
		nome = CowControles.nome_mouse(ev.button_index)
	if nome == "":
		return
	get_viewport().set_input_as_handled()
	_parar()
	capturou.emit(nome)


func _parar() -> void:
	esperando = false
	text = "+ entrada"
