class_name CowPainelTeste
extends PanelContainer
## Painel de teste do jogo rodando (F4, só no Studio): tempo (pausar, um passo, mais rápido, pular uma
## hora ou um dia), desempenho (quadros por segundo, memória, placa de vídeo, as regras que mais gastam,
## explicado em português), inspecionar e mudar uma entidade clicando nela, criar entidades de teste e
## teste de estresse, acompanhar eventos e ver os problemas.

signal abrir_regra(grafo_id: String, no_id: String)

var jogar: CowJogar
var escolhendo := false  ## o próximo clique no mundo escolhe a entidade
var escolhida: CowEntidade
var _abas: TabContainer
var _l_tempo: Label
var _b_pausa: Button
var _o_vel: OptionButton
var _desemp: Label
var _graf: Control
var _gargalos: VBoxContainer
var _insp: VBoxContainer
var _l_insp: Label
var _o_mod: OptionButton
var _s_qtd: SpinBox
var _l_criar: Label
var _l_eventos: RichTextLabel
var _probl: VBoxContainer
var _quadros: Array = []  ## ms de cada quadro (os últimos 120)
var _sim_ms: Array = []
var _t := 0.0
var _antes_ev := 0
var _antes_cx := 0
var _antes_regras := {}
var _ev_s := 0.0
var _cx_s := 0.0
var _custos: Array = []  ## [nome, us por segundo, vezes por segundo]
var _campos := {}  ## propriedade -> controle (para não refazer enquanto escreve)
var _l_mente: Label  ## o que a mente da escolhida faz e por quê (refeito junto com os números)
var _n_avisos := -1


func _ready() -> void:
	custom_minimum_size.x = 390
	add_theme_stylebox_override("panel", CowTema.caixa(Color(0.07, 0.08, 0.075, 0.94), CowTema.BORDA_FORTE, 10, 10))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(CowTema.titulo("Teste do jogo (F4)"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var bf := CowTema.botao("✕", "Fecha o painel (F4)")
	bf.pressed.connect(func() -> void: visible = false)
	h.add_child(bf)
	# tempo, sempre à vista
	var ht := HBoxContainer.new()
	v.add_child(ht)
	_b_pausa = CowTema.botao("⏸ Pausar", "Para o tempo do jogo (o desenho continua, e dá para mexer nas coisas)")
	_b_pausa.pressed.connect(alternar_pausa)
	ht.add_child(_b_pausa)
	var b1 := CowTema.botao("Passo", "Anda um pedacinho do tempo (1/30 s) e pausa")
	b1.pressed.connect(func() -> void:
		jogar.pausado = true
		jogar.sim.avancar(1.0 / 30.0))
	ht.add_child(b1)
	_o_vel = OptionButton.new()
	for x in [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]:
		_o_vel.add_item("%s×" % str(x).trim_suffix(".0"))
	_o_vel.select(2)
	_o_vel.tooltip_text = "Velocidade do tempo do jogo"
	_o_vel.item_selected.connect(func(i: int) -> void: jogar.velocidade = [0.25, 0.5, 1.0, 2.0, 4.0, 8.0][i])
	ht.add_child(_o_vel)
	var hp := HBoxContainer.new()
	v.add_child(hp)
	var bh := CowTema.botao("+1 hora", "Pula uma hora do jogo (as regras rodam no caminho)")
	bh.pressed.connect(func() -> void: _pular(float(jogar.sim.projeto.calendario["segundos_por_hora"])))
	hp.add_child(bh)
	var bd := CowTema.botao("+1 dia", "Pula um dia do jogo")
	bd.pressed.connect(func() -> void: _pular(jogar.sim.segundos_por_dia()))
	hp.add_child(bd)
	_l_tempo = CowTema.rotulo("", 13, CowTema.APAGADO)
	hp.add_child(_l_tempo)
	_abas = TabContainer.new()
	_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_abas)
	_abas.add_child(_aba_desempenho())
	_abas.add_child(_aba_inspecionar())
	_abas.add_child(_aba_criar())
	_abas.add_child(_aba_eventos())
	_abas.add_child(_aba_problemas())


func _rolagem(nome: String) -> Array:
	var sc := ScrollContainer.new()
	sc.name = nome
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return [sc, v]


func _aba_desempenho() -> Control:
	var r := _rolagem("Desempenho")
	var v: VBoxContainer = r[1]
	_desemp = CowTema.rotulo("", 13)
	_desemp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desemp.custom_minimum_size.x = 10
	v.add_child(_desemp)
	_graf = Control.new()
	_graf.custom_minimum_size.y = 70
	_graf.draw.connect(_desenhar_grafico)
	v.add_child(_graf)
	v.add_child(CowTema.explica("Barras: tempo de cada quadro (amarelo: só as regras e a simulação). A linha é 16 ms (60 por segundo)."))
	v.add_child(CowTema.titulo("O que mais gasta"))
	_gargalos = VBoxContainer.new()
	v.add_child(_gargalos)
	return r[0]


func _aba_inspecionar() -> Control:
	var r := _rolagem("Inspecionar")
	var v: VBoxContainer = r[1]
	var be := CowTema.botao("Escolher com o mouse", "Clique numa coisa no mundo para ver e mudar as propriedades dela", CowTema.AMBAR)
	be.pressed.connect(func() -> void:
		escolhendo = true
		_l_insp.text = "Clique numa coisa no mundo…")
	v.add_child(be)
	var bj := CowTema.botao("O jogador", "Quem a câmera segue")
	bj.pressed.connect(func() -> void:
		var s: Variant = jogar.sim.camera.get("seguir")
		if s is CowEntidade:
			escolher(s))
	v.add_child(bj)
	_l_insp = CowTema.rotulo("", 13, CowTema.APAGADO)
	_l_insp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_l_insp)
	_insp = VBoxContainer.new()
	v.add_child(_insp)
	return r[0]


func _aba_criar() -> Control:
	var r := _rolagem("Criar")
	var v: VBoxContainer = r[1]
	v.add_child(CowTema.explica("Entidades de teste aparecem perto de quem a câmera segue (só neste teste; o mundo do projeto não muda)."))
	_o_mod = OptionButton.new()
	v.add_child(_o_mod)
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(CowTema.rotulo("Quantas", 13, CowTema.APAGADO))
	_s_qtd = SpinBox.new()
	_s_qtd.min_value = 1
	_s_qtd.max_value = 5000
	_s_qtd.value = 1
	h.add_child(_s_qtd)
	var bc := CowTema.botao("Criar perto", "")
	bc.pressed.connect(func() -> void: _criar(int(_s_qtd.value), 6.0))
	h.add_child(bc)
	var bs := CowTema.botao("Teste de estresse: +500", "Cria 500 de uma vez, espalhadas, e mostra como o jogo aguenta (veja a aba Desempenho)")
	bs.pressed.connect(func() -> void:
		_criar(500, 40.0)
		_abas.current_tab = 0)
	v.add_child(bs)
	_l_criar = CowTema.rotulo("", 13, CowTema.APAGADO)
	_l_criar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_l_criar)
	return r[0]


func _aba_eventos() -> Control:
	var r := _rolagem("Eventos")
	var v: VBoxContainer = r[1]
	var cb := CheckBox.new()
	cb.text = "Acompanhar os eventos"
	cb.tooltip_text = "Mostra cada evento que acontece (avisos, teclas, \"Ao nascer\"...) e quem recebeu"
	cb.toggled.connect(func(on: bool) -> void:
		jogar.sim.acompanhar = on
		if not on:
			jogar.sim.eventos_vistos.clear())
	v.add_child(cb)
	_l_eventos = RichTextLabel.new()
	_l_eventos.fit_content = true
	_l_eventos.bbcode_enabled = true
	_l_eventos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_l_eventos)
	return r[0]


func _aba_problemas() -> Control:
	var r := _rolagem("Problemas")
	_probl = r[1]
	return r[0]


func ao_comecar() -> void:
	_o_mod.clear()
	for k: String in jogar.projeto.modelos:
		if k != CowProjeto.MUNDO:
			_o_mod.add_item(str(jogar.projeto.modelos[k]["nome"]))
			_o_mod.set_item_metadata(_o_mod.item_count - 1, k)
	escolhida = null
	escolhendo = false
	_n_avisos = -1
	_quadros.clear()
	_sim_ms.clear()
	_antes_regras = {}
	_montar_insp()


func alternar_pausa() -> void:
	jogar.pausado = not jogar.pausado


func _pular(segundos: float) -> void:
	var t0 := Time.get_ticks_msec()
	var resto := segundos
	while resto > 0.0 and Time.get_ticks_msec() - t0 < 8000:
		var p := minf(resto, 0.5)
		jogar.sim.avancar(p)
		resto -= p
	if resto > 0.0:
		_l_tempo.text = "parou no meio (demorou demais)"


## Um clique no mundo enquanto escolhe: a entidade mais perto do ponto.
func clicou(onde: Vector2) -> bool:
	if not escolhendo:
		return false
	escolhendo = false
	var k: Variant = jogar.vista.entidade_em(onde)
	if k is int and jogar.sim.entidades.has(k):
		escolher(jogar.sim.entidades[k])
	else:
		var p: Variant = jogar.vista.chao_em(onde)
		var melhor: CowEntidade = null
		if p is Vector3:
			var md := 3.0
			for e: CowEntidade in jogar.sim.perto(Vector3(p.x, 0, p.z), 3.0):
				var d: float = (e.props["posicao"] as Vector3).distance_to(Vector3(p.x, 0, p.z))
				if d < md:
					md = d
					melhor = e
		if melhor:
			escolher(melhor)
		else:
			_l_insp.text = "Nada ali. Clique em \"Escolher com o mouse\" de novo."
	return true


func escolher(e: CowEntidade) -> void:
	escolhida = e
	_abas.current_tab = 1
	_montar_insp()


func _montar_insp() -> void:
	for x in _insp.get_children():
		x.queue_free()
	_campos.clear()
	var e := escolhida
	if e == null or not e.viva:
		_l_insp.text = "Nenhuma escolhida." if e == null else "Ela foi destruída."
		return
	var mnome := str(jogar.projeto.modelos.get(e.modelo, {}).get("nome", e.modelo))
	_l_insp.text = "%s (%s, nº %d)" % [e.nome if e.nome != "" else mnome, mnome, e.id]
	var hb := HBoxContainer.new()
	_insp.add_child(hb)
	var bs := CowTema.botao("Seguir", "A câmera passa a seguir esta (ela vira o jogador)")
	bs.pressed.connect(func() -> void: jogar.sim.camera["seguir"] = e)
	hb.add_child(bs)
	var bc := CowTema.botao("Copiar", "")
	bc.pressed.connect(func() -> void:
		var c := jogar.sim.copiar(e)
		if c and c.props.get("posicao") is Vector3:
			jogar.sim.mudar(c, "posicao", (c.props["posicao"] as Vector3) + Vector3(1.5, 0, 0)))
	hb.add_child(bc)
	var bx := CowTema.botao("Destruir", "")
	bx.pressed.connect(func() -> void:
		jogar.sim.destruir(e)
		_montar_insp())
	hb.add_child(bx)
	var regras: Array = jogar.projeto.regras_de(e.modelo).map(func(r: String) -> String: return str(jogar.projeto.regras[r].nome) if jogar.projeto.regras.has(r) else r)
	if not regras.is_empty():
		_insp.add_child(CowTema.explica("Regras: " + ", ".join(regras)))
	if not e.ia.is_empty() and jogar.sim._mentes.has(e.id):
		_insp.add_child(CowTema.rotulo("Mente", 14))
		_l_mente = Label.new()  # sempre inteiro: é o "por quê" da mente
		_l_mente.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_l_mente.add_theme_font_size_override("font_size", 13)
		_l_mente.add_theme_color_override("font_color", CowTema.APAGADO)
		_l_mente.custom_minimum_size.x = 200
		_l_mente.text = _texto_mente(e)
		_insp.add_child(_l_mente)
	var nomes: Array = e.props.keys()
	nomes.sort()
	for nome: String in nomes:
		if nome.begins_with("_"):
			continue
		var h := HBoxContainer.new()
		_insp.add_child(h)
		var r := CowTema.rotulo(nome, 13, CowTema.APAGADO)
		r.custom_minimum_size.x = 120
		r.clip_text = true
		h.add_child(r)
		var val: Variant = e.props[nome]
		if val is bool:
			var cb := CheckBox.new()
			cb.button_pressed = val
			cb.toggled.connect(func(on: bool) -> void: jogar.sim.mudar(e, nome, on))
			h.add_child(cb)
			_campos[nome] = cb
		else:
			var le := LineEdit.new()
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text = _texto(val)
			le.editable = val is float or val is int or val is String or val is Vector3 or val == null
			le.tooltip_text = "Escreva e Enter: muda no jogo agora"
			le.text_submitted.connect(func(t: String) -> void:
				jogar.sim.mudar(e, nome, _ler(t, e.props.get(nome)))
				le.release_focus())
			h.add_child(le)
			_campos[nome] = le


## O que a mente está fazendo e por quê: a decisão, o caminho na árvore (✓ ✗ …), o estado, o plano,
## as lembranças, os sinais e as últimas decisões.
func _texto_mente(e: CowEntidade) -> String:
	var s := jogar.sim
	var m := s.mente_do(e)
	var d: Dictionary = e.ia
	var r: Array = []
	r.append("Fazendo \"%s\"%s (decide por %s)." % [e.props.get("estado", ""), "" if bool(d.get("ligada", true)) else ", desligada", {"pontuacao": "pontuação", "arvore": "árvore", "estados": "estados", "plano": "plano"}.get(str(m.get("decisao", "pontuacao")), "")])
	if str(d.get("mot", "")) != "":
		r.append("Por quê: " + str(d["mot"]))
	var fsm: Dictionary = d.get("fsm", {})
	if not fsm.is_empty():
		r.append("Estado: %s (há %.1f s)" % [str(fsm.get("atual", "")), s.tempo - float(fsm.get("desde", s.tempo))])
	var gp: Dictionary = d.get("gp", {})
	if not gp.is_empty():
		var acoes: Array = (m.get("plano", {}) as Dictionary).get("acoes", [])
		var nomes: Array = (gp.get("passos", []) as Array).map(func(i: int) -> String: return str(acoes[i].get("nome", "")) if i < acoes.size() else "?")
		r.append("Plano para \"%s\": %s (passo %d, replanejou %d vezes)" % [str(gp.get("objetivo", "")), " → ".join(nomes) if not nomes.is_empty() else "nenhum", int(gp.get("i", 0)) + 1, int(gp.get("vezes", 0))])
	var pts: Dictionary = d.get("pts", {})
	if not pts.is_empty():
		var ks: Array = pts.keys()
		ks.sort_custom(func(a: String, b: String) -> bool: return float(pts[a]) > float(pts[b]))
		r.append("Notas: " + ", ".join(ks.slice(0, 5).map(func(k: String) -> String: return "%s %.2f" % [k, float(pts[k])])))
	if str(m.get("decisao", "")) == "arvore" and not (d.get("vis", {}) as Dictionary).is_empty():
		var linhas: Array = []
		_linhas_arvore(m.get("arvore", {}), "", d["vis"], 0, linhas)
		r.append("Árvore agora:\n" + "\n".join(linhas))
	var mem: Dictionary = d.get("mem", {})
	if not mem.is_empty():
		var ks2: Array = mem.keys()
		ks2.sort_custom(func(a: String, b: String) -> bool: return float(mem[a].get("imp", 1.0)) > float(mem[b].get("imp", 1.0)))
		r.append("Lembra: " + "; ".join(ks2.slice(0, 6).map(func(k: String) -> String: return "%s = %s (há %d s%s)" % [k, _texto(mem[k].get("valor")), int(s.tempo - float(mem[k]["quando"])), (", certeza %d%%" % int(float(mem[k].get("cert", 1.0)) * 100.0)) if float(mem[k].get("cert", 1.0)) < 1.0 else ""])))
	var sin: Dictionary = d.get("sinais", {})
	if not sin.is_empty():
		r.append("Sinais: " + ", ".join(sin.keys().map(func(k: String) -> String: return "%s (há %.1f s)" % [k, s.tempo - float(sin[k])])))
	var h: Array = d.get("hist", [])
	if not h.is_empty():
		r.append("Últimas decisões:\n" + "\n".join(h.slice(maxi(h.size() - 6, 0)).map(func(x: Array) -> String: return "%.1f s: %s" % [float(x[0]), str(x[1])])))
	return "\n".join(r)


func _linhas_arvore(n: Dictionary, pre: String, vis: Dictionary, prof: int, linhas: Array) -> void:
	if n.is_empty() or linhas.size() > 24:
		return
	var k := pre + str(n.get("id", 0))
	if not vis.has(k):
		return
	var marca: String = {"certo": "✓", "falhou": "✗", "rodando": "…"}.get(str(vis[k]), "")
	linhas.append("%s%s %s" % ["  ".repeat(prof), marca, CowDecisao.nome_no(n)])
	for f: Dictionary in n.get("filhos", []):
		_linhas_arvore(f, pre, vis, prof + 1, linhas)


static func _texto(v: Variant) -> String:
	if v is float:
		return str(snappedf(v, 0.01))
	if v is Vector3:
		return "%s, %s, %s" % [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
	if v is CowEntidade:
		return "→ " + ((v as CowEntidade).nome if (v as CowEntidade).nome != "" else "%s nº %d" % [(v as CowEntidade).modelo, (v as CowEntidade).id])
	return CowTipos.texto(v)


static func _ler(t: String, antes: Variant) -> Variant:
	if antes is float or antes is int:
		return t.replace(",", ".").to_float()
	if antes is Vector3:
		var p := t.replace(" ", "").split(",")
		if p.size() == 3:
			return Vector3(p[0].to_float(), p[1].to_float(), p[2].to_float())
		return antes
	if t.replace(",", ".").is_valid_float() and antes == null:
		return t.replace(",", ".").to_float()
	return t


func _criar(n: int, raio: float) -> void:
	if _o_mod.selected < 0:
		return
	var mid: String = _o_mod.get_item_metadata(_o_mod.selected)
	var s: Variant = jogar.sim.camera.get("seguir")
	var base: Vector3 = (s as CowEntidade).props.get("posicao", Vector3.ZERO) if s is CowEntidade else jogar.vista.alvo
	var t0 := Time.get_ticks_usec()
	var feitas := 0
	for i in n:
		var a := randf() * TAU
		var d := lerpf(2.0, raio, sqrt(randf()))
		if jogar.sim.criar(mid, {"posicao": Vector3(base.x + cos(a) * d, 0.0, base.z + sin(a) * d)}) != null:
			feitas += 1
	_l_criar.text = "Criei %d %s em %.1f ms. Agora há %d entidades." % [feitas, _o_mod.get_item_text(_o_mod.selected), (Time.get_ticks_usec() - t0) / 1000.0, jogar.sim.entidades.size()]


## A cada quadro (o jogo chama): mede e, umas 4 vezes por segundo, atualiza o que está à vista.
func medir(delta: float, sim_ms: float) -> void:
	_quadros.append(delta * 1000.0)
	_sim_ms.append(sim_ms)
	if _quadros.size() > 120:
		_quadros.pop_front()
		_sim_ms.pop_front()
	_b_pausa.text = "▶ Continuar" if jogar.pausado else "⏸ Pausar"
	_t += delta
	if _t < 0.25 or not visible:
		return
	var passou := _t
	_t = 0.0
	var sim := jogar.sim
	_ev_s = (sim.n_eventos - _antes_ev) / passou
	_cx_s = (sim.n_caixinhas - _antes_cx) / passou
	_antes_ev = sim.n_eventos
	_antes_cx = sim.n_caixinhas
	_l_tempo.text = "Dia %d, %02d h%s" % [sim.dia(), sim.hora(), "  · pausado" if jogar.pausado else ""]
	_custos.clear()
	var total_us := 0.0
	for gid: String in sim.estat["regras"]:
		var r: Dictionary = sim.estat["regras"][gid]
		var a: Dictionary = _antes_regras.get(gid, {"vezes": 0, "us": 0})
		var us := float(r["us"] - a["us"]) / passou
		var vz := float(r["vezes"] - a["vezes"]) / passou
		total_us += us
		if us > 0.0:
			var g: CowGrafo = sim.projeto.regras.get(gid)
			_custos.append([g.nome if g else gid, us, vz, gid])
		_antes_regras[gid] = r.duplicate()
	_custos.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var media := 0.0
	var media_sim := 0.0
	for i in _quadros.size():
		media += _quadros[i]
		media_sim += _sim_ms[i]
	media /= maxf(_quadros.size(), 1)
	media_sim /= maxf(_sim_ms.size(), 1)
	_desemp.text = "Quadros por segundo: %d (%.1f ms cada)\nSimulação e regras: %.2f ms por quadro\nMemória (RAM): %.0f MB · Placa de vídeo: %.0f MB\nCoisas desenhadas: %d · Entidades: %d (mentes %d, se movendo %d)\nEventos: %.0f/s · Caixinhas: %.0f/s" % [
		Engine.get_frames_per_second(), media, media_sim,
		OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), sim.entidades.size(), sim._mentes.size(), sim._moveis.size(), _ev_s, _cx_s]
	if jogar.telas:
		var cv: Array = jogar.telas.custo_visoes()
		if not cv.is_empty():
			var partes := cv.map(func(x: Array) -> String: return "%s %.1f ms%s" % [x[0], x[1], " (parada)" if x[2] else ""])
			_desemp.text += "\nVisões de câmera: " + " · ".join(partes) + "  (acima de 4 ms pesa: menos quadros, raio ou resolução, ou luz simples)"
	if sim.aberto != null:
		var a := sim.aberto
		_desemp.text += "\nMundo aberto: região %d, %d no meio · %d carregadas · acordaram %d, dormiram %d, nasceram %d · última troca %.0f ms" % [a.centro.x, a.centro.y, a.carregadas.size(), a.n_carregadas, a.n_dormiram, a.n_geradas, a.ms_troca]
	_graf.queue_redraw()
	_montar_gargalos(total_us, media, media_sim)
	if escolhida and escolhida.viva:
		if _l_mente and is_instance_valid(_l_mente) and not escolhida.ia.is_empty():
			_l_mente.text = _texto_mente(escolhida)
		for nome: String in _campos:
			var c: Control = _campos[nome]
			if c is LineEdit and not (c as LineEdit).has_focus():
				(c as LineEdit).text = _texto(escolhida.props.get(nome))
			elif c is CheckBox:
				(c as CheckBox).set_pressed_no_signal(bool(escolhida.props.get(nome, false)))
	elif escolhida and not escolhida.viva:
		escolhida = null
		_montar_insp()
	if sim.acompanhar:
		var linhas: Array = []
		for x: Array in sim.eventos_vistos.slice(maxi(sim.eventos_vistos.size() - 60, 0)):
			linhas.append("[color=#a3ada6]%.1f s[/color]  %s  [color=#a3ada6]%s[/color]" % [x[0], x[1], x[2]])
		linhas.reverse()
		_l_eventos.text = "\n".join(linhas)
	if sim.avisos.size() != _n_avisos:
		_n_avisos = sim.avisos.size()
		_montar_problemas()


## O que mais gasta, explicado (as 5 regras mais caras e o que fazer).
func _montar_gargalos(total_us: float, media: float, media_sim: float) -> void:
	for x in _gargalos.get_children():
		x.queue_free()
	if _custos.is_empty():
		_gargalos.add_child(CowTema.explica("Nenhuma regra rodou agora."))
	for c: Array in _custos.slice(0, 5):
		var h := HBoxContainer.new()
		_gargalos.add_child(h)
		var l := CowTema.rotulo("%s: %.2f ms/s (%d vezes/s)" % [c[0], c[1] / 1000.0, int(c[2])], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 10
		l.clip_text = true
		l.tooltip_text = l.text
		h.add_child(l)
		var gid: String = c[3]
		var b := CowTema.botao("abrir", "Para o jogo e abre a regra na Lógica")
		b.pressed.connect(func() -> void: abrir_regra.emit(gid, ""))
		h.add_child(b)
	var dica := ""
	if media > 33.0:
		if media_sim > media * 0.5:
			dica = "O jogo está lento (%.0f ms por quadro) e mais da metade é simulação. " % media
			if not _custos.is_empty() and float(_custos[0][2]) > 500.0:
				dica += "A regra \"%s\" roda %d vezes por segundo: se ela está em \"A cada quadro\", talvez \"A cada 0,2 s\" baste, ou \"Longe do jogador\" no modelo." % [_custos[0][0], int(_custos[0][2])]
			elif jogar.sim._mentes.size() > 300:
				dica += "Há %d mentes: aumente \"Pensa a cada\" na mente ou use \"Longe do jogador\" no modelo." % jogar.sim._mentes.size()
			else:
				dica += "Veja acima a regra que mais gasta."
		else:
			dica = "O jogo está lento (%.0f ms por quadro), mas a simulação é rápida: o gasto é no desenho. Tente a qualidade Média ou Simples (Letras e zoom…) ou menos coisas na tela." % media
	elif total_us > 0.0:
		dica = "Tudo bem: o jogo aguenta (%.0f ms por quadro)." % media
	if dica != "":
		_gargalos.add_child(CowTema.explica(dica))


func _montar_problemas() -> void:
	for x in _probl.get_children():
		x.queue_free()
	var av: Array = jogar.sim.avisos
	if av.is_empty():
		_probl.add_child(CowTema.explica("Nenhum problema até agora."))
		return
	for a: Dictionary in av.slice(maxi(av.size() - 30, 0)):
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 8, 8))
		_probl.add_child(pc)
		var v := VBoxContainer.new()
		pc.add_child(v)
		var l := CowTema.rotulo(str(a.get("texto", "")), 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		if str(a.get("grafo", "")) != "":
			var gid := str(a["grafo"])
			var nid := str(a.get("no", ""))
			var b := CowTema.botao("Abrir a regra onde aconteceu", "Para o jogo e abre a caixinha na Lógica")
			b.pressed.connect(func() -> void: abrir_regra.emit(gid, nid))
			v.add_child(b)


func _desenhar_grafico() -> void:
	var w := _graf.size.x
	var hh := _graf.size.y
	_graf.draw_rect(Rect2(Vector2.ZERO, _graf.size), CowTema.FUNDO)
	var n := _quadros.size()
	if n == 0:
		return
	var bw := w / 120.0
	for i in n:
		var ms: float = _quadros[i]
		var hm := minf(ms / 50.0, 1.0) * hh
		_graf.draw_rect(Rect2(Vector2(i * bw, hh - hm), Vector2(maxf(bw - 1, 1), hm)), Color(CowTema.AZUL, 0.6))
		var hs := minf(float(_sim_ms[i]) / 50.0, 1.0) * hh
		_graf.draw_rect(Rect2(Vector2(i * bw, hh - hs), Vector2(maxf(bw - 1, 1), hs)), CowTema.AMBAR)
	var y16 := hh - 16.0 / 50.0 * hh
	_graf.draw_line(Vector2(0, y16), Vector2(w, y16), Color(CowTema.VERDE, 0.7), 1.0)
