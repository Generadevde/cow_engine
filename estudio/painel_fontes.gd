class_name CowPainelFontes
extends VBoxContainer
## Telas › Letras e fontes: as fontes do projeto (trazer .ttf e .otf), os estilos de letra (fonte, espaço,
## contorno, sombra, alternativas) com prévia, e qual estilo vale para cada uso (interfaces, HUD,
## inventários, diálogos, títulos, textos no mundo).

signal mudou
signal voltar

var projeto: CowProjeto
var escolhido := ""
var _dialogo: FileDialog


func montar(p: CowProjeto) -> void:
	projeto = p
	for c in get_children():
		c.queue_free()
	add_theme_constant_override("separation", 6)
	var bv := CowTema.botao("‹ Voltar para a tela", "")
	bv.pressed.connect(func() -> void: voltar.emit())
	add_child(bv)
	add_child(CowTema.titulo("Letras e fontes"))
	add_child(CowTema.explica("Traga arquivos de fonte (.ttf, .otf) e faça estilos de letra com eles. Cada uso abaixo diz o estilo que vale quando o elemento não escolhe um (em cada elemento, \"Letra\")."))
	# as fontes do projeto
	add_child(CowTema.secao("Fontes do projeto"))
	var fontes := CowFontes.lista(projeto)
	add_child(CowTema.rotulo(", ".join(fontes) if not fontes.is_empty() else "Nenhuma ainda: vale a fonte do Studio.", 12, CowTema.APAGADO))
	var bt := CowTema.botao("+ Trazer fonte…", "Copia um arquivo .ttf ou .otf para a pasta \"fontes\" do projeto (vai junto ao exportar)")
	bt.pressed.connect(_trazer)
	add_child(bt)
	if projeto.pasta == "":
		add_child(CowTema.explica("Salve o projeto primeiro: as fontes ficam na pasta dele."))
	# os usos
	add_child(CowTema.secao("Qual estilo vale onde"))
	var ids: Array = [""] + projeto.estilos_letra.keys()
	var nomes: Array = ["Fonte do Studio"] + projeto.estilos_letra.keys().map(func(k: String) -> String: return str(projeto.estilos_letra[k].get("nome", k)))
	for u: Array in CowFontes.USOS:
		var h := HBoxContainer.new()
		var r := CowTema.rotulo(str(u[1]), 13)
		r.custom_minimum_size.x = 120
		h.add_child(r)
		var ob := OptionButton.new()
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for i in ids.size():
			ob.add_item(str(nomes[i]))
			if str(projeto.fontes_uso.get(u[0], "")) == str(ids[i]):
				ob.select(i)
		var uso: String = u[0]
		ob.item_selected.connect(func(i: int) -> void:
			projeto.fontes_uso[uso] = str(ids[i])
			mudou.emit())
		h.add_child(ob)
		add_child(h)
	# os estilos
	add_child(CowTema.secao("Estilos de letra"))
	for id: String in projeto.estilos_letra:
		var b := CowTema.botao(("● " if id == escolhido else "") + str(projeto.estilos_letra[id].get("nome", id)), "Editar este estilo")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			escolhido = id
			montar(projeto))
		add_child(b)
	var bn := CowTema.botao("+ Estilo novo", "")
	bn.pressed.connect(func() -> void:
		var id2 := CowProjeto.id_de("Letra", projeto.estilos_letra)
		projeto.estilos_letra[id2] = CowFontes.novo_estilo("Letra %d" % (projeto.estilos_letra.size() + 1))
		escolhido = id2
		mudou.emit()
		montar(projeto))
	add_child(bn)
	if projeto.estilos_letra.has(escolhido):
		_editar(projeto.estilos_letra[escolhido], fontes)


func _editar(e: Dictionary, fontes: Array) -> void:
	add_child(CowTema.secao("Estilo \"%s\"" % e.get("nome", "")))
	var prev := Previa.new()
	prev.projeto = projeto
	prev.id = escolhido
	prev.custom_minimum_size = Vector2(0, 74)
	add_child(prev)
	var refaz := func() -> void:
		mudou.emit()
		prev.queue_redraw()
	var nome := LineEdit.new()
	nome.text = str(e.get("nome", ""))
	nome.text_submitted.connect(func(t: String) -> void:
		e["nome"] = t
		mudou.emit()
		montar(projeto))
	nome.focus_exited.connect(func() -> void:
		if nome.text != str(e.get("nome", "")):
			e["nome"] = nome.text
			mudou.emit())
	add_child(nome)
	_escolha("Fonte", ["Fonte do Studio"] + fontes, [""] + fontes, str(e.get("arquivo", "")), func(v: String) -> void:
		e["arquivo"] = v
		refaz.call())
	_numero("Espaço entre letras", float(e.get("espaco", 0.0)), -4.0, 20.0, 1.0, func(v: float) -> void:
		e["espaco"] = v
		refaz.call())
	_numero("Contorno (px)", float(e.get("contorno", 0.0)), 0.0, 8.0, 0.5, func(v: float) -> void:
		e["contorno"] = v
		refaz.call())
	_cor("Cor do contorno", e, "cor_contorno", refaz)
	_numero("Sombra (px)", float(e.get("sombra", 0.0)), 0.0, 10.0, 0.5, func(v: float) -> void:
		e["sombra"] = v
		refaz.call())
	_cor("Cor da sombra", e, "cor_sombra", refaz)
	add_child(CowTema.explica("Alternativas: as letras que a fonte não tem (acentos, símbolos, outra escrita) vêm da primeira alternativa que tiver; por último, da fonte do Studio."))
	var alt: Array = e.get("alternativas", [])
	for i in 2:
		var atual := str(alt[i]) if i < alt.size() else ""
		var idx := i
		_escolha("Alternativa %d" % (i + 1), ["(nenhuma)"] + fontes, [""] + fontes, atual, func(v: String) -> void:
			var a2: Array = (e.get("alternativas", []) as Array).duplicate()
			while a2.size() <= idx:
				a2.append("")
			a2[idx] = v
			e["alternativas"] = a2.filter(func(x: Variant) -> bool: return str(x) != "")
			refaz.call())
	var ba := CowTema.botao("Apagar estilo", "")
	ba.pressed.connect(func() -> void:
		projeto.estilos_letra.erase(escolhido)
		for u: String in projeto.fontes_uso.keys():
			if projeto.fontes_uso[u] == escolhido:
				projeto.fontes_uso[u] = ""
		escolhido = ""
		mudou.emit()
		montar(projeto))
	add_child(ba)


func _escolha(rot: String, nomes: Array, chaves: Array, atual: String, f: Callable) -> void:
	var h := HBoxContainer.new()
	var r := CowTema.rotulo(rot, 13)
	r.custom_minimum_size.x = 120
	h.add_child(r)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in nomes.size():
		ob.add_item(str(nomes[i]))
		if str(chaves[i]) == atual:
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void: f.call(str(chaves[i])))
	h.add_child(ob)
	add_child(h)


func _numero(rot: String, v: float, de: float, ate: float, passo: float, f: Callable) -> void:
	var h := HBoxContainer.new()
	var r := CowTema.rotulo(rot, 13)
	r.custom_minimum_size.x = 120
	h.add_child(r)
	var sb := SpinBox.new()
	sb.min_value = de
	sb.max_value = ate
	sb.step = passo
	sb.value = v
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.value_changed.connect(f)
	h.add_child(sb)
	add_child(h)


func _cor(rot: String, e: Dictionary, chave: String, depois: Callable) -> void:
	var h := HBoxContainer.new()
	var r := CowTema.rotulo(rot, 13)
	r.custom_minimum_size.x = 120
	h.add_child(r)
	var c := ColorPickerButton.new()
	c.color = Color.from_string(str(e.get(chave, "#000000")), Color.BLACK)
	c.custom_minimum_size = Vector2(80, 26)
	c.color_changed.connect(func(cc: Color) -> void:
		e[chave] = "#" + cc.to_html(true)
		depois.call())
	h.add_child(c)
	add_child(h)


func _trazer() -> void:
	if projeto.pasta == "":
		return
	if _dialogo == null:
		_dialogo = FileDialog.new()
		_dialogo.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialogo.access = FileDialog.ACCESS_FILESYSTEM
		_dialogo.filters = PackedStringArray(["*.ttf, *.otf, *.woff, *.woff2 ; Fontes"])
		_dialogo.title = "Trazer fonte"
		_dialogo.file_selected.connect(func(c: String) -> void:
			var n := CowFontes.trazer(projeto, c)
			if n != "" and escolhido != "" and projeto.estilos_letra.has(escolhido) and str(projeto.estilos_letra[escolhido].get("arquivo", "")) == "":
				projeto.estilos_letra[escolhido]["arquivo"] = n
			mudou.emit()
			montar(projeto))
		add_child(_dialogo)
	_dialogo.popup_centered_ratio(0.6)


## A prévia do estilo: uma frase com acentos e números, com a sombra e o contorno.
class Previa:
	extends Control
	var projeto: CowProjeto
	var id := ""

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.12))
		var padrao := get_theme_default_font()
		var e := CowFontes.estilo(projeto, id, padrao)
		var f: Font = e.get("fonte", padrao)
		var linhas := ["Aventura começa — ÁÉÍÕÇ", "Vida 87/100  ✦ 3 ★ ← → ⚔"]
		for i in linhas.size():
			var pt := Vector2(10, 30 + i * 30)
			var tam := 22 if i == 0 else 16
			if float(e.get("sombra", 0.0)) > 0.0:
				draw_string(f, pt + Vector2.ONE * float(e["sombra"]), linhas[i], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, tam, e["cor_sombra"])
			if float(e.get("contorno", 0.0)) > 0.0:
				draw_string_outline(f, pt, linhas[i], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, tam, int(float(e["contorno"]) * 2.0), e["cor_contorno"])
			draw_string(f, pt, linhas[i], HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, tam, Color(0.95, 0.92, 0.8))
