class_name CowPainelControles
extends RefCounted
## Painel da direita na Lógica para "Controles" (ações com nome ligadas a teclas, botões do controle
## e do mouse; teclas de andar) e "Física do mundo" (gravidade).


static func montar(dir: VBoxContainer, lg: CowLogica) -> void:
	var p := lg.projeto
	var c: Dictionary = p.controles
	dir.add_child(CowTema.titulo("Controles"))
	dir.add_child(CowTema.explica("Uma ação tem um nome (pular, atacar, mochila) e as entradas que a acionam: teclas, botões do controle de videogame, botões do mouse. Nas regras, \"Ao apertar tecla\" e \"Tecla apertada\" aceitam o nome da ação. Assim dá para trocar a tecla sem mexer nas regras."))
	var acoes: Array = c.get("acoes", [])
	c["acoes"] = acoes
	for i in acoes.size():
		var a: Dictionary = acoes[i]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 8, 8))
		dir.add_child(pc)
		var v := VBoxContainer.new()
		pc.add_child(v)
		var h := HBoxContainer.new()
		v.add_child(h)
		var le := LineEdit.new()
		le.text = str(a.get("nome", ""))
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.text_changed.connect(func(x: String) -> void:
			a["nome"] = x.strip_edges()
			lg.mudou.emit())
		h.add_child(le)
		var bx := CowTema.botao("✕", "Apagar ação")
		bx.pressed.connect(func() -> void:
			acoes.remove_at(i)
			lg.mudou.emit()
			lg._mostrar_dir())
		h.add_child(bx)
		_entradas(v, a.get("entradas", []), a, "entradas", lg)
	var bn := CowTema.botao("+ Ação", "Uma ação nova (depois clique em \"+ entrada\" e aperte a tecla ou o botão)")
	bn.pressed.connect(func() -> void:
		var nome := "ação"
		var k := 2
		while acoes.any(func(x: Dictionary) -> bool: return x.get("nome") == nome):
			nome = "ação %d" % k
			k += 1
		acoes.append(CowControles.acao(nome))
		lg.mudou.emit()
		lg._mostrar_dir())
	dir.add_child(bn)

	var dl: Array = CowTema.dobravel("Teclas de andar", false)
	dir.add_child(dl[0])
	var cx: VBoxContainer = dl[1]
	cx.add_child(CowTema.explica("O que \"Direção do teclado\" lê. O analógico esquerdo do controle também anda; o direito mira (\"Mira\")."))
	var an: Dictionary = c.get("andar", CowControles.padrao()["andar"])
	c["andar"] = an
	for par: Array in [["cima", "Para cima (longe da câmera)"], ["baixo", "Para baixo"], ["esquerda", "Esquerda"], ["direita", "Direita"]]:
		cx.add_child(CowTema.rotulo(par[1], 13, CowTema.APAGADO))
		if not (an.get(par[0]) is Array):
			an[par[0]] = []
		_entradas(cx, an[par[0]], an, par[0], lg)
	var hz := HBoxContainer.new()
	cx.add_child(hz)
	hz.add_child(CowTema.rotulo("Folga do analógico", 13, CowTema.APAGADO))
	var sz := SpinBox.new()
	sz.min_value = 0.0
	sz.max_value = 0.9
	sz.step = 0.05
	sz.value = float(c.get("zona_morta", 0.2))
	sz.tooltip_text = "Quanto o analógico pode ficar torto sem andar (controle velho fica torto sozinho)"
	sz.value_changed.connect(func(x: float) -> void:
		c["zona_morta"] = x
		lg.mudou.emit())
	hz.add_child(sz)

	dir.add_child(HSeparator.new())
	dir.add_child(CowTema.titulo("Física do mundo"))
	dir.add_child(CowTema.explica("A física de cada coisa vem das propriedades dela: \"massa\", \"atrito\" (no chão), \"arrasto\" (no ar), \"quica\" (0 a 1), \"gravidade\" e \"raio\". O botão \"Dar corpo físico\" no modelo põe essas propriedades. Caixinhas do grupo Física: pular, impulso, força contínua, corda; eventos \"Ao bater\" e \"Ao encostar\"."))
	var fis: Dictionary = p.fisica
	var hg := HBoxContainer.new()
	dir.add_child(hg)
	hg.add_child(CowTema.rotulo("Gravidade (m/s²)", 13, CowTema.APAGADO))
	var sg := SpinBox.new()
	sg.min_value = 0.0
	sg.max_value = 200.0
	sg.step = 0.5
	sg.value = float(fis.get("gravidade", 20.0))
	sg.tooltip_text = "O que \"Pular\" usa quando a entidade não tem gravidade, e o que \"Dar corpo físico\" põe. A Terra é 9,8; jogos costumam usar mais (o pulo fica mais firme)."
	sg.value_changed.connect(func(x: float) -> void:
		fis["gravidade"] = x
		lg.mudou.emit())
	hg.add_child(sg)


## As entradas de uma ação (ou de uma direção de andar): etiquetas com ✕ e um "+ entrada" que espera
## a próxima tecla, botão do controle ou do mouse.
static func _entradas(pai: Control, lista: Array, dono: Dictionary, chave: String, lg: CowLogica) -> void:
	dono[chave] = lista
	var fl := HFlowContainer.new()
	pai.add_child(fl)
	for j in lista.size():
		var b := CowTema.botao(str(lista[j]) + "  ✕", "Tirar esta entrada")
		b.pressed.connect(func() -> void:
			lista.remove_at(j)
			lg.mudou.emit()
			lg._mostrar_dir())
		fl.add_child(b)
	var cap := CowCapturaTecla.new()
	cap.capturou.connect(func(nome: String) -> void:
		if not lista.has(nome):
			lista.append(nome)
		lg.mudou.emit()
		lg._mostrar_dir())
	fl.add_child(cap)
