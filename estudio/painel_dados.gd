class_name CowPainelDados
extends RefCounted
## Painéis da direita na Lógica para os dados: um banco de dados (nome, colunas, abrir a tabela,
## colar de planilha) e os saves deste projeto (para testar: ver e apagar).

static var _janela: CowJanelaBanco


static func montar_banco(dir: VBoxContainer, lg: CowLogica, id: String) -> void:
	var p := lg.projeto
	var b: Dictionary = p.bancos.get(id, {})
	if b.is_empty():
		return
	dir.add_child(CowTema.titulo("Banco de dados"))
	var ln := LineEdit.new()
	ln.text = str(b.get("nome", ""))
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			b["nome"] = x.strip_edges()
			lg.mudou.emit())
	ln.focus_exited.connect(lg._atualizar_lista)
	dir.add_child(ln)
	var de := LineEdit.new()
	de.placeholder_text = "Para que serve (opcional)"
	de.text = str(b.get("descricao", ""))
	de.text_changed.connect(func(x: String) -> void:
		b["descricao"] = x
		lg.mudou.emit())
	dir.add_child(de)
	dir.add_child(CowTema.explica("Uma tabela que você preenche (itens, inimigos, receitas, falas, tesouros). As regras leem com \"Valor do banco\", \"Linha do banco\", \"Linhas do banco\" e \"Sortear do banco\". A primeira coluna é o nome da linha."))
	var ab := CowTema.botao("Abrir a tabela (%d linhas)" % (b.get("linhas", []) as Array).size(), "Preencher as linhas numa janela grande", CowTema.AMBAR)
	ab.pressed.connect(func() -> void:
		if _janela == null or not is_instance_valid(_janela):
			_janela = CowJanelaBanco.new()  # filha da Lógica: herda a aparência do Studio
			lg.add_child(_janela)
		for c in _janela.mudou.get_connections():
			_janela.mudou.disconnect(c["callable"])
		_janela.mudou.connect(func() -> void: lg.mudou.emit())
		_janela.abrir(b))
	dir.add_child(ab)
	dir.add_child(CowTema.rotulo("Colunas", 13, CowTema.APAGADO))
	var cols: Array = b.get("colunas", [])
	for j in cols.size():
		var c: Dictionary = cols[j]
		var h := HBoxContainer.new()
		dir.add_child(h)
		var lc := LineEdit.new()
		lc.text = str(c["nome"])
		lc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lc.text_submitted.connect(func(x: String) -> void: lc.release_focus())
		lc.focus_exited.connect(func() -> void:
			var novo := lc.text.strip_edges()
			if novo != "" and novo != c["nome"] and not CowBanco.colunas(b).has(novo):
				CowBanco.renomear_coluna(b, str(c["nome"]), novo)
				lg.mudou.emit()
			lc.text = str(c["nome"]))
		h.add_child(lc)
		var ot := OptionButton.new()
		for t: String in CowBanco.TIPOS:
			ot.add_item(CowBanco.NOME_TIPO[t])
		ot.select(maxi(CowBanco.TIPOS.find(str(c.get("tipo", "texto"))), 0))
		ot.item_selected.connect(func(i: int) -> void:
			c["tipo"] = CowBanco.TIPOS[i]
			for l: Dictionary in b.get("linhas", []):  # os valores passam para o tipo novo
				if l.has(c["nome"]):
					l[c["nome"]] = CowBanco.converter(c["tipo"], l[c["nome"]])
			lg.mudou.emit())
		h.add_child(ot)
		if j > 0:
			var bx := CowTema.botao("✕", "Apagar a coluna (e o que está nela)")
			bx.pressed.connect(func() -> void:
				CowBanco.apagar_coluna(b, str(c["nome"]))
				lg.mudou.emit()
				lg._mostrar_dir())
			h.add_child(bx)
	var bc := CowTema.botao("+ Coluna", "")
	bc.pressed.connect(func() -> void:
		var nome := "coluna"
		var k := 2
		while CowBanco.colunas(b).has(nome):
			nome = "coluna %d" % k
			k += 1
		cols.append({"nome": nome, "tipo": "texto"})
		lg.mudou.emit()
		lg._mostrar_dir())
	dir.add_child(bc)
	var dl: Array = CowTema.dobravel("Colar de uma planilha", false)
	dir.add_child(dl[0])
	var cx: VBoxContainer = dl[1]
	cx.add_child(CowTema.explica("Copie da planilha (LibreOffice, Google Planilhas) com a linha dos nomes das colunas em cima e cole aqui. Troca tudo o que o banco tem."))
	var te := TextEdit.new()
	te.custom_minimum_size.y = 120
	cx.add_child(te)
	var bcol := CowTema.botao("Usar o que colei", "")
	bcol.pressed.connect(func() -> void:
		if te.text.strip_edges() == "":
			return
		var n := CowBanco.colar(b, te.text)
		lg.mudou.emit()
		lg._mostrar_dir()
		lg.recado.emit("Banco \"%s\": %d linhas coladas." % [b["nome"], n]))
	cx.add_child(bcol)
	dir.add_child(HSeparator.new())
	var bap := CowTema.botao("Apagar banco de dados", "")
	bap.add_theme_color_override("font_color", CowTema.VERMELHO)
	bap.pressed.connect(func() -> void:
		p.bancos.erase(id)
		lg._escolha_esq = {}
		lg.atualizar_tudo())
	dir.add_child(bap)


static func novo_banco(lg: CowLogica) -> void:
	var p := lg.projeto
	var nome := "Banco"
	var n := 2
	while p.bancos.values().any(func(b: Dictionary) -> bool: return b.get("nome") == nome):
		nome = "Banco %d" % n
		n += 1
	var id := CowProjeto.id_de(nome, p.bancos)
	p.bancos[id] = CowBanco.novo(id, nome)
	lg._escolha_esq = {"tipo": "banco", "id": id}
	lg.atualizar_tudo()


static func montar_saves(dir: VBoxContainer, lg: CowLogica) -> void:
	var p := lg.projeto
	dir.add_child(CowTema.titulo("Saves deste projeto"))
	dir.add_child(CowTema.explica("O jogo salva e carrega pelas caixinhas \"Salvar o jogo\" e \"Carregar o jogo\" (em espaços: 1, 2, automático...), e guarda configurações com \"Gravar configuração\". Você faz a tela de salvar do seu jeito. Aqui dá para ver e apagar os saves feitos testando."))
	var l := CowSalvar.lista(p)
	if l.is_empty():
		dir.add_child(CowTema.rotulo("Nenhum save ainda.", 13, CowTema.APAGADO))
	for x: Dictionary in l:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 8, 8))
		dir.add_child(pc)
		var h := HBoxContainer.new()
		pc.add_child(h)
		var r := CowTema.rotulo("Espaço %s%s\nDia %d, %02d h · %s" % [x["espaco"], (" · " + str(x["descricao"])) if str(x["descricao"]) != "" else "", int(x["dia"]), int(x["hora"]), str(x["quando"]).replace("T", " ")], 13)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(r)
		var bx := CowTema.botao("Apagar", "")
		var esp := str(x["espaco"])
		bx.pressed.connect(func() -> void:
			CowSalvar.apagar(p, esp)
			lg._mostrar_dir())
		h.add_child(bx)
	var cfg := CowSalvar.configuracoes(p)
	dir.add_child(HSeparator.new())
	dir.add_child(CowTema.rotulo("Configurações gravadas", 13, CowTema.APAGADO))
	if cfg.is_empty():
		dir.add_child(CowTema.rotulo("Nenhuma.", 13, CowTema.APAGADO))
	else:
		for k: String in cfg:
			dir.add_child(CowTema.rotulo("%s = %s" % [k, CowTipos.texto(CowTipos.de_json(cfg[k]))], 13))
		var bl := CowTema.botao("Limpar configurações", "Volta tudo para o padrão (como num jogo instalado agora)")
		bl.pressed.connect(func() -> void:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CowSalvar.pasta(p).path_join("configuracoes.json")))
			lg._mostrar_dir())
		dir.add_child(bl)
