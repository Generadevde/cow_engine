class_name CowQuadroEstados
extends Control
## O desenho de uma máquina de estados (espaço IA): cada estado é uma caixa que se arrasta, cada
## transição é uma seta com a condição escrita. "Qualquer estado" (em cima, à esquerda) guarda as
## transições que valem de qualquer um (interrupções). O estado atual (do jogo ou do laboratório)
## fica em âmbar; o inicial tem ▶.

signal escolheu(nome: String)  ## "" = Qualquer estado
signal mexeu

const LARG := 150.0
const ALT := 44.0
const QUALQUER := "*"

var fsm: Dictionary = {}
var escolhido := ""
var atual := ""  ## o estado de agora (jogo ou laboratório)
var _arrasto := ""
var _de := Vector2.ZERO


func mostrar(f: Dictionary) -> void:
	fsm = f
	_arrumar()
	queue_redraw()


## Quem ainda não tem lugar vai para uma grade.
func _arrumar() -> void:
	var lista: Array = fsm.get("lista", [])
	var i := 0
	for s: Dictionary in lista:
		var p: Array = s.get("pos", [0.0, 0.0])
		if float(p[0]) == 0.0 and float(p[1]) == 0.0:
			@warning_ignore("integer_division")
			s["pos"] = [40.0 + (i % 3) * 230.0, 110.0 + (i / 3) * 120.0]
		i += 1
	var fim := Vector2(600, 320)
	for s: Dictionary in lista:
		fim = fim.max(_rect(s).end + Vector2(30, 30))
	custom_minimum_size = fim


func _rect(s: Dictionary) -> Rect2:
	var p: Array = s.get("pos", [0.0, 0.0])
	return Rect2(Vector2(float(p[0]), float(p[1])), Vector2(LARG, ALT))


func _rect_qualquer() -> Rect2:
	return Rect2(Vector2(14, 14), Vector2(LARG, 34))


func _draw() -> void:
	var fonte := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), CowTema.FUNDO)
	var lista: Array = fsm.get("lista", [])
	var por_nome := {}
	for s: Dictionary in lista:
		por_nome[str(s.get("nome", ""))] = s
	# setas
	var pares := {}
	for s: Dictionary in lista:
		for t: Dictionary in s.get("transicoes", []):
			pares[str(s["nome"]) + ">" + str(t.get("para", ""))] = true
	var vezes := {}
	for s: Dictionary in lista:
		for t: Dictionary in s.get("transicoes", []):
			var para: Dictionary = por_nome.get(str(t.get("para", "")), {})
			if para.is_empty():
				continue
			var par := str(s["nome"]) + ">" + str(t.get("para", ""))
			var volta := pares.has(str(t.get("para", "")) + ">" + str(s["nome"]))
			_seta(fonte, _rect(s), _rect(para), t, volta, str(s["nome"]) == escolhido, false, int(vezes.get(par, 0)))
			vezes[par] = int(vezes.get(par, 0)) + 1
	var rq := _rect_qualquer()
	for t: Dictionary in fsm.get("qualquer", []):
		var para2: Dictionary = por_nome.get(str(t.get("para", "")), {})
		if not para2.is_empty():
			_seta(fonte, rq, _rect(para2), t, false, escolhido == QUALQUER, true)
	# caixas
	draw_rect(rq, CowTema.PAINEL)
	draw_rect(rq, CowTema.DESTAQUE if escolhido == QUALQUER else CowTema.BORDA_FORTE, false, 2.0 if escolhido == QUALQUER else 1.0)
	draw_string(fonte, rq.position + Vector2(10, 22), "Qualquer estado", HORIZONTAL_ALIGNMENT_LEFT, LARG - 14, 13, CowTema.APAGADO)
	var ini := str(fsm.get("inicial", ""))
	if ini == "" and not lista.is_empty():
		ini = str(lista[0].get("nome", ""))
	for s: Dictionary in lista:
		var r := _rect(s)
		var nome := str(s.get("nome", ""))
		var agora := nome == atual
		draw_rect(r, Color(CowTema.AMBAR, 0.22) if agora else CowTema.PAINEL_2)
		draw_rect(r, CowTema.AMBAR if agora else CowTema.BORDA_FORTE, false, 2.5 if agora else 1.0)
		if nome == escolhido:
			draw_rect(r.grow(3), CowTema.DESTAQUE, false, 2.0)
		draw_string(fonte, r.position + Vector2(10, 20), ("▶ " if nome == ini else "") + nome, HORIZONTAL_ALIGNMENT_LEFT, LARG - 14, 14, CowTema.TEXTO)
		var dentro: String = {"acao": "faz: " + (str(s.get("estado", "")) if str(s.get("estado", "")) != "" else nome), "arvore": "árvore", "pontuacao": "pontuação", "plano": "plano"}.get(str(s.get("dentro", "acao")), "")
		draw_string(fonte, r.position + Vector2(10, 37), dentro, HORIZONTAL_ALIGNMENT_LEFT, LARG - 14, 11, CowTema.SUAVE)


func _seta(fonte: Font, a: Rect2, b: Rect2, t: Dictionary, volta: bool, forte: bool, tracejada := false, n := 0) -> void:
	var ca := a.get_center()
	var cb := b.get_center()
	var dir := (cb - ca).normalized()
	if dir.length() < 0.01:
		return
	var lado := Vector2(-dir.y, dir.x) * (10.0 if volta else 0.0)
	var p0 := _borda(a, ca, dir) + lado
	var p1 := _borda(b, cb, -dir) + lado
	var cor := CowTema.AMBAR if forte else Color(CowTema.APAGADO, 0.7)
	if tracejada:
		draw_dashed_line(p0, p1, cor, 1.5, 6.0)
	else:
		draw_line(p0, p1, cor, 2.0 if forte else 1.4)
	var pa := p1 - dir * 10.0
	draw_colored_polygon(PackedVector2Array([p1, pa + Vector2(-dir.y, dir.x) * 5.0, pa - Vector2(-dir.y, dir.x) * 5.0]), cor)
	var se: Array = t.get("se", [])
	var txt := " e ".join(se.map(func(x: Dictionary) -> String: return CowDecisao.texto_teste(x)))
	if float(t.get("depois", 0.0)) > 0.0:
		txt += (" · " if txt != "" else "") + "após %s s" % str(snappedf(float(t["depois"]), 0.1))
	if float(t.get("prioridade", 0.0)) != 0.0:
		txt = "[%s] " % str(snappedf(float(t["prioridade"]), 0.1)) + txt
	if txt != "":
		var meio := (p0 + p1) * 0.5 + lado * 1.2 + Vector2(0, 17.0 * n)  # várias entre os mesmos dois: uma embaixo da outra
		var w := minf(fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0, 200.0)
		draw_rect(Rect2(meio - Vector2(w * 0.5, 9), Vector2(w, 16)), Color(CowTema.FUNDO, 0.85))
		draw_string(fonte, meio + Vector2(-w * 0.5 + 4, 4), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 6, 11, cor)


func _borda(r: Rect2, c: Vector2, dir: Vector2) -> Vector2:
	var tx := (r.size.x * 0.5) / absf(dir.x) if absf(dir.x) > 0.001 else INF
	var ty := (r.size.y * 0.5) / absf(dir.y) if absf(dir.y) > 0.001 else INF
	return c + dir * minf(tx, ty)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if _rect_qualquer().has_point(ev.position):
				escolhido = QUALQUER
				queue_redraw()
				escolheu.emit("")
				accept_event()
				return
			for s: Dictionary in fsm.get("lista", []):
				if _rect(s).has_point(ev.position):
					escolhido = str(s.get("nome", ""))
					_arrasto = escolhido
					_de = ev.position - _rect(s).position
					queue_redraw()
					escolheu.emit(escolhido)
					accept_event()
					return
		elif _arrasto != "":
			_arrasto = ""
			_arrumar()
			mexeu.emit()
	if ev is InputEventMouseMotion and _arrasto != "":
		var s2 := CowDecisao.estado_por_nome(fsm, _arrasto)
		if not s2.is_empty():
			var p: Vector2 = (ev.position - _de).max(Vector2(0, 60))
			s2["pos"] = [snappedf(p.x, 10.0), snappedf(p.y, 10.0)]
			queue_redraw()
		accept_event()
