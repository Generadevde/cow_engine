class_name CowTelasJogo
extends Control
## Desenha as telas do projeto por cima do jogo (HUD, menus, inventários), os avisos, os balões
## de fala e a caixa de conversa, e trata os cliques nelas. As telas são desenhadas para 1920×1080 e
## escalam para qualquer tamanho de janela, mantendo os cantos (âncoras).

const BASE := Vector2(1920, 1080)

var sim: CowSim
var vista: CowVistaMundo
var previa := false  ## no editor: mostra todas as telas, sem jogo rodando
var telas_previa: Array = []  ## ids das telas para mostrar na prévia
var _memoria := {}
var _alvos: Array = []  ## [Rect2, acao] montado ao desenhar, para os cliques
var _mouse := Vector2(-1, -1)
var _abriu := {}  ## id da tela -> quando abriu (para o movimento de entrada)
var _alfa := 1.0  ## transparência do elemento sendo desenhado (movimentos)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func escala() -> float:
	return minf(size.x / BASE.x, size.y / BASE.y)


func _cor(t: Variant, padrao := Color.WHITE) -> Color:
	var s := str(t)
	return Color.from_string(s, padrao) if s != "" else padrao


func _draw() -> void:
	_alvos.clear()
	if sim == null and not previa:
		return
	var k := escala()
	var tam_base := size / k
	var fonte := get_theme_default_font()
	var projeto: CowProjeto = sim.projeto if sim else null
	if projeto == null:
		return
	var ids := telas_previa if previa else sim.telas_abertas.keys()
	var telas := []
	for id: String in ids:
		if projeto.telas.has(id):
			telas.append(projeto.telas[id])
	telas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("camada", 0.0)) < float(b.get("camada", 0.0)))
	var agora := sim.tempo if sim else Time.get_ticks_msec() / 1000.0
	var relogio := Time.get_ticks_msec() / 1000.0  # os movimentos andam mesmo com o jogo pausado
	for id: String in _abriu.keys():
		if not ids.has(id):
			_abriu.erase(id)
	for t: Dictionary in telas:
		var tid := str(t.get("id", ""))
		if not _abriu.has(tid):
			_abriu[tid] = relogio
		# entrada da tela ao abrir
		var u := clampf((relogio - float(_abriu[tid])) / maxf(float(t.get("entrada_s", 0.25)), 0.01), 0.0, 1.0)
		u = 1.0 - (1.0 - u) * (1.0 - u)
		var entrada := str(t.get("entrada", "nenhuma"))
		for el: Dictionary in t.get("elementos", []):
			if not previa and not CowTela.visivel(el, sim, _memoria):
				continue
			var r := Rect2(CowTela.posicao(el, tam_base) * k, Vector2(float(el["tam"][0]), float(el["tam"][1])) * k)
			var mv := CowTela.movimento(el, sim, _memoria, relogio if previa else agora)
			var esc: float = mv["esc"]
			var desl: Vector2 = mv["desl"]
			_alfa = mv["alfa"]
			match entrada:
				"surgir":
					_alfa *= u
				"deslizar":
					_alfa *= u
					desl.y += (1.0 - u) * 60.0
				"crescer":
					_alfa *= u
					esc *= lerpf(0.8, 1.0, u)
			var mexe := esc != 1.0 or desl != Vector2.ZERO or float(mv["giro"]) != 0.0
			if mexe:
				var c := r.get_center()
				draw_set_transform_matrix(Transform2D(float(mv["giro"]), Vector2(esc, esc), 0.0, c + desl * k) * Transform2D(0.0, -c))
			_desenhar(el, r, k, fonte, t)
			if mexe:
				draw_set_transform_matrix(Transform2D.IDENTITY)
	_alfa = 1.0
	if previa:
		return
	_baloes(fonte)
	_avisos(fonte, k)
	_conversa(fonte, k)


func _desenhar(el: Dictionary, r: Rect2, k: float, fonte: Font, tela: Dictionary) -> void:
	var fundo := _cor(el.get("fundo"), Color(0, 0, 0, 0))
	var borda := _cor(el.get("borda"), Color(0, 0, 0, 0))
	var cor := _cor(el.get("cor"), Color.WHITE)
	var branco := Color(1, 1, 1, _alfa)
	fundo.a *= _alfa
	borda.a *= _alfa
	cor.a *= _alfa
	var fs := maxi(int(float(el.get("fonte", 22.0)) * k), 6)
	var texto := CowTela.preencher(str(el.get("texto", "")), CowTela.quem(el, sim), sim)
	var clique: Dictionary = el.get("clique", {})
	var clicavel := str(clique.get("acao", "")) != ""
	var em_cima := r.has_point(_mouse)
	match str(el.get("tipo", "texto")):
		"barra":
			draw_rect(r, fundo)
			var f := CowTela.fracao(el, sim)
			draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), cor)
			if borda.a > 0.0:
				draw_rect(r, borda, false, maxf(1.0, 2.0 * k))
			if texto != "":
				draw_string(fonte, Vector2(r.position.x, r.get_center().y + fs * 0.35), texto, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, branco)
		"grade":
			draw_rect(r, fundo)
			if borda.a > 0.0:
				draw_rect(r, borda, false, maxf(1.0, k))
			var col := maxi(int(el.get("colunas", 6.0)), 1)
			var lado := float(el.get("slot", 48.0)) * k
			var itens := CowTela.itens(el, sim)
			var linhas := maxi(int(r.size.y / (lado + 4 * k)), 1)
			for i in col * linhas:
				var sr := Rect2(r.position + Vector2(4 * k + (i % col) * (lado + 4 * k), 4 * k + (i / col) * (lado + 4 * k)), Vector2(lado, lado))
				if sr.end.x > r.end.x + 1 or sr.end.y > r.end.y + 1:
					continue
				draw_rect(sr, Color(1, 1, 1, (0.12 if not sr.has_point(_mouse) else 0.28) * _alfa))
				draw_rect(sr, borda, false, maxf(1.0, k))
				if i < itens.size():
					var it: Dictionary = itens[i]
					var ic := str(it["icone"]) if str(it["icone"]) != "" else str(it["texto"]).left(1).to_upper()
					draw_string(fonte, Vector2(sr.position.x, sr.get_center().y + lado * 0.18), ic, HORIZONTAL_ALIGNMENT_CENTER, lado, int(lado * 0.55), cor)
					var q: Variant = it["qtd"]
					if q is float and q > 1.0:
						draw_string(fonte, sr.end - Vector2(lado, 4 * k), str(int(q)), HORIZONTAL_ALIGNMENT_RIGHT, lado - 3 * k, int(lado * 0.28), branco)
				if clicavel:
					_alvos.append([sr, clique, el, tela, i, itens[i] if i < itens.size() else null])
		"letras":
			var y := r.position.y + fs
			for linha in texto.split("\n"):
				draw_string(fonte, Vector2(r.position.x, y), linha, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor)
				y += fs * 1.05
		_:
			draw_rect(r, fundo.lightened(0.15) if (clicavel and em_cima) else fundo)
			if borda.a > 0.0:
				draw_rect(r, borda, false, maxf(1.0, 2.0 * k))
			if texto != "":
				var al: HorizontalAlignment = {"esquerda": HORIZONTAL_ALIGNMENT_LEFT, "meio": HORIZONTAL_ALIGNMENT_CENTER, "direita": HORIZONTAL_ALIGNMENT_RIGHT}.get(str(el.get("alinhar", "esquerda")), HORIZONTAL_ALIGNMENT_LEFT)
				var y2 := r.position.y + fs
				if str(el.get("tipo")) == "botao":
					y2 = r.get_center().y + fs * 0.35
				for linha2 in texto.split("\n"):
					draw_string(fonte, Vector2(r.position.x + 8 * k, y2), linha2, al, r.size.x - 16 * k, fs, cor)
					y2 += fs * 1.2
			if clicavel:
				_alvos.append([r, clique, el, tela, -1, null])


func _baloes(fonte: Font) -> void:
	sim.baloes = sim.baloes.filter(func(b: Dictionary) -> bool: return float(b["ate"]) > sim.tempo and (b["ent"] as CowEntidade).viva)
	for b: Dictionary in sim.baloes:
		var e: CowEntidade = b["ent"]
		var p: Vector3 = e.props.get("posicao", Vector3.ZERO)
		var y := vista.terreno.altura_em(p.x, p.z) if vista and vista.terreno else 0.0
		var sp := vista.posicao_na_tela(Vector3(p.x, y + p.y + 2.8, p.z)) if vista else Vector2.ZERO
		var w := minf(fonte.get_string_size(str(b["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24, 360)
		var r := Rect2(sp - Vector2(w * 0.5, 34), Vector2(w, 30))
		draw_rect(r, Color(0.95, 0.94, 0.9, 0.95))
		draw_colored_polygon(PackedVector2Array([sp - Vector2(6, 4), sp + Vector2(6, -4), sp + Vector2(0, 6)]), Color(0.95, 0.94, 0.9, 0.95))
		draw_string(fonte, r.position + Vector2(12, 21), str(b["texto"]), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 16, Color(0.1, 0.1, 0.1))


func _avisos(fonte: Font, k: float) -> void:
	sim.avisos_tela = sim.avisos_tela.filter(func(a: Dictionary) -> bool: return float(a["ate"]) > sim.tempo)
	var y := 90.0 * k
	for a: Dictionary in sim.avisos_tela:
		var falta := float(a["ate"]) - sim.tempo
		var w := fonte.get_string_size(str(a["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k)).x + 48 * k
		var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, y), Vector2(w, 46 * k))
		var alfa := clampf(falta / 0.5, 0.0, 1.0)
		draw_rect(r, Color(0.08, 0.09, 0.08, 0.85 * alfa))
		draw_rect(r, Color(0.95, 0.72, 0.29, alfa), false, 2.0)
		draw_string(fonte, r.position + Vector2(24 * k, 31 * k), str(a["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k), Color(1, 1, 1, alfa))
		y += 56 * k


func _conversa(fonte: Font, k: float) -> void:
	var ag := CowConversa.agora(sim)
	if ag.is_empty():
		return
	var r := Rect2(Vector2(size.x * 0.5 - 760 * k, size.y - 330 * k), Vector2(1520 * k, 290 * k))
	draw_rect(r, Color(0.05, 0.06, 0.05, 0.92))
	draw_rect(r, Color(0.95, 0.72, 0.29, 0.8), false, 2.0)
	var x := r.position.x + 32 * k
	var y := r.position.y + 46 * k
	if str(ag["quem"]) != "":
		draw_string(fonte, Vector2(x, y), str(ag["quem"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k), Color(0.95, 0.72, 0.29))
		y += 40 * k
	draw_multiline_string(fonte, Vector2(x, y), str(ag["texto"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 64 * k, int(26 * k), -1, Color(0.95, 0.94, 0.9))
	y += 70 * k
	var rs: Array = ag["respostas"]
	if rs.is_empty():
		var rc := Rect2(Vector2(r.end.x - 260 * k, r.end.y - 56 * k), Vector2(230 * k, 40 * k))
		draw_string(fonte, rc.position + Vector2(0, 28 * k), "continuar ▸  (Enter)", HORIZONTAL_ALIGNMENT_RIGHT, rc.size.x, int(20 * k), Color(0.95, 0.72, 0.29) if rc.has_point(_mouse) else Color(0.7, 0.7, 0.65))
		_alvos.append([rc, {"acao": "_conversa", "alvo": 0}, {}, {}, -1, null])
		return
	for i in rs.size():
		var rr := Rect2(Vector2(x, y + i * 36 * k - 26 * k), Vector2(r.size.x - 64 * k, 34 * k))
		var em := rr.has_point(_mouse)
		draw_string(fonte, Vector2(x, y + i * 36 * k), "%d.  %s" % [i + 1, rs[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color(0.95, 0.72, 0.29) if em else Color(0.85, 0.85, 0.8))
		_alvos.append([rr, {"acao": "_conversa", "alvo": i}, {}, {}, -1, null])


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
	if previa or sim == null or not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	for i in range(_alvos.size() - 1, -1, -1):
		var a: Array = _alvos[i]
		if (a[0] as Rect2).has_point(ev.position):
			_acao(a[1], a[2], a[3], a[4], a[5])
			accept_event()
			return
	# clique fora de qualquer coisa: se alguma tela aberta bloqueia, o clique não vai para o jogo
	for id: String in sim.telas_abertas:
		if bool(sim.projeto.telas.get(id, {}).get("bloqueia", false)):
			accept_event()
			return


func _acao(clique: Dictionary, el: Dictionary, tela: Dictionary, slot: int, item: Variant) -> void:
	var alvo := str(clique.get("alvo", ""))
	if str(clique.get("som", "")) != "":
		sim.pedir_som(str(clique["som"]))
	match str(clique.get("acao", "")):
		"_conversa":
			CowConversa.escolher(sim, int(clique["alvo"]))
		"evento":
			sim.emitir(alvo, float(slot + 1) if slot >= 0 else null, {"tela": tela.get("nome", ""), "elemento": el.get("id", ""), "posição": float(slot + 1), "item": item}, null)
		"abrir":
			sim.telas_abertas[_id(alvo)] = true
		"fechar":
			sim.telas_abertas.erase(_id(alvo) if alvo != "" else str(tela.get("id", "")))
		"alternar":
			var id := _id(alvo)
			if sim.telas_abertas.has(id):
				sim.telas_abertas.erase(id)
			else:
				sim.telas_abertas[id] = true


func _id(nome: String) -> String:
	if sim.projeto.telas.has(nome):
		return nome
	for k: String in sim.projeto.telas:
		if Catalogo.simples(str(sim.projeto.telas[k].get("nome", ""))) == Catalogo.simples(nome):
			return k
	return nome
