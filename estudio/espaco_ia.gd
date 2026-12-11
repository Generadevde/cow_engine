class_name CowEspacoIA
extends HBoxContainer
## Espaço IA: as mentes do projeto. Cada mente tem necessidades, personalidade, emoções, percepção e
## comportamentos com considerações (o que pesa na decisão). O laboratório à direita deixa mexer nos
## valores e ver na hora qual comportamento ganha e por quê. No jogo, F3 mostra o que cada um pensa.

signal mudou

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var projeto: CowProjeto
var mente_id := ""
var _lista: VBoxContainer
var _centro: VBoxContainer
var _lab: VBoxContainer
var _barras: Control
var _explica_lab: Label
var _valores := {}  ## chave da consideração -> valor no laboratório


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 230
	var se := ScrollContainer.new()
	se.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esq.add_child(se)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	se.add_child(_lista)
	add_child(esq)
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
	dir.custom_minimum_size.x = 380
	var sd := ScrollContainer.new()
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dir.add_child(sd)
	_lab = VBoxContainer.new()
	_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sd.add_child(_lab)
	add_child(dir)
	area = CowArea.montar(self, "IA", esq, meio, dir, null, "", {"titulo_dir": "Testar a mente", "dir": 360.0})


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	if not projeto.mentes.has(mente_id):
		mente_id = ""
		for k: String in projeto.mentes:
			mente_id = k
			break
	montar()


func _mente() -> Dictionary:
	return projeto.mentes.get(mente_id, {}) if projeto else {}


func escolher(id: String) -> void:
	mente_id = id
	_valores.clear()
	montar()


func elemento_atual() -> String:
	return str(projeto.mentes[mente_id].get("nome", mente_id)) if projeto and projeto.mentes.has(mente_id) else ""


func nova_mente() -> String:
	var nome := "Mente"
	var n := 2
	while projeto.mentes.values().any(func(m: Dictionary) -> bool: return m.get("nome") == nome):
		nome = "Mente %d" % n
		n += 1
	var id := CowProjeto.id_de(nome, projeto.mentes)
	projeto.mentes[id] = CowMente.nova(id, nome)
	escolher(id)
	mudou.emit()
	return id


func _mexeu() -> void:
	mudou.emit()
	_atualizar_lab()


func montar() -> void:
	_montar_lista()
	_montar_centro()
	_montar_lab()


# --- lista e quem usa ------------------------------------------------------------------------

func _montar_lista() -> void:
	for x in _lista.get_children():
		x.queue_free()
	_lista.add_child(CowTema.titulo("Mentes"))
	for k: String in projeto.mentes:
		var b := CowTema.botao(str(projeto.mentes[k].get("nome", k)), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = k == mente_id
		b.pressed.connect(func() -> void: escolher(k))
		_lista.add_child(b)
	var bn := CowTema.botao("+ Mente nova", "Uma mente diz o que a entidade precisa, sente, percebe e como decide")
	bn.pressed.connect(func() -> void: nova_mente())
	_lista.add_child(bn)
	var m := _mente()
	if m.is_empty():
		return
	var ba := CowTema.botao("Apagar mente", "")
	ba.pressed.connect(func() -> void:
		projeto.mentes.erase(mente_id)
		for md: Dictionary in projeto.modelos.values():
			if str(md.get("mente", "")) == mente_id:
				md.erase("mente")
		mente_id = ""
		usar_projeto(projeto)
		mudou.emit())
	_lista.add_child(ba)
	_lista.add_child(HSeparator.new())
	_lista.add_child(CowTema.rotulo("Quem tem esta mente", 13, CowTema.APAGADO))
	for k: String in projeto.modelos:
		if k == CowProjeto.MUNDO:
			continue
		var md: Dictionary = projeto.modelos[k]
		var cb := CheckBox.new()
		cb.text = str(md.get("nome", k))
		cb.button_pressed = str(md.get("mente", "")) == mente_id
		var herdada: bool = str(md.get("mente", "")) == "" and projeto.mente_de(k).get("id", "") == mente_id
		if herdada:
			cb.text += "  (herdada)"
		cb.tooltip_text = "Marcado: as entidades deste modelo (e de quem herda dele) pensam com esta mente."
		cb.toggled.connect(func(on: bool) -> void:
			if on:
				md["mente"] = mente_id
			elif str(md.get("mente", "")) == mente_id:
				md.erase("mente")
			mudou.emit())
		_lista.add_child(cb)
	_lista.add_child(CowTema.explica("\nCada comportamento vira um estado. Na Lógica, \"Ao entrar no estado\" com o nome dele diz o que fazer (andar até a comida, fugir, dormir)."))


# --- a mente ---------------------------------------------------------------------------------

func _montar_centro() -> void:
	for x in _centro.get_children():
		x.queue_free()
	var m := _mente()
	if m.is_empty():
		_centro.add_child(CowTema.titulo("Inteligência artificial"))
		_centro.add_child(CowTema.explica("Crie uma mente (à esquerda) e dê ela a um modelo. A mente faz a entidade escolher sozinha o que fazer: cada comportamento ganha uma nota pelo que pesa nele (fome, perigo por perto, hora do dia, amizade...), e o de nota maior vira o estado dela. As regras dizem o que cada estado faz. Nenhuma mente vem pronta: você inventa as necessidades, os traços, as emoções e os comportamentos."))
		return
	# geral
	var hn := HBoxContainer.new()
	_centro.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 14))
	var ln := LineEdit.new()
	ln.text = str(m["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			m["nome"] = x.strip_edges()
			mudou.emit())
	ln.focus_exited.connect(_montar_lista)
	hn.add_child(ln)
	var hg := HBoxContainer.new()
	_centro.add_child(hg)
	_campo(hg, m, "pensar", "Pensa a cada (s)", 0.05, 60.0, 0.05, "De quanto em quanto tempo ela decide de novo (mais tempo = mais leve com muitas entidades)")
	_campo(hg, m, "inercia", "Teimosia", 0.0, 3.0, 0.05, "Vantagem de quem já está fazendo: 0,2 = o atual vale 20% a mais (evita trocar toda hora)")
	_campo(hg, m, "acaso", "Sorte", 0.0, 1.0, 0.05, "Quanto a sorte mexe nas notas (0 = sempre a mesma escolha)")

	_secao("Necessidades", "Sobem (ou descem) sozinhas com as horas do jogo: fome, sono, sede, tédio, vontade de rezar...", m, "necessidades",
		[["inicio", "começa", -1000.0, 1000.0], ["por_hora", "por hora", -1000.0, 1000.0], ["min", "mín", -1000.0, 1000.0], ["max", "máx", -1000.0, 1000.0]],
		func(n: String) -> Dictionary: return CowMente.necessidade(n), "fome")
	_secao("Personalidade", "Traços sorteados quando a entidade nasce, entre \"de\" e \"até\": coragem, preguiça, ganância... (o escrito na entidade vale mais).", m, "tracos",
		[["de", "de", -1000.0, 1000.0], ["ate", "até", -1000.0, 1000.0]],
		func(n: String) -> Dictionary: return CowMente.traco(n), "coragem")
	_secao("Emoções", "Sobem pelas regras (\"Somar\") e voltam sozinhas ao repouso: medo, raiva, alegria...", m, "emocoes",
		[["repouso", "repouso", -1000.0, 1000.0], ["volta_por_hora", "volta por hora", 0.0, 10000.0]],
		func(n: String) -> Dictionary: return CowMente.emocao(n), "medo")
	_percepcao(m)
	_comportamentos(m)


func _campo(pai: Control, d: Dictionary, chave: String, nome: String, de: float, ate: float, passo: float, dica := "", estrutural := false) -> SpinBox:
	var r := CowTema.rotulo(nome, 13, CowTema.APAGADO)
	r.tooltip_text = dica
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	pai.add_child(r)
	var sp := SpinBox.new()
	sp.min_value = de
	sp.max_value = ate
	sp.step = passo
	sp.allow_greater = true
	sp.allow_lesser = true
	sp.value = float(d.get(chave, 0.0))
	sp.custom_minimum_size.x = 82
	sp.tooltip_text = dica
	sp.value_changed.connect(func(x: float) -> void:
		d[chave] = x
		if estrutural:
			_montar_lab()
		_mexeu())
	pai.add_child(sp)
	return sp


## Uma lista de propriedades da mente (necessidades, traços, emoções): nome e números por linha.
func _secao(titulo: String, explica: String, m: Dictionary, campo: String, nums: Array, novo: Callable, nome_padrao: String) -> void:
	var dl: Array = CowTema.dobravel("%s (%d)" % [titulo, (m.get(campo, []) as Array).size()], true)
	_centro.add_child(dl[0])
	var cx: VBoxContainer = dl[1]
	cx.add_child(CowTema.explica(explica))
	var lista: Array = m.get(campo, [])
	m[campo] = lista
	for i in lista.size():
		var it: Dictionary = lista[i]
		var h := HBoxContainer.new()
		cx.add_child(h)
		var le := LineEdit.new()
		le.text = str(it["nome"])
		le.custom_minimum_size.x = 130
		le.text_changed.connect(func(x: String) -> void:
			it["nome"] = x.strip_edges()
			mudou.emit())
		le.focus_exited.connect(_montar_lab)
		h.add_child(le)
		for nm: Array in nums:
			_campo(h, it, nm[0], nm[1], nm[2], nm[3], 0.5, "", true)
		var bx := CowTema.botao("✕", "Tirar")
		bx.pressed.connect(func() -> void:
			lista.remove_at(i)
			_montar_centro()
			_montar_lab()
			mudou.emit())
		h.add_child(bx)
	var ba := CowTema.botao("+ " + str({"Necessidades": "Necessidade", "Personalidade": "Traço", "Emoções": "Emoção"}.get(titulo, titulo)), "")
	ba.pressed.connect(func() -> void:
		var nome := nome_padrao
		var k := 2
		var usados := CowMente.propriedades(m)
		while usados.has(nome):
			nome = "%s%d" % [nome_padrao, k]
			k += 1
		lista.append(novo.call(nome))
		_montar_centro()
		_montar_lab()
		mudou.emit())
	cx.add_child(ba)


func _percepcao(m: Dictionary) -> void:
	var pc: Dictionary = m.get("percepcao", {})
	m["percepcao"] = pc
	var dl: Array = CowTema.dobravel("Percepção", true)
	_centro.add_child(dl[0])
	var cx: VBoxContainer = dl[1]
	cx.add_child(CowTema.explica("O que ela percebe dispara \"Ao perceber alguém\" e \"Ao perder de vista\". Vê na frente (no ângulo, até a distância); ouve perto, de qualquer lado."))
	var h := HBoxContainer.new()
	cx.add_child(h)
	_campo(h, pc, "ver", "Vê até (m)", 0.0, 500.0, 0.5)
	_campo(h, pc, "angulo", "Ângulo", 0.0, 360.0, 5.0, "Graus na frente dela (360 = vê em volta toda)")
	_campo(h, pc, "ouvir", "Ouve até (m)", 0.0, 500.0, 0.5)
	var cb := CheckBox.new()
	cb.text = "Paredes tapam"
	cb.button_pressed = bool(pc.get("paredes", true))
	cb.toggled.connect(func(on: bool) -> void:
		pc["paredes"] = on
		mudou.emit())
	h.add_child(cb)
	cx.add_child(CowTema.rotulo("Percebe só estes modelos (nenhum marcado: quem tem mente e o jogador)", 13, CowTema.APAGADO))
	var fl := HFlowContainer.new()
	cx.add_child(fl)
	var lista: Array = pc.get("percebe", [])
	pc["percebe"] = lista
	for k: String in projeto.modelos:
		if k == CowProjeto.MUNDO:
			continue
		var c2 := CheckBox.new()
		c2.text = str(projeto.modelos[k].get("nome", k))
		c2.button_pressed = lista.has(k)
		c2.toggled.connect(func(on: bool) -> void:
			if on and not lista.has(k):
				lista.append(k)
			elif not on:
				lista.erase(k)
			mudou.emit())
		fl.add_child(c2)


func _comportamentos(m: Dictionary) -> void:
	_centro.add_child(CowTema.titulo("Comportamentos"))
	_centro.add_child(CowTema.explica("Cada comportamento tem considerações: uma medida (uma propriedade, a distância até algo, a hora...) que a curva leva para uma nota de 0 a 1. A nota do comportamento é a de todas juntas (multiplicadas) vezes o peso. Sem considerações, vale só o peso (bom para \"à toa\")."))
	var lista: Array = m.get("comportamentos", [])
	m["comportamentos"] = lista
	for i in lista.size():
		_comportamento(lista, i)
	var ba := CowTema.botao("+ Comportamento", "")
	ba.pressed.connect(func() -> void:
		var nome := "comportamento"
		var k := 2
		while CowMente.nomes_comportamentos(m).has(nome):
			nome = "comportamento %d" % k
			k += 1
		lista.append(CowMente.comportamento(nome))
		_montar_centro()
		_montar_lab()
		mudou.emit())
	_centro.add_child(ba)


func _comportamento(lista: Array, i: int) -> void:
	var b: Dictionary = lista[i]
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 10, 10))
	_centro.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var le := LineEdit.new()
	le.text = str(b["nome"])
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.tooltip_text = "O nome vira o estado da entidade quando este comportamento ganha"
	le.text_changed.connect(func(x: String) -> void:
		b["nome"] = x.strip_edges()
		_mexeu())
	h.add_child(le)
	_campo(h, b, "peso", "Peso", 0.0, 100.0, 0.05, "A nota vai vezes o peso: o que é mais importante ganha mais fácil")
	var cl := CheckBox.new()
	cl.text = "Ligado"
	cl.button_pressed = bool(b.get("ligado", true))
	cl.toggled.connect(func(on: bool) -> void:
		b["ligado"] = on
		_mexeu())
	h.add_child(cl)
	var bx := CowTema.botao("✕", "Apagar comportamento")
	bx.pressed.connect(func() -> void:
		lista.remove_at(i)
		_montar_centro()
		_montar_lab()
		mudou.emit())
	h.add_child(bx)
	var cs: Array = b.get("consideracoes", [])
	b["consideracoes"] = cs
	for j in cs.size():
		_consideracao(v, cs, j)
	var hc := HBoxContainer.new()
	v.add_child(hc)
	var oe := OptionButton.new()
	for en: String in CowMente.ENTRADAS:
		oe.add_item(CowMente.NOME_ENTRADA[en])
	hc.add_child(oe)
	var bc := CowTema.botao("+ Consideração", "Mais uma coisa que pesa na decisão")
	bc.pressed.connect(func() -> void:
		cs.append(CowMente.consideracao(CowMente.ENTRADAS[oe.selected]))
		_montar_centro()
		_montar_lab()
		mudou.emit())
	hc.add_child(bc)


func _consideracao(pai: VBoxContainer, cs: Array, j: int) -> void:
	var c: Dictionary = cs[j]
	var h := HFlowContainer.new()
	pai.add_child(h)
	var en := str(c.get("entrada", ""))
	h.add_child(CowTema.rotulo("•  " + CowMente.NOME_ENTRADA.get(en, en), 13))
	match en:
		"propriedade":
			_texto(h, c, "prop", "propriedade", _props())
		"distancia", "quantos", "percebidos", "relacao":
			_texto(h, c, "modelo", "modelo", projeto.modelos.keys().filter(func(k: String) -> bool: return k != CowProjeto.MUNDO).map(func(k: String) -> String: return str(projeto.modelos[k]["nome"])))
			if en == "quantos" or en == "relacao":
				_campo(h, c, "raio", "até (m)", 0.0, 500.0, 0.5, "", true)
			if en == "relacao":
				_texto(h, c, "tipo", "tipo", ["amizade", "medo", "respeito"])
		"lembranca":
			_texto(h, c, "assunto", "assunto", [])
			_opcoes(h, c, "medida", ["há quanto tempo", "valor", "tem"])
		"caixinha":
			_texto(h, c, "caixinha", "caixinha", projeto.caixinhas.values().map(func(g: CowGrafo) -> String: return g.nome))
	var cv := str(c.get("curva", "sobe"))
	_campo(h, c, "de", "de", -100000.0, 100000.0, 0.5, "O valor que vira o começo da curva", true)
	_campo(h, c, "ate", "até", -100000.0, 100000.0, 0.5, "O valor que vira o fim da curva", true)
	var oc := OptionButton.new()
	for k: String in CowMente.CURVAS:
		oc.add_item(CowMente.NOME_CURVA[k])
	oc.select(maxi(CowMente.CURVAS.find(cv), 0))
	var desenho := Control.new()
	desenho.custom_minimum_size = Vector2(64, 30)
	desenho.draw.connect(func() -> void: _desenhar_curva(desenho, c))
	oc.item_selected.connect(func(x: int) -> void:
		c["curva"] = CowMente.CURVAS[x]
		desenho.queue_redraw()
		_mexeu())
	h.add_child(oc)
	h.add_child(desenho)
	var bx := CowTema.botao("✕", "Tirar consideração")
	bx.pressed.connect(func() -> void:
		cs.remove_at(j)
		_montar_centro()
		_montar_lab()
		mudou.emit())
	h.add_child(bx)


func _desenhar_curva(ctl: Control, c: Dictionary) -> void:
	var w := ctl.size.x
	var hh := ctl.size.y
	ctl.draw_rect(Rect2(Vector2.ZERO, ctl.size), CowTema.FUNDO)
	var pts := PackedVector2Array()
	var de := float(c.get("de", 0.0))
	var ate := float(c.get("ate", 1.0))
	var dentro := str(c.get("curva", "")) in ["dentro", "fora"]
	var lo := minf(de, ate)
	var hi := maxf(de, ate)
	if dentro:  # mostra um pouco de fora dos dois lados (a hora, o dia inteiro)
		if str(c.get("entrada", "")) == "hora":
			lo = 0.0
			hi = 24.0
		else:
			var sp := maxf(hi - lo, 0.01)
			lo -= sp * 0.5
			hi += sp * 0.5
	for i in 33:
		var u := i / 32.0
		var y := CowMente.nota(c, lerpf(de, ate, u)) if not dentro else CowMente.nota(c, lerpf(lo, hi, u))
		pts.append(Vector2(2 + u * (w - 4), hh - 3 - y * (hh - 6)))
	ctl.draw_polyline(pts, CowTema.AMBAR, 1.5)


func _props() -> Array:
	var r: Array = CowMente.propriedades(_mente())
	for k: String in projeto.modelos:
		for pr: Dictionary in projeto.modelos[k].get("propriedades", []):
			if not r.has(pr["nome"]):
				r.append(pr["nome"])
	return r


## Um texto com sugestões (ainda dá para escrever outro).
func _texto(pai: Control, d: Dictionary, chave: String, dica: String, sugestoes: Array) -> void:
	var le := LineEdit.new()
	le.text = str(d.get(chave, ""))
	le.placeholder_text = dica
	le.custom_minimum_size.x = 120
	le.text_changed.connect(func(x: String) -> void:
		d[chave] = x.strip_edges()
		mudou.emit())
	le.focus_exited.connect(_montar_lab)
	pai.add_child(le)
	if sugestoes.is_empty():
		return
	var mb := MenuButton.new()
	mb.text = "▾"
	mb.tooltip_text = "Escolher da lista"
	for s: String in sugestoes:
		mb.get_popup().add_item(s)
	mb.get_popup().index_pressed.connect(func(i: int) -> void:
		le.text = sugestoes[i]
		d[chave] = sugestoes[i]
		_montar_lab()
		mudou.emit())
	pai.add_child(mb)


func _opcoes(pai: Control, d: Dictionary, chave: String, ops: Array) -> void:
	var o := OptionButton.new()
	for x: String in ops:
		o.add_item(x)
	o.select(maxi(ops.find(str(d.get(chave, ops[0]))), 0))
	o.item_selected.connect(func(i: int) -> void:
		d[chave] = ops[i]
		_montar_lab()
		mudou.emit())
	pai.add_child(o)


# --- laboratório -------------------------------------------------------------------------------

## As medidas diferentes que as considerações usam: chave -> {"nome", "de", "ate", "valor"}.
func _entradas(m: Dictionary) -> Dictionary:
	var r := {}
	for b: Dictionary in m.get("comportamentos", []):
		for c: Dictionary in b.get("consideracoes", []):
			var k := CowMente.chave(c)
			var de := float(c.get("de", 0.0))
			var ate := float(c.get("ate", 1.0))
			if not r.has(k):
				r[k] = {"nome": _nome_entrada(c), "de": minf(de, ate), "ate": maxf(de, ate)}
			else:
				r[k]["de"] = minf(r[k]["de"], minf(de, ate))
				r[k]["ate"] = maxf(r[k]["ate"], maxf(de, ate))
			match str(c.get("entrada", "")):
				"hora":
					r[k]["de"] = 0.0
					r[k]["ate"] = 24.0
				"acaso":
					r[k]["de"] = 0.0
					r[k]["ate"] = 1.0
	for k: String in r:
		var x: Dictionary = r[k]
		var folga := (float(x["ate"]) - float(x["de"])) * 0.25
		if not k.begins_with("hora") and not k.begins_with("acaso"):
			var de0 := float(x["de"])
			x["de"] = floorf(de0 - folga) if de0 < 0.0 else maxf(floorf(de0 - folga), 0.0)  # contagens e distâncias não ficam negativas
			x["ate"] = ceilf(float(x["ate"]) + folga)
		if not _valores.has(k):
			_valores[k] = _comeco(m, k, (float(x["de"]) + float(x["ate"])) * 0.5)
	return r


func _comeco(m: Dictionary, k: String, meio: float) -> float:
	if k.begins_with("propriedade:"):
		var nm := k.trim_prefix("propriedade:")
		for x: Dictionary in m.get("necessidades", []):
			if x["nome"] == nm:
				return float(x.get("inicio", 0.0))
		for x: Dictionary in m.get("emocoes", []):
			if x["nome"] == nm:
				return float(x.get("repouso", 0.0))
		for x: Dictionary in m.get("tracos", []):
			if x["nome"] == nm:
				return (float(x.get("de", 0.0)) + float(x.get("ate", 0.0))) * 0.5
	return meio


func _nome_entrada(c: Dictionary) -> String:
	match str(c.get("entrada", "")):
		"propriedade":
			return str(c.get("prop", "?"))
		"distancia":
			return "distância até %s (m)" % c.get("modelo", "?")
		"quantos":
			return "quantos %s a até %s m" % [c.get("modelo", "?"), snappedf(float(c.get("raio", 10.0)), 0.1)]
		"percebidos":
			return "quantos %s percebe" % c.get("modelo", "?")
		"hora":
			return "hora do dia"
		"relacao":
			return "%s com %s" % [c.get("tipo", "?"), c.get("modelo", "?")]
		"lembranca":
			return "lembrança \"%s\" (%s)" % [c.get("assunto", "?"), c.get("medida", "")]
		"tempo_nele":
			return "segundos no comportamento"
		"caixinha":
			return "caixinha %s" % c.get("caixinha", "?")
		"acaso":
			return "sorte"
	return "?"


func _montar_lab() -> void:
	for x in _lab.get_children():
		x.queue_free()
	_lab.add_child(CowTema.titulo("Laboratório da mente"))
	var m := _mente()
	if m.is_empty():
		return
	_lab.add_child(CowTema.explica("Mexa nos valores como se fosse uma situação do jogo e veja quem ganha. No jogo, F3 mostra em cima de cada um o que ele está fazendo e as notas."))
	var ents := _entradas(m)
	for k: String in ents:
		var x: Dictionary = ents[k]
		var h := HBoxContainer.new()
		_lab.add_child(h)
		var r := CowTema.rotulo(str(x["nome"]), 13, CowTema.APAGADO)
		r.custom_minimum_size.x = 150
		r.clip_text = true
		r.tooltip_text = str(x["nome"])
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(r)
		var sl := HSlider.new()
		sl.min_value = float(x["de"])
		sl.max_value = maxf(float(x["ate"]), float(x["de"]) + 0.01)
		sl.step = 0.01 if float(x["ate"]) - float(x["de"]) <= 2.0 else 0.1
		sl.value = float(_valores[k])
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sl)
		var lv := CowTema.rotulo(str(snappedf(sl.value, 0.1)), 13)
		lv.custom_minimum_size.x = 48
		h.add_child(lv)
		sl.value_changed.connect(func(v: float) -> void:
			_valores[k] = v
			lv.text = str(snappedf(v, 0.1))
			_atualizar_lab())
	if ents.is_empty():
		_lab.add_child(CowTema.explica("Nenhuma consideração ainda: os comportamentos valem só o peso."))
	_lab.add_child(HSeparator.new())
	_barras = Control.new()
	_barras.custom_minimum_size.y = 40
	_barras.draw.connect(_desenhar_barras)
	_lab.add_child(_barras)
	_explica_lab = CowTema.explica("")
	_lab.add_child(_explica_lab)
	_atualizar_lab()


func _pontos() -> Dictionary:
	var m := _mente()
	return CowMente.pontuar(m, func(c: Dictionary, _nome: String) -> float: return float(_valores.get(CowMente.chave(c), 0.0)))


func _atualizar_lab() -> void:
	if _barras == null or not is_instance_valid(_barras):
		return
	var pts := _pontos()
	_barras.custom_minimum_size.y = maxf(pts.size() * 30.0 + 6.0, 30.0)
	_barras.queue_redraw()
	var esc := CowMente.escolher(pts)
	if esc == "":
		_explica_lab.text = "Nenhum comportamento ganhou nota acima de 0: ela continua no que estava fazendo."
		return
	# por que ganhou: a consideração que mais pesou (a nota mais alta dentro dele)
	var por := ""
	for b: Dictionary in _mente().get("comportamentos", []):
		if b.get("nome") != esc:
			continue
		var melhor := -1.0
		for c: Dictionary in b.get("consideracoes", []):
			var nt := CowMente.nota(c, float(_valores.get(CowMente.chave(c), 0.0)))
			if nt > melhor:
				melhor = nt
				por = _nome_entrada(c)
	_explica_lab.text = "Ela decide: %s%s.\nNo jogo vira o estado \"%s\"." % [esc, (" (pesou mais: %s)" % por) if por != "" else " (só o peso)", esc]


func _desenhar_barras() -> void:
	var pts := _pontos()
	var esc := CowMente.escolher(pts)
	var fonte := get_theme_default_font()
	var maior := 1.0
	for v: float in pts.values():
		maior = maxf(maior, v)
	var y := 4.0
	var w := _barras.size.x
	for k: String in pts:
		var v := float(pts[k])
		_barras.draw_string(fonte, Vector2(0, y + 17), k, HORIZONTAL_ALIGNMENT_LEFT, 120, 13, CowTema.TEXTO if k == esc else CowTema.APAGADO)
		var x0 := 126.0
		var larg := w - x0 - 52
		_barras.draw_rect(Rect2(x0, y + 4, larg, 18), CowTema.FUNDO)
		_barras.draw_rect(Rect2(x0, y + 4, larg * clampf(v / maior, 0.0, 1.0), 18), CowTema.AMBAR if k == esc else Color(CowTema.AZUL, 0.55))
		_barras.draw_string(fonte, Vector2(w - 48, y + 17), str(snappedf(v, 0.01)), HORIZONTAL_ALIGNMENT_RIGHT, 46, 13, CowTema.TEXTO)
		y += 30.0
