class_name CowEspacoCenas
extends HBoxContainer
## Cenas (cinemáticas), dentro do espaço Telas: uma linha do tempo de ações (câmera, personagens
## andando e falando, sons, músicas, efeitos, legendas, transições, eventos e conversas) com uma
## prévia do mundo que mostra a câmera e quem anda em cada instante. "Ver no jogo" toca a cena de verdade.

signal mudou
signal ver_no_jogo(cena_id: String)

const ESQ := 130.0
const TOPO := 22.0
const LIN := 34.0

var projeto: CowProjeto
var cena_id := ""
var vista: CowVistaMundo
var t := 0.0
var tocando := false
var _sel := -1  ## índice da ação escolhida
var _arrasto := {}
var _pegar := ""  ## campo de posição esperando um clique no mundo ("alvo", "destino", "onde")
var _tl: Control
var _sobre: Control
var _dir: VBoxContainer
var _l_tempo: Label
var _b_tocar: Button
var _ents: Array = []  ## as entidades do começo do mundo (para a prévia)
var _jogador := ""  ## o nome de quem a prévia trata como jogador
var _segue := {}  ## modelo -> a câmera segue ele? (guardado)


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	vista = CowVistaMundo.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.gui_input.connect(_mouse_vista)
	meio.add_child(vista)
	_sobre = Control.new()
	_sobre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sobre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobre.draw.connect(_desenhar_sobre)
	vista.add_child(_sobre)
	_tl = Control.new()
	_tl.custom_minimum_size.y = 210
	_tl.clip_contents = true
	_tl.draw.connect(_desenhar_tl)
	_tl.gui_input.connect(_mouse_tl)
	meio.add_child(_tl)
	var tr := HBoxContainer.new()
	meio.add_child(tr)
	_b_tocar = CowTema.botao("▶ Prévia", "Toca a cena aqui (câmera e quem anda; as regras só rodam no jogo)")
	_b_tocar.pressed.connect(func() -> void:
		tocando = not tocando
		if tocando and t >= float(_cena().get("duracao", 0.0)):
			t = 0.0)
	tr.add_child(_b_tocar)
	var b0 := CowTema.botao("⏮", "Volta para o começo")
	b0.pressed.connect(func() -> void: ir_para(0.0))
	tr.add_child(b0)
	_l_tempo = CowTema.rotulo("", 13, CowTema.APAGADO)
	_l_tempo.custom_minimum_size.x = 110
	tr.add_child(_l_tempo)
	var bj := CowTema.botao("▶ Ver no jogo", "Joga o mundo de verdade e toca esta cena no começo", CowTema.VERDE)
	bj.pressed.connect(func() -> void: ver_no_jogo.emit(cena_id))
	tr.add_child(bj)
	var sd := ScrollContainer.new()
	sd.custom_minimum_size.x = 360
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pd := PanelContainer.new()
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.add_child(pd)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.add_child(_dir)
	add_child(sd)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	vista.projeto = p
	vista.config = p.letras
	cena_id = ""
	for k: String in p.cenas:
		cena_id = k
		break
	var w: Dictionary = p.mundos.get(p.mundo_inicial, {})
	vista.usar_terreno(CowTerreno.de_json(w.get("terreno")))
	vista.hora = 10.0
	_ents = w.get("entidades", [])
	_segue.clear()
	_jogador = ""
	for e: Dictionary in _ents:
		var mid := p.resolver_modelo(str(e.get("modelo", "")))
		if _segue_camera(mid):
			_jogador = str(e.get("nome", "")) if str(e.get("nome", "")) != "" else "jogador"
			break
	_sel = -1
	t = 0.0
	montar()


## Um modelo cujas regras põem a câmera nele (é quem o jogador controla).
func _segue_camera(mid: String) -> bool:
	if _segue.has(mid):
		return _segue[mid]
	_segue[mid] = _procura_camera(mid)
	return _segue[mid]


func _procura_camera(mid: String) -> bool:
	for g: CowGrafo in projeto.regras_de(mid).map(func(r: String) -> CowGrafo: return projeto.regras.get(r)):
		if g == null:
			continue
		for no: Dictionary in g.nos.values():
			if no["op"] == "jog.camera":
				return true
	return false


func _cena() -> Dictionary:
	return projeto.cenas.get(cena_id, {}) if projeto else {}


func escolher(id: String) -> void:
	cena_id = id
	_sel = -1
	t = 0.0
	tocando = false
	montar()


func nova_cena() -> String:
	var nome := "Cena"
	var n := 2
	while projeto.cenas.values().any(func(c: Dictionary) -> bool: return c.get("nome") == nome):
		nome = "Cena %d" % n
		n += 1
	var id := CowProjeto.id_de(nome, projeto.cenas)
	projeto.cenas[id] = CowCena.nova(id, nome)
	escolher(id)
	mudou.emit()
	return id


func ir_para(x: float) -> void:
	t = clampf(x, 0.0, float(_cena().get("duracao", 0.0)))
	_tl.queue_redraw()


# --- prévia: onde cada um está e onde a câmera olha ------------------------------------------

## Nome -> {"pos", "giro"} no começo (pelo mundo inicial). O jogador também atende por "jogador".
func _inicio() -> Dictionary:
	var r := {}
	for e: Dictionary in _ents:
		var nm := str(e.get("nome", ""))
		var pr: Dictionary = e.get("props", {})
		if not (pr.get("posicao") is Vector3):
			continue
		var st := {"pos": pr["posicao"], "giro": float(pr.get("giro", 0.0)) if pr.get("giro") is float else 0.0}
		if nm != "":
			r[nm] = st
		if _segue_camera(projeto.resolver_modelo(str(e.get("modelo", "")))) and not r.has("jogador"):
			r["jogador"] = st
	return r


func _nomes() -> Array:
	var r: Array = ["jogador"]
	for e: Dictionary in _ents:
		var nm := str(e.get("nome", ""))
		if nm != "" and not r.has(nm):
			r.append(nm)
	return r


func _process(delta: float) -> void:
	if not is_visible_in_tree() or projeto == null:
		return
	var c := _cena()
	if tocando and not c.is_empty():
		t += delta
		if t >= float(c.get("duracao", 0.0)):
			t = float(c.get("duracao", 0.0))
			tocando = false
		_tl.queue_redraw()
	_b_tocar.text = "⏸ Pausar" if tocando else "▶ Prévia"
	_tl.custom_minimum_size.y = maxf(TOPO + _linhas().size() * LIN + 12.0, 200.0) if not c.is_empty() else 120.0
	_l_tempo.text = "%.2f s de %.2f" % [t, float(c.get("duracao", 0.0))] if not c.is_empty() else ""
	var ini := _inicio()
	var pos := CowCena.posicoes_em(c, t, ini) if not c.is_empty() else ini
	# quem é ator aparece onde a cena diz; os outros, onde estão no mundo
	var lista: Array = []
	for i in _ents.size():
		var e: Dictionary = _ents[i]
		var pr: Dictionary = (e.get("props", {}) as Dictionary).duplicate()
		var nm := str(e.get("nome", ""))
		var chave := nm if nm != "" else ("jogador" if _segue_camera(projeto.resolver_modelo(str(e.get("modelo", "")))) else "")
		if chave != "" and pos.has(chave):
			pr["posicao"] = pos[chave]["pos"]
			pr["giro"] = pos[chave]["giro"]
		lista.append({"chave": i, "modelo": projeto.resolver_modelo(str(e.get("modelo", ""))), "props": pr})
	vista.sincronizar(lista)
	var j: Variant = ini.get("jogador")
	var cam0 := {"alvo": (j as Dictionary)["pos"] if j is Dictionary else Vector3.ZERO, "zoom": 14.0, "giro": 45.0}
	var cam := CowCena.camera_em(c, t, cam0, func(n: String) -> Variant: return pos[n]["pos"] if pos.has(n) else null) if not c.is_empty() else {}
	if cam.is_empty():
		cam = cam0
	var ca: Vector3 = cam["alvo"]
	vista.alvo = Vector3(ca.x, (vista.terreno.altura_em(ca.x, ca.z) if vista.terreno else 0.0) + ca.y, ca.z)
	vista.pular_zoom(float(cam["zoom"]))
	vista.giro = float(cam["giro"])
	_sobre.queue_redraw()


## Por cima da prévia: falas, legenda e transição do instante, e as faixas de cinema.
func _desenhar_sobre() -> void:
	var c := _cena()
	if c.is_empty():
		return
	var fonte := get_theme_default_font()
	var w := _sobre.size.x
	var h := _sobre.size.y
	var pos := CowCena.posicoes_em(c, t, _inicio())
	var alfa := 0.0
	var cor := Color.BLACK
	for a: Dictionary in c.get("acoes", []):
		var ta := float(a["t"])
		if ta > t:
			break
		match str(a["tipo"]):
			"falar":
				if t < ta + float(a.get("segundos", 3.0)) and pos.has(str(a.get("quem", ""))):
					var p: Vector3 = pos[str(a["quem"])]["pos"]
					var sp := vista.posicao_na_tela(Vector3(p.x, (vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0) + p.y + 2.8, p.z))
					var tx := str(a.get("texto", ""))
					var bw := minf(fonte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 22, 340)
					_sobre.draw_rect(Rect2(sp - Vector2(bw * 0.5, 32), Vector2(bw, 28)), Color(0.95, 0.94, 0.9, 0.95))
					_sobre.draw_string(fonte, sp - Vector2(bw * 0.5 - 11, 13), tx, HORIZONTAL_ALIGNMENT_LEFT, bw - 22, 15, Color(0.1, 0.1, 0.1))
			"legenda":
				if t < ta + float(a.get("segundos", 3.0)):
					var tx2 := str(a.get("texto", ""))
					_sobre.draw_rect(Rect2(w * 0.15, h * 0.78, w * 0.7, 38), Color(0, 0, 0, 0.55))
					_sobre.draw_string(fonte, Vector2(w * 0.15, h * 0.78 + 26), tx2, HORIZONTAL_ALIGNMENT_CENTER, w * 0.7, 20, Color(1, 1, 0.92))
			"transicao":
				var u := clampf((t - ta) / maxf(float(a.get("segundos", 1.0)), 0.01), 0.0, 1.0)
				alfa = u if str(a.get("tipo_transicao", "escurecer")) == "escurecer" else 1.0 - u
				cor = Color.WHITE if str(a.get("cor", "preto")) == "branco" else Color.BLACK
	if bool(c.get("barras", true)):
		_sobre.draw_rect(Rect2(0, 0, w, h * 0.09), Color(0, 0, 0, 0.85))
		_sobre.draw_rect(Rect2(0, h * 0.91, w, h * 0.09), Color(0, 0, 0, 0.85))
	if alfa > 0.001:
		_sobre.draw_rect(Rect2(0, 0, w, h), Color(cor, alfa * 0.9))
	if _pegar != "":
		_sobre.draw_string(fonte, Vector2(16, h * 0.09 + 24), "Clique no mundo para marcar o lugar (botão direito cancela)", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CowTema.AMBAR)


func _mouse_vista(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton) or not ev.pressed:
		return
	var mb: InputEventMouseButton = ev
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		_pegar = ""
		return
	if mb.button_index != MOUSE_BUTTON_LEFT or _pegar == "":
		return
	var c := _cena()
	if _sel < 0 or _sel >= (c.get("acoes", []) as Array).size():
		_pegar = ""
		return
	var no_chao: Variant = vista.chao_em(mb.position)
	if no_chao is Vector3:
		var a: Dictionary = c["acoes"][_sel]
		a[_pegar] = [snappedf(no_chao.x, 0.1), 0.0, snappedf(no_chao.z, 0.1)]
		_pegar = ""
		mudou.emit()
		_montar_direita()


# --- linha do tempo ------------------------------------------------------------------------------

## As linhas: Câmera, cada personagem, Som e música, Tela, Lógica. Devolve [rótulo, chave].
func _linhas() -> Array:
	var r: Array = [["Câmera", "camera"]]
	var quem := {}
	for a: Dictionary in _cena().get("acoes", []):
		if CowCena.COM_QUEM.has(str(a["tipo"])) and str(a.get("quem", "")) != "":
			quem[str(a["quem"])] = true
	for q: String in quem:
		r.append([q, "q:" + q])
	r.append_array([["Som e música", "som"], ["Tela", "tela"], ["Lógica", "logica"]])
	return r


func _linha_de(a: Dictionary) -> String:
	var tp := str(a["tipo"])
	if tp == "camera":
		return "camera"
	if CowCena.COM_QUEM.has(tp) and str(a.get("quem", "")) != "":
		return "q:" + str(a["quem"])
	if tp in ["som", "musica"]:
		return "som"
	if tp in ["legenda", "transicao", "efeito"]:
		return "tela"
	return "logica"


func _x(tt: float) -> float:
	var dur := maxf(float(_cena().get("duracao", 1.0)), 0.1)
	return ESQ + tt / dur * (_tl.size.x - ESQ - 12.0)


func _t(x: float) -> float:
	var dur := maxf(float(_cena().get("duracao", 1.0)), 0.1)
	return clampf((x - ESQ) / maxf(_tl.size.x - ESQ - 12.0, 1.0) * dur, 0.0, dur)


func _blocos() -> Array:
	## [índice da ação, Rect2]. Ações que se cruzam na mesma linha ficam em faixas mais finas.
	var c := _cena()
	var linhas := _linhas()
	var ini := _inicio()
	var acoes: Array = c.get("acoes", [])
	var por_linha := {}  # linha -> [[i, x0, x1]]
	for i in acoes.size():
		var a: Dictionary = acoes[i]
		var li := 0
		for k in linhas.size():
			if linhas[k][1] == _linha_de(a):
				li = k
		var pos := CowCena.posicoes_em(c, float(a["t"]), ini)
		var lugares := {}
		for n: String in pos:
			lugares[n] = pos[n]["pos"]
		var d := CowCena.duracao_acao(a, lugares)
		var x0 := _x(float(a["t"]))
		var x1 := maxf(_x(float(a["t"]) + d), x0 + 64.0)  # as ações de um instante ainda mostram o nome
		if not por_linha.has(li):
			por_linha[li] = []
		por_linha[li].append([i, x0, x1])
	var r: Array = []
	for li: int in por_linha:
		var fim_faixa: Array = []  # onde cada faixa termina
		var faixa_de := {}
		for b: Array in por_linha[li]:
			var f := 0
			while f < fim_faixa.size() and float(fim_faixa[f]) > float(b[1]) + 1.0:
				f += 1
			if f == fim_faixa.size():
				fim_faixa.append(0.0)
			fim_faixa[f] = b[2]
			faixa_de[b[0]] = f
		var n := fim_faixa.size()
		var alt := (LIN - 6.0) / n
		for b: Array in por_linha[li]:
			r.append([b[0], Rect2(b[1], TOPO + li * LIN + 3 + faixa_de[b[0]] * alt, b[2] - b[1], alt - (1.0 if n > 1 else 0.0))])
	return r


func _desenhar_tl() -> void:
	var w := _tl.size.x
	var h := _tl.size.y
	_tl.draw_rect(Rect2(Vector2.ZERO, _tl.size), CowTema.PAINEL)
	var c := _cena()
	var fonte := get_theme_default_font()
	if c.is_empty():
		_tl.draw_string(fonte, Vector2(16, 40), "Crie uma cena à esquerda (+ Cena nova).", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CowTema.APAGADO)
		return
	var dur := maxf(float(c.get("duracao", 1.0)), 0.1)
	_tl.draw_rect(Rect2(0, 0, w, TOPO), CowTema.PAINEL_2)
	var passo := 0.5 if dur <= 10.0 else (1.0 if dur <= 30.0 else 5.0)
	var k := 0
	while k * passo <= dur + 0.001:
		var x := _x(k * passo)
		var grande := k % 2 == 0
		_tl.draw_line(Vector2(x, TOPO - (10 if grande else 5)), Vector2(x, TOPO), CowTema.BORDA_FORTE, 1.0)
		if grande:
			_tl.draw_string(fonte, Vector2(x + 3, 13), str(snappedf(k * passo, 0.1)) + " s", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CowTema.APAGADO)
		k += 1
	var linhas := _linhas()
	for li in linhas.size():
		var y := TOPO + li * LIN
		_tl.draw_line(Vector2(0, y + LIN), Vector2(w, y + LIN), Color(CowTema.BORDA, 0.6), 1.0)
		_tl.draw_string(fonte, Vector2(8, y + 17), str(linhas[li][0]), HORIZONTAL_ALIGNMENT_LEFT, ESQ - 12, 12, CowTema.APAGADO)
	var cores := {"camera": CowTema.AZUL, "som": Color("f0d060"), "tela": Color("e8a0ff"), "logica": CowTema.VERDE}
	var acoes: Array = c.get("acoes", [])
	for b: Array in _blocos():
		var a: Dictionary = acoes[b[0]]
		var r: Rect2 = b[1]
		var lin := _linha_de(a)
		var cor: Color = cores.get(lin, CowTema.AMBAR)
		var esc: bool = b[0] == _sel
		_tl.draw_rect(r, Color(cor, 0.85 if esc else 0.45))
		if esc:
			_tl.draw_rect(r, CowTema.TEXTO, false, 2.0)
		var fs := 11 if r.size.y >= 14 else 9
		_tl.draw_string(fonte, r.position + Vector2(4, r.size.y * 0.5 + fs * 0.35), _rotulo(a), HORIZONTAL_ALIGNMENT_LEFT, maxf(r.size.x - 6, 10), fs, Color("101210"))
	var xt := _x(t)
	_tl.draw_line(Vector2(xt, 0), Vector2(xt, h), CowTema.AMBAR, 2.0)
	_tl.draw_colored_polygon(PackedVector2Array([Vector2(xt - 6, 0), Vector2(xt + 6, 0), Vector2(xt, 8)]), CowTema.AMBAR)


func _rotulo(a: Dictionary) -> String:
	var n: String = CowCena.NOMES.get(str(a["tipo"]), str(a["tipo"]))
	match str(a["tipo"]):
		"falar", "legenda":
			return "\"%s\"" % str(a.get("texto", ""))
		"animacao":
			return "▶ " + str(a.get("animacao", ""))
		"som":
			return "♪ " + str(a.get("som", ""))
		"musica":
			return "♫ " + str(a.get("musica", ""))
		"evento":
			return "⚡ " + str(a.get("evento", ""))
		"conversa":
			return "💬 " + str(a.get("conversa", ""))
		"transicao":
			return str(a.get("tipo_transicao", ""))
		"camera":
			return "câmera" + ((" › " + str(a.get("seguir", ""))) if str(a.get("seguir", "")) != "" else "")
	return n


func _mouse_tl(ev: InputEvent) -> void:
	var c := _cena()
	if c.is_empty():
		return
	if ev is InputEventMouseMotion:
		if _arrasto.is_empty():
			return
		if _arrasto["tipo"] == "tempo":
			ir_para(_t(ev.position.x))
		else:
			var a: Dictionary = c["acoes"][_sel]
			a["t"] = snappedf(maxf(float(_arrasto["t0"]) + _t(ev.position.x) - _t(float(_arrasto["x0"])), 0.0), 0.05)
			_tl.queue_redraw()
		return
	if not (ev is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = ev
	if not mb.pressed:
		if _arrasto.get("tipo", "") == "acao":
			var a2: Dictionary = c["acoes"][_sel]
			CowCena.ordenar(c)
			_sel = (c["acoes"] as Array).find(a2)
			mudou.emit()
			_montar_direita()
		_arrasto = {}
		return
	tocando = false
	if mb.position.y < TOPO:
		_arrasto = {"tipo": "tempo"}
		ir_para(_t(mb.position.x))
		return
	for b: Array in _blocos():
		if (b[1] as Rect2).has_point(mb.position):
			_sel = b[0]
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				(c["acoes"] as Array).remove_at(_sel)
				_sel = -1
				mudou.emit()
				_montar_direita()
				_tl.queue_redraw()
				return
			_arrasto = {"tipo": "acao", "t0": float(c["acoes"][_sel]["t"]), "x0": mb.position.x}
			_montar_direita()
			_tl.queue_redraw()
			return
	ir_para(_t(mb.position.x))


# --- painel da direita ---------------------------------------------------------------------------

func montar() -> void:
	_montar_direita()
	_tl.queue_redraw()


func _montar_direita() -> void:
	for x in _dir.get_children():
		x.queue_free()
	var c := _cena()
	if c.is_empty():
		_dir.add_child(CowTema.titulo("Cenas"))
		_dir.add_child(CowTema.explica("Uma cena é uma cinemática: a câmera se move, personagens andam, falam e animam, tocam sons e música, aparecem legendas e a tela escurece. Pode ter uma conversa no meio (a cena espera a escolha). Na lógica: caixinha \"Tocar cena\" e o evento \"Ao terminar a cena\"."))
		return
	_dir.add_child(CowTema.titulo("Cena"))
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = str(c["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			c["nome"] = x.strip_edges()
			mudou.emit())
	hn.add_child(ln)
	_num(_dir, c, "duracao", "Duração (s)", "", 0.5, 300.0, 0.5)
	for par: Array in [["bloqueia", "Segura o jogador (ele não mexe durante a cena)"], ["pular", "Enter pula a cena"], ["barras", "Faixas pretas de cinema"]]:
		var cb := CheckBox.new()
		cb.text = par[1]
		cb.button_pressed = bool(c.get(par[0], true))
		var k: String = par[0]
		cb.toggled.connect(func(on: bool) -> void:
			c[k] = on
			mudou.emit())
		_dir.add_child(cb)
	_dir.add_child(HSeparator.new())
	var ha := HBoxContainer.new()
	_dir.add_child(ha)
	var oa := OptionButton.new()
	oa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for tp: String in CowCena.TIPOS:
		oa.add_item(CowCena.NOMES[tp])
	ha.add_child(oa)
	var ba := CowTema.botao("+ Ação aqui", "Uma ação no tempo atual da linha do tempo")
	ba.pressed.connect(func() -> void:
		var a := CowCena.acao(CowCena.TIPOS[oa.selected], snappedf(t, 0.05))
		if CowCena.COM_QUEM.has(str(a["tipo"])):
			a["quem"] = _nomes()[1] if _nomes().size() > 1 else "jogador"
		if str(a["tipo"]) == "camera":
			var cm := CowCena.camera_em(c, t, {"alvo": vista.alvo, "zoom": vista.zoom, "giro": vista.giro}, func(_n: String) -> Variant: return null)
			a["alvo"] = [snappedf(vista.alvo.x, 0.1), 0.0, snappedf(vista.alvo.z, 0.1)]
			a["zoom"] = float(cm.get("zoom", vista.zoom))
		(c["acoes"] as Array).append(a)
		CowCena.ordenar(c)
		_sel = (c["acoes"] as Array).find(a)
		mudou.emit()
		_montar_direita()
		_tl.queue_redraw())
	ha.add_child(ba)
	_dir.add_child(CowTema.explica("Arraste os blocos na linha do tempo para mudar quando acontecem; botão direito apaga."))
	var acoes: Array = c.get("acoes", [])
	if _sel < 0 or _sel >= acoes.size():
		return
	_dir.add_child(HSeparator.new())
	var a2: Dictionary = acoes[_sel]
	var tipo := str(a2["tipo"])
	_dir.add_child(CowTema.titulo(CowCena.NOMES.get(tipo, tipo)))
	_num(_dir, a2, "t", "Começa em (s)", "", 0.0, float(c.get("duracao", 10.0)), 0.05)
	if CowCena.COM_QUEM.has(tipo) or tipo in ["som", "efeito"]:
		var nomes := _nomes()
		var opcs: Array = (["(sem lugar)"] if tipo in ["som", "efeito"] else []) + nomes
		var chaves: Array = ([""] if tipo in ["som", "efeito"] else []) + nomes
		_opcoes("Quem", opcs, chaves, str(a2.get("quem", "")), func(x: String) -> void:
			a2["quem"] = x
			_tl.queue_redraw())
	match tipo:
		"camera":
			_opcoes("Seguir", ["(um lugar)"] + _nomes(), [""] + _nomes(), str(a2.get("seguir", "")), func(x: String) -> void:
				a2["seguir"] = x
				_montar_direita())
			if str(a2.get("seguir", "")) == "":
				_ponto(a2, "alvo", "Olhar para")
			_num(_dir, a2, "zoom", "Zoom (m na tela)", "Menos = mais perto", 2.0, 120.0, 0.5)
			_num(_dir, a2, "giro", "Giro da câmera", "De que lado a câmera olha", -180.0, 360.0, 1.0)
			_num(_dir, a2, "dur", "Leva (s)", "Quanto tempo a câmera leva para chegar lá (0 = corte)", 0.0, 20.0, 0.1)
			_opcoes("Curva", CowAnimacao.CURVAS, CowAnimacao.CURVAS, str(a2.get("curva", "suave")), func(x: String) -> void: a2["curva"] = x)
		"andar":
			_ponto(a2, "destino", "Até")
			_num(_dir, a2, "velocidade", "Velocidade (m/s)", "", 0.2, 20.0, 0.1)
			_opcoes("Animação andando", ["(nenhuma)"] + _nomes_de(projeto.animacoes), [""] + _nomes_de(projeto.animacoes), str(a2.get("animacao", "")), func(x: String) -> void: a2["animacao"] = x)
		"por":
			_ponto(a2, "onde", "Em")
			_num(_dir, a2, "giro", "Virado para (graus)", "", -180.0, 360.0, 1.0)
		"virar":
			_num(_dir, a2, "giro", "Virado para (graus)", "", -180.0, 360.0, 1.0)
		"animacao":
			_opcoes("Animação", _nomes_de(projeto.animacoes), _nomes_de(projeto.animacoes), str(a2.get("animacao", "")), func(x: String) -> void: a2["animacao"] = x)
		"falar", "legenda":
			_texto(a2, "texto", "Texto")
			_num(_dir, a2, "segundos", "Por (s)", "", 0.5, 30.0, 0.5)
		"som":
			_opcoes("Som", _nomes_de(projeto.sons), _nomes_de(projeto.sons), str(a2.get("som", "")), func(x: String) -> void: a2["som"] = x)
		"musica":
			_opcoes("Música", ["(parar a música)"] + _nomes_de(projeto.musicas), [""] + _nomes_de(projeto.musicas), str(a2.get("musica", "")), func(x: String) -> void: a2["musica"] = x)
			_num(_dir, a2, "segundos", "Mistura em (s)", "", 0.0, 10.0, 0.1)
		"efeito":
			_opcoes("Efeito", _nomes_de(projeto.efeitos), _nomes_de(projeto.efeitos), str(a2.get("efeito", "")), func(x: String) -> void: a2["efeito"] = x)
			if str(a2.get("quem", "")) == "":
				_ponto(a2, "onde", "Onde")
		"transicao":
			_opcoes("Tipo", ["escurecer", "clarear"], ["escurecer", "clarear"], str(a2.get("tipo_transicao", "escurecer")), func(x: String) -> void: a2["tipo_transicao"] = x)
			_opcoes("Cor", ["preto", "branco"], ["preto", "branco"], str(a2.get("cor", "preto")), func(x: String) -> void: a2["cor"] = x)
			_num(_dir, a2, "segundos", "Leva (s)", "", 0.1, 10.0, 0.1)
		"evento":
			_texto(a2, "evento", "Evento")
			_dir.add_child(CowTema.explica("As regras ouvem com \"Ao receber evento\": é assim que a cena muda o mundo (abrir um portão, começar uma missão)."))
		"conversa":
			var conv: Array = projeto.conversas.keys().map(func(k: String) -> String: return str(projeto.conversas[k].get("nome", k)))
			_opcoes("Conversa", conv, conv, str(a2.get("conversa", "")), func(x: String) -> void: a2["conversa"] = x)
			_dir.add_child(CowTema.explica("A cena para até o jogador terminar a conversa (escolhas e consequências)."))
	var bx := CowTema.botao("Apagar ação", "")
	bx.pressed.connect(func() -> void:
		acoes.remove_at(_sel)
		_sel = -1
		mudou.emit()
		_montar_direita()
		_tl.queue_redraw())
	_dir.add_child(bx)


func _nomes_de(d: Dictionary) -> Array:
	return d.keys().map(func(k: String) -> String: return str(d[k].get("nome", k)))


func _ponto(a: Dictionary, chave: String, nome: String) -> void:
	var v := CowCena.vetor(a.get(chave))
	var h := HBoxContainer.new()
	_dir.add_child(h)
	h.add_child(CowTema.rotulo(nome, 13))
	var l := CowTema.rotulo("(%.1f, %.1f)" % [v.x, v.z], 13, CowTema.APAGADO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := CowTema.botao("Marcar no mundo", "Clique na prévia para escolher o lugar", CowTema.AMBAR if _pegar == chave else Color.TRANSPARENT)
	b.pressed.connect(func() -> void:
		_pegar = chave
		_montar_direita())
	h.add_child(b)


func _texto(a: Dictionary, chave: String, nome: String) -> void:
	var h := HBoxContainer.new()
	_dir.add_child(h)
	h.add_child(CowTema.rotulo(nome, 13))
	var le := LineEdit.new()
	le.text = str(a.get(chave, ""))
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.text_changed.connect(func(x: String) -> void:
		a[chave] = x
		_tl.queue_redraw()
		mudou.emit())
	h.add_child(le)


func _opcoes(nome: String, nomes: Array, chaves: Array, atual: String, f: Callable) -> void:
	var h := HBoxContainer.new()
	_dir.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 110
	h.add_child(r)
	var o := OptionButton.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.clip_text = true
	for n: String in nomes:
		o.add_item(n)
	o.select(maxi(chaves.find(atual), 0))
	o.item_selected.connect(func(i: int) -> void:
		f.call(chaves[i])
		_tl.queue_redraw()
		mudou.emit())
	h.add_child(o)


func _num(pai: Control, d: Dictionary, chave: String, nome: String, dica: String, de: float, ate: float, passo: float) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	pai.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 120
	h.add_child(r)
	var sl := HSlider.new()
	sl.min_value = de
	sl.max_value = ate
	sl.step = passo
	sl.allow_greater = true
	sl.value = float(d.get(chave, de))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sl)
	var sp := SpinBox.new()
	sp.min_value = de
	sp.max_value = ate
	sp.step = passo
	sp.allow_greater = true
	sp.value = sl.value
	sp.custom_minimum_size.x = 80
	h.add_child(sp)
	var trava := [false]
	sl.value_changed.connect(func(x: float) -> void:
		if trava[0]:
			return
		trava[0] = true
		sp.value = x
		trava[0] = false
		d[chave] = x
		_tl.queue_redraw()
		mudou.emit())
	sp.value_changed.connect(func(x: float) -> void:
		if trava[0]:
			return
		trava[0] = true
		sl.value = x
		trava[0] = false
		d[chave] = x
		_tl.queue_redraw()
		mudou.emit())
