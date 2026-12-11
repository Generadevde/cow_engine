class_name CowPincelTelas
extends RefCounted
## Por onde as telas desenham. Sem recortes, desenha direto no Control (como sempre foi).
## Com recortes (um elemento "Recortado pela caixa de" um painel), grava os desenhos em partes, em ordem:
## cada parte vai para uma folha (um Control filho) com a caixa do recorte; assim o que fica dentro do
## painel é cortado na borda e a ordem de cima e de baixo continua a mesma.

var alvo: CanvasItem
var gravando := false
var partes: Array = []  ## [{"corte": Rect2 ou null, "cmds": [[nome, args], ...]}]
var _pilha: Array = []  ## os recortes abertos (cada um já cortado pelo de fora)


func comecar(com_cortes: bool) -> void:
	gravando = com_cortes
	partes = [{"corte": null, "cmds": []}] if com_cortes else []
	_pilha.clear()


## O recorte de agora (ou null).
func corte() -> Variant:
	return _pilha[-1] if not _pilha.is_empty() else null


## Daqui em diante, cortado pela caixa r (dentro do recorte que já está aberto).
func cortar(r: Rect2) -> void:
	var c: Variant = corte()
	var novo := r.abs()
	if c is Rect2:
		novo = (c as Rect2).intersection(novo)
	_pilha.append(novo)
	if gravando:
		partes.append({"corte": novo, "cmds": []})


func fim_corte() -> void:
	if _pilha.is_empty():
		return
	_pilha.pop_back()
	if gravando:
		partes.append({"corte": corte(), "cmds": []})


## Uma caixa de clique fica só com a parte que aparece.
func no_corte(r: Rect2) -> Rect2:
	var c: Variant = corte()
	if c is Rect2:
		var i := (c as Rect2).intersection(r)
		return i if i.has_area() else Rect2()
	return r


func _cmd(nome: StringName, args: Array) -> void:
	if gravando:
		(partes[-1]["cmds"] as Array).append([nome, args])
	else:
		alvo.callv(nome, args)


func draw_rect(...a: Array) -> void:
	_cmd(&"draw_rect", a)


## O estilo de letra do elemento sendo desenhado: contorno e sombra (CowFontes.estilo); vazio = nada.
var estilo := {}


func draw_string(...a: Array) -> void:
	if not estilo.is_empty() and a.size() >= 3:
		_com_estilo(a, false)
	_cmd(&"draw_string", a)


func draw_multiline_string(...a: Array) -> void:
	if not estilo.is_empty() and a.size() >= 3:
		_com_estilo(a, true)
	_cmd(&"draw_multiline_string", a)


## A sombra e o contorno embaixo do texto: [fonte, ponto, texto, alinhar, largura, tamanho, (linhas,) cor].
func _com_estilo(a: Array, multi: bool) -> void:
	var b := a.duplicate()
	var faltam: Array = [HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, -1, Color.WHITE] if multi else [HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color.WHITE]
	while b.size() < (8 if multi else 7):
		b.append(faltam[b.size() - 3])
	var i_cor := 7 if multi else 6
	var cor: Color = b[i_cor] if b[i_cor] is Color else Color.WHITE
	var sombra := float(estilo.get("sombra", 0.0))
	if sombra > 0.0:
		var bs := b.duplicate()
		bs[1] = (b[1] as Vector2) + Vector2(sombra, sombra)
		var cs: Color = estilo["cor_sombra"]
		bs[i_cor] = Color(cs.r, cs.g, cs.b, cs.a * cor.a)
		_cmd(&"draw_multiline_string" if multi else &"draw_string", bs)
	var contorno := float(estilo.get("contorno", 0.0))
	if contorno > 0.0:
		var bc := b.slice(0, i_cor)
		var cc: Color = estilo["cor_contorno"]
		bc.append(int(contorno * 2.0))
		bc.append(Color(cc.r, cc.g, cc.b, cc.a * cor.a))
		_cmd(&"draw_multiline_string_outline" if multi else &"draw_string_outline", bc)


func draw_line(...a: Array) -> void:
	_cmd(&"draw_line", a)


func draw_colored_polygon(...a: Array) -> void:
	_cmd(&"draw_colored_polygon", a)


func draw_circle(...a: Array) -> void:
	_cmd(&"draw_circle", a)


func draw_set_transform_matrix(...a: Array) -> void:
	_cmd(&"draw_set_transform_matrix", a)


func draw_texture_rect(...a: Array) -> void:
	_cmd(&"draw_texture_rect", a)


## Uma folha: desenha uma parte gravada, no lugar dela (com a caixa do recorte).
class Folha:
	extends Control
	var cmds: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var volta := Transform2D(0.0, -position)
		draw_set_transform_matrix(volta)
		for c: Array in cmds:
			if c[0] == &"draw_set_transform_matrix":
				draw_set_transform_matrix(volta * (c[1][0] as Transform2D))
			else:
				callv(c[0], c[1])


## Põe as partes gravadas nas folhas de "dono" (cria e esconde as que faltam ou sobram).
func espalhar(dono: Control, folhas: Array) -> void:
	var n := partes.size() if gravando else 0
	while folhas.size() < n:
		var f := Folha.new()
		dono.add_child(f)
		folhas.append(f)
	for i in folhas.size():
		var f2: Folha = folhas[i]
		if i >= n or (partes[i]["cmds"] as Array).is_empty():
			f2.visible = false
			f2.cmds = []
			continue
		var c: Variant = partes[i]["corte"]
		var r: Rect2 = c if c is Rect2 else Rect2(Vector2.ZERO, dono.size)
		f2.visible = true
		f2.position = r.position
		f2.size = r.size
		f2.clip_contents = c is Rect2
		f2.cmds = partes[i]["cmds"]
		f2.queue_redraw()
