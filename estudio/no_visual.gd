class_name CowNoVisual
extends GraphNode
## Uma caixinha no quadro do Estúdio de Lógica: título colorido pela categoria, fios de entrada à
## esquerda, de saída à direita, e um campo para escrever o valor quando a entrada não tem fio.

signal mudou_valor(no_id: String, porta: String, valor: Variant)
signal abrir_por_dentro(no_id: String)

const TIPO_INT := {"fluxo": 0, "num": 1, "texto": 2, "sim_nao": 3, "lista": 4, "tabela": 5, "entidade": 6, "ponto": 7, "opcao": 8, "qualquer": 9}

var no_id := ""
var portas_esq: Array[String] = []  ## nome de cada porta da esquerda, na ordem do Godot (">" = fluxo)
var portas_dir: Array[String] = []
var tipos_esq: Array[String] = []
var tipos_dir: Array[String] = []
var m: Dictionary
var _editores := {}  ## porta -> Control (o campo de escrever)
var _sugestoes: Callable  ## dica -> Array de [texto mostrado, valor]
var papel := "FAZER"  ## QUANDO, SE, FAZER, REPETIR ou DADOS: a cor do cartão
var cor_papel := Color.WHITE

const ICONES_PAPEL := {"QUANDO": "▶", "SE": "◇", "FAZER": "●", "REPETIR": "↻", "DADOS": "▤"}


## O papel da caixinha na regra (as cinco cores da lógica).
static func papel_de(m: Dictionary, op: String) -> String:
	if bool(m.get("evento", false)) or op.begins_with("ev."):
		return "QUANDO"
	if op in ["ctl.repetir", "ctl.para_cada", "ctl.enquanto", "ctl.interromper"]:
		return "REPETIR"
	if op in ["ctl.se", "ctl.escolher", "ctl.chance", "ctl.uma_vez"] or (m.get("fsai", []) as Array).has("sim"):
		return "SE"
	if op == "cx.entrada":
		return "QUANDO"
	if not bool(m.get("entra_fluxo", false)) and (m.get("fsai", []) as Array).is_empty():
		return "DADOS"
	return "FAZER"


func montar(projeto: CowProjeto, g: CowGrafo, id: String, sugestoes: Callable) -> void:
	no_id = id
	name = id
	_sugestoes = sugestoes
	var no: Dictionary = g.nos[id]
	m = projeto.meta(g, no)
	title = m["nome"]
	tooltip_text = m["desc"]
	position_offset = Vector2(no["pos"][0], no["pos"][1])
	papel = papel_de(m, str(no["op"]))
	var cor: Color = CowTema.PAPEIS[papel]
	if no["op"].begins_with("cx:") and projeto.caixinhas.has(no["op"].substr(3)):
		var ic: String = projeto.caixinhas[no["op"].substr(3)].icone
		title = (ic if ic != "" else "▣") + " " + title
	if m["erro"] != "":
		cor = CowTema.VERMELHO
		title = "?? " + no["op"]
	cor_papel = cor
	tooltip_text = "%s — %s\n%s" % [papel, CowTema.NOMES_PAPEIS[papel], m["desc"]]
	pintar_titulo(cor)
	# o papel em cima do nome: QUANDO, SE, FAZER, REPETIR, DADOS
	var tb := get_titlebar_hbox()
	var chip := Label.new()
	chip.text = ICONES_PAPEL[papel] + " " + papel
	chip.add_theme_font_override("font", CowTema.fonte_forte())
	chip.add_theme_font_size_override("font_size", 12)
	chip.add_theme_color_override("font_color", cor.lightened(0.35))
	tb.add_child(chip)
	tb.move_child(chip, 0)
	var t0: Control = tb.get_child(1)
	if t0 is Label:
		(t0 as Label).add_theme_color_override("font_color", Color.WHITE)
	estilo(false)
	var linhas := 0
	# linhas de fluxo
	var nf := maxi(1 if m["entra_fluxo"] else 0, m["fsai"].size())
	for i in nf:
		var hb := HBoxContainer.new()
		var esq: bool = i == 0 and m["entra_fluxo"]
		var dir: bool = i < m["fsai"].size()
		var l := CowTema.rotulo("", 13, CowTema.APAGADO)
		hb.add_child(l)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(sp)
		if dir:
			var nome_s: String = m["fsai"][i]
			hb.add_child(CowTema.rotulo(nome_s if not (nome_s == "então" and m["fsai"].size() == 1) else "", 13, CowTema.TEXTO))
			var folga := Control.new()
			folga.custom_minimum_size.x = 4
			hb.add_child(folga)
		hb.custom_minimum_size.y = 24
		add_child(hb)
		set_slot(linhas, esq, 0, CowTipos.cor("fluxo"), dir, 0, CowTipos.cor("fluxo"))
		if esq:
			portas_esq.append(">")
			tipos_esq.append("fluxo")
		if dir:
			portas_dir.append(m["fsai"][i])
			tipos_dir.append("fluxo")
		linhas += 1
	# linhas de dados
	var ents: Array = m["ent"]
	var sais: Array = m["sai"]
	for i in maxi(ents.size(), sais.size()):
		var hb := HBoxContainer.new()
		var tem_e := i < ents.size()
		var tem_s := i < sais.size()
		var porta_e := false
		var tipo_e := "qualquer"
		if tem_e:
			var e: Array = ents[i]
			var extra: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
			tipo_e = e[1]
			porta_e = not extra.get("fixo", false)
			var lb := CowTema.rotulo(e[0], 13, CowTema.cor_tipo(e[1]) if porta_e else CowTema.APAGADO)
			lb.tooltip_text = "%s (%s)" % [e[0], CowTipos.nome(e[1])]
			lb.mouse_filter = Control.MOUSE_FILTER_PASS
			hb.add_child(lb)
			var ed := _editor(e, no["v"].get(e[0], e[2]))
			if ed:
				hb.add_child(ed)
				_editores[e[0]] = ed
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.custom_minimum_size.x = 12
		hb.add_child(sp)
		if tem_s:
			var ls := CowTema.rotulo(sais[i][0], 13, CowTema.cor_tipo(sais[i][1]))
			ls.tooltip_text = "%s (%s)" % [sais[i][0], CowTipos.nome(sais[i][1])]
			ls.mouse_filter = Control.MOUSE_FILTER_PASS
			hb.add_child(ls)
			var folga := Control.new()
			folga.custom_minimum_size.x = 4
			hb.add_child(folga)
		add_child(hb)
		set_slot(linhas, porta_e, TIPO_INT.get(tipo_e, 9), CowTipos.cor(tipo_e), tem_s, TIPO_INT.get(sais[i][1], 9) if tem_s else 9, CowTipos.cor(sais[i][1]) if tem_s else Color.WHITE)
		if porta_e:
			portas_esq.append(ents[i][0])
			tipos_esq.append(tipo_e)
		if tem_s:
			portas_dir.append(sais[i][0])
			tipos_dir.append(sais[i][1])
		linhas += 1
	if linhas == 0:
		add_child(CowTema.rotulo(" ", 8))
	if no["op"].begins_with("cx:"):
		gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				abrir_por_dentro.emit(no_id))
	atualizar_fios(g)


func pintar_titulo(cor: Color) -> void:
	var s := CowTema.caixa(cor.darkened(0.62), cor, 10, 7, 2)
	s.border_width_bottom = 0
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	add_theme_stylebox_override("titlebar", s)
	var s2 := s.duplicate()
	s2.border_color = Color.WHITE
	add_theme_stylebox_override("titlebar_selected", s2)


## O corpo do cartão: o fundo puxado para a cor do papel, a moldura na cor (vermelha se tem problema).
func estilo(problema: bool) -> void:
	var c := CowTema.VERMELHO if problema else cor_papel
	var s := CowTema.caixa(cor_papel.darkened(0.84), c, 10, 8, 2)
	s.border_width_top = 0
	s.corner_radius_top_left = 0
	s.corner_radius_top_right = 0
	add_theme_stylebox_override("panel", s)
	var s2 := s.duplicate()
	s2.border_color = Color.WHITE
	add_theme_stylebox_override("panel_selected", s2)


## Mostra ou esconde os campos conforme a entrada tem fio ou não.
func atualizar_fios(g: CowGrafo) -> void:
	for porta in _editores:
		_editores[porta].visible = g.fonte(no_id, porta).is_empty()


func acender(sim: bool) -> void:
	modulate = Color(1.35, 1.25, 1.0) if sim else Color.WHITE


func _editor(e: Array, valor: Variant) -> Control:
	var porta: String = e[0]
	var tipo: String = e[1]
	var extra: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
	match tipo:
		"num":
			var le := LineEdit.new()
			le.text = CowTipos.texto(CowTipos.para("num", valor))
			le.custom_minimum_size.x = 64
			le.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			le.select_all_on_focus = true
			var manda := func(_x: Variant = null) -> void:
				var t := le.text.replace(",", ".").strip_edges()
				if t.is_valid_float():
					mudou_valor.emit(no_id, porta, t.to_float())
				else:
					le.text = CowTipos.texto(CowTipos.para("num", valor))
			le.text_submitted.connect(manda)
			le.focus_exited.connect(manda)
			return le
		"sim_nao":
			var cb := CheckBox.new()
			cb.button_pressed = CowTipos.para("sim_nao", valor)
			cb.text = "sim" if cb.button_pressed else "não"
			cb.toggled.connect(func(on: bool) -> void:
				cb.text = "sim" if on else "não"
				mudou_valor.emit(no_id, porta, on))
			return cb
		"opcao":
			var ob := OptionButton.new()
			var ops: Array = extra.get("opcoes", [])
			for o in ops:
				ob.add_item(str(o))
			var i := ops.find(valor)
			ob.selected = maxi(i, 0)
			ob.item_selected.connect(func(k: int) -> void: mudou_valor.emit(no_id, porta, str(ops[k])))
			return ob
		"ponto":
			var hb := HBoxContainer.new()
			var v: Vector3 = CowTipos.para("ponto", valor)
			var campos := []
			for k in 3:
				var le := LineEdit.new()
				le.custom_minimum_size.x = 42
				le.text = CowTipos.texto([v.x, v.y, v.z][k])
				le.placeholder_text = ["x", "y", "z"][k]
				le.tooltip_text = ["x: para o lado", "y: para cima", "z: para a frente"][k]
				campos.append(le)
				hb.add_child(le)
			var manda := func(_x: Variant = null) -> void:
				var p := Vector3.ZERO
				for k in 3:
					var t: String = campos[k].text.replace(",", ".")
					p[k] = t.to_float() if t.is_valid_float() else 0.0
				mudou_valor.emit(no_id, porta, p)
			for le: LineEdit in campos:
				le.text_submitted.connect(manda)
				le.focus_exited.connect(manda)
			return hb
		"texto", "qualquer":
			var hb := HBoxContainer.new()
			var le := LineEdit.new()
			le.text = "" if valor == null else CowTipos.texto(valor)
			le.custom_minimum_size.x = 120 if tipo == "texto" else 80
			le.placeholder_text = "nada" if tipo == "qualquer" else ""
			var manda := func(_x: Variant = null) -> void:
				var t := le.text
				if tipo == "qualquer":
					var tn := t.replace(",", ".").strip_edges()
					if t.strip_edges() == "":
						mudou_valor.emit(no_id, porta, null)
					elif tn.is_valid_float():
						mudou_valor.emit(no_id, porta, tn.to_float())
					elif t == "sim" or t == "não":
						mudou_valor.emit(no_id, porta, t == "sim")
					else:
						mudou_valor.emit(no_id, porta, t)
				else:
					mudou_valor.emit(no_id, porta, t)
			le.text_submitted.connect(manda)
			le.focus_exited.connect(manda)
			hb.add_child(le)
			var dica: String = extra.get("dica", "")
			if dica != "" and _sugestoes.is_valid():
				var mb := MenuButton.new()
				mb.text = "▾"
				mb.tooltip_text = "Escolher da lista"
				mb.flat = false
				mb.focus_mode = Control.FOCUS_NONE
				var pm := mb.get_popup()
				var lista := []
				mb.about_to_popup.connect(func() -> void:
					pm.clear()
					lista.clear()
					lista.append_array(_sugestoes.call(dica))
					for x: Array in lista:
						pm.add_item(x[0])
					if lista.is_empty():
						pm.add_item("(nada ainda)")
						pm.set_item_disabled(0, true))
				pm.id_pressed.connect(func(k: int) -> void:
					if k < lista.size():
						le.text = str(lista[k][1])
						manda.call())
				hb.add_child(mb)
			return hb
		"entidade":
			return CowTema.dica_vazia("eu", "Sem fio, é quem está rodando a regra.")
	return CowTema.dica_vazia("ligue um fio", "Esta entrada precisa de um fio.")
