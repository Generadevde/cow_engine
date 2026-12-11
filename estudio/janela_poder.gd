class_name CowJanelaPoder
extends Window
## Poder rápido: preencher um formulário e o Studio monta as caixinhas do poder (veja CowPoder).
## À esquerda os poderes do projeto; à direita o formulário. "Criar" (ou "Atualizar") refaz as caixinhas;
## depois dá para abrir a caixinha e mudar à mão (mas "Atualizar" de novo refaz do formulário).

signal mudou
signal abrir_caixinha(id: String)

var projeto: CowProjeto
var poder_id := ""
var conf := {}
var _lista: VBoxContainer
var _form: VBoxContainer
var _info: Label


func _ready() -> void:
	title = "Poder rápido"
	size = Vector2i(980, 680)
	min_size = Vector2i(720, 460)
	wrap_controls = false
	close_requested.connect(func() -> void: hide())
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.FUNDO, Color.TRANSPARENT, 0, 14))
	add_child(fundo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	fundo.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size.x = 220
	h.add_child(esq)
	esq.add_child(CowTema.titulo("Poderes"))
	_lista = VBoxContainer.new()
	esq.add_child(_lista)
	var bn := CowTema.botao("+ Poder novo", "Um formulário novo")
	bn.pressed.connect(func() -> void:
		poder_id = ""
		conf = CowPoder.novo("Poder %d" % (projeto.poderes.size() + 1))
		montar())
	esq.add_child(bn)
	esq.add_child(CowTema.explica("O formulário vira caixinhas comuns (categoria Poderes). Depois de criar, abra a caixinha para ver e mudar à mão."))
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	_form = VBoxContainer.new()
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_form)


func abrir(p: CowProjeto, id := "") -> void:
	projeto = p
	poder_id = id if p.poderes.has(id) else ""
	conf = (p.poderes[poder_id] as Dictionary).duplicate(true) if poder_id != "" else CowPoder.novo("Poder %d" % (p.poderes.size() + 1))
	montar()
	popup_centered()


func montar() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for k: String in projeto.poderes:
		var b := CowTema.botao("⚡ " + str(projeto.poderes[k].get("nome", k)), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = k == poder_id
		b.pressed.connect(func() -> void:
			poder_id = k
			conf = (projeto.poderes[k] as Dictionary).duplicate(true)
			montar())
		_lista.add_child(b)
	for c in _form.get_children():
		c.queue_free()
	_form.add_child(CowTema.titulo("Poder" if poder_id == "" else "Poder: " + str(conf.get("nome", ""))))
	_botoes()
	_info = CowTema.explica(_o_que_faz())
	_form.add_child(_info)
	_campo("Nome", "nome", "")
	var tipos: Array = CowPoder.TIPOS.keys()
	_opcoes("Tipo", tipos.map(func(t: String) -> String: return CowPoder.TIPOS[t]), tipos, "tipo", true)
	var tipo := str(conf.get("tipo", "circulo"))
	_sessao("Quando pode usar")
	_num("Recarga (s)", "recarga", "De quantos em quantos segundos dá para usar de novo")
	var props := _props()
	_opcoes("Custo de", ["(nada)"] + props, [""] + props, "custo_prop")
	if str(conf.get("custo_prop", "")) != "":
		_num("Quanto custa", "custo", "Precisa ter pelo menos isso; usar gasta isso")
	_sessao("O que faz" if tipo != "em_si" else "O que faz em quem usa")
	_opcoes("Muda a propriedade", ["(nada)"] + props, [""] + props, "dano_prop")
	if str(conf.get("dano_prop", "")) != "":
		_num("Tira quanto" if tipo != "em_si" else "Tira quanto (negativo cura)", "dano", "Quanto sai da propriedade de quem é acertado (dano). Negativo soma (cura).")
	if tipo in ["circulo", "cone", "linha"]:
		_num("Alcance (m)", "alcance", "")
		if tipo == "cone":
			_num("Ângulo", "angulo", "A abertura do golpe na frente")
		if tipo == "linha":
			_num("Largura (m)", "largura", "")
	if tipo == "projetil":
		_num("Alcance (m)", "alcance", "Até onde o projétil vai")
		_num("Velocidade (m/s)", "velocidade", "")
		_num("Tamanho (m)", "largura", "A grossura do projétil (o que encosta nele acerta)")
	if tipo != "em_si":
		var mods := _modelos()
		_opcoes("Só acerta", ["(qualquer coisa)"] + mods, [""] + mods, "alvos")
		_num("Empurrão" if tipo != "investida" else "Força da investida", "empurrar", "A força do empurrão em quem é acertado (0 = nenhum)" if tipo != "investida" else "O quanto quem usa avança")
	_opcoes("Por um tempo muda", ["(nada)"] + props, [""] + props, "temp_prop")
	if str(conf.get("temp_prop", "")) != "":
		_num("Soma (por um tempo)", "temp_quanto", "Negativo tira (lentidão, fraqueza)")
		_num("Por quantos segundos", "temp_segundos", "")
	_sessao("Como aparece e soa")
	var efs: Array = projeto.efeitos.keys().map(func(k: String) -> String: return str(projeto.efeitos[k].get("nome", k)))
	var sons: Array = projeto.sons.keys().map(func(k: String) -> String: return str(projeto.sons[k].get("nome", k)))
	var anims: Array = projeto.animacoes.keys().map(func(k: String) -> String: return str(projeto.animacoes[k].get("nome", k)))
	_opcoes("Efeito ao usar" if tipo != "projetil" else "Efeito do projétil", ["(nenhum)"] + efs, [""] + efs, "efeito_lancar")
	_opcoes("Efeito no acerto" if tipo != "em_si" else "Efeito em quem usa", ["(nenhum)"] + efs, [""] + efs, "efeito_acertar")
	_opcoes("Som ao usar", ["(nenhum)"] + sons, [""] + sons, "som_lancar")
	if tipo != "em_si":
		_opcoes("Som no acerto", ["(nenhum)"] + sons, [""] + sons, "som_acertar")
	_opcoes("Animação", ["(nenhuma)"] + anims, [""] + anims, "animacao")
	_num("Tremer a tela", "tremer", "0 = não treme; 0,4 = um golpe forte")
	_sessao("Quem usa")
	var mods2 := _modelos()
	_opcoes("Modelo", ["(nenhum: use a caixinha numa regra sua)"] + mods2, [""] + mods2, "dono")
	if str(conf.get("dono", "")) != "":
		_campo("Tecla", "tecla", "Q, E, 1, CONTROLE X, MOUSE DIREITO ou uma ação dos Controles. Várias separadas por vírgula viram um combo (J, J, K). Vazio: sem regra de tecla.")
func _botoes() -> void:
	var hb := HBoxContainer.new()
	_form.add_child(hb)
	var bc := CowTema.botao("Criar o poder" if poder_id == "" else "Atualizar", "Monta (ou refaz) as caixinhas do formulário", CowTema.AMBAR)
	bc.pressed.connect(_criar)
	hb.add_child(bc)
	if poder_id != "":
		var bo := CowTema.botao("Abrir a caixinha", "Ver e mudar à mão (\"Atualizar\" refaz do formulário)")
		bo.pressed.connect(func() -> void:
			abrir_caixinha.emit(str(projeto.poderes[poder_id]["ids"].get("caixinha", "")))
			hide())
		hb.add_child(bo)
		var ba := CowTema.botao("Apagar", "Apaga o poder e as caixinhas, o modelo do projétil e as regras que ele fez")
		ba.pressed.connect(func() -> void:
			CowPoder.apagar(projeto, poder_id)
			poder_id = ""
			conf = CowPoder.novo("Poder %d" % (projeto.poderes.size() + 1))
			mudou.emit()
			montar())
		hb.add_child(ba)


func _criar() -> void:
	if str(conf.get("nome", "")).strip_edges() == "":
		conf["nome"] = "Poder"
	poder_id = CowPoder.criar(projeto, conf, poder_id)
	conf = (projeto.poderes[poder_id] as Dictionary).duplicate(true)
	mudou.emit()
	montar()


## Em palavras, o que o poder vai fazer.
func _o_que_faz() -> String:
	var t := str(conf.get("tipo", "circulo"))
	var partes: Array = []
	if str(conf.get("dono", "")) != "" and str(conf.get("tecla", "")) != "":
		partes.append(("Quando %s faz o combo %s" if str(conf["tecla"]).contains(",") else "Quando %s aperta %s") % [conf["dono"], str(conf["tecla"]).to_upper()])
	else:
		partes.append("Quando a caixinha \"Poder: %s\" roda" % conf.get("nome", ""))
	partes.append("e já passaram %s s" % CowTipos.texto(float(conf.get("recarga", 1.0))))
	if str(conf.get("custo_prop", "")) != "":
		partes.append("e tem %s de %s (gasta)" % [CowTipos.texto(float(conf.get("custo", 0.0))), conf["custo_prop"]])
	var o := ""
	match t:
		"projetil":
			o = "lança um projétil que voa %s m e, em quem acertar," % CowTipos.texto(float(conf.get("alcance", 20.0)))
		"em_si":
			o = "em quem usa:"
		"investida":
			o = "avança e, em quem estiver na frente,"
		_:
			o = "em quem estiver %s (%s m)," % [{"circulo": "em volta", "cone": "na frente", "linha": "na linha da frente"}.get(t, ""), CowTipos.texto(float(conf.get("alcance", 3.0)))]
	partes.append(o)
	var faz: Array = []
	if str(conf.get("dano_prop", "")) != "" and float(conf.get("dano", 0.0)) != 0.0:
		faz.append("%s %s de %s" % ["tira" if float(conf["dano"]) > 0 else "soma", CowTipos.texto(absf(float(conf["dano"]))), conf["dano_prop"]])
	if float(conf.get("empurrar", 0.0)) > 0.0 and t != "investida" and t != "em_si":
		faz.append("empurra")
	if str(conf.get("temp_prop", "")) != "":
		faz.append("muda %s em %s por %s s" % [conf["temp_prop"], CowTipos.texto(float(conf.get("temp_quanto", 0.0))), CowTipos.texto(float(conf.get("temp_segundos", 3.0)))])
	if faz.is_empty():
		faz.append("não faz nada ainda (escolha o que muda)")
	var fim: String = faz[0] if faz.size() == 1 else ", ".join(faz.slice(0, faz.size() - 1)) + " e " + str(faz[-1])
	return "Em palavras: " + " ".join(partes) + " " + fim + "."


# --- campos -------------------------------------------------------------------------------------

func _props() -> Array:
	var r: Array = []
	for k: String in projeto.modelos:
		for pr: Dictionary in projeto.propriedades_de(k):
			if str(pr.get("tipo", "")) == "num" and not r.has(pr["nome"]):
				r.append(pr["nome"])
	r.sort()
	return r


func _modelos() -> Array:
	var r: Array = []
	for k: String in projeto.modelos:
		if k != CowProjeto.MUNDO and not str(projeto.modelos[k].get("nome", "")).begins_with("Projétil:"):
			r.append(str(projeto.modelos[k]["nome"]))
	r.sort()
	return r


func _sessao(t: String) -> void:
	_form.add_child(CowTema.rotulo(t, 14, CowTema.AMBAR))


func _linha(rotulo: String, dica: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	var r := CowTema.rotulo(rotulo, 13)
	r.custom_minimum_size.x = 170
	h.add_child(r)
	_form.add_child(h)
	return h


func _campo(rotulo: String, chave: String, dica: String) -> void:
	var h := _linha(rotulo, dica)
	var l := LineEdit.new()
	l.text = str(conf.get(chave, ""))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_changed.connect(func(x: String) -> void:
		conf[chave] = x
		if _info:
			_info.text = _o_que_faz())
	h.add_child(l)


func _num(rotulo: String, chave: String, dica: String) -> void:
	var h := _linha(rotulo, dica)
	var l := LineEdit.new()
	l.text = CowTipos.texto(float(conf.get(chave, 0.0)))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_changed.connect(func(x: String) -> void:
		var t := x.replace(",", ".")
		if t.is_valid_float():
			conf[chave] = t.to_float()
			if _info:
				_info.text = _o_que_faz())
	h.add_child(l)


func _opcoes(rotulo: String, nomes: Array, valores: Array, chave: String, remontar := false) -> void:
	var h := _linha(rotulo, "")
	var o := OptionButton.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n: String in nomes:
		o.add_item(n)
	var atual: String = str(conf.get(chave, ""))
	var i := valores.find(atual)
	if i < 0 and atual != "":
		o.add_item(atual + " (não existe)")
		valores = valores + [atual]
		i = valores.size() - 1
	o.select(maxi(i, 0))
	o.item_selected.connect(func(j: int) -> void:
		conf[chave] = valores[j]
		if remontar or chave in ["custo_prop", "dano_prop", "temp_prop", "dono", "tipo"]:
			montar.call_deferred()
		elif _info:
			_info.text = _o_que_faz())
	h.add_child(o)
