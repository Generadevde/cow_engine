class_name CowJanelaBanco
extends Window
## A tabela de um banco de dados, grande, para preencher: clique duas vezes numa célula para escrever.
## Colunas de "sim ou não" viram caixinha de marcar.

signal mudou

var banco: Dictionary
var _tree: Tree
var _info: Label


func _ready() -> void:
	title = "Banco de dados"
	size = Vector2i(1000, 640)
	min_size = Vector2i(600, 360)
	wrap_controls = false
	close_requested.connect(func() -> void: hide())
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.FUNDO, Color.TRANSPARENT, 0, 14))
	add_child(fundo)
	var v := VBoxContainer.new()
	fundo.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var bl := CowTema.botao("+ Linha", "Uma linha nova no fim")
	bl.pressed.connect(func() -> void:
		(banco["linhas"] as Array).append({})
		mudou.emit()
		montar()
		var ult := _tree.get_root().get_child(_tree.get_root().get_child_count() - 1)
		if ult:
			_tree.scroll_to_item(ult))
	h.add_child(bl)
	var bd := CowTema.botao("Duplicar linha", "Copia a linha escolhida para logo abaixo")
	bd.pressed.connect(func() -> void:
		var it := _tree.get_selected()
		if it == null:
			return
		var i: int = it.get_metadata(0)
		(banco["linhas"] as Array).insert(i + 1, (banco["linhas"][i] as Dictionary).duplicate(true))
		mudou.emit()
		montar())
	h.add_child(bd)
	var bx := CowTema.botao("Apagar linha", "Apaga a linha escolhida")
	bx.pressed.connect(func() -> void:
		var it := _tree.get_selected()
		if it == null:
			return
		(banco["linhas"] as Array).remove_at(int(it.get_metadata(0)))
		mudou.emit()
		montar())
	h.add_child(bx)
	_info = CowTema.rotulo("", 13, CowTema.APAGADO)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_info)
	var bf := CowTema.botao("Fechar", "")
	bf.pressed.connect(func() -> void: hide())
	h.add_child(bf)
	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.hide_root = true
	_tree.column_titles_visible = true
	_tree.select_mode = Tree.SELECT_ROW
	_tree.item_edited.connect(_editou)
	v.add_child(_tree)
	v.add_child(CowTema.explica("Clique duas vezes numa célula para escrever. A primeira coluna é o nome da linha: \"Valor do banco\" acha a linha por ela. As colunas (nome e tipo) mudam no painel à direita da Lógica."))


func abrir(b: Dictionary) -> void:
	banco = b
	title = "Banco de dados: " + str(b.get("nome", ""))
	montar()
	popup_centered()


func montar() -> void:
	if banco.is_empty() or _tree == null:
		return
	_tree.clear()
	var cols: Array = banco.get("colunas", [])
	_tree.columns = cols.size() + 1
	_tree.set_column_title(0, "#")
	_tree.set_column_expand(0, false)
	_tree.set_column_custom_minimum_width(0, 44)
	for j in cols.size():
		var c: Dictionary = cols[j]
		_tree.set_column_title(j + 1, "%s (%s)" % [c["nome"], CowBanco.NOME_TIPO.get(str(c.get("tipo", "texto")), "texto")])
		_tree.set_column_expand(j + 1, true)
		_tree.set_column_custom_minimum_width(j + 1, 110)
	var raiz := _tree.create_item()
	var ls: Array = banco.get("linhas", [])
	for i in ls.size():
		var it := _tree.create_item(raiz)
		it.set_text(0, str(i + 1))
		it.set_metadata(0, i)
		it.set_custom_color(0, CowTema.APAGADO)
		var l := CowBanco.linha(banco, i)
		for j in cols.size():
			var c: Dictionary = cols[j]
			var t := str(c.get("tipo", "texto"))
			if t == "sim_nao":
				it.set_cell_mode(j + 1, TreeItem.CELL_MODE_CHECK)
				it.set_checked(j + 1, bool(l.get(c["nome"], false)))
				it.set_editable(j + 1, true)
			else:
				var v: Variant = l.get(c["nome"], "")
				it.set_text(j + 1, str(snappedf(v, 0.001)) if t == "num" else str(v))
				it.set_editable(j + 1, true)
	_info.text = "  %d linhas, %d colunas" % [ls.size(), cols.size()]


func _editou() -> void:
	var it := _tree.get_edited()
	var col := _tree.get_edited_column()
	if it == null or col < 1:
		return
	var i: int = it.get_metadata(0)
	var c: Dictionary = banco["colunas"][col - 1]
	var t := str(c.get("tipo", "texto"))
	var linha: Dictionary = banco["linhas"][i]
	if t == "sim_nao":
		linha[c["nome"]] = it.is_checked(col)
	else:
		linha[c["nome"]] = CowBanco.converter(t, it.get_text(col))
		if t == "num":
			it.set_text(col, str(snappedf(float(linha[c["nome"]]), 0.001)))
	mudou.emit()
