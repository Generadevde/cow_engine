class_name CowLaboratorio
extends PanelContainer
## O laboratório embaixo do Estúdio de Lógica: roda o jogo do projeto sem sair do estúdio,
## mostra as entidades com os valores mudando, o registro, os problemas e o passo a passo.

var logica: CowLogica
var sim: CowSim
var rodando := false
var velocidade := 1.0

var _b_rodar: Button
var _relogio: Label
var _abas: TabContainer
var _ents: Tree
var _registro: ItemList
var _problemas: ItemList
var _passos: ItemList
var _acender: CheckBox
var _evento: LineEdit
var _dica: Label
var _t_atualizar := 0.0
## Os botões de rodar: o Estúdio de Lógica põe na barrinha do painel de baixo (dá para rodar com ele fechado).
var barra: HBoxContainer
signal quer_abrir  ## rodou: o painel de baixo abre sozinho
var _abertos := {}  ## entidades abertas na árvore
var _rastro_mostrado: Array = []
var _vistos_avisos := 0


func _ready() -> void:
	var vb := VBoxContainer.new()
	add_child(vb)
	var hb := HBoxContainer.new()
	barra = hb
	vb.add_child(hb)
	_b_rodar = CowTema.botao("▶ Rodar", "Roda as regras do projeto aqui mesmo. Você pode mexer nas caixinhas com tudo rodando.", CowTema.VERDE)
	_b_rodar.pressed.connect(func() -> void:
		if rodando:
			pausar()
		else:
			rodar())
	hb.add_child(_b_rodar)
	var bp := CowTema.botao("⏭", "Próximo acontecimento: avança só até a próxima coisa acontecer e mostra, no Passo a passo, cada caixinha que rodou, na ordem, com os valores.")
	bp.pressed.connect(func() -> void:
		quer_abrir.emit()
		proximo())
	hb.add_child(bp)
	var br := CowTema.botao("↺", "Recomeçar: volta para o começo do jogo. Use depois de criar regras novas ou mudar quem existe no começo.")
	br.pressed.connect(recomecar)
	hb.add_child(br)
	var ov := OptionButton.new()
	ov.tooltip_text = "Velocidade do tempo do jogo"
	var vel := [1.0, 5.0, 30.0, 300.0, 3000.0]
	for v in vel:
		ov.add_item("%s×" % CowTipos.texto(v))
	ov.item_selected.connect(func(i: int) -> void: velocidade = vel[i])
	hb.add_child(ov)
	_relogio = CowTema.rotulo("parado", 13, CowTema.APAGADO)
	_relogio.custom_minimum_size.x = 120
	_relogio.clip_text = true
	hb.add_child(_relogio)
	_acender = CheckBox.new()
	_acender.text = "Acender as caixinhas que rodam"
	_acender.button_pressed = true
	_acender.tooltip_text = "Com o jogo rodando, as caixinhas do quadro piscam quando rodam."
	var testes := VBoxContainer.new()
	testes.name = "Testes"
	testes.add_child(_acender)
	var hev := HBoxContainer.new()
	testes.add_child(hev)
	testes.add_child(CowTema.explica("Emitir um evento: como se alguém tivesse avisado todas as entidades (para testar uma regra que começa com \"Ao receber\")."))
	_evento = LineEdit.new()
	_evento.placeholder_text = "nome do evento"
	_evento.custom_minimum_size.x = 180
	_evento.tooltip_text = "Para testar: emite este evento para todos, como se alguém tivesse emitido."
	hev.add_child(_evento)
	var be := CowTema.botao("Emitir", "Emite o evento escrito ao lado, para todas as entidades")
	be.pressed.connect(func() -> void:
		if sim == null:
			recomecar()
		if _evento.text.strip_edges() != "":
			sim.emitir(_evento.text.strip_edges())
			sim.avancar(0.0)
			_atualizar(true))
	hev.add_child(be)

	_abas = TabContainer.new()
	_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_abas)
	_ents = Tree.new()
	_ents.name = "Entidades"
	_ents.columns = 2
	_ents.hide_root = true
	_ents.set_column_expand_ratio(0, 1)
	_ents.set_column_expand_ratio(1, 2)
	_ents.item_collapsed.connect(func(it: TreeItem) -> void:
		var e: Variant = it.get_metadata(0)
		if e is int:
			_abertos[e] = not it.collapsed)
	_ents.item_edited.connect(_editou_valor)
	_abas.add_child(_ents)
	_registro = ItemList.new()
	_registro.name = "Registro"
	_abas.add_child(_registro)
	_problemas = ItemList.new()
	_problemas.name = "Problemas"
	_problemas.item_activated.connect(_ir_para_problema)
	_problemas.item_selected.connect(_ir_para_problema)
	_abas.add_child(_problemas)
	var pv := VBoxContainer.new()
	pv.name = "Passo a passo"
	_abas.add_child(pv)
	var hp := HBoxContainer.new()
	pv.add_child(hp)
	var ba := CowTema.botao("◀", "Caixinha anterior")
	ba.pressed.connect(func() -> void: _andar_passo(-1))
	hp.add_child(ba)
	var bn := CowTema.botao("▶", "Próxima caixinha")
	bn.pressed.connect(func() -> void: _andar_passo(1))
	hp.add_child(bn)
	var ex := CowTema.explica("Aperte \"⏭ Próximo acontecimento\" e depois ande por aqui: cada linha é uma caixinha que rodou. Clique para ver os valores no painel da direita.")
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp.add_child(ex)
	_passos = ItemList.new()
	_passos.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_passos.item_selected.connect(_mostrar_passo)
	pv.add_child(_passos)
	_abas.add_child(testes)
	_dica = CowTema.explica("")
	vb.add_child(_dica)


func rodar() -> void:
	if sim == null:
		recomecar()
	quer_abrir.emit()
	rodando = true
	_b_rodar.text = "❚❚ Pausar"


func pausar() -> void:
	rodando = false
	_b_rodar.text = "▶ Rodar"


func parar() -> void:
	pausar()
	sim = null
	_abertos.clear()
	if _ents:
		_ents.clear()
		_registro.clear()
		_problemas.clear()
		_passos.clear()
		_relogio.text = "parado"


func recomecar() -> void:
	var estava := rodando
	parar()
	sim = CowSim.new(logica.projeto, 1)
	sim.registrou.connect(func(l: String) -> void:
		if _registro.item_count > 400:
			_registro.remove_item(0)
		_registro.add_item(l)
		_registro.ensure_current_is_visible())
	sim.iniciar(logica.mundo_id)
	_atualizar(true)
	if estava:
		rodar()


## Avança até a próxima coisa marcada e grava cada caixinha que rodou.
func proximo() -> void:
	if sim == null:
		recomecar()
	pausar()
	sim.rastrear = true
	sim.rastro.clear()
	var t := sim.proximo_instante()
	sim.avancar(maxf(t - sim.tempo, 0.0) if t >= 0.0 else 1.0)
	sim.rastrear = false
	_rastro_mostrado = sim.rastro.duplicate()
	sim.rastro.clear()
	_passos.clear()
	for r: Dictionary in _rastro_mostrado:
		var g: CowGrafo = logica.projeto.regras.get(r["grafo"], logica.projeto.caixinhas.get(r["grafo"]))
		var nome_no := ""
		if g and g.nos.has(r["no"]):
			nome_no = logica.projeto.meta(g, g.nos[r["no"]])["nome"]
		var quem: CowEntidade = sim.achar(r["ent"])
		var resumo := ""
		for k in r["saidas"]:
			resumo += "  %s = %s" % [k, CowTipos.texto(r["saidas"][k])]
		_passos.add_item("%s › %s  (%s)%s" % [g.nome if g else r["grafo"], nome_no, sim.rotulo(quem) if quem else "#%d" % r["ent"], resumo])
	_abas.current_tab = 3
	if _passos.item_count > 0:
		_passos.select(0)
		_mostrar_passo(0)
	else:
		_dica.text = "Nada aconteceu até %s. Nenhuma regra estava marcada para rodar." % _hora()
	_atualizar(true)


func _andar_passo(d: int) -> void:
	if _passos.item_count == 0:
		return
	var s := _passos.get_selected_items()
	var i := clampi((s[0] if not s.is_empty() else -1) + d, 0, _passos.item_count - 1)
	_passos.select(i)
	_passos.ensure_current_is_visible()
	_mostrar_passo(i)


func _mostrar_passo(i: int) -> void:
	if i >= _rastro_mostrado.size():
		return
	var r: Dictionary = _rastro_mostrado[i]
	var tipo := "regra" if logica.projeto.regras.has(r["grafo"]) else "caixinha"
	logica.mostrar_no(tipo, r["grafo"], r["no"], {"lidos": r["lidos"], "saidas": r["saidas"]})


func _hora() -> String:
	return "dia %d, %02d h  (%s s)" % [sim.dia(), sim.hora(), CowTipos.texto(snappedf(sim.tempo, 0.1))] if sim else "parado"


func _process(delta: float) -> void:
	if sim == null:
		return
	if rodando:
		sim.rastrear = _acender.button_pressed and logica.grafo != null
		sim.avancar(delta * velocidade)
		if sim.rastrear:
			var ids := []
			for r: Dictionary in sim.rastro:
				if r["grafo"] == logica.grafo.id:
					ids.append(r["no"])
			sim.rastro.clear()
			logica.acender_nos(logica.grafo.id, ids)
	_t_atualizar -= delta
	if _t_atualizar <= 0.0:
		_t_atualizar = 0.3
		_atualizar(false)


func _atualizar(tudo: bool) -> void:
	if sim == null:
		return
	_relogio.text = _hora() + ("" if rodando else "  · pausado")
	if sim.avisos.size() != _vistos_avisos:
		_vistos_avisos = sim.avisos.size()
		_problemas.clear()
		for a: Dictionary in sim.avisos:
			_problemas.add_item("dia %d: %s" % [int(a["tempo"] / sim.segundos_por_dia()) + 1, a["texto"]])
		_abas.set_tab_title(2, "Problemas (%d)" % sim.avisos.size())
	if not tudo and not _abas.current_tab == 0:
		return
	if _ents.has_focus() and not tudo:
		return
	_ents.clear()
	var raiz := _ents.create_item()
	var lista: Array = [sim.mundo] + sim.entidades.values()
	var n := 0
	for e: CowEntidade in lista:
		n += 1
		if n > 300:
			var mais := _ents.create_item(raiz)
			mais.set_text(0, "… e mais %d" % (lista.size() - 300))
			break
		var it := _ents.create_item(raiz)
		it.set_text(0, sim.rotulo(e) if e != sim.mundo else "🌐 Mundo")
		it.set_metadata(0, e.id)
		var est: Variant = e.props.get("estado")
		it.set_text(1, ("estado: " + str(est)) if est is String and est != "" else "")
		it.set_custom_color(1, CowTema.APAGADO)
		it.collapsed = not _abertos.get(e.id, lista.size() <= 6)
		var nomes := e.props.keys()
		nomes.sort()
		for k in nomes:
			var c := _ents.create_item(it)
			c.set_text(0, k)
			c.set_custom_color(0, CowTema.APAGADO)
			c.set_text(1, CowTipos.texto(sim.ler(e, k)))
			c.set_metadata(1, [e.id, k])
			var v: Variant = e.props[k]
			c.set_editable(1, v is float or v is String or v is bool)
			c.set_tooltip_text(1, "Clique duas vezes para mudar o valor agora")
	if lista.size() <= 1:
		var it := _ents.create_item(raiz)
		it.set_text(0, "Ninguém no mundo ainda. Ponha entidades em \"Começo do jogo\" (lista da esquerda) e aperte ↺ Recomeçar.")
		it.set_custom_color(0, CowTema.APAGADO)


func _editou_valor() -> void:
	var it := _ents.get_edited()
	if it == null or sim == null:
		return
	var md: Variant = it.get_metadata(1)
	if not (md is Array):
		return
	var e := sim.achar(md[0])
	if e == null:
		return
	var antes: Variant = e.props.get(md[1])
	var t := it.get_text(1)
	var novo: Variant = t
	if antes is float:
		novo = t.replace(",", ".").to_float()
	elif antes is bool:
		novo = t == "sim" or t == "true" or t == "1"
	sim.mudar(e, md[1], novo)
	sim.avancar(0.0)
	_atualizar(true)


func _ir_para_problema(i: int) -> void:
	if sim == null or i >= sim.avisos.size():
		return
	var a: Dictionary = sim.avisos[i]
	if a["grafo"] != "" and a["no"] != "":
		var tipo := "regra" if logica.projeto.regras.has(a["grafo"]) else "caixinha"
		logica.mostrar_no(tipo, a["grafo"], a["no"])
