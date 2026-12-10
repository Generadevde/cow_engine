class_name CowFabricaGuiada
extends AcceptDialog
## "Fazer caixinha" em passos: nome, o que dá para configurar, o que ela devolve, aparência, pronto.
## O Studio já descobre sozinho o que entra e o que sai; a pessoa só escolhe e dá nome.

signal feita(caixinha_id: String)

const ICONES := ["▣", "♥", "⚔", "✦", "☀", "☾", "✿", "⚙", "☁", "♦", "⚑", "✚"]

var logica: CowLogica
var escolhidos: Array = []
var _passo := 0
var _analise: Dictionary
var _corpo: VBoxContainer
var _b_voltar: Button
var _nome := "Minha caixinha"
var _desc := ""
var _promover := {}  ## indice do valor -> nome da entrada
var _categoria := "Minhas caixinhas"
var _cor := Color("8cbf9e")
var _icone := "▣"

const TITULOS := ["1. Nome", "2. O que dá para configurar", "3. O que ela devolve", "4. Jeito", "5. Pronto"]


func _ready() -> void:
	title = "Fazer caixinha"
	dialog_hide_on_ok = false
	min_size = Vector2i(560, 440)
	_corpo = VBoxContainer.new()
	_corpo.custom_minimum_size = Vector2(530, 360)
	add_child(_corpo)
	_b_voltar = add_button("‹ Voltar", false, "voltar")
	custom_action.connect(func(a: StringName) -> void:
		if a == "voltar" and _passo > 0:
			_passo -= 1
			_mostrar())
	confirmed.connect(_avancar)
	close_requested.connect(queue_free)
	_analise = CowFabrica.analisar(logica.projeto, logica.grafo, escolhidos)
	if _analise["erro"] != "":
		_passo = -1
	_mostrar()


func _mostrar() -> void:
	for c in _corpo.get_children():
		_corpo.remove_child(c)
		c.queue_free()
	_mostrar_passo()
	for c in _corpo.get_children():
		if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF:
			c.custom_minimum_size.x = 520
	reset_size.call_deferred()


func _mostrar_passo() -> void:
	if _passo < 0:
		_corpo.add_child(CowTema.rotulo("Não dá para fazer caixinha com estas", 17))
		_corpo.add_child(CowTema.explica(_analise["erro"]))
		get_ok_button().text = "Entendi"
		_b_voltar.visible = false
		return
	_b_voltar.visible = _passo > 0
	get_ok_button().text = "Fazer caixinha" if _passo == TITULOS.size() - 1 else "Próximo ›"
	_corpo.add_child(CowTema.rotulo(TITULOS[_passo], 18, CowTema.AMBAR))
	match _passo:
		0:
			_corpo.add_child(CowTema.explica("As %d caixinhas escolhidas vão virar uma caixinha só, sua, que aparece na busca e serve em qualquer regra." % escolhidos.size()))
			_corpo.add_child(CowTema.rotulo("Nome", 13, CowTema.APAGADO))
			var le := LineEdit.new()
			le.text = _nome
			le.select_all_on_focus = true
			le.text_changed.connect(func(t: String) -> void: _nome = t)
			_corpo.add_child(le)
			_corpo.add_child(CowTema.rotulo("O que ela faz (aparece ao passar o mouse)", 13, CowTema.APAGADO))
			var te := TextEdit.new()
			te.text = _desc
			te.custom_minimum_size.y = 80
			te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			te.placeholder_text = "Ex.: tira vida e, se acabar, a entidade morre."
			te.text_changed.connect(func() -> void: _desc = te.text)
			_corpo.add_child(te)
			le.grab_focus.call_deferred()
		1:
			if not _analise["entradas"].is_empty():
				_corpo.add_child(CowTema.explica("Estas já viram entradas sozinhas, porque chegam por fios de fora:"))
				for e: Dictionary in _analise["entradas"]:
					_corpo.add_child(CowTema.rotulo("  • %s (%s)" % [e["nome"], CowTipos.nome(e["tipo"])], 14))
			if _analise["valores"].is_empty():
				_corpo.add_child(CowTema.explica("Não há valores escritos dentro delas para deixar configuráveis."))
			else:
				_corpo.add_child(CowTema.explica("Marque os valores escritos que quem usar a caixinha poderá trocar. Os outros ficam fixos lá dentro."))
				var sc := ScrollContainer.new()
				sc.custom_minimum_size.y = 220
				sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
				var vb := VBoxContainer.new()
				vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sc.add_child(vb)
				_corpo.add_child(sc)
				for i in _analise["valores"].size():
					var v: Dictionary = _analise["valores"][i]
					var hb := HBoxContainer.new()
					var cb := CheckBox.new()
					cb.text = "%s = %s   (em %s)" % [v["porta"], CowTipos.texto(v["valor"]), v["onde"]]
					cb.button_pressed = _promover.has(i)
					cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var nm := LineEdit.new()
					nm.custom_minimum_size.x = 150
					nm.placeholder_text = "nome da entrada"
					nm.text = _promover.get(i, v["porta"])
					nm.editable = cb.button_pressed
					cb.toggled.connect(func(on: bool) -> void:
						nm.editable = on
						if on:
							_promover[i] = nm.text
						else:
							_promover.erase(i))
					nm.text_changed.connect(func(t: String) -> void:
						if _promover.has(i):
							_promover[i] = t)
					hb.add_child(cb)
					hb.add_child(nm)
					vb.add_child(hb)
		2:
			if _analise["saidas"].is_empty():
				_corpo.add_child(CowTema.explica("Ela não devolve valores: nada que está dentro é usado por caixinhas de fora."))
			else:
				_corpo.add_child(CowTema.explica("Ela devolve estes valores (porque caixinhas de fora usam):"))
				for e: Dictionary in _analise["saidas"]:
					_corpo.add_child(CowTema.rotulo("  • %s (%s)" % [e["nome"], CowTipos.nome(e["tipo"])], 14))
			if _analise.get("fluxo", true):
				_corpo.add_child(CowTema.explica("\nÉ uma caixinha de ação (tem fio branco). Ela continua por:"))
				var cam: Array = _analise["caminhos"]
				_corpo.add_child(CowTema.rotulo("  " + (", ".join(cam) if not cam.is_empty() else "(o fio termina lá dentro)"), 14))
			else:
				_corpo.add_child(CowTema.explica("\nÉ uma caixinha de cálculo: recebe valores e devolve um resultado."))
			_corpo.add_child(CowTema.explica("\nDepois dá para renomear tudo: clique duas vezes na caixinha e, no painel da direita, mude os nomes."))
		3:
			var hc := HBoxContainer.new()
			hc.add_child(CowTema.rotulo("Categoria", 13, CowTema.APAGADO))
			var lc := LineEdit.new()
			lc.text = _categoria
			lc.custom_minimum_size.x = 220
			lc.tooltip_text = "O grupo onde ela aparece, ex.: Vida, Política, Magia"
			lc.text_changed.connect(func(t: String) -> void: _categoria = t)
			hc.add_child(lc)
			_corpo.add_child(hc)
			var hk := HBoxContainer.new()
			hk.add_child(CowTema.rotulo("Cor", 13, CowTema.APAGADO))
			var cp := ColorPickerButton.new()
			cp.color = _cor
			cp.edit_alpha = false
			cp.custom_minimum_size = Vector2(70, 32)
			cp.color_changed.connect(func(c: Color) -> void: _cor = c)
			hk.add_child(cp)
			_corpo.add_child(hk)
			_corpo.add_child(CowTema.rotulo("Ícone", 13, CowTema.APAGADO))
			var gi := GridContainer.new()
			gi.columns = 6
			for ic in ICONES:
				var b := CowTema.botao(ic, "")
				b.toggle_mode = true
				b.button_pressed = ic == _icone
				b.custom_minimum_size = Vector2(48, 40)
				b.add_theme_font_size_override("font_size", 20)
				b.pressed.connect(func() -> void:
					_icone = ic
					_mostrar())
				gi.add_child(b)
			_corpo.add_child(gi)
		4:
			var linhas := ["Nome: " + _nome.strip_edges(), "Entradas: %d (+ %d configuráveis)" % [_analise["entradas"].size(), _promover.size()], "Saídas: %d" % _analise["saidas"].size(), "Categoria: " + _categoria]
			for l in linhas:
				_corpo.add_child(CowTema.rotulo("  " + l, 15))
			_corpo.add_child(CowTema.explica("\nAo fazer, as caixinhas escolhidas são trocadas pela nova, e o jogo continua igual. Para testar, aperte ▶ Rodar no laboratório. Errou? Ctrl + Z desfaz."))


func _avancar() -> void:
	if _passo < 0:
		queue_free()
		return
	if _passo < TITULOS.size() - 1:
		_passo += 1
		_mostrar()
		return
	var promover := []
	for i in _promover:
		var v: Dictionary = _analise["valores"][i]
		promover.append({"no": v["no"], "porta": v["porta"], "nome": _promover[i]})
	logica.lembrar_para_desfazer()
	var r := CowFabrica.agrupar(logica.projeto, logica.grafo, escolhidos, _nome, promover,
		{"descricao": _desc, "categoria": _categoria, "cor": _cor, "icone": "" if _icone == "▣" else _icone})
	if r["ok"]:
		feita.emit(r["caixinha"])
	queue_free()
