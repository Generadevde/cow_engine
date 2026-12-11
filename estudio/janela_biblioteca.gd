class_name CowJanelaBiblioteca
extends Window
## A janela da Biblioteca: levar coisas do projeto para a biblioteca pessoal (com tudo de que elas
## dependem) e trazer da biblioteca ou de outro projeto seu.

signal trouxe(relatorio: Dictionary)

var projeto: CowProjeto
var pasta_biblioteca := ""
var pasta_projetos := ""

var _abas: TabContainer
var _o_tipo: OptionButton
var _lista: ItemList
var _nome: LineEdit
var _desc: LineEdit
var _info_levar: Label
var _o_origem: OptionButton
var _o_tipo2: OptionButton
var _lista2: ItemList
var _info_trazer: Label
var _subst: OptionButton
var _origens: Array = []  ## "" = biblioteca, ou a pasta de um projeto
var _outro: CowProjeto = null
var _pacotes: Array = []


func _ready() -> void:
	title = "Biblioteca"
	size = Vector2i(760, 600)
	unresizable = false
	close_requested.connect(hide)
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.FUNDO, CowTema.BORDA, 0, 14))
	add_child(fundo)
	_abas = TabContainer.new()
	fundo.add_child(_abas)
	# levar
	var lv := VBoxContainer.new()
	lv.name = "Levar para a biblioteca"
	_abas.add_child(lv)
	lv.add_child(CowTema.explica("Escolha o que levar. Vai junto tudo de que depende: um modelo leva as regras, as caixinhas, a peça com o esqueleto, as animações, os sons e os modelos que as regras criam. Assim um sistema inteiro (combate, fome, clima) passa para outro jogo."))
	var h := HBoxContainer.new()
	lv.add_child(h)
	h.add_child(CowTema.rotulo("O quê", 13))
	_o_tipo = OptionButton.new()
	for t: String in CowBiblioteca.TIPOS:
		_o_tipo.add_item(CowBiblioteca.NOMES[t])
	_o_tipo.item_selected.connect(func(_i: int) -> void: _encher_levar())
	h.add_child(_o_tipo)
	_lista = ItemList.new()
	_lista.select_mode = ItemList.SELECT_MULTI
	_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista.multi_selected.connect(func(_i: int, _s: bool) -> void: _sugerir_nome())
	lv.add_child(_lista)
	var hn := HBoxContainer.new()
	lv.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome do pacote", 13))
	_nome = LineEdit.new()
	_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hn.add_child(_nome)
	_desc = LineEdit.new()
	_desc.placeholder_text = "Para que serve (opcional)"
	lv.add_child(_desc)
	var bl := CowTema.botao("Levar para a biblioteca", "Guarda um pacote na pasta da biblioteca", CowTema.VERDE)
	bl.pressed.connect(_levar)
	lv.add_child(bl)
	_info_levar = CowTema.explica("")
	lv.add_child(_info_levar)
	# trazer
	var tz := VBoxContainer.new()
	tz.name = "Trazer"
	_abas.add_child(tz)
	var ho := HBoxContainer.new()
	tz.add_child(ho)
	ho.add_child(CowTema.rotulo("De onde", 13))
	_o_origem = OptionButton.new()
	_o_origem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_o_origem.item_selected.connect(func(_i: int) -> void: _encher_trazer())
	ho.add_child(_o_origem)
	_o_tipo2 = OptionButton.new()
	for t: String in CowBiblioteca.TIPOS:
		_o_tipo2.add_item(CowBiblioteca.NOMES[t])
	_o_tipo2.item_selected.connect(func(_i: int) -> void: _encher_trazer())
	ho.add_child(_o_tipo2)
	_lista2 = ItemList.new()
	_lista2.select_mode = ItemList.SELECT_MULTI
	_lista2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista2.multi_selected.connect(func(_i: int, _s: bool) -> void: _ver_conflitos())
	tz.add_child(_lista2)
	_subst = OptionButton.new()
	_subst.add_item("O que já existe aqui e está diferente: fica o meu")
	_subst.add_item("O que já existe aqui e está diferente: troca pelo do pacote")
	_subst.add_item("O que já existe aqui e está diferente: traz com outro nome (ficam os dois)")
	_subst.tooltip_text = "Com outro nome: \"Árvore\" do pacote vira \"Árvore (2)\", e o que veio junto passa a usar a nova"
	tz.add_child(_subst)
	var bt := CowTema.botao("Trazer para este projeto", "", CowTema.VERDE)
	bt.pressed.connect(_trazer)
	tz.add_child(bt)
	_info_trazer = CowTema.explica("")
	tz.add_child(_info_trazer)


func abrir(p: CowProjeto) -> void:
	projeto = p
	_encher_levar()
	_origens = [""]
	_o_origem.clear()
	_o_origem.add_item("A minha biblioteca")
	var dir := DirAccess.open(pasta_projetos)
	if dir:
		for d: String in dir.get_directories():
			var c := pasta_projetos.path_join(d)
			if FileAccess.file_exists(c.path_join("projeto.cow.json")) and c.simplify_path() != p.pasta.simplify_path():
				_o_origem.add_item("Projeto: " + d)
				_origens.append(c)
	_o_origem.select(0)
	_encher_trazer()
	popup_centered()


func _tipo() -> String:
	return CowBiblioteca.TIPOS[_o_tipo.selected]


func _encher_levar() -> void:
	_lista.clear()
	for x: Array in CowBiblioteca.itens(projeto, _tipo()):
		_lista.add_item(str(x[1]))
		_lista.set_item_metadata(_lista.item_count - 1, str(x[0]))
	_info_levar.text = ""


func _sugerir_nome() -> void:
	var sel := _lista.get_selected_items()
	if sel.is_empty():
		return
	_nome.text = _lista.get_item_text(sel[0]) + (" e mais %d" % (sel.size() - 1) if sel.size() > 1 else "")


func _levar() -> void:
	var sel := _lista.get_selected_items()
	if sel.is_empty():
		_info_levar.text = "Escolha pelo menos um na lista."
		return
	var esc: Array = []
	for i: int in sel:
		esc.append([_tipo(), str(_lista.get_item_metadata(i))])
	var pac := CowBiblioteca.pacote(projeto, esc, _nome.text.strip_edges(), _desc.text.strip_edges())
	var caminho := CowBiblioteca.salvar(pac, pasta_biblioteca.path_join("pacotes"))
	if caminho == "":
		_info_levar.text = "Não consegui gravar na pasta da biblioteca (%s)." % pasta_biblioteca
		return
	_info_levar.text = "Guardado \"%s\": %s.\n%s" % [pac["nome"], CowBiblioteca.resumo(pac), caminho]


func _encher_trazer() -> void:
	_lista2.clear()
	_outro = null
	var origem: String = _origens[_o_origem.selected] if _o_origem.selected < _origens.size() else ""
	_o_tipo2.visible = origem != ""
	if origem == "":
		_pacotes = CowBiblioteca.pacotes(pasta_biblioteca.path_join("pacotes"))
		for pk: Dictionary in _pacotes:
			_lista2.add_item("%s   (%d coisas)%s" % [pk["nome"], pk["quantos"], ("  — " + str(pk["descricao"])) if str(pk["descricao"]) != "" else ""])
		if _pacotes.is_empty():
			_info_trazer.text = "A biblioteca está vazia. Leve alguma coisa para ela na outra aba."
		else:
			_info_trazer.text = "Escolha um pacote."
		return
	_outro = CowProjeto.abrir(origem)
	if _outro == null:
		_info_trazer.text = "Não consegui abrir esse projeto."
		return
	for x: Array in CowBiblioteca.itens(_outro, CowBiblioteca.TIPOS[_o_tipo2.selected]):
		_lista2.add_item(str(x[1]))
		_lista2.set_item_metadata(_lista2.item_count - 1, str(x[0]))
	_info_trazer.text = "Escolha o que trazer (vai junto o que for preciso)."


## O pacote do que está escolhido agora (da biblioteca ou feito do outro projeto).
func _pacote_escolhido() -> Dictionary:
	var sel := _lista2.get_selected_items()
	if sel.is_empty():
		return {}
	if _outro == null:
		var r := {}
		for i: int in sel:
			var pk := CowBiblioteca.ler(str(_pacotes[i]["caminho"]))
			if r.is_empty():
				r = pk
			else:
				for t: String in pk["recursos"]:
					if not r["recursos"].has(t):
						r["recursos"][t] = {}
					r["recursos"][t].merge(pk["recursos"][t], true)
		return r
	var esc: Array = []
	for i: int in sel:
		esc.append([CowBiblioteca.TIPOS[_o_tipo2.selected], str(_lista2.get_item_metadata(i))])
	return CowBiblioteca.pacote(_outro, esc)


func _ver_conflitos() -> void:
	var pk := _pacote_escolhido()
	if pk.is_empty():
		return
	var c := CowBiblioteca.conflitos(projeto, pk)
	var txt := "Traz %s." % CowBiblioteca.resumo(pk)
	if not c.is_empty():
		txt += " Já existem aqui, diferentes: " + ", ".join(c.slice(0, 6).map(func(x: Array) -> String: return str(x[2]))) + ("…" if c.size() > 6 else "") + "."
	_info_trazer.text = txt


func _trazer() -> void:
	var pk := _pacote_escolhido()
	if pk.is_empty():
		_info_trazer.text = "Escolha o que trazer."
		return
	var rel := CowBiblioteca.importar(projeto, pk, _subst.selected == 1, _subst.selected == 2)
	_info_trazer.text = "Pronto: %d novos, %d trocados, %d com outro nome, %d já eram iguais, %d mantidos como estavam." % [rel["novos"].size() - rel["renomeados"].size(), rel["substituidos"].size(), rel["renomeados"].size(), rel["iguais"].size(), rel["mantidos"].size()]
	trouxe.emit(rel)
