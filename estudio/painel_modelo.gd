class_name CowPainelModelo
## Painel da direita para um modelo de entidade (propriedades, herança, regras) e para o começo do jogo.


static func _linha() -> HBoxContainer:
	return HBoxContainer.new()


static func _campo_texto(valor: String, ao_mudar: Callable, largura := 120, dica := "") -> LineEdit:
	var le := LineEdit.new()
	le.text = valor
	le.custom_minimum_size.x = largura
	le.tooltip_text = dica
	var manda := func(_x: Variant = null) -> void:
		if le.text != valor:
			ao_mudar.call(le.text)
	le.text_submitted.connect(manda)
	le.focus_exited.connect(manda)
	return le


## O relógio do jogo (no Mundo): quanto dura um dia, a hora em que começa, as estações.
static func _tempo_do_jogo(dir: VBoxContainer, lg: CowLogica) -> void:
	var cal: Dictionary = lg.projeto.calendario
	dir.add_child(CowTema.secao("Tempo do jogo"))
	dir.add_child(CowTema.explica("A hora passa sozinha e a luz acompanha (amanhece, anoitece). Caixinhas: \"Calendário\" lê; \"Ir até a hora\" e \"Passar horas\" adiantam (dormir); \"A cada nova hora\" e \"A cada novo dia\" avisam."))
	var hpd := int(cal.get("horas_por_dia", 24))
	var num := func(nome: String, dica: String, valor: float, de: float, ate: float, passo: float, quando: Callable) -> void:
		var h := _linha()
		var l := CowTema.rotulo(nome, 13, CowTema.APAGADO)
		l.custom_minimum_size.x = 150
		l.tooltip_text = dica
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(l)
		var sb := SpinBox.new()
		sb.min_value = de
		sb.max_value = ate
		sb.step = passo
		sb.value = valor
		sb.tooltip_text = dica
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.get_line_edit().focus_mode = Control.FOCUS_CLICK
		sb.value_changed.connect(func(x: float) -> void:
			quando.call(x)
			lg.mudou.emit())
		h.add_child(sb)
		dir.add_child(h)
	num.call("Um dia dura (minutos)", "Quantos minutos de verdade dura um dia inteiro no jogo (dia e noite)", snappedf(float(cal.get("segundos_por_hora", 25.0)) * hpd / 60.0, 0.1), 0.5, 600.0, 0.5, func(x: float) -> void:
		cal["segundos_por_hora"] = maxf(x * 60.0 / float(cal.get("horas_por_dia", 24)), 0.05))
	num.call("Começa às (hora)", "A hora do relógio quando o jogo começa (8 = de manhã; 20 = de noite)", float(cal.get("hora_inicial", 0.0)), 0.0, float(hpd) - 0.5, 0.5, func(x: float) -> void:
		cal["hora_inicial"] = x)
	num.call("Horas num dia", "Para um mundo diferente: 24 é o de sempre", float(hpd), 4.0, 96.0, 1.0, func(x: float) -> void:
		var minutos := float(cal.get("segundos_por_hora", 25.0)) * float(cal.get("horas_por_dia", 24)) / 60.0
		cal["horas_por_dia"] = int(x)
		cal["segundos_por_hora"] = maxf(minutos * 60.0 / x, 0.05))
	num.call("Dias por estação", "Quantos dias dura cada estação", float(cal.get("dias_por_estacao", 30)), 1.0, 400.0, 1.0, func(x: float) -> void:
		cal["dias_por_estacao"] = int(x))
	var he := _linha()
	var le := CowTema.rotulo("Estações", 13, CowTema.APAGADO)
	le.custom_minimum_size.x = 150
	he.add_child(le)
	var ce := _campo_texto(", ".join(PackedStringArray((cal.get("estacoes", []) as Array).map(func(x: Variant) -> String: return str(x)))), func(t: String) -> void:
		var lista := Array(t.split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
		cal["estacoes"] = lista
		lg.mudou.emit(), 160, "Os nomes, separados por vírgula, na ordem (vazio = sem estações)")
	ce.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	he.add_child(ce)
	dir.add_child(he)


## Liga ou desliga uma propriedade sim/não do modelo (se o pai já tem, o filho guarda o próprio valor).
static func _por_sim_nao(p: CowProjeto, m: Dictionary, nome: String, valor: bool) -> void:
	if not (m.get("propriedades") is Array):
		m["propriedades"] = []
	for d: Dictionary in m["propriedades"]:
		if d["nome"] == nome:
			if valor or p.propriedade(str(m.get("herda", "")), nome).get("inicial", false) == true:
				d["inicial"] = valor
			else:
				m["propriedades"].erase(d)
			return
	if valor or p.propriedade(str(m.get("herda", "")), nome).get("inicial", false) == true:
		m["propriedades"].append({"nome": nome, "tipo": "sim_nao", "inicial": valor})


static func montar(dir: VBoxContainer, lg: CowLogica, id: String) -> void:
	var p := lg.projeto
	var m: Dictionary = p.modelos[id]
	var mundo := id == CowProjeto.MUNDO
	dir.add_child(CowTema.titulo("Modelo de entidade"))
	if mundo:
		dir.add_child(CowTema.rotulo("🌐 Mundo", 20))
		dir.add_child(CowTema.explica("O Mundo existe uma vez só e o jogo todo enxerga. Bom para coisas como clima, dinheiro do reino, ano atual, e para regras gerais (\"a cada novo dia, ...\")."))
		_tempo_do_jogo(dir, lg)
	else:
		dir.add_child(CowTema.rotulo("Nome", 13, CowTema.APAGADO))
		dir.add_child(_campo_texto(m["nome"], func(t: String) -> void:
			m["nome"] = t.strip_edges() if t.strip_edges() != "" else m["nome"]
			lg.atualizar_tudo(), 200, "Como o modelo aparece para você. As caixinhas acham o modelo por este nome."))
		var ob := OptionButton.new()
		ob.tooltip_text = "Herdar: o modelo ganha todas as propriedades e regras do outro, e pode trocar ou somar as suas. Ex.: Lobo herda de Animal."
		ob.add_item("(nenhum)")
		var opcoes := [""]
		for k in p.modelos:
			if k != id and k != CowProjeto.MUNDO and not p.herda_de(k, id):
				ob.add_item(p.modelos[k]["nome"])
				opcoes.append(k)
		ob.selected = maxi(opcoes.find(m.get("herda", "")), 0)
		ob.item_selected.connect(func(i: int) -> void:
			m["herda"] = opcoes[i]
			lg.atualizar_tudo())
		var hb := _linha()
		hb.add_child(CowTema.rotulo("Herda de", 13, CowTema.APAGADO))
		hb.add_child(ob)
		dir.add_child(hb)
	if not mundo:
		var ha := HBoxContainer.new()
		ha.add_child(CowTema.rotulo("Aparência", 13, CowTema.APAGADO))
		var oa := OptionButton.new()
		oa.tooltip_text = "A peça de cubinhos que desenha este modelo no mundo. As peças são feitas no espaço Peças."
		var pecas := [""]
		oa.add_item("(nenhuma)" if m.get("herda", "") == "" else "(a do modelo de quem herda)")
		var ids := p.pecas.keys()
		ids.sort()
		for k in ids:
			oa.add_item(k)
			pecas.append(k)
		oa.selected = maxi(pecas.find(str(m.get("aparencia", ""))), 0)
		oa.item_selected.connect(func(i: int) -> void:
			m["aparencia"] = pecas[i]
			lg.mudou.emit())
		ha.add_child(oa)
		dir.add_child(ha)
	var de := TextEdit.new()
	de.text = m.get("descricao", "")
	de.placeholder_text = "Para que serve (opcional)"
	de.custom_minimum_size.y = 54
	de.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	de.focus_exited.connect(func() -> void:
		m["descricao"] = de.text
		lg.mudou.emit())
	dir.add_child(de)

	# propriedades
	dir.add_child(CowTema.titulo("Propriedades"))
	dir.add_child(CowTema.explica("O que cada entidade deste modelo guarda: vida, fome, dinheiro, nome, se está acesa… Você inventa quantas quiser."))
	var herdadas := {}
	for x: Dictionary in p.cadeia(id):
		if x["id"] != id:
			for pr: Dictionary in x["propriedades"]:
				herdadas[pr["nome"]] = x["nome"]
	for nome_h in herdadas:
		var proprias: Array = m["propriedades"].map(func(x: Dictionary) -> String: return x["nome"])
		if not proprias.has(nome_h):
			dir.add_child(CowTema.rotulo("  %s   (vem de %s)" % [nome_h, herdadas[nome_h]], 13, CowTema.APAGADO))
	var props: Array = m["propriedades"]
	for i in props.size():
		dir.add_child(_cartao_propriedade(lg, props, i))
	var bp := CowTema.botao("+ Propriedade", "Cria uma propriedade nova neste modelo")
	bp.pressed.connect(func() -> void:
		var n := "nova"
		var k := 2
		while props.any(func(x: Dictionary) -> bool: return x["nome"] == n):
			n = "nova %d" % k
			k += 1
		props.append({"nome": n, "tipo": "num", "inicial": 0.0})
		lg.atualizar_tudo())
	dir.add_child(bp)

	# regras
	dir.add_child(CowTema.titulo("Regras deste modelo"))
	if p.regras.is_empty():
		dir.add_child(CowTema.explica("Ainda não há regras no projeto."))
	for rid in p.regras:
		var hb := _linha()
		var cb := CheckBox.new()
		cb.text = p.regras[rid].nome
		cb.button_pressed = m["regras"].has(rid)
		cb.tooltip_text = "Marcado: esta regra vale para todas as entidades deste modelo."
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.toggled.connect(func(on: bool) -> void:
			if on and not m["regras"].has(rid):
				m["regras"].append(rid)
			elif not on:
				m["regras"].erase(rid)
			lg.atualizar_tudo())
		hb.add_child(cb)
		var ab := CowTema.botao("abrir", "Abre a regra no quadro")
		ab.pressed.connect(func() -> void: lg.abrir_grafo("regra", rid))
		hb.add_child(ab)
		dir.add_child(hb)
	if not mundo:
		dir.add_child(CowTema.titulo("Física"))
		var nomes_fis := ["massa", "atrito", "arrasto", "quica", "gravidade", "raio"]
		var tem_fis: Array = nomes_fis.filter(func(n: String) -> bool: return not p.propriedade(str(m.get("id", "")), n).is_empty())
		dir.add_child(CowTema.explica(("Tem: %s." % ", ".join(tem_fis)) if not tem_fis.is_empty() else "Sem corpo físico: anda só pelas regras. Com corpo, impulsos, pulos e forças mexem nele, ele quica, para pelo atrito e encosta nas coisas."))
		if tem_fis.size() < nomes_fis.size():
			var bcf := CowTema.botao("Dar corpo físico", "Põe as propriedades que faltam: massa 1, atrito 4 (no chão), arrasto 0 (no ar), quica 0, gravidade do mundo, raio 0,5 m")
			bcf.pressed.connect(func() -> void:
				var valores := {"massa": 1.0, "atrito": 4.0, "arrasto": 0.0, "quica": 0.0, "gravidade": float(p.fisica.get("gravidade", 20.0)), "raio": 0.5}
				for n: String in nomes_fis:
					if p.propriedade(str(m.get("id", "")), n).is_empty():
						m["propriedades"].append({"nome": n, "tipo": "num", "inicial": valores[n]})
				lg.atualizar_tudo())
			dir.add_child(bcf)
	var ap_modelo := ""
	for mc: Dictionary in p.cadeia(id):
		if str(mc.get("aparencia", "")) != "":
			ap_modelo = str(mc["aparencia"])
	if not mundo and not ap_modelo.begins_with("@"):
		dir.add_child(CowTema.titulo("Colisão"))
		var oc := OptionButton.new()
		oc.add_item("Nenhuma: atravessa (enfeite, grama)")
		oc.add_item("Simples: um cilindro (árvore, poste, pedra)")
		oc.add_item("Pela forma: sobe em cima, passa por baixo, entra")
		oc.tooltip_text = "\"Pela forma\" usa os cubinhos da peça: pontes, plataformas, ilhas no alto, cavernas, túneis, andaimes, torres por dentro."
		var tem_f: Variant = p.propriedade(id, "forma_solida").get("inicial", false)
		var tem_s: Variant = p.propriedade(id, "solido").get("inicial", false)
		oc.select(2 if tem_f == true else (1 if tem_s == true else 0))
		oc.item_selected.connect(func(i: int) -> void:
			_por_sim_nao(p, m, "solido", i == 1)
			_por_sim_nao(p, m, "forma_solida", i == 2)
			lg.atualizar_tudo())
		var hc := _linha()
		oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hc.add_child(oc)
		dir.add_child(hc)
		if tem_f == true:
			dir.add_child(CowTema.explica("Quem anda sobe em cima (até um degrau de 45 cm por vez), passa por baixo dos vãos, entra nos buracos e bate nas paredes da peça. \"Ir até (contornando)\" acha o caminho por rampas e escadas. Uma peça oca com teto faz caverna; uma laje no alto faz ponte ou ilha."))
		elif tem_s == true:
			dir.add_child(CowTema.explica("Um cilindro de \"raio_solido\" metros (0,5 se não tiver) segura quem anda."))
	if not mundo:
		dir.add_child(CowTema.titulo("Mente (IA)"))
		var hmn := _linha()
		var omn := OptionButton.new()
		omn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ids_m: Array = [""]
		omn.add_item("(nenhuma: só as regras)")
		for km: String in p.mentes:
			ids_m.append(km)
			omn.add_item(str(p.mentes[km].get("nome", km)))
		omn.select(maxi(ids_m.find(str(m.get("mente", ""))), 0))
		omn.tooltip_text = "Com uma mente, as entidades deste modelo escolhem sozinhas o que fazer (espaço IA). Os filhos herdam."
		omn.item_selected.connect(func(i: int) -> void:
			if ids_m[i] == "":
				m.erase("mente")
			else:
				m["mente"] = ids_m[i]
			lg.mudou.emit())
		hmn.add_child(omn)
		dir.add_child(hmn)
		var herd := p.mente_de(str(m.get("id", "")))
		if str(m.get("mente", "")) == "" and not herd.is_empty():
			dir.add_child(CowTema.explica("Herda a mente \"%s\"." % herd.get("nome", "")))
	if not mundo:
		var dl: Array = CowTema.dobravel("Longe do jogador (mundos grandes)", m.get("longe", {}).get("modo", "igual") != "igual")
		dir.add_child(dl[0])
		var cx: VBoxContainer = dl[1]
		cx.add_child(CowTema.explica("Num mundo grande, o que está longe pode rodar as regras \"A cada\" e \"A cada quadro\" mais devagar, ou parar, para o jogo aguentar muitas coisas. Use a saída \"passou\" de \"A cada\" para a conta continuar certa (a fome sobe pelo tempo que passou)."))
		if not (m.get("longe") is Dictionary):
			m["longe"] = {"modo": "igual", "metros": 60.0, "vezes": 4}
		var lg_: Dictionary = m["longe"]
		var hm := _linha()
		hm.add_child(CowTema.rotulo("Longe", 13, CowTema.APAGADO))
		var om := OptionButton.new()
		var modos := ["igual", "devagar", "parado"]
		om.add_item("roda igual")
		om.add_item("roda mais devagar")
		om.add_item("fica parado")
		om.selected = maxi(modos.find(str(lg_.get("modo", "igual"))), 0)
		om.item_selected.connect(func(i: int) -> void:
			lg_["modo"] = modos[i]
			lg.mudou.emit())
		hm.add_child(om)
		cx.add_child(hm)
		var hd := _linha()
		hd.add_child(CowTema.rotulo("A partir de (metros)", 13, CowTema.APAGADO))
		var sm := SpinBox.new()
		sm.min_value = 5
		sm.max_value = 5000
		sm.value = float(lg_.get("metros", 60.0))
		sm.value_changed.connect(func(x: float) -> void:
			lg_["metros"] = x
			lg.mudou.emit())
		hd.add_child(sm)
		cx.add_child(hd)
		var hv := _linha()
		hv.add_child(CowTema.rotulo("Vezes mais devagar", 13, CowTema.APAGADO))
		var sv := SpinBox.new()
		sv.min_value = 2
		sv.max_value = 100
		sv.value = float(lg_.get("vezes", 4))
		sv.value_changed.connect(func(x: float) -> void:
			lg_["vezes"] = int(x)
			lg.mudou.emit())
		hv.add_child(sv)
		cx.add_child(hv)
		var nd := CheckBox.new()
		nd.text = "Nunca dorme (mundo aberto)"
		nd.tooltip_text = "Num mundo aberto, as coisas de uma região longe do jogador dormem no disco. Marque para este modelo ficar sempre carregado (um mensageiro que viaja, um rei que manda em tudo). Custa memória: use pouco."
		nd.button_pressed = bool(m.get("nunca_dorme", false))
		nd.toggled.connect(func(on: bool) -> void:
			if on:
				m["nunca_dorme"] = true
			else:
				m.erase("nunca_dorme")
			lg.mudou.emit())
		cx.add_child(nd)
		var bdu := CowTema.botao("Duplicar modelo", "Faz uma cópia deste modelo, com as mesmas propriedades e regras")
		bdu.pressed.connect(func() -> void: lg.duplicar_recurso("modelo", id))
		dir.add_child(bdu)
		var bap := CowTema.botao("Apagar modelo", "Apaga este modelo do projeto")
		bap.add_theme_color_override("font_color", CowTema.VERMELHO)
		bap.pressed.connect(func() -> void: lg._apagar_recurso("modelo", id))
		dir.add_child(CowTema.rotulo(" ", 6))
		dir.add_child(bap)


static func _cartao_propriedade(lg: CowLogica, props: Array, i: int) -> Control:
	var pr: Dictionary = props[i]
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 8, 8))
	var vb := VBoxContainer.new()
	pc.add_child(vb)
	var hb := _linha()
	vb.add_child(hb)
	var nome := _campo_texto(pr["nome"], func(t: String) -> void:
		t = t.strip_edges()
		if t != "":
			pr["nome"] = t
		lg.atualizar_tudo(), 104, "O nome que as caixinhas usam para ler e mudar esta propriedade")
	hb.add_child(nome)
	var ot := OptionButton.new()
	ot.tooltip_text = "Que tipo de valor ela guarda"
	for t in CowTipos.DE_PROPRIEDADE:
		ot.add_item(CowTipos.nome(t))
	ot.selected = maxi(CowTipos.DE_PROPRIEDADE.find(pr.get("tipo", "num")), 0)
	ot.item_selected.connect(func(k: int) -> void:
		pr["tipo"] = CowTipos.DE_PROPRIEDADE[k]
		pr["inicial"] = CowTipos.padrao(pr["tipo"], pr.get("opcoes", []))
		lg.atualizar_tudo())
	hb.add_child(ot)
	var x := CowTema.botao("✕", "Apagar esta propriedade")
	x.pressed.connect(func() -> void:
		props.remove_at(i)
		lg.atualizar_tudo())
	hb.add_child(x)
	var hb2 := _linha()
	vb.add_child(hb2)
	hb2.add_child(CowTema.rotulo("começa com", 12, CowTema.APAGADO))
	var tipo: String = pr.get("tipo", "num")
	match tipo:
		"num", "texto":
			hb2.add_child(_campo_texto(CowTipos.texto(pr.get("inicial")) if pr.get("inicial") != null else "", func(t: String) -> void:
				pr["inicial"] = t.replace(",", ".").to_float() if tipo == "num" else t
				lg.mudou.emit(), 90))
		"sim_nao":
			var cb := CheckBox.new()
			cb.button_pressed = bool(pr.get("inicial", false))
			cb.text = "sim" if cb.button_pressed else "não"
			cb.toggled.connect(func(on: bool) -> void:
				pr["inicial"] = on
				cb.text = "sim" if on else "não"
				lg.mudou.emit())
			hb2.add_child(cb)
		"opcao":
			var ops: Array = pr.get("opcoes", [])
			var oi := OptionButton.new()
			for o in ops:
				oi.add_item(str(o))
			oi.selected = maxi(ops.find(pr.get("inicial", "")), 0)
			oi.item_selected.connect(func(k: int) -> void:
				pr["inicial"] = ops[k]
				lg.mudou.emit())
			hb2.add_child(oi)
		_:
			hb2.add_child(CowTema.rotulo("vazio", 12, CowTema.APAGADO))
	var d := CowTema.dobravel("mais", false)
	vb.add_child(d[0])
	var mais: VBoxContainer = d[1]
	if tipo == "num":
		var hl := _linha()
		hl.add_child(CowTema.rotulo("mín", 12, CowTema.APAGADO))
		hl.add_child(_campo_texto(CowTipos.texto(pr["min"]) if pr.get("min") != null else "", func(t: String) -> void:
			if t.strip_edges() == "":
				pr.erase("min")
			else:
				pr["min"] = t.replace(",", ".").to_float()
			lg.mudou.emit(), 54, "O menor valor que ela pode ter (vazio = sem limite)"))
		hl.add_child(CowTema.rotulo("máx", 12, CowTema.APAGADO))
		hl.add_child(_campo_texto(CowTipos.texto(pr["max"]) if pr.get("max") != null else "", func(t: String) -> void:
			if t.strip_edges() == "":
				pr.erase("max")
			else:
				pr["max"] = t.replace(",", ".").to_float()
			lg.mudou.emit(), 54, "O maior valor que ela pode ter (vazio = sem limite)"))
		mais.add_child(hl)
	if tipo == "opcao":
		mais.add_child(CowTema.rotulo("opções (separe com |)", 12, CowTema.APAGADO))
		mais.add_child(_campo_texto("|".join(pr.get("opcoes", [])), func(t: String) -> void:
			var ops := []
			for o in t.split("|", false):
				ops.append(o.strip_edges())
			pr["opcoes"] = ops
			if not ops.has(pr.get("inicial")):
				pr["inicial"] = ops[0] if not ops.is_empty() else ""
			lg.atualizar_tudo(), 200, "Ex.: primavera|verão|outono|inverno"))
	var calcs := [""]
	var oc := OptionButton.new()
	oc.add_item("(guardada, não calculada)")
	for k in lg.projeto.caixinhas:
		var cx: CowGrafo = lg.projeto.caixinhas[k]
		if not cx.fluxo:
			oc.add_item("calculada por: " + cx.nome)
			calcs.append(k)
	oc.selected = maxi(calcs.find(pr.get("calculo", "")), 0)
	oc.tooltip_text = "Calculada: em vez de guardar um valor, a propriedade é sempre a conta de uma caixinha de cálculo sua (ela recebe a entidade na entrada \"entidade\")."
	oc.item_selected.connect(func(k: int) -> void:
		if calcs[k] == "":
			pr.erase("calculo")
		else:
			pr["calculo"] = calcs[k]
		lg.mudou.emit())
	mais.add_child(oc)
	return pc


## O que existe quando o jogo começa.
static func montar_comeco(dir: VBoxContainer, lg: CowLogica) -> void:
	var p := lg.projeto
	var mid := lg.mundo_id if p.mundos.has(lg.mundo_id) else p.mundo_inicial
	if mid == "" or not p.mundos.has(mid):
		mid = "inicio" if mid == "" else mid
		if not p.mundos.has(mid):
			p.mundos[mid] = {"id": mid, "nome": "Início", "entidades": []}
		if p.mundo_inicial == "":
			p.mundo_inicial = mid
	var w: Dictionary = p.mundos[mid]
	var ents: Array = w["entidades"]
	dir.add_child(CowTema.titulo("Começo do jogo"))
	dir.add_child(CowTema.rotulo("Quem existe no começo", 19))
	dir.add_child(CowTema.rotulo("no mundo \"%s\"%s" % [w.get("nome", mid), "  (onde o jogo começa)" if mid == p.mundo_inicial else ""], 13, CowTema.AMBAR))
	dir.add_child(CowTema.explica("Estas entidades já existem quando o jogo começa (e quando você aperta ▶ Rodar no laboratório). Lá dentro das regras, \"Criar entidade\" faz nascer outras."))
	var ids := []
	var nomes := []
	for k in p.modelos:
		if k != CowProjeto.MUNDO:
			ids.append(k)
			nomes.append(p.modelos[k]["nome"])
	if ids.is_empty():
		dir.add_child(CowTema.explica("Crie um modelo primeiro (\"+ Modelo\")."))
		return
	for i in ents.size():
		var e: Dictionary = ents[i]
		if e.get("props", {}).get("posicao") is Vector3:
			continue
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA, 8, 8))
		var hb := _linha()
		pc.add_child(hb)
		var ob := OptionButton.new()
		for n in nomes:
			ob.add_item(n)
		ob.selected = maxi(ids.find(p.resolver_modelo(str(e.get("modelo", "")))), 0)
		ob.item_selected.connect(func(k: int) -> void:
			e["modelo"] = ids[k]
			lg.mudou.emit())
		hb.add_child(ob)
		var nm := _campo_texto(str(e.get("nome", "")), func(t: String) -> void:
			e["nome"] = t
			lg.mudou.emit(), 90, "Nome (opcional)")
		nm.placeholder_text = "nome"
		hb.add_child(nm)
		var sb := SpinBox.new()
		sb.min_value = 1
		sb.max_value = 100000
		sb.value = int(e.get("quantidade", 1))
		sb.tooltip_text = "Quantas iguais"
		sb.value_changed.connect(func(v: float) -> void:
			e["quantidade"] = int(v)
			lg.mudou.emit())
		hb.add_child(sb)
		var x := CowTema.botao("✕", "Tirar do começo")
		x.pressed.connect(func() -> void:
			ents.remove_at(i)
			lg.atualizar_tudo())
		hb.add_child(x)
		dir.add_child(pc)
	var no_mapa := ents.filter(func(e: Dictionary) -> bool: return e.get("props", {}).get("posicao") is Vector3).size()
	if no_mapa > 0:
		dir.add_child(CowTema.explica("E mais %d com lugar no mapa: essas se arrumam no espaço Mundo." % no_mapa))
	var b := CowTema.botao("+ Pôr no começo", "Mais uma entidade existindo no começo do jogo")
	b.pressed.connect(func() -> void:
		ents.append({"modelo": ids[0], "nome": "", "quantidade": 1, "props": {}})
		lg.atualizar_tudo())
	dir.add_child(b)
