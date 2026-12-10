class_name CowPainelGrafo
## Painel da direita quando nenhuma caixinha está escolhida: nome e descrição da regra ou da caixinha,
## de quem é a regra, e (para caixinhas suas) o que entra e o que sai dela.

const TIPOS_PORTA := ["num", "texto", "sim_nao", "entidade", "lista", "tabela", "ponto", "qualquer"]


static func montar(dir: VBoxContainer, lg: CowLogica) -> void:
	var g := lg.grafo
	var p := lg.projeto
	_em_palavras(dir, lg)
	dir.add_child(CowTema.titulo("Caixinha sua" if g.tipo == "caixinha" else "Regra"))
	dir.add_child(CowPainelModelo._campo_texto(g.nome, func(t: String) -> void:
		if t.strip_edges() != "":
			lg.lembrar_para_desfazer()
			g.nome = t.strip_edges()
			lg.atualizar_tudo(), 220, "O nome que aparece na lista e no quadro"))
	var de := TextEdit.new()
	de.text = g.descricao
	de.placeholder_text = "O que ela faz, em uma ou duas frases. Aparece quando alguém passa o mouse."
	de.custom_minimum_size.y = 64
	de.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	de.focus_exited.connect(func() -> void:
		if de.text != g.descricao:
			g.descricao = de.text
			lg.mudou.emit())
	dir.add_child(de)
	if g.tipo == "regra":
		_regra(dir, lg)
	else:
		_caixinha(dir, lg)


## A regra lida como frases. Clicar numa linha mostra a caixinha no quadro.
static func _em_palavras(dir: VBoxContainer, lg: CowLogica) -> void:
	var linhas := CowFrase.ler(lg.projeto, lg.grafo)
	var d := CowTema.dobravel("Em palavras", true)
	dir.add_child(d[0])
	var vb: VBoxContainer = d[1]
	vb.add_theme_constant_override("separation", 0)
	if linhas.is_empty():
		vb.add_child(CowTema.explica("Quadro vazio. Aperte Espaço no quadro para pôr a primeira caixinha (comece por um QUANDO, as amarelas)."))
	for l: Dictionary in linhas.slice(0, 80):
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		b.text = "      ".repeat(l["nivel"]) + l["texto"]
		b.add_theme_font_size_override("font_size", 13)
		var cor: Color = {"quando": CowTema.AMBAR, "se": Color("e98f86"), "senao": Color("e98f86"), "nota": CowTema.APAGADO}.get(l["tipo"], CowTema.TEXTO)
		b.add_theme_color_override("font_color", cor)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.tooltip_text = "Clique para ver esta caixinha no quadro"
		var no: String = l["no"]
		b.pressed.connect(func() -> void:
			if no != "":
				lg.mostrar_no(lg.grafo.tipo, lg.grafo.id, no))
		vb.add_child(b)
	vb.add_child(CowTema.explica("Escrito a partir das caixinhas: mudou o quadro, muda aqui."))


static func _regra(dir: VBoxContainer, lg: CowLogica) -> void:
	var g := lg.grafo
	var p := lg.projeto
	dir.add_child(CowTema.titulo("Vale para"))
	dir.add_child(CowTema.explica("A regra roda em cada entidade dos modelos marcados. \"Eu\" dentro da regra é essa entidade."))
	for k in p.modelos:
		var m: Dictionary = p.modelos[k]
		var cb := CheckBox.new()
		cb.text = ("🌐 " if k == CowProjeto.MUNDO else "") + m["nome"]
		cb.button_pressed = m["regras"].has(g.id)
		cb.toggled.connect(func(on: bool) -> void:
			if on and not m["regras"].has(g.id):
				m["regras"].append(g.id)
			elif not on:
				m["regras"].erase(g.id)
			lg.atualizar_tudo())
		dir.add_child(cb)
	dir.add_child(CowTema.titulo("Como funciona"))
	dir.add_child(CowTema.explica("Toda regra começa num evento amarelo (\"Ao nascer\", \"A cada\", \"Ao receber evento\"…). O fio branco diz o que acontece depois, na ordem. Os fios coloridos levam valores (números, textos, entidades) de uma caixinha para outra."))
	var bdu := CowTema.botao("Duplicar regra", "Faz uma cópia para experimentar sem mexer nesta")
	bdu.pressed.connect(func() -> void: lg.duplicar_recurso("regra", g.id))
	dir.add_child(bdu)
	var bap := CowTema.botao("Apagar regra", "Apaga esta regra do projeto")
	bap.add_theme_color_override("font_color", CowTema.VERMELHO)
	bap.pressed.connect(func() -> void: lg._apagar_recurso("regra", g.id))
	dir.add_child(bap)


static func _caixinha(dir: VBoxContainer, lg: CowLogica) -> void:
	var g := lg.grafo
	var p := lg.projeto
	var mudou_def := func() -> void:
		g.versao += 1
		lg.atualizar_tudo()
	dir.add_child(CowTema.titulo("Que tipo de caixinha"))
	var ot := OptionButton.new()
	ot.add_item("Ação: faz coisas, tem fio branco")
	ot.add_item("Cálculo: só devolve valores")
	ot.selected = 0 if g.fluxo else 1
	ot.tooltip_text = "Ação: entra pelo fio branco, faz coisas (mudar propriedades, emitir eventos…) e segue. Cálculo: recebe valores e devolve um resultado, como a caixinha Somar."
	ot.item_selected.connect(func(k: int) -> void:
		lg.lembrar_para_desfazer()
		g.fluxo = k == 0
		if g.fluxo and g.fluxo_saidas.is_empty():
			g.fluxo_saidas = ["depois"]
		mudou_def.call())
	dir.add_child(ot)

	dir.add_child(CowTema.titulo("Entradas (o que chega de fora)"))
	for i in g.entradas.size():
		dir.add_child(_porta(lg, g.entradas, i, "entrada", mudou_def))
	var be := CowTema.botao("+ Entrada", "Uma entrada nova. Quem usar a caixinha liga um fio nela ou escreve o valor.")
	be.pressed.connect(func() -> void:
		lg.lembrar_para_desfazer()
		g.entradas.append({"nome": _nome_livre(g.entradas, "valor"), "tipo": "num", "padrao": 0.0})
		mudou_def.call())
	dir.add_child(be)

	dir.add_child(CowTema.titulo("Saídas (o que ela devolve)"))
	for i in g.saidas.size():
		dir.add_child(_porta(lg, g.saidas, i, "saida", mudou_def))
	var bs := CowTema.botao("+ Saída", "Um valor que a caixinha devolve. Ligue ele na caixinha \"Saída da caixinha\" lá dentro.")
	bs.pressed.connect(func() -> void:
		lg.lembrar_para_desfazer()
		g.saidas.append({"nome": _nome_livre(g.saidas, "resultado"), "tipo": "num"})
		mudou_def.call())
	dir.add_child(bs)

	if g.fluxo:
		dir.add_child(CowTema.titulo("Caminhos de saída (fio branco)"))
		dir.add_child(CowTema.explica("Por onde a caixinha continua. Ex.: \"depois\", ou \"deu certo\" e \"deu errado\". Lá dentro, cada \"Saída da caixinha\" escolhe um caminho."))
		for i in g.fluxo_saidas.size():
			var hb := HBoxContainer.new()
			var antigo: String = g.fluxo_saidas[i]
			hb.add_child(CowPainelModelo._campo_texto(antigo, func(t: String) -> void:
				t = t.strip_edges()
				if t == "" or g.fluxo_saidas.has(t):
					return
				lg.lembrar_para_desfazer()
				g.fluxo_saidas[i] = t
				p.renomear_porta(g.id, "fluxo", antigo, t)
				mudou_def.call(), 150))
			var x := CowTema.botao("✕", "Apagar este caminho")
			x.disabled = g.fluxo_saidas.size() <= 1
			x.pressed.connect(func() -> void:
				lg.lembrar_para_desfazer()
				g.fluxo_saidas.remove_at(i)
				p.renomear_porta(g.id, "fluxo", antigo, "")
				mudou_def.call())
			hb.add_child(x)
			dir.add_child(hb)
		var bf := CowTema.botao("+ Caminho", "Mais um jeito de a caixinha terminar")
		bf.pressed.connect(func() -> void:
			lg.lembrar_para_desfazer()
			var n := "caminho %d" % (g.fluxo_saidas.size() + 1)
			g.fluxo_saidas.append(n)
			mudou_def.call())
		dir.add_child(bf)

	var d := CowTema.dobravel("Mais (categoria, cor, versão, biblioteca)", false)
	dir.add_child(d[0])
	var mais: VBoxContainer = d[1]
	var hc := HBoxContainer.new()
	hc.add_child(CowTema.rotulo("Categoria", 13, CowTema.APAGADO))
	hc.add_child(CowPainelModelo._campo_texto(g.categoria, func(t: String) -> void:
		g.categoria = t.strip_edges() if t.strip_edges() != "" else "Minhas caixinhas"
		lg.atualizar_tudo(), 150, "Em que grupo ela aparece na lista de caixinhas"))
	mais.add_child(hc)
	var hk := HBoxContainer.new()
	hk.add_child(CowTema.rotulo("Cor", 13, CowTema.APAGADO))
	var cp := ColorPickerButton.new()
	cp.color = g.cor
	cp.custom_minimum_size = Vector2(60, 30)
	cp.edit_alpha = false
	cp.popup_closed.connect(func() -> void:
		g.cor = cp.color
		lg.atualizar_tudo())
	hk.add_child(cp)
	mais.add_child(hk)
	mais.add_child(CowTema.rotulo("Versão %d" % g.versao, 13, CowTema.APAGADO))
	var usa := p.quem_usa(g.id)
	mais.add_child(CowTema.explica("Usada em: " + (", ".join(usa.map(func(x: String) -> String: return _nome_de(p, x))) if not usa.is_empty() else "nenhum lugar ainda")))
	var dep := p.dependencias(g.id)
	if not dep.is_empty():
		mais.add_child(CowTema.explica("Usa por dentro: " + ", ".join(dep.map(func(x: String) -> String: return p.caixinhas[x].nome if p.caixinhas.has(x) else x))))
	var bx := CowTema.botao("Guardar na minha biblioteca", "Copia esta caixinha (e as que ela usa por dentro) para a sua biblioteca, para usar em outros projetos")
	bx.pressed.connect(func() -> void:
		var levou := p.exportar_caixinhas([g.id], CowStudio.pasta_biblioteca())
		lg.recado.emit("Guardada na biblioteca (%d caixinha%s)." % [levou.size(), "s" if levou.size() > 1 else ""]))
	mais.add_child(bx)
	var bdu := CowTema.botao("Duplicar caixinha", "Faz uma cópia para experimentar sem mexer nesta")
	bdu.pressed.connect(func() -> void: lg.duplicar_recurso("caixinha", g.id))
	mais.add_child(bdu)
	var bap := CowTema.botao("Apagar caixinha", "Apaga esta caixinha do projeto")
	bap.add_theme_color_override("font_color", CowTema.VERMELHO)
	bap.pressed.connect(func() -> void: lg._apagar_recurso("caixinha", g.id))
	mais.add_child(bap)


static func _nome_de(p: CowProjeto, x: String) -> String:
	var partes := x.split(":")
	if partes[0] == "regra" and p.regras.has(partes[1]):
		return p.regras[partes[1]].nome
	if partes[0] == "caixinha" and p.caixinhas.has(partes[1]):
		return p.caixinhas[partes[1]].nome
	return x


static func _nome_livre(lista: Array, base: String) -> String:
	var n := base
	var i := 2
	while lista.any(func(x: Dictionary) -> bool: return x["nome"] == n):
		n = "%s %d" % [base, i]
		i += 1
	return n


static func _porta(lg: CowLogica, lista: Array, i: int, lado: String, mudou_def: Callable) -> Control:
	var g := lg.grafo
	var x: Dictionary = lista[i]
	var hb := HBoxContainer.new()
	var antigo: String = x["nome"]
	hb.add_child(CowPainelModelo._campo_texto(antigo, func(t: String) -> void:
		t = t.strip_edges()
		if t == "" or lista.any(func(y: Dictionary) -> bool: return y["nome"] == t):
			return
		lg.lembrar_para_desfazer()
		x["nome"] = t
		lg.projeto.renomear_porta(g.id, lado, antigo, t)
		mudou_def.call(), 104))
	var ot := OptionButton.new()
	for t in TIPOS_PORTA:
		ot.add_item(CowTipos.nome(t))
	ot.selected = maxi(TIPOS_PORTA.find(x["tipo"]), 0)
	ot.item_selected.connect(func(k: int) -> void:
		lg.lembrar_para_desfazer()
		x["tipo"] = TIPOS_PORTA[k]
		if lado == "entrada":
			x["padrao"] = CowTipos.padrao(x["tipo"])
		mudou_def.call())
	hb.add_child(ot)
	var bx := CowTema.botao("✕", "Apagar")
	bx.pressed.connect(func() -> void:
		lg.lembrar_para_desfazer()
		lista.remove_at(i)
		lg.projeto.renomear_porta(g.id, lado, antigo, "")
		mudou_def.call())
	hb.add_child(bx)
	return hb
