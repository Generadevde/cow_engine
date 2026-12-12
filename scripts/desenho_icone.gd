class_name CowDesenhoIcone
extends Control
## O ícone desenhado à mão: 32 × 32 pontinhos. Botão esquerdo usa a ferramenta (lápis, borracha, balde,
## pegar cor); o direito apaga. Desfazer guarda até 40 passos.

signal mudou  ## soltou o botão depois de mexer
signal cor_pegada(cor: Color)  ## a ferramenta "pegar cor" escolheu uma cor do desenho

const LADO := 32
const FERRAMENTAS := ["lapis", "borracha", "balde", "pegar"]

var imagem: Image
var cor := Color(0.9, 0.9, 0.9)
var ferramenta := "lapis"
var _tex: ImageTexture
var _antes: Array = []
var _ultimo := Vector2i(-1, -1)
var _mexeu := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(320, 320)
	if imagem == null:
		limpar(false)


## Começa de uma imagem (qualquer tamanho: vira 32 × 32).
func usar(img: Image, guardar := true) -> void:
	if guardar and imagem:
		_guardar()
	imagem = img.duplicate() as Image
	imagem.convert(Image.FORMAT_RGBA8)
	if imagem.get_size() != Vector2i(LADO, LADO):
		imagem.resize(LADO, LADO, Image.INTERPOLATE_BILINEAR)
	_atualizar()


func limpar(guardar := true) -> void:
	if guardar and imagem:
		_guardar()
	imagem = Image.create(LADO, LADO, false, Image.FORMAT_RGBA8)
	_atualizar()


func desfazer() -> bool:
	if _antes.is_empty():
		return false
	imagem = _antes.pop_back()
	_atualizar()
	return true


## Se o desenho tem algum pontinho.
func vazio() -> bool:
	return imagem == null or imagem.get_used_rect().size == Vector2i.ZERO


## As cores que o desenho usa (para a paleta ao lado), da mais usada para a menos.
func cores_usadas(maximo := 12) -> Array:
	var conta := {}
	for y in LADO:
		for x in LADO:
			var c := imagem.get_pixel(x, y)
			if c.a > 0.5:
				var k := c.to_html(false)
				conta[k] = int(conta.get(k, 0)) + 1
	var ks := conta.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return conta[a] > conta[b])
	return ks.slice(0, maximo).map(func(h: String) -> Color: return Color.html(h))


func _guardar() -> void:
	_antes.append(imagem.duplicate())
	if _antes.size() > 40:
		_antes.pop_front()


func _atualizar() -> void:
	if _tex == null or _tex.get_size() != Vector2(LADO, LADO):
		_tex = ImageTexture.create_from_image(imagem)
	else:
		_tex.update(imagem)
	queue_redraw()


func _caixa() -> Rect2:
	var l := floorf(minf(size.x, size.y) / LADO) * LADO
	return Rect2((size - Vector2(l, l)) * 0.5, Vector2(l, l))


func _ponto(p: Vector2) -> Vector2i:
	var cx := _caixa()
	var q := (p - cx.position) / cx.size * LADO
	return Vector2i(floori(q.x), floori(q.y))


func _dentro(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < LADO and p.y < LADO


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return
		if mb.pressed:
			var p := _ponto(mb.position)
			if not _dentro(p):
				return
			var apagar := mb.button_index == MOUSE_BUTTON_RIGHT
			var f := "borracha" if apagar else ferramenta
			if f == "pegar":
				cor = imagem.get_pixelv(p)
				cor.a = 1.0
				cor_pegada.emit(cor)
				return
			_guardar()
			_ultimo = p
			_mexeu = true
			_usar(f, p)
		elif _mexeu:
			_mexeu = false
			_ultimo = Vector2i(-1, -1)
			mudou.emit()
		accept_event()
	elif ev is InputEventMouseMotion and _mexeu:
		var mm := ev as InputEventMouseMotion
		var f2 := "borracha" if (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) else ferramenta
		if f2 not in ["lapis", "borracha"]:
			return
		var p2 := _ponto(mm.position)
		# o mouse pula pontinhos quando anda rápido: liga o anterior ao de agora
		var passos := maxi(absi(p2.x - _ultimo.x), absi(p2.y - _ultimo.y))
		for i in range(1, passos + 1):
			var q := Vector2i(Vector2(_ultimo).lerp(Vector2(p2), float(i) / passos).round())
			if _dentro(q):
				_usar(f2, q, false)
		_ultimo = p2
		_atualizar()


func _usar(f: String, p: Vector2i, refazer := true) -> void:
	match f:
		"lapis":
			imagem.set_pixelv(p, Color(cor, 1.0))
		"borracha":
			imagem.set_pixelv(p, Color(0, 0, 0, 0))
		"balde":
			_encher(p, Color(cor, 1.0))
	if refazer:
		_atualizar()


## O balde: pinta a mancha de mesma cor ligada ao ponto (de lado, não na diagonal).
func _encher(p: Vector2i, nova: Color) -> void:
	var velha := imagem.get_pixelv(p)
	if velha.is_equal_approx(nova):
		return
	var fila: Array[Vector2i] = [p]
	var visto := {p: true}
	while not fila.is_empty():
		var q: Vector2i = fila.pop_back()
		imagem.set_pixelv(q, nova)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := q + d
			if _dentro(n) and not visto.has(n) and imagem.get_pixelv(n).is_equal_approx(velha):
				visto[n] = true
				fila.append(n)


func _draw() -> void:
	var cx := _caixa()
	var c := cx.size.x / LADO
	# xadrez atrás: o que é transparente aparece assim
	for y in LADO:
		for x in LADO:
			draw_rect(Rect2(cx.position + Vector2(x, y) * c, Vector2(c, c)), Color(0.22, 0.23, 0.26) if (x + y) % 2 == 0 else Color(0.17, 0.18, 0.2))
	if _tex:
		draw_texture_rect(_tex, cx, false)
	var linha := Color(1, 1, 1, 0.06)
	for i in range(1, LADO):
		draw_line(cx.position + Vector2(i * c, 0), cx.position + Vector2(i * c, cx.size.y), linha)
		draw_line(cx.position + Vector2(0, i * c), cx.position + Vector2(cx.size.x, i * c), linha)
	draw_rect(cx, Color(1, 1, 1, 0.25), false, 1.0)
