class_name CowJanelaAjustes
extends AcceptDialog
## Ajustes da interface (valem para todos os projetos): tamanho da interface e do texto, como mostrar
## as explicações, os atalhos e voltar os painéis ao jeito que vêm.

signal mudou_escala
signal restaurou

var _esperando := ""  ## a ação que espera uma tecla nova
var _botoes := {}  ## ação -> Button


func _ready() -> void:
	title = "Ajustes da interface"
	ok_button_text = "Fechar"
	min_size = Vector2i(560, 560)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	v.add_child(CowTema.secao("Tamanho"))
	v.add_child(_deslizar("Interface", CowPreferencias.escala(), 0.75, 1.75, func(x: float) -> void:
		CowPreferencias.mudar("escala", x)
		mudou_escala.emit(), "Tudo fica maior ou menor (bom para telas pequenas, como 1366 × 768, ou muito grandes)."))
	v.add_child(_deslizar("Texto", CowPreferencias.texto(), 0.85, 1.4, func(x: float) -> void:
		CowPreferencias.mudar("texto", x)
		mudou_escala.emit(), "Só as letras. Vale nos painéis que se abrem depois; o resto, ao abrir o Studio de novo."))
	v.add_child(CowTema.secao("Explicações"))
	var ob := OptionButton.new()
	for i in CowPreferencias.EXPLICACOES.size():
		var k: String = CowPreferencias.EXPLICACOES[i]
		ob.add_item(CowPreferencias.NOMES_EXPLICACOES[k])
		if k == CowPreferencias.explicacoes():
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void: CowPreferencias.mudar("explicacoes", CowPreferencias.EXPLICACOES[i]))
	v.add_child(ob)
	var ex := CowTema.rotulo("As explicações dos painéis (os textos cinza). Vale nos painéis que se abrem depois.", 13, CowTema.SUAVE)
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ex)
	v.add_child(CowTema.secao("Atalhos"))
	var ex2 := CowTema.rotulo("Clique num atalho e aperte a tecla nova (Esc cancela, Delete tira).", 13, CowTema.SUAVE)
	ex2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ex2)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	v.add_child(g)
	for acao: String in CowPreferencias.ACOES:
		var l := CowTema.rotulo(CowPreferencias.ACOES[acao][0], 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
		var b := CowTema.botao(CowPreferencias.atalho(acao), "Clique e aperte a tecla nova")
		b.custom_minimum_size.x = 150
		b.pressed.connect(func() -> void:
			_esperando = acao
			b.text = "aperte…")
		g.add_child(b)
		_botoes[acao] = b
	var bp := CowTema.botao("Voltar os atalhos ao padrão", "")
	bp.pressed.connect(func() -> void:
		CowPreferencias.dados.erase("atalhos")
		CowPreferencias.gravar()
		for a: String in _botoes:
			(_botoes[a] as Button).text = CowPreferencias.atalho(a))
	v.add_child(bp)
	v.add_child(CowTema.secao("Painéis"))
	var br := CowTema.botao("Voltar os painéis ao jeito que vêm", "Os tamanhos, o que fica aberto e as seções de todos os estúdios")
	br.pressed.connect(func() -> void:
		CowPreferencias.restaurar_organizacao()
		restaurou.emit())
	v.add_child(br)


func _deslizar(nome: String, valor: float, de: float, ate: float, ao_mudar: Callable, dica: String) -> Control:
	var v := VBoxContainer.new()
	var hb := HBoxContainer.new()
	v.add_child(hb)
	var l := CowTema.rotulo(nome, 14)
	l.custom_minimum_size.x = 90
	hb.add_child(l)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = 0.05
	s.value = valor
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(s)
	var pct := CowTema.rotulo("%d%%" % int(round(valor * 100.0)), 14, CowTema.AMBAR)
	pct.custom_minimum_size.x = 56
	hb.add_child(pct)
	s.value_changed.connect(func(x: float) -> void: pct.text = "%d%%" % int(round(x * 100.0)))
	s.drag_ended.connect(func(_m: bool) -> void: ao_mudar.call(s.value))
	var d := CowTema.rotulo(dica, 13, CowTema.SUAVE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	return v


func _input(ev: InputEvent) -> void:
	if _esperando == "" or not (ev is InputEventKey) or not ev.pressed:
		return
	get_viewport().set_input_as_handled()
	var k := ev as InputEventKey
	if k.keycode == KEY_ESCAPE:
		(_botoes[_esperando] as Button).text = CowPreferencias.atalho(_esperando)
		_esperando = ""
		return
	var t := "" if k.keycode in [KEY_DELETE, KEY_BACKSPACE] else CowPreferencias.texto_da_tecla(k)
	if t == "" and not (k.keycode in [KEY_DELETE, KEY_BACKSPACE]):
		return  # só Ctrl/Shift: espera a tecla de verdade
	# a mesma tecla não pode fazer duas coisas: a outra fica sem
	for outra: String in CowPreferencias.ACOES:
		if outra != _esperando and t != "" and CowPreferencias.atalho(outra).to_lower() == t.to_lower():
			CowPreferencias.mudar_atalho(outra, "")
			(_botoes[outra] as Button).text = "(nenhum)"
	CowPreferencias.mudar_atalho(_esperando, t)
	(_botoes[_esperando] as Button).text = t if t != "" else "(nenhum)"
	_esperando = ""
