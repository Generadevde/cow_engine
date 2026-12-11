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
var _nos_esc := {}  ## dono da árvore (prefixo) -> id do nó escolhido
var _estado_esc := ""  ## o estado escolhido no desenho ("*" = Qualquer estado)
var _lab_estado := ""  ## no laboratório: o estado em que ela está agora
var _quadros: Array = []  ## os desenhos de árvore abertos (o laboratório pinta o que rodou)
var _q_estados: CowQuadroEstados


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
	_quadros.clear()
	_q_estados = null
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
	var hj := HBoxContainer.new()
	_centro.add_child(hj)
	hj.add_child(CowTema.rotulo("Como decide", 14))
	var oj := OptionButton.new()
	for j: Array in CowDecisao.JEITOS:
		oj.add_item(str(j[1]))
	var jeito := str(m.get("decisao", "pontuacao"))
	oj.select(maxi(CowDecisao.JEITOS.map(func(j: Array) -> String: return str(j[0])).find(jeito), 0))
	oj.tooltip_text = "Pontuação: o comportamento de nota maior. Árvore: prioridades e sequências. Estados: cada estado com transições. Plano: objetivos e ações (ela acha o caminho). Dá para juntar: um estado pode ter uma árvore, um plano ou a pontuação dentro; uma árvore pode ter nós \"Por nota\" e \"Seguir o plano\"."
	oj.item_selected.connect(func(i: int) -> void:
		m["decisao"] = str(CowDecisao.JEITOS[i][0])
		_valores.clear()
		montar()
		mudou.emit())
	hj.add_child(oj)

	if jeito != "pontuacao":
		_decisao_ui(m, jeito)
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
	_memoria(m)
	if jeito == "pontuacao":
		_decisao_ui(m, jeito)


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
	var h2 := HBoxContainer.new()
	cx.add_child(h2)
	var cr := CheckBox.new()
	cr.text = "Pensa já ao perceber alguém"
	cr.tooltip_text = "Não espera a vez de pensar quando alguém novo aparece (dá para pensar devagar, mais leve, e ainda reagir rápido)"
	cr.button_pressed = bool(pc.get("reagir", true))
	cr.toggled.connect(func(on: bool) -> void:
		pc["reagir"] = on
		mudou.emit())
	h2.add_child(cr)
	var cl := CheckBox.new()
	cl.text = "Lembra onde viu"
	cl.tooltip_text = "Guarda a lembrança \"viu <modelo>\" com o lugar e a hora (o lugar daquela hora: ele pode ter saído de lá). Use em condições \"lembrança\" e para andar até lá."
	cl.button_pressed = bool(pc.get("lembrar", false))
	cl.toggled.connect(func(on: bool) -> void:
		pc["lembrar"] = on
		mudou.emit())
	h2.add_child(cl)
	_campo(h2, pc, "lembrar_por", "por (s)", 0.0, 100000.0, 1.0, "Quanto tempo a lembrança de onde viu dura (0 = para sempre)")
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
	var de_teste := {}  # medidas que só os testes usam: começam "desligadas" (0, longe, sinal antigo)
	var todas: Array = []
	for b: Dictionary in m.get("comportamentos", []):
		todas.append_array(b.get("consideracoes", []))
	if str(m.get("decisao", "pontuacao")) != "pontuacao":
		todas.append_array(CowDecisao.testes_da_mente(m))
	for c: Dictionary in todas:
		var k := CowMente.chave(c)
		if c.has("valor") and not r.has(k):
			de_teste[k] = str(c.get("entrada", ""))
		var de := float(c.get("de", 0.0))
		var ate := float(c.get("ate", 1.0))
		if not r.has(k):
			r[k] = {"nome": _nome_entrada(c), "de": minf(de, ate), "ate": maxf(de, ate)}
		else:
			r[k]["de"] = minf(r[k]["de"], minf(de, ate))
			r[k]["ate"] = maxf(r[k]["ate"], maxf(de, ate))
		if c.has("valor"):
			var vv := float(c["valor"])
			r[k]["de"] = minf(float(r[k]["de"]), minf(vv, 0.0))
			r[k]["ate"] = maxf(float(r[k]["ate"]), vv * 1.5 if vv > 0.0 else vv + 1.0)
		match str(c.get("entrada", "")):
			"hora":
				r[k]["de"] = 0.0
				r[k]["ate"] = 24.0
			"acaso", "ordem", "fim":
				r[k]["de"] = 0.0
				r[k]["ate"] = 1.0
	for k: String in r:
		var x: Dictionary = r[k]
		var folga := (float(x["ate"]) - float(x["de"])) * 0.25
		if not k.begins_with("hora") and not k.begins_with("acaso") and not k.begins_with("ordem") and not k.begins_with("fim"):
			var de0 := float(x["de"])
			x["de"] = floorf(de0 - folga) if de0 < 0.0 else maxf(floorf(de0 - folga), 0.0)  # contagens e distâncias não ficam negativas
			x["ate"] = ceilf(float(x["ate"]) + folga)
		if not _valores.has(k):
			if de_teste.has(k) and not CowMente.propriedades(m).has(k.trim_prefix("propriedade:")):
				_valores[k] = float(x["ate"]) if str(de_teste[k]) in ["distancia", "sinal"] else (8.0 if str(de_teste[k]) == "hora" else 0.0)
			else:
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
		"sinal":
			return "sinal \"%s\" há (s)" % c.get("assunto", "?")
		"ordem":
			return "ordem é \"%s\" (1 = sim)" % c.get("assunto", "?")
		"fim":
			return "ação terminou (1 = sim)"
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
	if str(m.get("decisao", "")) == "estados":
		var lista_e: Array = (m.get("estados", {}) as Dictionary).get("lista", [])
		if not lista_e.is_empty():
			var he := HBoxContainer.new()
			_lab.add_child(he)
			he.add_child(CowTema.rotulo("Está em", 13, CowTema.APAGADO))
			var oe := OptionButton.new()
			for s: Dictionary in lista_e:
				oe.add_item(str(s.get("nome", "")))
			if _lab_estado == "" or CowDecisao.estado_por_nome(m["estados"], _lab_estado).is_empty():
				_lab_estado = str(lista_e[0].get("nome", ""))
			oe.select(maxi(lista_e.map(func(s: Dictionary) -> String: return str(s.get("nome", ""))).find(_lab_estado), 0))
			oe.item_selected.connect(func(i: int) -> void:
				_lab_estado = str(lista_e[i].get("nome", ""))
				_atualizar_lab())
			he.add_child(oe)
	_lab.add_child(HSeparator.new())
	_barras = Control.new()
	_barras.custom_minimum_size.y = 40
	var este := _barras
	_barras.draw.connect(func() -> void: _desenhar_barras(este))
	_lab.add_child(_barras)
	_explica_lab = Label.new()  # a resposta do laboratório: sempre inteira
	_explica_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_explica_lab.add_theme_font_size_override("font_size", 14)
	_explica_lab.custom_minimum_size.x = 200
	_lab.add_child(_explica_lab)
	_atualizar_lab()


func _pontos() -> Dictionary:
	var m := _mente()
	if str(m.get("decisao", "pontuacao")) != "pontuacao":
		return _previa().get("pts", {})
	return CowMente.pontuar(m, func(c: Dictionary, _nome: String) -> float: return float(_valores.get(CowMente.chave(c), 0.0)))


func _previa() -> Dictionary:
	return CowDecisao.previa(_mente(), projeto.mentes, func(t: Dictionary) -> float: return float(_valores.get(CowMente.chave(t), 0.0)), _lab_estado)


func _atualizar_lab() -> void:
	if _barras == null or not is_instance_valid(_barras):
		return
	var m := _mente()
	var jeito := str(m.get("decisao", "pontuacao"))
	if jeito != "pontuacao":
		var pv := _previa()
		for q: CowQuadroArvore in _quadros:
			if is_instance_valid(q):
				q.vis = pv["vis"]
				q.queue_redraw()
		if _q_estados and is_instance_valid(_q_estados):
			_q_estados.atual = str(pv["fsm"])
			_q_estados.queue_redraw()
		var pts2: Dictionary = pv["pts"]
		_barras.custom_minimum_size.y = maxf(pts2.size() * 30.0 + 6.0, 4.0)
		_barras.queue_redraw()
		var txt := ""
		match jeito:
			"arvore":
				txt = "Ela faria: %s." % str(pv["acao"]) if str(pv["acao"]) != "" else "Nenhuma ação: a árvore toda falhou (ela fica no que estava fazendo)."
			"estados":
				txt = "Estado: %s%s." % [str(pv["fsm"]), (" (veio de %s)" % _lab_estado) if str(pv["fsm"]) != _lab_estado else " (fica)"]
				if str(pv["acao"]) != "":
					txt += "\nFaz: %s." % str(pv["acao"])
			"plano":
				var gp: Dictionary = pv["gp"]
				var acoes: Array = (m.get("plano", {}) as Dictionary).get("acoes", [])
				if gp.is_empty():
					txt = "Nenhum objetivo a cumprir agora (todos cumpridos ou com nota 0)."
				elif (gp.get("passos", []) as Array).is_empty():
					txt = "Objetivo \"%s\": não achou plano (%d tentativas). Falta uma ação que faça o que ele quer, ou o que ela precisa." % [str(gp.get("objetivo", "")), int(gp.get("nos", 0))]
				else:
					txt = "Objetivo \"%s\".\nPlano: %s\n(custo %s; %d tentativas)" % [str(gp.get("objetivo", "")), " → ".join((gp["passos"] as Array).map(func(i: int) -> String: return str(acoes[i].get("nome", "")) if i < acoes.size() else "?")), str(snappedf(float(gp.get("custo", 0.0)), 0.1)), int(gp.get("nos", 0))]
				var fts: Dictionary = gp.get("fatos", {})
				if not fts.is_empty():
					txt += "\nFatos agora: " + ", ".join(fts.keys().map(func(k: String) -> String: return k + (" ✓" if bool(fts[k]) else " ✗")))
		_explica_lab.text = txt + "\nNo jogo, F3 mostra o que cada uma faz e F4 › Inspecionar o porquê."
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


func _desenhar_barras(ctl: Control) -> void:
	var pts := _pontos()
	var esc := CowMente.escolher(pts)
	var fonte := get_theme_default_font()
	var maior := 1.0
	for v: float in pts.values():
		maior = maxf(maior, v)
	var y := 4.0
	var w := ctl.size.x
	for k: String in pts:
		var v := float(pts[k])
		ctl.draw_string(fonte, Vector2(0, y + 17), k, HORIZONTAL_ALIGNMENT_LEFT, 120, 13, CowTema.TEXTO if k == esc else CowTema.APAGADO)
		var x0 := 126.0
		var larg := w - x0 - 52
		ctl.draw_rect(Rect2(x0, y + 4, larg, 18), CowTema.FUNDO)
		ctl.draw_rect(Rect2(x0, y + 4, larg * clampf(v / maior, 0.0, 1.0), 18), CowTema.AMBAR if k == esc else Color(CowTema.AZUL, 0.55))
		ctl.draw_string(fonte, Vector2(w - 48, y + 17), str(snappedf(v, 0.01)), HORIZONTAL_ALIGNMENT_RIGHT, 46, 13, CowTema.TEXTO)
		y += 30.0


## O jeito de decidir: o editor da árvore, dos estados, do plano ou os comportamentos.
func _decisao_ui(m: Dictionary, jeito: String) -> void:
	match jeito:
		"arvore":
			_centro.add_child(CowTema.titulo("Árvore de comportamento"))
			_centro.add_child(CowTema.explica("De cima para baixo e da esquerda para a direita. Clique num nó para mudar; \"+ Filho\" põe outro embaixo dele. No laboratório (à direita) e no jogo (F4), os nós que rodaram ficam pintados: verde deu certo, vermelho falhou, âmbar rodando. As ações viram estados: \"Ao entrar no estado\" na Lógica diz o que fazer."))
			_editor_arvore(_centro, m, m, "arvore", "")
		"estados":
			_editor_estados(m)
			var dl2: Array = CowTema.dobravel("Comportamentos (para estados com \"pontuação\" dentro)", false)
			_centro.add_child(dl2[0])
			var antes := _centro
			_centro = dl2[1]
			_comportamentos(m)
			_centro = antes
		"plano":
			_editor_plano(m)
		_:
			_comportamentos(m)


# --- memória -----------------------------------------------------------------------------------

func _memoria(m: Dictionary) -> void:
	var mm: Dictionary = m.get("memoria", {"limite": 0.0, "esquece_por_hora": 0.0})
	m["memoria"] = mm
	var dl: Array = CowTema.dobravel("Memória", false)
	_centro.add_child(dl[0])
	var cx: VBoxContainer = dl[1]
	cx.add_child(CowTema.explica("Lembranças (caixinhas \"Lembrar\", \"Contar\" e \"Lembra onde viu\") têm importância e certeza: quem viu tem certeza 1; quem ouviu dizer acredita menos. Com limite, a menos importante é esquecida; a importância cai com as horas."))
	var h := HBoxContainer.new()
	cx.add_child(h)
	_campo(h, mm, "limite", "Cabem", 0.0, 10000.0, 1.0, "Quantas lembranças ela guarda (0 = sem limite)")
	_campo(h, mm, "esquece_por_hora", "Esquece por hora", 0.0, 1000.0, 0.05, "Quanto de importância cada lembrança perde por hora do jogo (0 = não esquece)")


# --- testes e ações (árvore, estados e plano) --------------------------------------------------

## Um teste: uma medida (como nas considerações), comparada com um valor.
func _teste(pai: Control, t: Dictionary, ao_tirar: Callable = Callable()) -> void:
	var h := HFlowContainer.new()
	pai.add_child(h)
	var oe := OptionButton.new()
	for en: String in CowMente.ENTRADAS:
		oe.add_item(CowMente.NOME_ENTRADA[en])
	var en := str(t.get("entrada", "propriedade"))
	oe.select(maxi(CowMente.ENTRADAS.find(en), 0))
	oe.item_selected.connect(func(i: int) -> void:
		var novo := CowDecisao.teste_novo(CowMente.ENTRADAS[i])
		for k: String in ["prop", "modelo", "assunto"]:
			if str(t.get(k, "")) != "":
				novo[k] = t[k]
		t.clear()
		t.merge(novo)
		_montar_centro()
		_montar_lab()
		mudou.emit())
	h.add_child(oe)
	match en:
		"propriedade":
			_texto(h, t, "prop", "propriedade", _props())
		"distancia", "quantos", "percebidos", "relacao":
			_texto(h, t, "modelo", "modelo", _nomes_modelos())
			if en == "quantos" or en == "relacao":
				_campo(h, t, "raio", "até (m)", 0.0, 500.0, 0.5, "", true)
			if en == "relacao":
				_texto(h, t, "tipo", "tipo", ["amizade", "medo", "respeito"])
		"lembranca":
			_texto(h, t, "assunto", "assunto", [])
			_opcoes(h, t, "medida", ["há quanto tempo", "valor", "tem"])
		"caixinha":
			_texto(h, t, "caixinha", "caixinha", projeto.caixinhas.values().map(func(g: CowGrafo) -> String: return g.nome))
		"sinal":
			_texto(h, t, "assunto", "sinal", ["barulho", "atacada", "ordem"])
		"ordem":
			_texto(h, t, "assunto", "ordem", ["atacar", "recuar", "colher", "voltar"])
		"fim":
			if str(t.get("assunto", "")) == "":
				t["assunto"] = "qualquer"
			_opcoes(h, t, "assunto", ["qualquer", "sucesso", "falha"])
	_opcoes(h, t, "comparar", CowDecisao.COMPARAR)
	_campo(h, t, "valor", "", -100000.0, 100000.0, 0.5, "O valor comparado", true)
	if ao_tirar.is_valid():
		var bx := CowTema.botao("✕", "Tirar")
		bx.pressed.connect(ao_tirar)
		h.add_child(bx)


func _nomes_modelos() -> Array:
	return projeto.modelos.keys().filter(func(k: String) -> bool: return k != CowProjeto.MUNDO).map(func(k: String) -> String: return str(projeto.modelos[k]["nome"]))


func _refazer() -> void:
	_montar_centro()
	_montar_lab()
	mudou.emit()


## Os campos de uma ação: o estado, como ela termina e se anda sozinha.
func _acao_campos(pai: VBoxContainer, a: Dictionary, com_estado := true) -> void:
	var h := HFlowContainer.new()
	pai.add_child(h)
	if com_estado:
		h.add_child(CowTema.rotulo("Estado", 13, CowTema.APAGADO))
		_texto(h, a, "estado", "estado (as regras fazem)", CowMente.nomes_comportamentos(_mente()) + CowDecisao.acoes_usadas(_mente()))
	_opcoes(h, a, "jeito", ["até terminar", "na hora"])
	_campo(h, a, "dura", "dura (s)", 0.0, 100000.0, 0.5, "Dá certo depois de tantos segundos (0 = não termina por tempo)")
	_campo(h, a, "limite", "falha após (s)", 0.0, 100000.0, 0.5, "Se demorar mais que isto, falha (0 = sem limite)")
	var ate: Dictionary = a.get("ate", {})
	if ate.is_empty():
		var bt := CowTema.botao("+ Termina quando…", "Dá certo quando um teste passa (chegou perto, a fome caiu...)")
		bt.pressed.connect(func() -> void:
			a["ate"] = CowDecisao.teste_novo()
			_refazer())
		h.add_child(bt)
	else:
		pai.add_child(CowTema.rotulo("Termina quando:", 13, CowTema.APAGADO))
		_teste(pai, ate, func() -> void:
			a["ate"] = {}
			_refazer())
	var mv: Dictionary = a.get("mover", {})
	if mv.is_empty():
		mv = (CowDecisao.acao_nova("")["mover"] as Dictionary).duplicate()
		a["mover"] = mv
	var hm := HFlowContainer.new()
	pai.add_child(hm)
	hm.add_child(CowTema.rotulo("Anda sozinha", 13, CowTema.APAGADO))
	var om := OptionButton.new()
	for x: Array in CowDecisao.MOVER:
		om.add_item(str(x[1]))
	var para := str(mv.get("para", "nada"))
	om.select(maxi(CowDecisao.MOVER.map(func(x: Array) -> String: return str(x[0])).find(para), 0))
	om.item_selected.connect(func(i: int) -> void:
		mv["para"] = str(CowDecisao.MOVER[i][0])
		_refazer())
	hm.add_child(om)
	match para:
		"modelo", "longe", "percebido":
			_texto(hm, mv, "modelo", "modelo", _nomes_modelos())
		"lembranca":
			_texto(hm, mv, "assunto", "lembrança", [])
	if para != "nada":
		_campo(hm, mv, "chegar", "chega a (m)" if para != "longe" else "foge até (m ÷ 6)", 0.1, 1000.0, 0.1)
		_campo(hm, mv, "velocidade", "velocidade", 0.0, 1000.0, 0.1, "Metros por segundo (0 = a propriedade \"velocidade\" dela, ou 2)")


# --- árvore ------------------------------------------------------------------------------------

func _editor_arvore(pai: VBoxContainer, m: Dictionary, dono: Dictionary, chave: String, pre: String) -> void:
	var raiz: Dictionary = dono.get(chave, {})
	var sc := ScrollContainer.new()
	pai.add_child(sc)
	var q := CowQuadroArvore.new()
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(q)
	q.mostrar(raiz, pre)
	sc.custom_minimum_size.y = clampf(q.custom_minimum_size.y + 14.0, 120.0, 460.0)
	_quadros.append(q)
	if raiz.is_empty():
		var bc := CowTema.botao("Começar a árvore", "Põe um nó \"Prioridades\" na raiz: os filhos dele são tentados de cima para baixo")
		bc.pressed.connect(func() -> void:
			var r := CowDecisao.no(m, "seletor")
			dono[chave] = r
			_nos_esc[pre] = int(r["id"])
			_refazer())
		pai.add_child(bc)
		return
	var id := int(_nos_esc.get(pre, int(raiz.get("id", -1))))
	if CowDecisao.achar_no(raiz, id).is_empty():
		id = int(raiz.get("id", -1))
	q.escolhido = id
	# rola até o nó escolhido (o desenho é mais largo que o espaço)
	_rolar_para(sc, q.rect_de(id).get_center().x)
	q.escolheu.connect(func(x: int) -> void:
		_nos_esc[pre] = x
		_montar_centro()
		_atualizar_lab())
	_inspetor_no(pai, m, dono, chave, pre, id)


func _rolar_para(sc: ScrollContainer, x: float) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_horizontal = int(maxf(x - sc.size.x * 0.5, 0.0))


func _inspetor_no(pai: VBoxContainer, m: Dictionary, dono: Dictionary, chave: String, pre: String, id: int) -> void:
	var ach := CowDecisao.achar_no(dono[chave], id)
	if ach.is_empty():
		return
	var n: Dictionary = ach[0]
	var pai_n: Dictionary = ach[1]
	var tipo := str(n.get("tipo", ""))
	var info: Array = CowDecisao.TIPOS.get(tipo, ["?", "", 0])
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 10, 10))
	pai.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	v.add_child(CowTema.rotulo(str(info[0]), 15))
	v.add_child(CowTema.explica(str(info[1])))
	var hn := HBoxContainer.new()
	v.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13, CowTema.APAGADO))
	var ln := LineEdit.new()
	ln.text = str(n.get("nome", ""))
	ln.placeholder_text = CowDecisao.nome_no(n) if str(n.get("nome", "")) == "" else ""
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.tooltip_text = "Um nome para ver no desenho e no \"por quê\" (vazio = automático)"
	ln.text_changed.connect(func(x: String) -> void:
		n["nome"] = x.strip_edges()
		mudou.emit())
	ln.focus_exited.connect(_montar_centro)
	hn.add_child(ln)
	match tipo:
		"condicao":
			_teste(v, n["teste"])
		"acao":
			_acao_campos(v, n)
		"esperar", "recarga", "limite_tempo":
			var h := HBoxContainer.new()
			v.add_child(h)
			_campo(h, n, "segundos", "segundos", 0.0, 100000.0, 0.5)
		"repetir":
			var h2 := HBoxContainer.new()
			v.add_child(h2)
			_campo(h2, n, "vezes", "vezes (0 = sempre)", 0.0, 100000.0, 1.0)
		"chance":
			var h3 := HBoxContainer.new()
			v.add_child(h3)
			_campo(h3, n, "chance", "chance (0 a 1)", 0.0, 1.0, 0.05)
		"mudar":
			var h4 := HFlowContainer.new()
			v.add_child(h4)
			_texto(h4, n, "prop", "propriedade", _props())
			_texto(h4, n, "valor", "valor", [])
			var cs := CheckBox.new()
			cs.text = "Somar"
			cs.button_pressed = bool(n.get("somar", false))
			cs.toggled.connect(func(on: bool) -> void:
				n["somar"] = on
				mudou.emit())
			h4.add_child(cs)
		"sinal":
			var h5 := HFlowContainer.new()
			v.add_child(h5)
			_texto(h5, n, "evento", "evento", [])
			var ct := CheckBox.new()
			ct.text = "Para todos"
			ct.tooltip_text = "Desmarcado: só para ela mesma (as regras dela respondem)"
			ct.button_pressed = bool(n.get("todos", false))
			ct.toggled.connect(func(on: bool) -> void:
				n["todos"] = on
				mudou.emit())
			h5.add_child(ct)
		"sub":
			var h6 := HFlowContainer.new()
			v.add_child(h6)
			_texto(h6, n, "mente", "mente", projeto.mentes.values().filter(func(x: Dictionary) -> bool: return x != m and not (x.get("arvore", {}) as Dictionary).is_empty()).map(func(x: Dictionary) -> String: return str(x.get("nome", ""))))
		"plano":
			var h7 := HFlowContainer.new()
			v.add_child(h7)
			_texto(h7, n, "objetivo", "objetivo (vazio = o de nota maior)", ((m.get("plano", {}) as Dictionary).get("objetivos", []) as Array).map(func(o: Dictionary) -> String: return str(o.get("nome", ""))))
	# filho de um "Por nota": o peso e as considerações dele
	if str(pai_n.get("tipo", "")) == "pontuacao":
		v.add_child(HSeparator.new())
		v.add_child(CowTema.rotulo("Nota deste filho (o pai \"Por nota\" faz o de nota maior)", 13, CowTema.APAGADO))
		var hp := HBoxContainer.new()
		v.add_child(hp)
		_campo(hp, n, "peso", "Peso", 0.0, 100.0, 0.05)
		var cs2: Array = n.get("consideracoes", [])
		n["consideracoes"] = cs2
		for j in cs2.size():
			_consideracao(v, cs2, j)
		var hc := HBoxContainer.new()
		v.add_child(hc)
		var oe := OptionButton.new()
		for en: String in CowMente.ENTRADAS:
			oe.add_item(CowMente.NOME_ENTRADA[en])
		hc.add_child(oe)
		var bc := CowTema.botao("+ Consideração", "")
		bc.pressed.connect(func() -> void:
			cs2.append(CowMente.consideracao(CowMente.ENTRADAS[oe.selected]))
			_refazer())
		hc.add_child(bc)
	# botões: filho, trocar, mover, apagar
	var hb := HFlowContainer.new()
	v.add_child(hb)
	var fs: Array = n.get("filhos", [])
	n["filhos"] = fs
	var cabe := int(info[2])
	if cabe == -1 or fs.size() < cabe:
		var mf := MenuButton.new()
		mf.text = "+ Filho ▾"
		mf.flat = false
		var tipos: Array = CowDecisao.TIPOS.keys()
		for t: String in tipos:
			mf.get_popup().add_item(str(CowDecisao.TIPOS[t][0]))
		mf.get_popup().index_pressed.connect(func(i: int) -> void:
			var novo := CowDecisao.no(m, str(tipos[i]))
			fs.append(novo)
			_nos_esc[pre] = int(novo["id"])
			_refazer())
		hb.add_child(mf)
	var iguais: Array = CowDecisao.TIPOS.keys().filter(func(t: String) -> bool: return t != tipo and (int(CowDecisao.TIPOS[t][2]) == cabe or (cabe != 0 and int(CowDecisao.TIPOS[t][2]) == -1 and fs.size() <= 1) or (cabe == -1 and int(CowDecisao.TIPOS[t][2]) == 1 and fs.size() <= 1)))
	if not iguais.is_empty():
		var mt := MenuButton.new()
		mt.text = "Trocar por ▾"
		mt.flat = false
		mt.tooltip_text = "Outro tipo no lugar deste (os filhos ficam)"
		for t2: String in iguais:
			mt.get_popup().add_item(str(CowDecisao.TIPOS[t2][0]))
		mt.get_popup().index_pressed.connect(func(i: int) -> void:
			var novo := CowDecisao.no(m, str(iguais[i]))
			novo["id"] = n["id"]
			novo["filhos"] = fs
			novo["nome"] = n.get("nome", "")
			for k: String in ["peso", "consideracoes"]:
				if n.has(k):
					novo[k] = n[k]
			n.clear()
			n.merge(novo)
			_refazer())
		hb.add_child(mt)
	if not pai_n.is_empty():
		var irmaos: Array = pai_n["filhos"]
		var i0 := irmaos.find(n)
		var bl := CowTema.botao("◀", "Mais para a esquerda (vem antes, mais prioridade)")
		bl.disabled = i0 <= 0
		bl.pressed.connect(func() -> void:
			irmaos.remove_at(i0)
			irmaos.insert(i0 - 1, n)
			_refazer())
		hb.add_child(bl)
		var br := CowTema.botao("▶", "Mais para a direita")
		br.disabled = i0 >= irmaos.size() - 1
		br.pressed.connect(func() -> void:
			irmaos.remove_at(i0)
			irmaos.insert(i0 + 1, n)
			_refazer())
		hb.add_child(br)
	var ba := CowTema.botao("Apagar", "Apaga este nó e os de baixo dele")
	ba.pressed.connect(func() -> void:
		if pai_n.is_empty():
			dono[chave] = {}
		else:
			(pai_n["filhos"] as Array).erase(n)
			_nos_esc[pre] = int(pai_n["id"])
		_refazer())
	hb.add_child(ba)


# --- máquina de estados ------------------------------------------------------------------------

func _editor_estados(m: Dictionary) -> void:
	var fsm: Dictionary = m.get("estados", {})
	for k: String in ["lista", "qualquer"]:
		if not fsm.has(k):
			fsm[k] = []
	m["estados"] = fsm
	_centro.add_child(CowTema.titulo("Máquina de estados"))
	_centro.add_child(CowTema.explica("Ela fica num estado até uma transição passar (a de prioridade maior primeiro). Arraste os estados; clique para mudar. \"Qualquer estado\" guarda as interrupções (fugir com vida baixa, obedecer uma ordem). Cada estado faz uma ação, ou tem dentro uma árvore, a pontuação ou o plano."))
	var sc := ScrollContainer.new()
	_centro.add_child(sc)
	var q := CowQuadroEstados.new()
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(q)
	q.mostrar(fsm)
	sc.custom_minimum_size.y = clampf(q.custom_minimum_size.y + 14.0, 200.0, 480.0)
	q.escolhido = _estado_esc
	_q_estados = q
	q.escolheu.connect(func(nome: String) -> void:
		_estado_esc = nome if nome != "" else CowQuadroEstados.QUALQUER
		_montar_centro()
		_atualizar_lab())
	q.mexeu.connect(func() -> void: mudou.emit())
	var hb := HBoxContainer.new()
	_centro.add_child(hb)
	var bn := CowTema.botao("+ Estado", "")
	bn.pressed.connect(func() -> void:
		var nome := "Estado"
		var k := 2
		while not CowDecisao.estado_por_nome(fsm, nome).is_empty():
			nome = "Estado %d" % k
			k += 1
		(fsm["lista"] as Array).append(CowDecisao.estado_novo(nome))
		_estado_esc = nome
		_refazer())
	hb.add_child(bn)
	var nomes: Array = (fsm["lista"] as Array).map(func(s: Dictionary) -> String: return str(s.get("nome", "")))
	if _estado_esc == CowQuadroEstados.QUALQUER:
		_centro.add_child(CowTema.rotulo("Qualquer estado (interrupções)", 15))
		_transicoes(_centro, fsm["qualquer"], nomes)
		return
	var s0 := CowDecisao.estado_por_nome(fsm, _estado_esc)
	if s0.is_empty():
		return
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 10, 10))
	_centro.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	var hn := HBoxContainer.new()
	v.add_child(hn)
	hn.add_child(CowTema.rotulo("Estado", 13, CowTema.APAGADO))
	var ln := LineEdit.new()
	ln.text = str(s0["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_submitted.connect(func(x: String) -> void: _renomear_estado(fsm, s0, x))
	ln.focus_exited.connect(func() -> void: _renomear_estado(fsm, s0, ln.text))
	hn.add_child(ln)
	var ci := CheckBox.new()
	ci.text = "Começa aqui"
	var ini := str(fsm.get("inicial", ""))
	ci.button_pressed = ini == str(s0["nome"]) or (ini == "" and nomes.find(str(s0["nome"])) == 0)
	ci.toggled.connect(func(on: bool) -> void:
		if on:
			fsm["inicial"] = s0["nome"]
			_refazer())
	hn.add_child(ci)
	var hd := HBoxContainer.new()
	v.add_child(hd)
	hd.add_child(CowTema.rotulo("Dentro dele", 13, CowTema.APAGADO))
	var dentros := ["acao", "arvore", "pontuacao", "plano"]
	var od := OptionButton.new()
	for x: String in ["Uma ação", "Uma árvore", "A pontuação (Comportamentos)", "O plano"]:
		od.add_item(x)
	od.select(maxi(dentros.find(str(s0.get("dentro", "acao"))), 0))
	od.item_selected.connect(func(i: int) -> void:
		s0["dentro"] = dentros[i]
		_refazer())
	hd.add_child(od)
	match str(s0.get("dentro", "acao")):
		"arvore":
			_editor_arvore(v, m, s0, "arvore", "fsm:%s:" % str(s0["nome"]))
		"plano":
			var hp := HFlowContainer.new()
			v.add_child(hp)
			_texto(hp, s0, "objetivo", "objetivo (vazio = o de nota maior)", ((m.get("plano", {}) as Dictionary).get("objetivos", []) as Array).map(func(o: Dictionary) -> String: return str(o.get("nome", ""))))
			v.add_child(CowTema.explica("Os fatos, ações e objetivos ficam em \"Como decide: Plano\" (mude para lá, faça e volte)."))
		"pontuacao":
			v.add_child(CowTema.explica("Usa os Comportamentos (lá embaixo): o de nota maior vira o estado da entidade."))
		_:
			v.add_child(CowTema.explica("Sem estado escrito, faz o nome do estado. \"Ação terminou\" nas transições vê quando ela acaba."))
			_acao_campos(v, s0)
	v.add_child(CowTema.rotulo("Transições (sai deste estado quando...)", 14))
	_transicoes(v, s0["transicoes"], nomes)
	var bx := CowTema.botao("Apagar estado", "")
	bx.pressed.connect(func() -> void:
		(fsm["lista"] as Array).erase(s0)
		_estado_esc = ""
		_refazer())
	v.add_child(bx)


func _renomear_estado(fsm: Dictionary, s0: Dictionary, novo: String) -> void:
	novo = novo.strip_edges()
	var velho := str(s0["nome"])
	if novo == "" or novo == velho or not CowDecisao.estado_por_nome(fsm, novo).is_empty():
		return
	s0["nome"] = novo
	if str(s0.get("estado", "")) == velho:
		s0["estado"] = ""
	for s: Dictionary in fsm["lista"]:
		for t: Dictionary in s.get("transicoes", []):
			if str(t.get("para", "")) == velho:
				t["para"] = novo
	for t2: Dictionary in fsm.get("qualquer", []):
		if str(t2.get("para", "")) == velho:
			t2["para"] = novo
	if str(fsm.get("inicial", "")) == velho:
		fsm["inicial"] = novo
	_estado_esc = novo
	_refazer()


func _transicoes(pai: VBoxContainer, trs: Array, nomes: Array) -> void:
	for i in trs.size():
		var t: Dictionary = trs[i]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_3, CowTema.BORDA, 8, 8))
		pai.add_child(pc)
		var v := VBoxContainer.new()
		pc.add_child(v)
		var h := HFlowContainer.new()
		v.add_child(h)
		h.add_child(CowTema.rotulo("→ vai para", 13, CowTema.APAGADO))
		var op := OptionButton.new()
		for nm: String in nomes:
			op.add_item(nm)
		op.select(maxi(nomes.find(str(t.get("para", ""))), 0))
		if str(t.get("para", "")) == "" and not nomes.is_empty():
			t["para"] = nomes[0]
		op.item_selected.connect(func(j: int) -> void:
			t["para"] = nomes[j]
			_refazer())
		h.add_child(op)
		_campo(h, t, "prioridade", "prioridade", -1000.0, 1000.0, 1.0, "A de prioridade maior é vista primeiro")
		_campo(h, t, "depois", "só após (s)", 0.0, 100000.0, 0.5, "Só vale depois de tantos segundos no estado (sem condições: muda sozinha depois desse tempo)")
		var bx := CowTema.botao("✕", "Apagar transição")
		bx.pressed.connect(func() -> void:
			trs.remove_at(i)
			_refazer())
		h.add_child(bx)
		var se: Array = t.get("se", [])
		t["se"] = se
		for j in se.size():
			_teste(v, se[j], func() -> void:
				se.remove_at(j)
				_refazer())
		var bc := CowTema.botao("+ Condição", "Todas as condições precisam passar")
		bc.pressed.connect(func() -> void:
			se.append(CowDecisao.teste_novo())
			_refazer())
		v.add_child(bc)
	var bt := CowTema.botao("+ Transição", "")
	bt.disabled = nomes.is_empty()
	bt.pressed.connect(func() -> void:
		trs.append(CowDecisao.transicao_nova(str(nomes[0]) if not nomes.is_empty() else ""))
		_refazer())
	pai.add_child(bt)


# --- plano -------------------------------------------------------------------------------------

func _editor_plano(m: Dictionary) -> void:
	var p: Dictionary = m.get("plano", {})
	if p.is_empty():
		p = CowDecisao.plano_novo()
	m["plano"] = p
	_centro.add_child(CowTema.titulo("Plano (objetivos e ações)"))
	_centro.add_child(CowTema.explica("Fatos são verdadeiros ou falsos (medidos agora). Cada ação precisa de alguns fatos e faz outros. Ela escolhe o objetivo de nota maior que ainda não está cumprido e acha a sequência de ações mais barata até ele; planeja de novo quando uma ação falha ou o mundo muda. Escreva fatos separados por vírgula; \"não\" na frente = falso."))
	var h := HFlowContainer.new()
	_centro.add_child(h)
	_campo(h, p, "limite", "tentativas", 10.0, 100000.0, 10.0, "No máximo quantos passos o planejador experimenta (mais = acha planos maiores, mais pesado)")
	_campo(h, p, "profundidade", "ações no máx.", 1.0, 50.0, 1.0)
	_campo(h, p, "peso_risco", "peso do risco", 0.0, 1000.0, 0.1, "O risco de cada ação soma no custo vezes isto")
	h.add_child(CowTema.rotulo("medo do risco", 13, CowTema.APAGADO))
	_texto(h, p, "risco_prop", "propriedade (0 a 100)", _props())
	# fatos
	var dlf: Array = CowTema.dobravel("Fatos (%d)" % (p.get("fatos", []) as Array).size(), true)
	_centro.add_child(dlf[0])
	var cf: VBoxContainer = dlf[1]
	var fatos: Array = p.get("fatos", [])
	p["fatos"] = fatos
	for i in fatos.size():
		var f: Dictionary = fatos[i]
		var hf := HBoxContainer.new()
		cf.add_child(hf)
		var lf := LineEdit.new()
		lf.text = str(f.get("nome", ""))
		lf.placeholder_text = "nome do fato"
		lf.custom_minimum_size.x = 140
		lf.text_changed.connect(func(x: String) -> void:
			f["nome"] = x.strip_edges()
			mudou.emit())
		hf.add_child(lf)
		hf.add_child(CowTema.rotulo("é verdade se", 13, CowTema.APAGADO))
		if not f.has("teste"):
			f["teste"] = CowDecisao.teste_novo()
		_teste(cf, f["teste"], func() -> void:
			fatos.remove_at(i)
			_refazer())
	var bf := CowTema.botao("+ Fato", "")
	bf.pressed.connect(func() -> void:
		fatos.append({"nome": "fato%d" % (fatos.size() + 1), "teste": CowDecisao.teste_novo()})
		_refazer())
	cf.add_child(bf)
	# ações
	var dla: Array = CowTema.dobravel("Ações (%d)" % (p.get("acoes", []) as Array).size(), true)
	_centro.add_child(dla[0])
	var ca: VBoxContainer = dla[1]
	var acoes: Array = p.get("acoes", [])
	p["acoes"] = acoes
	for i in acoes.size():
		var a: Dictionary = acoes[i]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 10, 10))
		ca.add_child(pc)
		var v := VBoxContainer.new()
		pc.add_child(v)
		var ha := HFlowContainer.new()
		v.add_child(ha)
		var la := LineEdit.new()
		la.text = str(a.get("nome", ""))
		la.custom_minimum_size.x = 140
		la.tooltip_text = "O nome; sem estado escrito, vira o estado dela"
		la.text_changed.connect(func(x: String) -> void:
			a["nome"] = x.strip_edges()
			mudou.emit())
		la.focus_exited.connect(_montar_lab)
		ha.add_child(la)
		_campo(ha, a, "custo", "custo", 0.0, 100000.0, 0.5, "", true)
		_campo(ha, a, "risco", "risco", 0.0, 100000.0, 0.5, "Soma no custo (vezes o peso do risco)", true)
		var bx := CowTema.botao("✕", "Apagar ação")
		bx.pressed.connect(func() -> void:
			acoes.remove_at(i)
			_refazer())
		ha.add_child(bx)
		var hp := HFlowContainer.new()
		v.add_child(hp)
		hp.add_child(CowTema.rotulo("precisa", 13, CowTema.APAGADO))
		_texto(hp, a, "precisa", "fato, não outro", fatos.map(func(x: Dictionary) -> String: return str(x.get("nome", ""))))
		hp.add_child(CowTema.rotulo("faz", 13, CowTema.APAGADO))
		_texto(hp, a, "faz", "fato, não outro", fatos.map(func(x: Dictionary) -> String: return str(x.get("nome", ""))))
		var dl: Array = CowTema.dobravel("Como faz e termina", false)
		v.add_child(dl[0])
		_acao_campos(dl[1], a)
	var ba := CowTema.botao("+ Ação", "")
	ba.pressed.connect(func() -> void:
		acoes.append(CowDecisao.acao_plano("acao%d" % (acoes.size() + 1)))
		_refazer())
	ca.add_child(ba)
	# objetivos
	var dlo: Array = CowTema.dobravel("Objetivos (%d)" % (p.get("objetivos", []) as Array).size(), true)
	_centro.add_child(dlo[0])
	var co: VBoxContainer = dlo[1]
	var objs: Array = p.get("objetivos", [])
	p["objetivos"] = objs
	for i in objs.size():
		var o: Dictionary = objs[i]
		var pc2 := PanelContainer.new()
		pc2.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 10, 10))
		co.add_child(pc2)
		var v2 := VBoxContainer.new()
		pc2.add_child(v2)
		var ho := HFlowContainer.new()
		v2.add_child(ho)
		var lo := LineEdit.new()
		lo.text = str(o.get("nome", ""))
		lo.custom_minimum_size.x = 140
		lo.text_changed.connect(func(x: String) -> void:
			o["nome"] = x.strip_edges()
			mudou.emit())
		ho.add_child(lo)
		ho.add_child(CowTema.rotulo("quer", 13, CowTema.APAGADO))
		_texto(ho, o, "quer", "fato, não outro", fatos.map(func(x: Dictionary) -> String: return str(x.get("nome", ""))))
		_campo(ho, o, "peso", "peso", 0.0, 1000.0, 0.05, "", true)
		var bxo := CowTema.botao("✕", "Apagar objetivo")
		bxo.pressed.connect(func() -> void:
			objs.remove_at(i)
			_refazer())
		ho.add_child(bxo)
		var cs: Array = o.get("consideracoes", [])
		o["consideracoes"] = cs
		for j in cs.size():
			_consideracao(v2, cs, j)
		var hc := HBoxContainer.new()
		v2.add_child(hc)
		var oe := OptionButton.new()
		for en: String in CowMente.ENTRADAS:
			oe.add_item(CowMente.NOME_ENTRADA[en])
		hc.add_child(oe)
		var bc := CowTema.botao("+ Consideração", "O quanto este objetivo importa agora (como nos comportamentos)")
		bc.pressed.connect(func() -> void:
			cs.append(CowMente.consideracao(CowMente.ENTRADAS[oe.selected]))
			_refazer())
		hc.add_child(bc)
	var bo := CowTema.botao("+ Objetivo", "")
	bo.pressed.connect(func() -> void:
		objs.append({"nome": "objetivo%d" % (objs.size() + 1), "quer": "", "peso": 1.0, "consideracoes": []})
		_refazer())
	co.add_child(bo)
