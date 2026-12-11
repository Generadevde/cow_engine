class_name CowDivisor
extends Control
## A borda entre duas regiões: arraste para mudar o tamanho. Aparece só ao passar o mouse.

signal arrastou(delta: float)
signal soltou

var deitado := true  ## true: borda em pé (muda a largura); false: borda deitada (muda a altura)
var _arrastando := false
var _em_cima := false


static func novo(em_pe: bool) -> CowDivisor:
	var d := CowDivisor.new()
	d.deitado = em_pe
	return d


func _ready() -> void:
	custom_minimum_size = Vector2(8, 0) if deitado else Vector2(0, 8)
	mouse_default_cursor_shape = Control.CURSOR_HSIZE if deitado else Control.CURSOR_VSIZE
	tooltip_text = "Arraste para mudar o tamanho"
	mouse_entered.connect(func() -> void:
		_em_cima = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_em_cima = false
		queue_redraw())


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_arrastando = ev.pressed
		if not ev.pressed:
			soltou.emit()
		queue_redraw()
		accept_event()
	elif ev is InputEventMouseMotion and _arrastando:
		arrastou.emit(ev.relative.x if deitado else ev.relative.y)
		accept_event()


func _draw() -> void:
	if not (_em_cima or _arrastando):
		return
	var cor := Color(CowTema.DESTAQUE, 0.8 if _arrastando else 0.4)
	if deitado:
		draw_rect(Rect2(size.x * 0.5 - 1, 6, 2, size.y - 12), cor)
	else:
		draw_rect(Rect2(6, size.y * 0.5 - 1, size.x - 12, 2), cor)
