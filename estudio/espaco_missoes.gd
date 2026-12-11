class_name CowEspacoMissoes
extends HBoxContainer
## Missões, dentro do espaço Telas: o nome, o que o jogador lê, os objetivos (cada um mede uma coisa
## do jogo e o jogo confere sozinho), o que faz falhar, tempo limite e a próxima missão. À direita, como
## os objetivos aparecem para o jogador.

signal mudou

var projeto: CowProjeto
var missao_id := ""
var _centro: VBoxContainer
var _previa: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var meio := PanelContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sm := ScrollContainer.new()
	sm.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(sm)
	_centro = VBoxContainer.new()
	_centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_centro.add_theme_constant_override("separation", 8)
	sm.add_child(_centro)
	add_child(meio)
	var dir := PanelContainer.new()
	dir.custom_minimum_size.x = 360
	_previa = VBoxContainer.new()
	dir.add_child(_previa)
	add_child(dir)


func _m() -> Dictionary:
	return projeto.missoes.get(missao_id, {}) if projeto else {}


func nova() -> void:
	var nome := "Missão"
	var n := 2
	while projeto.missoes.values().any(func(x: Dictionary) -> bool: return x.get("nome") == nome):
		nome = "Missão %d" % n
		n += 1
	var id := CowProjeto.id_de(nome, projeto.missoes)
	projeto.missoes[id] = CowMissao.nova(id, nome)
	missao_id = id
	montar()
	mudou.emit()


func montar() -> void:
	if projeto == null:
		return
	if not projeto.missoes.has(missao_id):
		missao_id = ""
		for k: String in projeto.missoes:
			missao_id = k
			break
	for x in _centro.get_children():
		x.queue_free()
	var m := _m()
	if m.is_empty():
		_centro.add_child(CowTema.titulo("Missões"))
		_centro.add_child(CowTema.explica("Uma missão é uma lista de objetivos que o jogo confere sozinho: uma contagem que chega a um número (lobos derrotados), um evento que acontece, uma propriedade (ouro ≥ 100), chegar numa região ou perto de alguém, terminar uma conversa, ou uma caixinha sua que diz sim. Crie uma missão à esquerda."))
		_montar_previa()
		return
	var hn := HBoxContainer.new()
	_centro.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 14))
	var ln := LineEdit.new()
	ln.text = str(m["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			m["nome"] = x.strip_edges()
			_montar_previa()
			mudou.emit())
	hn.add_child(ln)
	var de := TextEdit.new()
	de.placeholder_text = "O que o jogador lê sobre a missão (opcional)"
	de.text = str(m.get("descricao", ""))
	de.custom_minimum_size.y = 60
	de.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	de.text_changed.connect(func() -> void:
		m["descricao"] = de.text
		_montar_previa()
		mudou.emit())
	_centro.add_child(de)
	var hc := HFlowContainer.new()
	_centro.add_child(hc)
	for par: Array in [["em_ordem", "Um objetivo de cada vez", "Em ordem: o jogador só vê e cumpre o próximo"], ["avisar", "Avisar na tela", "Mostra \"Nova missão\", \"Missão concluída\" e \"Missão falhou\""]]:
		var cb := CheckBox.new()
		cb.text = par[1]
		cb.tooltip_text = par[2]
		cb.button_pressed = bool(m.get(par[0], true))
		var k: String = par[0]
		cb.toggled.connect(func(on: bool) -> void:
			m[k] = on
			_montar_previa()
			mudou.emit())
		hc.add_child(cb)
	hc.add_child(CowTema.rotulo("Tempo limite (s, 0 = sem)", 13, CowTema.APAGADO))
	var st := SpinBox.new()
	st.max_value = 100000
	st.value = float(m.get("tempo_limite", 0.0))
	st.value_changed.connect(func(x: float) -> void:
		m["tempo_limite"] = x
		mudou.emit())
	hc.add_child(st)
	var hp := HBoxContainer.new()
	_centro.add_child(hp)
	hp.add_child(CowTema.rotulo("Quando acabar, começa", 13, CowTema.APAGADO))
	var op := OptionButton.new()
	var ids: Array = [""]
	op.add_item("(nada)")
	for k2: String in projeto.missoes:
		if k2 != missao_id:
			ids.append(k2)
			op.add_item(str(projeto.missoes[k2].get("nome", k2)))
	op.select(maxi(ids.find(CowMissao.achar(projeto.missoes, str(m.get("proxima", ""))).get("id", "")), 0))
	op.item_selected.connect(func(i: int) -> void:
		m["proxima"] = ids[i]
		mudou.emit())
	hp.add_child(op)
	_centro.add_child(CowTema.titulo("Objetivos"))
	_lista_objetivos(m, "objetivos", false)
	_centro.add_child(CowTema.titulo("Falha se..."))
	_centro.add_child(CowTema.explica("Se alguma destas acontecer, a missão falha (a pessoa que você escolta morre: propriedade \"vida\" de \"Bia\" ≤ 0; se ela sumir, também conta)."))
	_lista_objetivos(m, "falha", true)
	var bx := CowTema.botao("Apagar missão", "")
	bx.add_theme_color_override("font_color", CowTema.VERMELHO)
	bx.pressed.connect(func() -> void:
		projeto.missoes.erase(missao_id)
		missao_id = ""
		montar()
		mudou.emit())
	_centro.add_child(bx)
	_montar_previa()


func _lista_objetivos(m: Dictionary, campo: String, falha: bool) -> void:
	var lista: Array = m.get(campo, [])
	m[campo] = lista
	for i in lista.size():
		var o: Dictionary = lista[i]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 10, 10))
		_centro.add_child(pc)
		var v := VBoxContainer.new()
		pc.add_child(v)
		var h := HBoxContainer.new()
		v.add_child(h)
		if not falha:
			h.add_child(CowTema.rotulo("%d." % (i + 1), 14, CowTema.AMBAR))
			var lt := LineEdit.new()
			lt.text = str(o.get("texto", ""))
			lt.placeholder_text = "O que o jogador lê (\"Derrotar lobos\")"
			lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lt.text_changed.connect(func(x: String) -> void:
				o["texto"] = x
				_montar_previa()
				mudou.emit())
			h.add_child(lt)
		var ot := OptionButton.new()
		var tipos: Array = CowMissao.TIPOS.filter(func(t: String) -> bool: return not falha or t in ["propriedade", "contagem", "regiao", "perto", "caixinha"])
		for t: String in tipos:
			ot.add_item(CowMissao.NOME_TIPO[t])
		ot.select(maxi(tipos.find(str(o.get("tipo", ""))), 0))
		ot.item_selected.connect(func(x: int) -> void:
			o["tipo"] = tipos[x]
			montar()
			mudou.emit())
		if falha:
			ot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(ot)
		if not falha:
			var cop := CheckBox.new()
			cop.text = "opcional"
			cop.button_pressed = bool(o.get("opcional", false))
			cop.toggled.connect(func(on: bool) -> void:
				o["opcional"] = on
				_montar_previa()
				mudou.emit())
			h.add_child(cop)
		var bx := CowTema.botao("✕", "Tirar")
		bx.pressed.connect(func() -> void:
			lista.remove_at(i)
			montar()
			mudou.emit())
		h.add_child(bx)
		var hd := HFlowContainer.new()
		v.add_child(hd)
		match str(o.get("tipo", "")):
			"contagem":
				_texto(hd, o, "nome", "nome da contagem (lobos)", "Contagem")
				_num(hd, o, "quantos", "chega a", 1.0)
				v.add_child(CowTema.explica("Use a caixinha \"Contar\" com este nome nas regras. Conta só o que somou depois que a missão começou."))
			"evento":
				_texto(hd, o, "nome", "nome do evento", "Evento")
				_num(hd, o, "quantos", "vezes", 1.0)
			"propriedade":
				_texto(hd, o, "de", "jogador, mundo ou um nome", "De")
				_texto(hd, o, "propriedade", "ouro", "Propriedade")
				var oc := OptionButton.new()
				for c: String in CowOps.COMPARA:
					oc.add_item(c)
				oc.select(maxi(CowOps.COMPARA.find(str(o.get("comparacao", "≥"))), 0))
				oc.item_selected.connect(func(x: int) -> void:
					o["comparacao"] = CowOps.COMPARA[x]
					mudou.emit())
				hd.add_child(oc)
				_num(hd, o, "valor", "", 0.0)
			"regiao":
				_texto(hd, o, "nome", "nome da região (Mundo › Regiões)", "Região")
			"perto":
				_texto(hd, o, "nome", "nome da entidade ou do modelo", "De")
				_num(hd, o, "raio", "até (m)", 0.0)
			"conversa":
				var oc2 := OptionButton.new()
				var nomes: Array = projeto.conversas.values().map(func(c2: Dictionary) -> String: return str(c2.get("nome", "")))
				for n2: String in nomes:
					oc2.add_item(n2)
				oc2.select(maxi(nomes.find(str(o.get("nome", ""))), 0))
				if str(o.get("nome", "")) == "" and not nomes.is_empty():
					o["nome"] = nomes[0]
				oc2.item_selected.connect(func(x: int) -> void:
					o["nome"] = nomes[x]
					mudou.emit())
				hd.add_child(CowTema.rotulo("Conversa", 13, CowTema.APAGADO))
				if nomes.is_empty():
					v.add_child(CowTema.explica("Ainda não há conversas: crie uma na aba Conversas."))
				else:
					hd.add_child(oc2)
			"caixinha":
				_texto(hd, o, "nome", "nome da caixinha de cálculo", "Caixinha")
				v.add_child(CowTema.explica("A caixinha recebe o jogador na entrada \"entidade\" e devolve sim ou não."))
			"manual":
				v.add_child(CowTema.explica("Nas regras: caixinha \"Cumprir objetivo\" com o número %d." % (i + 1)))
	var ba := CowTema.botao("+ Objetivo" if not falha else "+ Condição de falha", "")
	ba.pressed.connect(func() -> void:
		var o2 := CowMissao.objetivo("propriedade" if falha else "contagem")
		if falha:
			o2["comparacao"] = "≤"
			o2["valor"] = 0.0
			o2["propriedade"] = "vida"
		lista.append(o2)
		montar()
		mudou.emit())
	_centro.add_child(ba)


func _texto(pai: Control, d: Dictionary, chave: String, dica: String, rotulo: String) -> void:
	pai.add_child(CowTema.rotulo(rotulo, 13, CowTema.APAGADO))
	var le := LineEdit.new()
	le.text = CowTipos.texto(d.get(chave, ""))
	le.placeholder_text = dica
	le.custom_minimum_size.x = 150
	le.text_changed.connect(func(x: String) -> void:
		d[chave] = x.strip_edges()
		mudou.emit())
	pai.add_child(le)


func _num(pai: Control, d: Dictionary, chave: String, rotulo: String, minimo: float) -> void:
	if rotulo != "":
		pai.add_child(CowTema.rotulo(rotulo, 13, CowTema.APAGADO))
	var sp := SpinBox.new()
	sp.min_value = minimo
	sp.max_value = 1000000
	sp.allow_lesser = minimo < 0.0
	sp.step = 0.5
	sp.value = float(d.get(chave, 1.0))
	sp.value_changed.connect(func(x: float) -> void:
		d[chave] = x
		_montar_previa()
		mudou.emit())
	pai.add_child(sp)


## À direita: como o jogador vê (no começo, com nada feito).
func _montar_previa() -> void:
	for x in _previa.get_children():
		x.queue_free()
	_previa.add_child(CowTema.titulo("Como o jogador vê"))
	var m := _m()
	if m.is_empty():
		return
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(Color(0.05, 0.06, 0.05, 0.92), Color(0.95, 0.72, 0.29, 0.8), 6, 14))
	_previa.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	v.add_child(CowTema.rotulo(str(m.get("nome", "")), 18, CowTema.AMBAR))
	if str(m.get("descricao", "")) != "":
		var d := CowTema.explica(str(m["descricao"]))
		v.add_child(d)
	var objs: Array = m.get("objetivos", [])
	for i in objs.size():
		var o: Dictionary = objs[i]
		var t := str(o.get("texto", "")) if str(o.get("texto", "")) != "" else "(objetivo sem texto)"
		if float(o.get("quantos", 1.0)) > 1.0 and str(o.get("tipo", "")) in ["contagem", "evento"]:
			t += " (0/%d)" % int(o["quantos"])
		if bool(o.get("opcional", false)):
			t += " (opcional)"
		var apagado := bool(m.get("em_ordem", true)) and i > 0
		v.add_child(CowTema.rotulo("•  " + t, 15, CowTema.APAGADO if apagado else CowTema.TEXTO))
	if bool(m.get("em_ordem", true)) and objs.size() > 1:
		_previa.add_child(CowTema.explica("Em ordem: no jogo só aparece até o objetivo de agora (os apagados aqui vêm depois)."))
	_previa.add_child(CowTema.explica("Numa tela, um texto com {missão} e {objetivo} mostra a missão de agora; {objetivos} mostra a lista. A caixinha \"Quando uma missão...\" dá a recompensa (somar ouro, abrir uma porta)."))
