class_name CowLogica
extends VBoxContainer
## O Estúdio de Lógica: à esquerda o que existe no projeto, no meio o quadro de caixinhas,
## à direita os detalhes do que está escolhido, e embaixo o laboratório para testar na hora.

signal mudou  ## o projeto mudou (para salvar)
signal recado(texto: String)

var projeto: CowProjeto
var mundo_id := ""  ## o mundo usado no laboratório e em "Quem existe no começo"
var grafo: CowGrafo
var vista: GraphEdit
var lab: CowLaboratorio
var busca: CowBusca

var _nos := {}  ## no_id -> CowNoVisual
var _arvore: Tree
var _dir: VBoxContainer
var _cab_nome: Label
var _cab_uso: Label
var _b_agrupar: Button
var _b_voltar: Button
var _desfazer := {}  ## grafo -> [instantâneos]
var _refazer := {}
var _pilha: Array = []  ## para voltar quando se abre uma caixinha por dentro
var _puxando: Array = []  ## [no, porta, "saida"|"entrada"] ao soltar um fio no vazio
var _onde_por := Vector2.ZERO
## "+ Depois disso…" nas frases: a caixinha nova entra entre esta e as que vinham depois.
var _inserir_depois := {}  ## {"no", "porta", "antigos": [nós]}
var _acesos := {}  ## no_id -> segundos que ainda fica aceso
var _escolha_esq := {}  ## o que está escolhido na lista da esquerda
var _problemas: Array = []
var _no_escolhido := ""
var _valores_passo := {}  ## para o passo a passo: {"lidos", "saidas"} do nó mostrado
var _marcando := false
var _abas_regras: TabBar
var _abertas: Array = []  ## [tipo, id] de cada aba
var _busca_regra: LineEdit
var _achados: Array = []
var _i_achado := -1
var _zoom_l: Button
var _b_palavras: Button
var _b_palavras_grande: Button
var _palavras: PanelContainer
var _palavras_vb: VBoxContainer
var _modo_palavras := "fechado"  ## "fechado", "lado" (ao lado do quadro) ou "grande" (no lugar dele)
var _legenda: HBoxContainer
var _molduras := {}  ## id do grupo -> GraphFrame
var _notas_vis: Array = []  ## os comentários no quadro
var area: CowArea  ## as regiões (explorador, quadro, inspetor, laboratório embaixo)


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	var esq := _painel_esquerdo()
	var meio := _meio()
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(pc)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(_dir)
	lab = CowLaboratorio.new()
	lab.logica = self
	add_child(esq)
	add_child(meio)
	add_child(sc)
	add_child(lab)
	area = CowArea.montar(self, "Lógica", esq, meio, sc, lab, "Laboratório", {"baixo": 270.0})
	# os botões de rodar ficam na barrinha: dá para rodar com o laboratório fechado
	lab.barra.get_parent().remove_child(lab.barra)
	area.baixo_extra.add_child(lab.barra)
	lab.quer_abrir.connect(func() -> void: area.abrir("baixo", true))
	busca = CowBusca.new()
	add_child(busca)
	busca.escolheu.connect(_por_caixinha)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	if not p.mundos.has(mundo_id):
		mundo_id = p.mundo_inicial
	_desfazer.clear()
	_refazer.clear()
	_pilha.clear()
	grafo = null
	lab.parar()
	_atualizar_lista()
	var primeiro := ""
	for k in projeto.regras:
		primeiro = k
		break
	if primeiro != "":
		abrir_grafo("regra", primeiro)
	else:
		_limpar_vista()
		_mostrar_dir()


# --- montagem ------------------------------------------------------------------------

func _painel_esquerdo() -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = 250
	var vb := VBoxContainer.new()
	pc.add_child(vb)
	vb.add_child(CowTema.titulo("Projeto"))
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var bm := CowTema.botao("+ Modelo", "Um modelo é um tipo de coisa do jogo: Pessoa, Lobo, Vila, Espada, Reino… Toda entidade nasce de um modelo.")
	bm.pressed.connect(_novo_modelo)
	hb.add_child(bm)
	var br := CowTema.botao("+ Regra", "Uma regra diz o que acontece com um modelo: quando algo acontece (evento), faça isto.")
	br.pressed.connect(_nova_regra)
	hb.add_child(br)
	var bc := CowTema.botao("+ Caixinha", "Uma caixinha sua, feita de outras caixinhas, para usar em qualquer regra. Dica: dá para escolher caixinhas no quadro e apertar \"Fazer caixinha\".")
	bc.pressed.connect(_nova_caixinha)
	hb.add_child(bc)
	var bpo := CowTema.botao("⚡ Poder", "Poder rápido: um formulário (tipo, recarga, custo, dano, alcance, efeitos, sons, tecla) que vira caixinhas prontas para mudar")
	bpo.pressed.connect(abrir_poder)
	hb.add_child(bpo)
	_arvore = Tree.new()
	_arvore.hide_root = true
	_arvore.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arvore.item_selected.connect(_escolheu_na_lista)
	vb.add_child(_arvore)
	vb.add_child(CowTema.explica("Clique numa regra ou caixinha para abrir no quadro. Clique num modelo para ver as propriedades dele."))
	return pc


func _meio() -> Control:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	# as regras e caixinhas abertas, em abas (como num navegador)
	var ha := HBoxContainer.new()
	vb.add_child(ha)
	_abas_regras = TabBar.new()
	_abas_regras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_abas_regras.tab_close_display_policy = TabBar.CLOSE_BUTTON_SHOW_ALWAYS
	_abas_regras.clip_tabs = true
	_abas_regras.max_tab_width = 220
	_abas_regras.focus_mode = Control.FOCUS_NONE
	_abas_regras.tab_clicked.connect(func(i: int) -> void:
		if i >= 0 and i < _abertas.size():
			var x: Array = _abertas[i]
			if grafo == null or grafo.id != x[1] or grafo.tipo != x[0]:
				_pilha.clear()
				abrir_grafo(x[0], x[1]))
	_abas_regras.tab_close_pressed.connect(_fechar_aba)
	ha.add_child(_abas_regras)
	var bnr := CowTema.botao_icone("mais", "Regra nova")
	bnr.pressed.connect(_nova_regra)
	ha.add_child(bnr)
	# a barra do quadro: onde está, procurar, pôr caixinha, zoom, enquadrar, organizar e mais
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 4)
	vb.add_child(cab)
	_b_voltar = CowTema.botao("‹ Voltar", "Volta para onde você estava antes de abrir esta caixinha")
	_b_voltar.visible = false
	_b_voltar.pressed.connect(_voltar)
	cab.add_child(_b_voltar)
	_cab_nome = CowTema.rotulo("", 14)
	_cab_nome.visible = false  # o nome está na aba
	cab.add_child(_cab_nome)
	_cab_uso = CowTema.rotulo("", 13, CowTema.APAGADO)
	_cab_uso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cab_uso.clip_text = true
	_cab_uso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cab_uso.custom_minimum_size.x = 40
	cab.add_child(_cab_uso)
	_busca_regra = LineEdit.new()
	_busca_regra.placeholder_text = "Procurar na regra…"
	_busca_regra.right_icon = CowTema.icone("busca")
	_busca_regra.custom_minimum_size.x = 150
	_busca_regra.clear_button_enabled = true
	_busca_regra.tooltip_text = "Acha as caixinhas pelo nome ou pelo que está escrito nelas. Enter vai para a próxima."
	_busca_regra.text_changed.connect(func(_t: String) -> void: _procurar_na_regra(false))
	_busca_regra.text_submitted.connect(func(_t: String) -> void: _procurar_na_regra(true))
	cab.add_child(_busca_regra)
	var bp := CowTema.botao("+ Caixinha", "Abre a lista de caixinhas (ou aperte Espaço no quadro, ou clique com o botão direito)", CowTema.DESTAQUE)
	bp.pressed.connect(func() -> void:
		_puxando = []
		_onde_por = (vista.scroll_offset + vista.size * 0.4) / vista.zoom
		_abrir_busca(vista.get_screen_position() + vista.size * 0.3))
	cab.add_child(bp)
	var zm := HBoxContainer.new()
	zm.add_theme_constant_override("separation", 0)
	cab.add_child(zm)
	var bz1 := CowTema.botao_icone("zoom_menos", "Afastar (roda do mouse)")
	bz1.pressed.connect(func() -> void: _zoom_para(vista.zoom / 1.2))
	zm.add_child(bz1)
	_zoom_l = Button.new()
	_zoom_l.flat = true
	_zoom_l.focus_mode = Control.FOCUS_NONE
	_zoom_l.text = "100%"
	_zoom_l.custom_minimum_size.x = 52
	_zoom_l.tooltip_text = "Clique: volta para 100%"
	_zoom_l.pressed.connect(func() -> void: _zoom_para(1.0))
	zm.add_child(_zoom_l)
	var bz2 := CowTema.botao_icone("zoom_mais", "Aproximar (roda do mouse)")
	bz2.pressed.connect(func() -> void: _zoom_para(vista.zoom * 1.2))
	zm.add_child(bz2)
	var be := CowTema.botao_icone("enquadrar", "Enquadrar todas as caixinhas (F)")
	be.pressed.connect(enquadrar)
	cab.add_child(be)
	var bc := CowTema.botao_icone("centralizar", "Centralizar a regra (ou as escolhidas), sem mudar o zoom")
	bc.pressed.connect(centralizar)
	cab.add_child(bc)
	var bo := CowTema.botao("Organizar", "Arruma as caixinhas em colunas, seguindo os fios. As escolhidas, ou todas se nenhuma estiver escolhida. Dá para desfazer.")
	bo.icon = CowTema.icone("organizar")
	bo.pressed.connect(organizar)
	cab.add_child(bo)
	_b_palavras = CowTema.botao_icone("palavras", "Em palavras: a regra escrita em frases (abre ao lado; de novo, grande; de novo, fecha)", true)
	_b_palavras.pressed.connect(func() -> void:
		mudar_palavras({"fechado": "lado", "lado": "grande", "grande": "fechado"}[_modo_palavras]))
	cab.add_child(_b_palavras)
	var mm := MenuButton.new()
	mm.icon = CowTema.icone("mais_opcoes")
	mm.flat = true
	mm.tooltip_text = "Mais: agrupar, comentário, fazer caixinha, legenda das cores"
	var pm := mm.get_popup()
	pm.add_item("Agrupar as escolhidas…   Ctrl + G", 1)
	pm.add_item("Comentário novo", 2)
	pm.add_item("Fazer caixinha com as escolhidas…", 3)
	pm.add_separator()
	pm.add_check_item("Mostrar o minimapa", 5)
	pm.add_item("Legenda das cores", 4)
	pm.id_pressed.connect(_menu_mais)
	mm.about_to_popup.connect(func() -> void:
		pm.set_item_checked(pm.get_item_index(5), vista.minimap_enabled)
		pm.set_item_disabled(pm.get_item_index(1), _escolhidos().size() < 1)
		pm.set_item_disabled(pm.get_item_index(3), _escolhidos().is_empty()))
	cab.add_child(mm)
	_b_agrupar = CowTema.botao("Fazer caixinha", "")  # o "Fazer caixinha" mora no menu ⋯ (fica aqui para quem já usa)
	_b_agrupar.disabled = true
	_b_agrupar.visible = false
	cab.add_child(_b_agrupar)
	vista = GraphEdit.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vista.right_disconnects = true
	vista.snapping_enabled = true
	vista.snapping_distance = 20
	vista.minimap_enabled = bool(CowPreferencias.ler("logica_minimapa", false))
	vista.minimap_size = Vector2(160, 100)
	vista.show_arrange_button = false
	vista.show_menu = false
	vista.zoom_min = 0.3
	vista.zoom_max = 2.0
	vista.connection_lines_thickness = 3.0
	vista.connection_lines_curvature = 0.6
	for a in CowNoVisual.TIPO_INT:
		for b in CowNoVisual.TIPO_INT:
			if a != b and CowTipos.compativel(a, b):
				vista.add_valid_connection_type(CowNoVisual.TIPO_INT[a], CowNoVisual.TIPO_INT[b])
	vista.connection_request.connect(_ligar)
	vista.disconnection_request.connect(_desligar)
	vista.connection_to_empty.connect(_soltou_de_saida)
	vista.connection_from_empty.connect(_soltou_de_entrada)
	vista.delete_nodes_request.connect(_apagar_nos)
	vista.popup_request.connect(func(pos: Vector2) -> void:
		_puxando = []
		_onde_por = (pos + vista.scroll_offset) / vista.zoom
		_abrir_busca(vista.get_screen_position() + pos))
	vista.duplicate_nodes_request.connect(_duplicar)
	vista.end_node_move.connect(_guardar_posicoes)
	vista.node_selected.connect(func(_n: Node) -> void: _escolha_mudou())
	vista.node_deselected.connect(func(_n: Node) -> void: _escolha_mudou())
	vista.gui_input.connect(_teclas_do_quadro)
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 8)
	vb.add_child(corpo)
	corpo.add_child(vista)
	# a legenda das cinco cores, num canto do quadro
	_legenda = HBoxContainer.new()
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda.add_theme_constant_override("separation", 10)
	for p: String in CowTema.PAPEIS:
		var l := CowTema.rotulo("● " + p, 11, Color(CowTema.PAPEIS[p], 0.85))
		l.tooltip_text = CowTema.NOMES_PAPEIS[p]
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		_legenda.add_child(l)
	vista.add_child(_legenda)
	_legenda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	# "Em palavras": ao lado do quadro, ou grande no lugar dele
	_palavras = PanelContainer.new()
	_palavras.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, Color.TRANSPARENT, 10, 10))
	_palavras.custom_minimum_size.x = 320
	_palavras.visible = false
	var vp := VBoxContainer.new()
	_palavras.add_child(vp)
	var hp := HBoxContainer.new()
	vp.add_child(hp)
	var tp := CowTema.rotulo("Em palavras", 14)
	tp.add_theme_font_override("font", CowTema.fonte_forte())
	tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp.add_child(tp)
	_b_palavras_grande = CowTema.botao_icone("expandir", "Grande (no lugar do quadro) / ao lado", true)
	_b_palavras_grande.pressed.connect(func() -> void: mudar_palavras("lado" if _modo_palavras == "grande" else "grande"))
	hp.add_child(_b_palavras_grande)
	var bxp := CowTema.botao_icone("fechar", "Fechar as palavras")
	bxp.pressed.connect(func() -> void: mudar_palavras("fechado"))
	hp.add_child(bxp)
	var sp := ScrollContainer.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vp.add_child(sp)
	_palavras_vb = VBoxContainer.new()
	_palavras_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.add_child(_palavras_vb)
	corpo.add_child(_palavras)
	_modo_palavras = str(CowPreferencias.ler("logica_palavras", "fechado"))
	mudar_palavras.call_deferred(_modo_palavras)
	return vb


# --- lista da esquerda ---------------------------------------------------------------

func _atualizar_lista() -> void:
	_arvore.clear()
	var raiz := _arvore.create_item()
	var sec := func(t: String, dica: String) -> TreeItem:
		var it := _arvore.create_item(raiz)
		it.set_text(0, t)
		it.set_selectable(0, false)
		it.set_custom_color(0, CowTema.APAGADO)
		it.set_tooltip_text(0, dica)
		return it
	var sm: TreeItem = sec.call("MODELOS DE ENTIDADE", "Os tipos de coisa do jogo")
	var ids := projeto.modelos.keys()
	ids.erase(CowProjeto.MUNDO)
	ids.push_front(CowProjeto.MUNDO)
	for k in ids:
		var m: Dictionary = projeto.modelos[k]
		var it := _arvore.create_item(sm)
		var her: String = m.get("herda", "")
		it.set_text(0, ("🌐 " if k == CowProjeto.MUNDO else "") + m["nome"] + (("  ← " + projeto.modelos[her]["nome"]) if her != "" and projeto.modelos.has(her) else ""))
		it.set_tooltip_text(0, "O mundo: guarda o que vale para o jogo inteiro." if k == CowProjeto.MUNDO else "%d propriedades, %d regras" % [m["propriedades"].size(), m["regras"].size()])
		it.set_metadata(0, {"tipo": "modelo", "id": k})
	var sr: TreeItem = sec.call("REGRAS", "O que acontece no jogo")
	for k in projeto.regras:
		var it := _arvore.create_item(sr)
		var dono := _donos_da_regra(k)
		it.set_text(0, projeto.regras[k].nome + ("  · " + dono if dono != "" else "  · (solta)"))
		it.set_tooltip_text(0, projeto.regras[k].descricao)
		it.set_metadata(0, {"tipo": "regra", "id": k})
	var sc: TreeItem = sec.call("MINHAS CAIXINHAS", "Caixinhas que você fez")
	for k in projeto.caixinhas:
		var it := _arvore.create_item(sc)
		var cx: CowGrafo = projeto.caixinhas[k]
		it.set_text(0, "▣ " + cx.nome)
		it.set_tooltip_text(0, cx.descricao)
		it.set_metadata(0, {"tipo": "caixinha", "id": k})
	var sw: TreeItem = sec.call("COMEÇO DO JOGO", "O que já existe quando o jogo começa")
	var it := _arvore.create_item(sw)
	it.set_text(0, "Quem existe no começo")
	it.set_metadata(0, {"tipo": "comeco", "id": ""})
	var ic := _arvore.create_item(sw)
	ic.set_text(0, "Controles e física")
	ic.set_tooltip_text(0, "Ações (pular, atacar...) ligadas a teclas, controle de videogame e mouse; gravidade do mundo")
	ic.set_metadata(0, {"tipo": "controles", "id": ""})
	var sd: TreeItem = sec.call("DADOS", "Bancos de dados (tabelas) e os saves")
	for k: String in projeto.bancos:
		var ib := _arvore.create_item(sd)
		ib.set_text(0, "▦ " + str(projeto.bancos[k].get("nome", k)))
		ib.set_tooltip_text(0, "%d linhas" % (projeto.bancos[k].get("linhas", []) as Array).size())
		ib.set_metadata(0, {"tipo": "banco", "id": k})
	var inb := _arvore.create_item(sd)
	inb.set_text(0, "+ Banco de dados")
	inb.set_custom_color(0, CowTema.AMBAR)
	inb.set_tooltip_text(0, "Uma tabela que você preenche (itens, inimigos, receitas) e as regras leem")
	inb.set_metadata(0, {"tipo": "novo_banco", "id": ""})
	var isv := _arvore.create_item(sd)
	isv.set_text(0, "Saves deste projeto")
	isv.set_metadata(0, {"tipo": "saves", "id": ""})
	if grafo:
		_marcar_na_lista()


## Marca na lista o que está escolhido (sem disparar a escolha de novo).
func _marcar_na_lista() -> void:
	var alvo := _escolha_esq
	if alvo.is_empty() and grafo:
		alvo = {"tipo": grafo.tipo, "id": grafo.id}
	var it := _arvore.get_root().get_first_child() if _arvore.get_root() else null
	while it:
		var c := it.get_first_child()
		while c:
			var md: Variant = c.get_metadata(0)
			if md is Dictionary and md["id"] == alvo.get("id") and md["tipo"] == alvo.get("tipo"):
				_marcando = true
				c.select(0)
				_marcando = false
				return
			c = c.get_next()
		it = it.get_next()


func _donos_da_regra(rid: String) -> String:
	var r := []
	for k in projeto.modelos:
		if projeto.modelos[k]["regras"].has(rid):
			r.append(projeto.modelos[k]["nome"])
	return ", ".join(r)


func _escolheu_na_lista() -> void:
	if _marcando:
		return
	var it := _arvore.get_selected()
	if it == null or not (it.get_metadata(0) is Dictionary):
		return
	var md: Dictionary = it.get_metadata(0)
	if md["tipo"] == "novo_banco":
		CowPainelDados.novo_banco.call_deferred(self)
		return
	_escolha_esq = md
	match md["tipo"]:
		"regra", "caixinha":
			if grafo == null or grafo.id != md["id"] or grafo.tipo != md["tipo"]:
				_pilha.clear()
				abrir_grafo(md["tipo"], md["id"])
			else:
				_mostrar_dir()
		_:
			_mostrar_dir()


## Escolhe algo do projeto (pelo explorador): abre a regra ou caixinha no quadro, ou mostra o modelo, o
## banco de dados, "Quem existe no começo", os controles ou os saves no inspetor.
func escolher_recurso(tipo: String, id: String) -> void:
	_escolha_esq = {"tipo": tipo, "id": id}
	match tipo:
		"regra", "caixinha":
			if grafo == null or grafo.id != id or grafo.tipo != tipo:
				_pilha.clear()
				abrir_grafo(tipo, id)
			else:
				_mostrar_dir()
		_:
			_mostrar_dir()
	if area and not area.aberta("dir"):
		area.abrir("dir", true)


## O nome do que está aberto (para o caminho no alto).
func elemento_atual() -> String:
	if _escolha_esq.get("tipo", "") == "modelo" and projeto and projeto.modelos.has(str(_escolha_esq["id"])):
		return str(projeto.modelos[_escolha_esq["id"]].get("nome", ""))
	if grafo:
		return ("Regra: " if grafo.tipo == "regra" else "Caixinha: ") + grafo.nome
	return ""


# --- abrir e desenhar o quadro -------------------------------------------------------

func abrir_grafo(tipo: String, id: String) -> void:
	var g: CowGrafo = projeto.regras.get(id) if tipo == "regra" else projeto.caixinhas.get(id)
	if g == null:
		return
	if grafo and grafo != g:
		_guardar_posicoes()
	grafo = g
	_escolha_esq = {"tipo": tipo, "id": id}
	_b_voltar.visible = not _pilha.is_empty()
	var ja := false
	for x: Array in _abertas:
		if x[0] == tipo and x[1] == id:
			ja = true
	if not ja:
		_abertas.append([tipo, id])
	_atualizar_abas()
	_redesenhar()
	_marcar_na_lista()
	_mostrar_dir()
	# ao abrir, mostra todas as caixinhas (nada de quadro "vazio" com tudo fora da vista)
	_enquadrar_depois()


func _limpar_vista() -> void:
	vista.clear_connections()
	for n in _nos.values():
		vista.remove_child(n)
		n.queue_free()
	_nos.clear()
	for f: Node in _molduras.values():
		vista.remove_child(f)
		f.queue_free()
	_molduras.clear()
	for nt: Node in _notas_vis:
		vista.remove_child(nt)
		nt.queue_free()
	_notas_vis.clear()
	_cab_nome.text = ""
	_cab_uso.text = ""


func _redesenhar() -> void:
	_limpar_vista()
	if grafo == null:
		return
	_cab_nome.text = ("▣ " if grafo.tipo == "caixinha" else "") + grafo.nome
	if grafo.tipo == "regra":
		var d := _donos_da_regra(grafo.id)
		_cab_uso.text = ("Regra · " + d) if d != "" else "Regra solta: prenda ela numa entidade (inspetor) para funcionar"
	else:
		_cab_uso.text = "Caixinha de %s · versão %d" % ["ação" if grafo.fluxo else "cálculo", grafo.versao]
	_atualizar_abas()
	for k: String in grafo.nos:
		_criar_visual(k)
	_desenhar_grupos()
	_desenhar_notas()
	_redesenhar_fios()
	_checar()
	_atualizar_palavras()


func _criar_visual(k: String) -> CowNoVisual:
	var nv := CowNoVisual.new()
	nv.montar(projeto, grafo, k, _sugestoes)
	nv.mudou_valor.connect(_valor_mudou)
	nv.abrir_por_dentro.connect(_abrir_caixinha_do_no)
	vista.add_child(nv)
	_nos[k] = nv
	return nv


func _redesenhar_fios() -> void:
	vista.clear_connections()
	for f: Array in grafo.fios:
		var a: CowNoVisual = _nos.get(f[0])
		var b: CowNoVisual = _nos.get(f[2])
		if a == null or b == null or not a.visible or not b.visible:
			continue  # dentro de um grupo recolhido: o fio não aparece
		var pa := a.portas_dir.find(f[1])
		var pb := b.portas_esq.find(f[3])
		if pa >= 0 and pb >= 0:
			vista.connect_node(f[0], pa, f[2], pb)
	for n: CowNoVisual in _nos.values():
		n.atualizar_fios(grafo)


func _checar() -> void:
	_problemas = projeto.checar(grafo) + _checar_nomes(grafo)
	var com := {}
	for p: Dictionary in _problemas:
		com[p["no"]] = true
	for k in _nos:
		var nv: CowNoVisual = _nos[k]
		nv.estilo(com.has(k))
		nv.tooltip_text = "%s — %s\n%s" % [nv.papel, CowTema.NOMES_PAPEIS[nv.papel], nv.m["desc"]]
		for p: Dictionary in _problemas:
			if p["no"] == k:
				nv.tooltip_text = "⚠ " + p["texto"] + "\n\n" + nv.m["desc"]


## Avisa nomes escritos que não batem com nada (ex.: "Fome" em vez de "fome").
func _checar_nomes(g: CowGrafo) -> Array:
	var r := []
	var props := {"posicao": true, "estado": true}
	for k in projeto.modelos:
		for p: Dictionary in projeto.modelos[k]["propriedades"]:
			props[p["nome"]] = true
	for k: String in g.nos:
		var no: Dictionary = g.nos[k]
		var m := projeto.meta(g, no)
		for e: Array in m["ent"]:
			var extra: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
			var v: Variant = no["v"].get(e[0], "")
			if not (v is String) or v == "" or not g.fonte(k, e[0]).is_empty():
				continue
			match extra.get("dica", ""):
				"prop":
					if not props.has(v) and no["op"] != "dado.mudar" and no["op"] != "dado.somar":
						var parecida := _parecido(v, props.keys())
						r.append({"no": k, "texto": "Nenhum modelo tem a propriedade \"%s\".%s Crie ela no modelo (clique no modelo na lista da esquerda) ou corrija o nome." % [v, (" Você quis dizer \"%s\"?" % parecida) if parecida != "" else ""]})
				"modelo":
					if projeto.resolver_modelo(v) == "":
						r.append({"no": k, "texto": "Não existe modelo chamado \"%s\". Crie com \"+ Modelo\" ou escolha um da lista ▾." % v})
	return r


func _parecido(v: String, nomes: Array) -> String:
	var a := CowBusca.sem_acento(v)
	for n in nomes:
		if CowBusca.sem_acento(n) == a:
			return n
	return ""


func _sugestoes(dica: String) -> Array:
	var r := []
	match dica:
		"prop":
			var vistos := {}
			for k in projeto.modelos:
				for p: Dictionary in projeto.modelos[k]["propriedades"]:
					if not vistos.has(p["nome"]):
						vistos[p["nome"]] = true
						r.append(["%s   (%s)" % [p["nome"], projeto.modelos[k]["nome"]], p["nome"]])
			r.append(["posicao   (onde está)", "posicao"])
			r.append(["estado   (o estado atual)", "estado"])
		"modelo":
			for k in projeto.modelos:
				if k != CowProjeto.MUNDO:
					r.append([projeto.modelos[k]["nome"], k])
		"liquido":
			for k: String in projeto.liquidos:
				var nlq: String = projeto.liquidos[k].get("nome", k)
				r.append([nlq, nlq])
		"clima":
			for k: String in projeto.climas:
				var ncl: String = projeto.climas[k].get("nome", k)
				r.append([ncl, ncl])
		"bioma":
			for k: String in projeto.biomas:
				var nbi: String = projeto.biomas[k].get("nome", k)
				r.append([nbi, nbi])
		"camada_ui":
			for c: Dictionary in projeto.camadas_ui:
				r.append([str(c.get("nome", "")), str(c.get("nome", ""))])
		"fila":
			for nm_f: String in ["Combate", "Partida", "Rodada de cartas"]:
				r.append([nm_f, nm_f])
		"caminho":
			for mid_c: String in projeto.mundos:
				for cm: Dictionary in projeto.mundos[mid_c].get("caminhos", []):
					r.append(["%s   (%s)" % [cm.get("nome", ""), projeto.mundos[mid_c].get("nome", mid_c)], str(cm.get("nome", ""))])
		"camera":
			for c: Dictionary in projeto.cameras.values():
				r.append(["%s   (sua)" % c.get("nome", ""), str(c.get("nome", ""))])
			for pr: Array in CowCamera.PRONTAS:
				r.append(["%s   (pronta)" % pr[0], str(pr[0])])
		"campo_camera":
			for kc: String in CowCamera.NOMES_CAMPOS:
				r.append(["%s   (%s)" % [CowCamera.NOMES_CAMPOS[kc], kc], kc])
		"mundo":
			for k: String in projeto.mundos:
				var nm: String = projeto.mundos[k].get("nome", k)
				r.append([nm, nm])
		"missao":
			for k: String in projeto.missoes:
				var nmi: String = projeto.missoes[k].get("nome", k)
				r.append([nmi, nmi])
		"banco":
			for k: String in projeto.bancos:
				var nb: String = projeto.bancos[k].get("nome", k)
				r.append([nb, nb])
		"coluna":
			var vcol := {}
			for b: Dictionary in projeto.bancos.values():
				for cn: String in CowBanco.colunas(b):
					if not vcol.has(cn):
						vcol[cn] = true
						r.append(["%s   (%s)" % [cn, b.get("nome", "")], cn])
		"save":
			var vs := {}
			for x: Dictionary in CowSalvar.lista(projeto):
				vs[str(x["espaco"])] = true
			for e0 in ["1", "2", "3", "automático"]:
				vs[e0] = true
			for e1: String in vs:
				r.append([e1, e1])
		"comportamento":
			var vc := {}
			for mt: Dictionary in projeto.mentes.values():
				for bn: String in CowMente.nomes_comportamentos(mt):
					if bn != "" and not vc.has(bn):
						vc[bn] = true
						r.append(["%s   (%s)" % [bn, mt.get("nome", "")], bn])
		"assunto", "grupo", "relacao":
			var vistos2 := {}
			var campo2 := "tipo" if dica == "relacao" else dica
			if dica == "relacao":
				for t0 in ["amizade", "medo", "respeito"]:
					vistos2[t0] = true
					r.append([t0, t0])
			for g: CowGrafo in projeto.regras.values() + projeto.caixinhas.values():
				for no: Dictionary in g.nos.values():
					if not str(no["op"]).begins_with("ia."):
						continue
					var x2: Variant = no["v"].get(campo2)
					if x2 is String and x2 != "" and not vistos2.has(x2):
						vistos2[x2] = true
						r.append([x2, x2])
			if dica == "assunto":
				for mt2: Dictionary in projeto.mentes.values():
					for b2: Dictionary in mt2.get("comportamentos", []):
						for c2: Dictionary in b2.get("consideracoes", []):
							var a2 := str(c2.get("assunto", ""))
							if c2.get("entrada") == "lembranca" and a2 != "" and not vistos2.has(a2):
								vistos2[a2] = true
								r.append([a2, a2])
		"evento", "estado":
			var vistos := {}
			var campo := "evento" if dica == "evento" else "estado"
			for g: CowGrafo in projeto.regras.values() + projeto.caixinhas.values():
				for no: Dictionary in g.nos.values():
					var x: Variant = no["v"].get(campo)
					if x is String and x != "" and not vistos.has(x):
						vistos[x] = true
						r.append([x, x])
			if dica == "estado":  # os comportamentos das mentes viram estados
				for mt3: Dictionary in projeto.mentes.values():
					for bn3: String in CowMente.nomes_comportamentos(mt3) + CowDecisao.acoes_usadas(mt3):
						if bn3 != "" and not vistos.has(bn3):
							vistos[bn3] = true
							r.append(["%s   (mente %s)" % [bn3, mt3.get("nome", "")], bn3])
		"tecla":
			for ac: Dictionary in projeto.controles.get("acoes", []):
				var an := str(ac.get("nome", "")).to_upper()
				if an != "":
					r.append(["%s   (ação: %s)" % [an, ", ".join(ac.get("entradas", []))], an])
			for t in ["E", "F", "Q", "R", "ESPAÇO", "1", "2", "3", "SHIFT", "ENTER", "TAB", "CONTROLE A", "CONTROLE B", "CONTROLE X", "CONTROLE Y", "CONTROLE RT", "MOUSE ESQUERDO", "MOUSE DIREITO"]:
				r.append([t, t])
		"tela":
			for k: String in projeto.telas:
				r.append([str(projeto.telas[k].get("nome", k)), str(projeto.telas[k].get("nome", k))])
		"conversa":
			for k: String in projeto.conversas:
				r.append([str(projeto.conversas[k].get("nome", k)), str(projeto.conversas[k].get("nome", k))])
		"regiao":
			var vistos := {}
			for w: Dictionary in projeto.mundos.values():
				for rg: Dictionary in w.get("regioes", []):
					var nm := str(rg.get("nome", ""))
					if nm != "":
						vistos[nm] = true
			for nm: String in vistos:
				r.append([nm, nm])
		"pincel":
			for k: String in projeto.pinceis:
				r.append([str(projeto.pinceis[k].get("nome", k)), str(projeto.pinceis[k].get("nome", k))])
		"carimbo":
			for k: String in projeto.carimbos:
				r.append([str(projeto.carimbos[k].get("nome", k)), str(projeto.carimbos[k].get("nome", k))])
		"cena":
			for k: String in projeto.cenas:
				var nc: String = projeto.cenas[k].get("nome", k)
				r.append([nc, nc])
		"som":
			for k: String in projeto.sons:
				var ns: String = projeto.sons[k].get("nome", k)
				r.append([ns, ns])
		"musica":
			for k: String in projeto.musicas:
				var nm2: String = projeto.musicas[k].get("nome", k)
				r.append([nm2, nm2])
		"animacao":
			for k: String in projeto.animacoes:
				var na: String = projeto.animacoes[k].get("nome", k)
				r.append([na, na])
		"parte":
			var vp := {}
			for esq: Dictionary in projeto.esqueletos.values():
				for pn: String in CowEsqueleto.nomes(esq):
					vp[pn] = true
			for pn: String in vp:
				r.append([pn, pn])
		"encaixe":
			var ve := {}
			for esq2: Dictionary in projeto.esqueletos.values():
				for en: Dictionary in esq2.get("encaixes", []):
					ve[str(en["nome"])] = true
			for en2: String in ve:
				r.append([en2, en2])
		"marca":
			var vm := {}
			for an: Dictionary in projeto.animacoes.values():
				for mc: Dictionary in an.get("marcas", []):
					vm[str(mc["nome"])] = true
			for mn: String in vm:
				r.append([mn, mn])
		"efeito":
			for k: String in projeto.efeitos:
				var nm: String = projeto.efeitos[k].get("nome", k)
				r.append([nm, nm])
		"material":
			for id: int in Catalogo.ids():
				var nm: String = Catalogo.material(id)["nome"]
				r.append([nm, nm])
		"peca":
			var ids := projeto.pecas.keys().filter(func(k: String) -> bool: return not CowRocha.e_rocha(k))
			ids.sort()
			for k in ids:
				r.append([k, k])
	return r


# --- mexer no quadro -------------------------------------------------------------------

func _lembrar() -> void:
	if grafo == null:
		return
	if not _desfazer.has(grafo):
		_desfazer[grafo] = []
	_desfazer[grafo].append(grafo.para_json())
	if _desfazer[grafo].size() > 100:
		_desfazer[grafo].pop_front()
	_refazer[grafo] = []


func desfazer() -> void:
	if grafo == null or _desfazer.get(grafo, []).is_empty():
		recado.emit("Nada para desfazer.")
		return
	if not _refazer.has(grafo):
		_refazer[grafo] = []
	_refazer[grafo].append(grafo.para_json())
	_restaurar(_desfazer[grafo].pop_back())


func refazer() -> void:
	if grafo == null or _refazer.get(grafo, []).is_empty():
		recado.emit("Nada para refazer.")
		return
	_desfazer[grafo].append(grafo.para_json())
	_restaurar(_refazer[grafo].pop_back())


func _restaurar(d: Dictionary) -> void:
	var g := CowGrafo.de_json(d)
	for campo in ["nome", "descricao", "nos", "fios", "notas", "grupos", "categoria", "cor", "icone", "entradas", "saidas", "fluxo", "fluxo_saidas", "versao"]:
		grafo.set(campo, g.get(campo))
	grafo.indexar()
	_caixinhas_mudaram()
	_redesenhar()
	_mostrar_dir()
	_mudou()


func _mudou() -> void:
	mudou.emit()


func _ligar(de: StringName, pd: int, para: StringName, pp: int) -> void:
	var a: CowNoVisual = _nos[str(de)]
	var b: CowNoVisual = _nos[str(para)]
	var ta := a.tipos_dir[pd]
	var tb := b.tipos_esq[pp]
	if not CowTipos.compativel(ta, tb):
		recado.emit("Esse fio não encaixa: sai %s e a entrada espera %s." % [CowTipos.nome(ta), CowTipos.nome(tb)])
		return
	if str(de) == str(para):
		return
	_lembrar()
	grafo.ligar(str(de), a.portas_dir[pd], str(para), b.portas_esq[pp])
	grafo.cache.clear()
	_redesenhar_fios()
	_checar()
	_mudou()


func _desligar(de: StringName, pd: int, para: StringName, pp: int) -> void:
	var a: CowNoVisual = _nos[str(de)]
	var b: CowNoVisual = _nos[str(para)]
	_lembrar()
	grafo.desligar(str(de), a.portas_dir[pd], str(para), b.portas_esq[pp])
	_redesenhar_fios()
	_checar()
	_mudou()


func _soltou_de_saida(de: StringName, pd: int, onde: Vector2) -> void:
	var a: CowNoVisual = _nos[str(de)]
	_puxando = [str(de), a.portas_dir[pd], "saida", a.tipos_dir[pd]]
	_onde_por = (onde + vista.scroll_offset) / vista.zoom
	_abrir_busca(vista.get_screen_position() + onde)


func _soltou_de_entrada(para: StringName, pp: int, onde: Vector2) -> void:
	var b: CowNoVisual = _nos[str(para)]
	_puxando = [str(para), b.portas_esq[pp], "entrada", b.tipos_esq[pp]]
	_onde_por = (onde + vista.scroll_offset) / vista.zoom - Vector2(260, 0)
	_abrir_busca(vista.get_screen_position() + onde)


func _abrir_busca(onde: Vector2) -> void:
	if grafo == null:
		recado.emit("Abra uma regra ou caixinha primeiro (lista da esquerda), ou crie uma com \"+ Regra\".")
		return
	var extra := []
	for k in projeto.caixinhas:
		var cx: CowGrafo = projeto.caixinhas[k]
		if cx == grafo:
			continue
		extra.append({"op": "cx:" + k, "nome": cx.nome, "cat": "Minhas caixinhas", "desc": cx.descricao})
	if grafo.tipo == "caixinha":
		var tem_ent := false
		for no: Dictionary in grafo.nos.values():
			tem_ent = tem_ent or no["op"] == "cx.entrada"
		if not tem_ent:
			extra.append({"op": "cx.entrada", "nome": "Entrada da caixinha", "cat": "Caixinha", "desc": "O que chega de fora."})
		extra.append({"op": "cx.saida", "nome": "Saída da caixinha", "cat": "Caixinha", "desc": "O que a caixinha devolve e por onde ela continua."})
	var filtro := Callable()
	if not _puxando.is_empty():
		var tipo: String = _puxando[3]
		var lado: String = _puxando[2]
		filtro = func(op: String) -> bool:
			var m := projeto.meta(grafo, {"op": op, "v": {}})
			if lado == "saida":
				if tipo == "fluxo":
					return m["entra_fluxo"] and not m["pura"]
				for e: Array in m["ent"]:
					var extra_: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
					if not extra_.get("fixo", false) and CowTipos.compativel(tipo, e[1]):
						return true
				return false
			if tipo == "fluxo":
				return not m["fsai"].is_empty()
			for s: Array in m["sai"]:
				if CowTipos.compativel(s[1], tipo):
					return true
			return false
	var sugeridas := []
	if not _puxando.is_empty() and _puxando[2] == "saida":
		var op_de: String = grafo.nos[_puxando[0]]["op"] if grafo.nos.has(_puxando[0]) else ""
		if _puxando[3] == "fluxo":
			sugeridas = CowBusca.DEPOIS.get(op_de, ["ctl.se", "dado.somar", "dado.mudar", "com.registrar"])
		else:
			sugeridas = CowBusca.POR_TIPO.get(_puxando[3], [])
	busca.abrir(onde, extra, filtro, sugeridas)


## O Manual pede para pôr esta caixinha no quadro aberto (no meio da vista). Devolve se pôs.
func por_caixinha_do_manual(op: String) -> bool:
	if grafo == null or not CowOps.lista().has(op):
		return false
	_puxando = []
	_onde_por = (vista.scroll_offset + vista.size * 0.4) / vista.zoom
	_por_caixinha(op)
	return true


func _por_caixinha(op: String) -> void:
	if grafo == null:
		return
	_lembrar()
	var k := grafo.novo_no(op, {}, _onde_por)
	if op == "cx.saida" and grafo.fluxo and not grafo.fluxo_saidas.is_empty():
		grafo.nos[k]["v"]["porta"] = grafo.fluxo_saidas[0]
	var nv := _criar_visual(k)
	if not _puxando.is_empty():
		var outro: String = _puxando[0]
		var porta: String = _puxando[1]
		var tipo: String = _puxando[3]
		if _puxando[2] == "saida":
			var i := -1
			for j in nv.portas_esq.size():
				if CowTipos.compativel(tipo, nv.tipos_esq[j]):
					i = j
					break
			if i >= 0:
				grafo.ligar(outro, porta, k, nv.portas_esq[i])
		else:
			for j in nv.portas_dir.size():
				if CowTipos.compativel(nv.tipos_dir[j], tipo):
					grafo.ligar(k, nv.portas_dir[j], outro, porta)
					break
	_puxando = []
	var das_frases := not _inserir_depois.is_empty()
	if not _inserir_depois.is_empty() and grafo.nos.has(str(_inserir_depois["no"])):
		var ins := _inserir_depois
		_inserir_depois = {}
		var mk := projeto.meta(grafo, grafo.nos[k])
		if mk["entra_fluxo"]:
			for velho: String in ins["antigos"]:
				grafo.desligar(ins["no"], ins["porta"], velho, ">")
				if not mk["fsai"].is_empty():
					grafo.ligar(k, mk["fsai"][0], velho, ">")
	grafo.cache.clear()
	_redesenhar_fios()
	_checar()
	for n: CowNoVisual in _nos.values():
		n.selected = n == nv and not das_frases
	if das_frases:  # veio de "+ Depois disso…": continua nas frases, com a nova aberta para escrever
		CowPainelGrafo._frase_aberta = k
		_mostrar_dir.call_deferred()
	_mudou()


## Pelas frases: põe uma caixinha nova logo depois desta (no fluxo), abrindo a busca.
func inserir_depois(no_id: String, porta: String, onde: Vector2) -> void:
	if grafo == null or not grafo.nos.has(no_id):
		return
	var pos: Array = grafo.nos[no_id]["pos"]
	# um lugar livre embaixo da caixinha (sem cobrir as outras)
	var lugar := Vector2(float(pos[0]) + 40.0, float(pos[1]) + 190.0)
	for tentativa in 30:
		var livre := true
		for outro: Dictionary in grafo.nos.values():
			var op_: Vector2 = Vector2(float(outro["pos"][0]), float(outro["pos"][1]))
			if Rect2(op_, Vector2(300, 170)).intersects(Rect2(lugar, Vector2(300, 170))):
				livre = false
				break
		if livre:
			break
		lugar.y += 90.0
	_onde_por = lugar
	_puxando = [no_id, porta, "saida", "fluxo"]
	_inserir_depois = {"no": no_id, "porta": porta, "antigos": grafo.alvos(no_id, porta).duplicate()}
	_abrir_busca(onde)


## Pelas frases: tira esta caixinha e liga o que vinha antes no que vinha depois.
func apagar_passo(no_id: String) -> void:
	if grafo == null or not grafo.nos.has(no_id):
		return
	var m := projeto.meta(grafo, grafo.nos[no_id])
	var antes: Array = grafo.fios.filter(func(f: Array) -> bool: return f[2] == no_id and f[3] == ">")
	var depois: Array = grafo.alvos(no_id, m["fsai"][0]).duplicate() if not m["fsai"].is_empty() else []
	_lembrar()
	grafo.apagar_no(no_id)
	for f: Array in antes:
		for d: String in depois:
			grafo.ligar(f[0], f[1], d, ">")
	grafo.cache.clear()
	_redesenhar()
	_mostrar_dir()
	_mudou()


func _valor_mudou(no_id: String, porta: String, valor: Variant) -> void:
	if grafo == null or not grafo.nos.has(no_id):
		return
	var antes: Variant = grafo.nos[no_id]["v"].get(porta)
	if typeof(antes) == typeof(valor) and antes == valor:
		return
	_lembrar()
	grafo.nos[no_id]["v"][porta] = valor
	grafo.cache.clear()
	if (grafo.nos[no_id]["op"] == "ctl.escolher" and porta == "casos") or (grafo.nos[no_id]["op"] == "cx.saida" and porta == "porta"):
		var nv: CowNoVisual = _nos[no_id]
		var sel := nv.selected
		vista.remove_child(nv)
		nv.queue_free()
		_criar_visual(no_id).selected = sel
		grafo.fios = grafo.fios.filter(func(f: Array) -> bool: return not (f[0] == no_id and f[3] == ">" and not projeto.meta(grafo, grafo.nos[no_id])["fsai"].has(f[1])))
		grafo.indexar()
		_redesenhar_fios()
	_checar()
	_mudou()


func _apagar_nos(nomes: Array) -> void:
	_lembrar()
	var nao := false
	for n in nomes:
		var k := str(n)
		if k.begins_with("nota_"):
			var i := int(k.substr(5))
			if i < grafo.notas.size():
				grafo.notas[i] = {}
			continue
		if k.begins_with("grupo_"):
			_desfazer_grupo(k.substr(6), false)
			continue
		if grafo.nos.has(k) and grafo.nos[k]["op"] == "cx.entrada":
			nao = true
			continue
		grafo.apagar_no(k)
	grafo.notas = grafo.notas.filter(func(x: Dictionary) -> bool: return not x.is_empty())
	for gr: Dictionary in grafo.grupos:
		gr["nos"] = (gr["nos"] as Array).filter(func(x: String) -> bool: return grafo.nos.has(x))
	if nao:
		recado.emit("A Entrada da caixinha não pode ser apagada: é por ela que a caixinha começa.")
	_redesenhar()
	_mostrar_dir()
	_mudou()


func _duplicar() -> void:
	var sel := _escolhidos()
	if sel.is_empty():
		return
	_lembrar()
	var novos := {}
	for k in sel:
		if grafo.nos[k]["op"] == "cx.entrada":
			continue
		var no: Dictionary = grafo.nos[k]
		novos[k] = grafo.novo_no(no["op"], no["v"], Vector2(no["pos"][0] + 40, no["pos"][1] + 40))
	for f: Array in grafo.fios.duplicate():
		if novos.has(f[0]) and novos.has(f[2]):
			grafo.ligar(novos[f[0]], f[1], novos[f[2]], f[3])
	_redesenhar()
	for k in novos.values():
		_nos[k].selected = true
	_mudou()


func _guardar_posicoes() -> void:
	if grafo == null:
		return
	for k in _nos:
		if grafo.nos.has(k) and (_nos[k] as Control).visible:
			var p: Vector2 = _nos[k].position_offset
			grafo.nos[k]["pos"] = [p.x, p.y]
	for i in mini(_notas_vis.size(), grafo.notas.size()):
		var nt: GraphNode = _notas_vis[i]
		grafo.notas[i]["pos"] = [nt.position_offset.x, nt.position_offset.y]
		grafo.notas[i]["tam"] = [nt.size.x, nt.size.y]
	for gr: Dictionary in grafo.grupos:
		var f: GraphFrame = _molduras.get(gr["id"])
		if f:
			gr["pos"] = [f.position_offset.x, f.position_offset.y]
	_mudou()


func organizar() -> void:
	if grafo == null:
		return
	_lembrar()
	var nenhum := _escolhidos().is_empty()
	if nenhum:
		for n: CowNoVisual in _nos.values():
			n.selected = true
	vista.arrange_nodes()
	if nenhum:
		for n: CowNoVisual in _nos.values():
			n.selected = false
	_guardar_posicoes()
	recado.emit("Quadro organizado. Não gostou? Ctrl + Z desfaz.")


func _escolhidos() -> Array:
	var r := []
	for k in _nos:
		if _nos[k].selected:
			r.append(k)
	return r


func _escolha_mudou() -> void:
	var sel := _escolhidos()
	_b_agrupar.disabled = sel.is_empty()
	_no_escolhido = sel[0] if sel.size() == 1 else ""
	_valores_passo = {}
	_acender_fios(sel)
	_mostrar_dir()


func _teclas_do_quadro(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_SPACE:
			_puxando = []
			var local := vista.get_local_mouse_position()
			_onde_por = (local + vista.scroll_offset) / vista.zoom
			_abrir_busca(vista.get_screen_position() + local)
			vista.accept_event()
		elif ev.keycode == KEY_Z and ev.ctrl_pressed:
			desfazer()
			vista.accept_event()
		elif ev.keycode == KEY_G and ev.ctrl_pressed:
			_pedir_grupo()
			vista.accept_event()
		elif ev.keycode == KEY_F and not ev.ctrl_pressed:
			enquadrar()
			vista.accept_event()
		elif ev.keycode == KEY_Y and ev.ctrl_pressed:
			refazer()
			vista.accept_event()


# --- abrir caixinha por dentro e voltar --------------------------------------------------

func _abrir_caixinha_do_no(no_id: String) -> void:
	var op: String = grafo.nos[no_id]["op"]
	if not op.begins_with("cx:") or not projeto.caixinhas.has(op.substr(3)):
		return
	_guardar_posicoes()
	_pilha.append([grafo.tipo, grafo.id])
	abrir_grafo("caixinha", op.substr(3))


func _voltar() -> void:
	if _pilha.is_empty():
		return
	var x: Array = _pilha.pop_back()
	abrir_grafo(x[0], x[1])


## Abre o grafo e mostra este nó (usado pelos problemas e pelo passo a passo).
func mostrar_no(tipo: String, gid: String, no_id: String, valores := {}) -> void:
	if grafo == null or grafo.id != gid or grafo.tipo != tipo:
		_pilha.clear()
		abrir_grafo(tipo, gid)
	if not _nos.has(no_id):
		return
	for k in _nos:
		_nos[k].selected = k == no_id
	var nv: CowNoVisual = _nos[no_id]
	vista.scroll_offset = (nv.position_offset + nv.size * 0.5) * vista.zoom - vista.size * 0.5
	_no_escolhido = no_id
	_valores_passo = valores
	acender_nos(gid, [no_id])
	_mostrar_dir()


func acender_nos(gid: String, ids: Array) -> void:
	if grafo == null or grafo.id != gid:
		return
	for k in ids:
		if _nos.has(k):
			_acesos[k] = 0.25
			_nos[k].acender(true)


func _process(delta: float) -> void:
	if _zoom_l and vista:
		var zt := "%d%%" % int(round(vista.zoom * 100.0))
		if _zoom_l.text != zt:
			_zoom_l.text = zt
	for k in _acesos.keys():
		_acesos[k] -= delta
		if _acesos[k] <= 0.0:
			_acesos.erase(k)
			if _nos.has(k):
				_nos[k].acender(false)


# --- a Fábrica -----------------------------------------------------------------------

func _pedir_nome_para_agrupar() -> void:
	var sel := _escolhidos()
	if sel.is_empty():
		return
	_guardar_posicoes()
	var d := CowFabricaGuiada.new()
	d.logica = self
	d.escolhidos = sel
	add_child(d)
	d.feita.connect(func(cx_id: String) -> void:
		_caixinhas_mudaram()
		_atualizar_lista()
		_redesenhar()
		recado.emit("Caixinha \"%s\" feita. Ela já aparece na busca. Clique duas vezes nela para ver por dentro." % projeto.caixinhas[cx_id].nome)
		_mudou())
	d.popup_centered()


func _caixinhas_mudaram() -> void:
	for g: CowGrafo in projeto.regras.values() + projeto.caixinhas.values():
		g.cache.clear()
	if lab.sim:
		lab.sim.esquecer_metas()


# --- criar e apagar recursos -------------------------------------------------------------

var _janela_poder: CowJanelaPoder


func abrir_poder(id := "") -> void:
	if _janela_poder == null or not is_instance_valid(_janela_poder):
		_janela_poder = CowJanelaPoder.new()  # filha da Lógica: herda a aparência do Studio
		add_child(_janela_poder)
		_janela_poder.mudou.connect(func() -> void:
			_atualizar_lista()
			mudou.emit())
		_janela_poder.abrir_caixinha.connect(func(cid: String) -> void:
			if projeto.caixinhas.has(cid):
				abrir_grafo("caixinha", cid))
	_janela_poder.abrir(projeto, id)


func _novo_modelo() -> void:
	var id := CowProjeto.id_de("Modelo novo", projeto.modelos)
	projeto.modelos[id] = CowProjeto.novo_modelo_vazio(id, "Modelo novo" if id == "modelo_novo" else "Modelo novo " + id.get_slice("_", 2))
	_atualizar_lista()
	_escolha_esq = {"tipo": "modelo", "id": id}
	_mostrar_dir()
	_mudou()
	recado.emit("Modelo criado. Dê um nome a ele e crie as propriedades no painel da direita.")


func _nova_regra() -> void:
	var dono := CowProjeto.MUNDO
	if _escolha_esq.get("tipo") == "modelo":
		dono = _escolha_esq["id"]
	elif grafo and grafo.tipo == "regra":
		for k in projeto.modelos:
			if projeto.modelos[k]["regras"].has(grafo.id):
				dono = k
				break
	var g := CowGrafo.new()
	g.id = CowProjeto.id_de("Regra nova", projeto.regras)
	g.nome = "Regra nova"
	g.novo_no("ev.nascer", {}, Vector2(40, 60))
	projeto.regras[g.id] = g
	projeto.modelos[dono]["regras"].append(g.id)
	_caixinhas_mudaram()
	_atualizar_lista()
	_pilha.clear()
	abrir_grafo("regra", g.id)
	_mudou()
	recado.emit("Regra criada em \"%s\". Aperte Espaço no quadro para pôr caixinhas." % projeto.modelos[dono]["nome"])


func _nova_caixinha() -> void:
	var g := CowGrafo.new()
	g.id = CowProjeto.id_de("Caixinha nova", projeto.caixinhas)
	g.nome = "Caixinha nova"
	g.tipo = "caixinha"
	g.entradas = []
	g.saidas = []
	var en := g.novo_no("cx.entrada", {}, Vector2(40, 60))
	var sa := g.novo_no("cx.saida", {"porta": "depois"}, Vector2(420, 60))
	g.ligar(en, "começo", sa, ">")
	projeto.caixinhas[g.id] = g
	_atualizar_lista()
	_pilha.clear()
	abrir_grafo("caixinha", g.id)
	_mudou()
	recado.emit("Caixinha criada. No painel da direita, diga o que entra e o que sai dela.")


## Faz uma cópia para experimentar sem mexer no original.
func duplicar_recurso(tipo: String, id: String) -> void:
	match tipo:
		"modelo":
			var m: Dictionary = projeto.modelos[id].duplicate(true)
			m["nome"] = m["nome"] + " (cópia)"
			m["id"] = CowProjeto.id_de(m["nome"], projeto.modelos)
			projeto.modelos[m["id"]] = m
			_escolha_esq = {"tipo": "modelo", "id": m["id"]}
		"regra", "caixinha":
			var onde: Dictionary = projeto.regras if tipo == "regra" else projeto.caixinhas
			var g: CowGrafo = onde[id].copia()
			g.nome = g.nome + " (cópia)"
			g.id = CowProjeto.id_de(g.nome, onde)
			g.versao = 1
			onde[g.id] = g
			if tipo == "regra":
				for k in projeto.modelos:
					if projeto.modelos[k]["regras"].has(id):
						projeto.modelos[k]["regras"].append(g.id)
			_pilha.clear()
			abrir_grafo(tipo, g.id)
	atualizar_tudo()
	recado.emit("Cópia feita. Mexa à vontade: o original continua igual.")


func _apagar_recurso(tipo: String, id: String) -> void:
	var nome := ""
	var avisos := ""
	match tipo:
		"modelo":
			nome = projeto.modelos[id]["nome"]
			var filhos := projeto.descendentes(id)
			filhos.erase(id)
			if not filhos.is_empty():
				avisos = "\nCuidado: %d modelo(s) herdam dele e vão perder o que vinha dele." % filhos.size()
		"regra":
			nome = projeto.regras[id].nome
		"caixinha":
			nome = projeto.caixinhas[id].nome
			var usa := projeto.quem_usa(id)
			if not usa.is_empty():
				avisos = "\nCuidado: ela é usada em %d lugar(es). Lá ela vai aparecer em vermelho." % usa.size()
	var d := ConfirmationDialog.new()
	d.title = "Apagar"
	d.ok_button_text = "Apagar"
	d.cancel_button_text = "Cancelar"
	d.dialog_text = "Apagar \"%s\"?%s\n\nUma cópia de segurança do projeto é guardada ao salvar." % [nome, avisos]
	add_child(d)
	d.confirmed.connect(func() -> void:
		match tipo:
			"modelo":
				projeto.modelos.erase(id)
				for k in projeto.modelos:
					if projeto.modelos[k].get("herda", "") == id:
						projeto.modelos[k]["herda"] = ""
			"regra":
				projeto.regras.erase(id)
				for k in projeto.modelos:
					projeto.modelos[k]["regras"].erase(id)
			"caixinha":
				projeto.caixinhas.erase(id)
		_caixinhas_mudaram()
		if grafo and grafo.id == id and grafo.tipo == tipo:
			grafo = null
			_limpar_vista()
		_escolha_esq = {}
		_atualizar_lista()
		_mostrar_dir()
		_mudou()
		d.queue_free())
	d.canceled.connect(d.queue_free)
	d.popup_centered()


# --- painel da direita ---------------------------------------------------------------------

func _mostrar_dir() -> void:
	for c in _dir.get_children():
		_dir.remove_child(c)
		c.queue_free()
	if projeto == null:
		return
	match _escolha_esq.get("tipo", ""):
		"modelo":
			if projeto.modelos.has(_escolha_esq["id"]):
				CowPainelModelo.montar(_dir, self, _escolha_esq["id"])
				return
		"comeco":
			CowPainelModelo.montar_comeco(_dir, self)
		"controles":
			CowPainelControles.montar(_dir, self)
		"banco":
			CowPainelDados.montar_banco(_dir, self, _escolha_esq["id"])
		"saves":
			CowPainelDados.montar_saves(_dir, self)
			return
	if grafo == null:
		_dir.add_child(CowTema.rotulo("Nada aberto", 17))
		_dir.add_child(CowTema.explica("Crie um modelo (um tipo de coisa do jogo), depois uma regra para ele. Ou abra uma regra pronta na lista da esquerda.\n\nSe for a primeira vez, aperte \"? Ajuda\" lá em cima (Primeiros passos e o Manual)."))
		return
	if _no_escolhido != "" and grafo.nos.has(_no_escolhido):
		_dir_no(_no_escolhido)
	else:
		CowPainelGrafo.montar(_dir, self)
	_dir_problemas()


func _dir_no(k: String) -> void:
	var no: Dictionary = grafo.nos[k]
	var m := projeto.meta(grafo, no)
	var nv: CowNoVisual = _nos.get(k)
	var pap := nv.papel if nv else "FAZER"
	var tl := CowTema.rotulo("%s %s · %s" % [CowNoVisual.ICONES_PAPEL[pap], pap, m["cat"]], 12, CowTema.PAPEIS[pap])
	tl.add_theme_font_override("font", CowTema.fonte_forte())
	_dir.add_child(tl)
	_dir.add_child(CowTema.rotulo(m["nome"], 19))
	_dir.add_child(CowTema.explica(m["desc"] if m["desc"] != "" else "Esta caixinha ainda não tem descrição."))
	_sugerir_proximo(k, m, pap)
	if not m["ent"].is_empty():
		_dir.add_child(CowTema.titulo("Entradas"))
		for e: Array in m["ent"]:
			var extra: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
			var origem := "fio" if not grafo.fonte(k, e[0]).is_empty() else ("escrito" if no["v"].has(e[0]) else "padrão")
			var linha := "• %s — %s%s" % [e[0], CowTipos.nome(e[1]), "  (só escrito)" if extra.get("fixo", false) else ""]
			if _valores_passo.has("lidos") and _valores_passo["lidos"].has(e[0]):
				var lido: Variant = _valores_passo["lidos"][e[0]]
				linha += "\n     leu: " + ("eu (quem roda a regra)" if lido == null and e[1] == "entidade" else CowTipos.texto(lido))
			elif origem != "fio":
				var vv: Variant = no["v"].get(e[0], e[2])
				linha += "\n     " + origem + ": " + ("eu (quem roda a regra)" if vv == null and e[1] == "entidade" else CowTipos.texto(vv))
			_dir.add_child(CowTema.rotulo(linha, 13, CowTema.cor_tipo(e[1]).lerp(CowTema.TEXTO, 0.5)))
	if not m["sai"].is_empty():
		_dir.add_child(CowTema.titulo("Saídas"))
		for s: Array in m["sai"]:
			var linha := "• %s — %s" % [s[0], CowTipos.nome(s[1])]
			if _valores_passo.has("saidas") and _valores_passo["saidas"].has(s[0]):
				linha += "\n     deu: " + CowTipos.texto(_valores_passo["saidas"][s[0]])
			_dir.add_child(CowTema.rotulo(linha, 13, CowTema.cor_tipo(s[1]).lerp(CowTema.TEXTO, 0.5)))
	if not m["fsai"].is_empty():
		_dir.add_child(CowTema.titulo("Depois segue por"))
		_dir.add_child(CowTema.rotulo(", ".join(m["fsai"]), 13))
	if no["op"].begins_with("cx:") and projeto.caixinhas.has(no["op"].substr(3)):
		var b := CowTema.botao("Abrir por dentro", "Mostra as caixinhas que formam esta (ou clique duas vezes nela)")
		b.pressed.connect(func() -> void: _abrir_caixinha_do_no(k))
		_dir.add_child(b)
	_dir.add_child(CowTema.explica("\nDica: Delete apaga, Ctrl + D duplica, arrastar um fio até o vazio sugere caixinhas que encaixam."))


func _dir_problemas() -> void:
	var todos := _problemas.duplicate()
	if todos.is_empty():
		var ok := CowTema.rotulo("✓ Sem problemas neste quadro", 13, CowTema.VERDE)
		_dir.add_child(ok)
		return
	_dir.add_child(CowTema.titulo("Problemas (%d)" % todos.size()))
	for p: Dictionary in todos:
		var b := Button.new()
		b.text = "⚠ " + p["texto"]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.add_theme_color_override("font_color", CowTema.VERMELHO.lightened(0.25))
		b.tooltip_text = "Clique para ver onde está"
		var no: String = p["no"]
		b.pressed.connect(func() -> void:
			if no != "":
				mostrar_no(grafo.tipo, grafo.id, no))
		_dir.add_child(b)


func atualizar_tudo() -> void:
	_caixinhas_mudaram()
	_atualizar_lista()
	if grafo:
		_redesenhar()
	_mostrar_dir()
	_mudou()


func lembrar_para_desfazer() -> void:
	_lembrar()


# --- abas, zoom, enquadrar, procurar ----------------------------------------------------

func _menu_mais(id: int) -> void:
	match id:
		1:
			_pedir_grupo()
		2:
			novo_comentario()
		3:
			_pedir_nome_para_agrupar()
		4:
			_mostrar_legenda()
		5:
			vista.minimap_enabled = not vista.minimap_enabled
			CowPreferencias.mudar("logica_minimapa", vista.minimap_enabled)


func _atualizar_abas() -> void:
	if _abas_regras == null or projeto == null:
		return
	_abertas = _abertas.filter(func(x: Array) -> bool: return (projeto.regras if x[0] == "regra" else projeto.caixinhas).has(x[1]))
	_abas_regras.clear_tabs()
	var atual := -1
	for i in _abertas.size():
		var x: Array = _abertas[i]
		var g: CowGrafo = (projeto.regras if x[0] == "regra" else projeto.caixinhas)[x[1]]
		_abas_regras.add_tab(("▣ " if x[0] == "caixinha" else "▷ ") + g.nome)
		_abas_regras.set_tab_tooltip(i, g.descricao if g.descricao != "" else g.nome)
		if grafo and grafo.id == x[1] and grafo.tipo == x[0]:
			atual = i
	if atual >= 0:
		_abas_regras.set_block_signals(true)
		_abas_regras.current_tab = atual
		_abas_regras.set_block_signals(false)


func _fechar_aba(i: int) -> void:
	if i < 0 or i >= _abertas.size():
		return
	var x: Array = _abertas[i]
	_abertas.remove_at(i)
	if grafo and grafo.id == x[1] and grafo.tipo == x[0]:
		_guardar_posicoes()
		if _abertas.is_empty():
			grafo = null
			_limpar_vista()
			_escolha_esq = {}
			_atualizar_abas()
			_mostrar_dir()
		else:
			var y: Array = _abertas[mini(i, _abertas.size() - 1)]
			abrir_grafo(y[0], y[1])
	else:
		_atualizar_abas()


func _zoom_para(z: float) -> void:
	var meio := vista.size * 0.5
	var antes := (vista.scroll_offset + meio) / vista.zoom
	vista.zoom = clampf(z, vista.zoom_min, vista.zoom_max)
	vista.scroll_offset = antes * vista.zoom - meio


## O retângulo (no quadro) das caixinhas que aparecem (ou só das escolhidas).
func _caixa_das(so_escolhidas: bool) -> Rect2:
	var r := Rect2()
	var tem := false
	for k in _nos:
		var n: CowNoVisual = _nos[k]
		if not n.visible or (so_escolhidas and not n.selected):
			continue
		var c := Rect2(n.position_offset, n.size)
		r = c if not tem else r.merge(c)
		tem = true
	for f: GraphFrame in _molduras.values():
		if f.has_meta("recolhido") and not so_escolhidas:
			var c2 := Rect2(f.position_offset, f.size)
			r = c2 if not tem else r.merge(c2)
			tem = true
	return r if tem else Rect2()


## Mostra todas as caixinhas, num zoom confortável (nem miúdo demais, nem maior que 100%).
func enquadrar() -> void:
	var r := _caixa_das(false)
	if r.size == Vector2.ZERO or vista.size.x < 10.0:
		vista.zoom = 1.0
		vista.scroll_offset = Vector2(-40, -40)
		return
	var z := minf((vista.size.x - 60.0) / maxf(r.size.x, 1.0), (vista.size.y - 60.0) / maxf(r.size.y, 1.0))
	vista.zoom = clampf(z, 0.5, 1.0)
	vista.scroll_offset = r.get_center() * vista.zoom - vista.size * 0.5


## Põe a regra (ou as escolhidas) no meio, sem mudar o zoom.
func centralizar() -> void:
	var r := _caixa_das(not _escolhidos().is_empty())
	if r.size == Vector2.ZERO:
		r = _caixa_das(false)
	if r.size == Vector2.ZERO:
		return
	vista.scroll_offset = r.get_center() * vista.zoom - vista.size * 0.5


func _enquadrar_depois() -> void:
	# as caixinhas só têm tamanho depois de um quadro desenhado
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(vista):
		enquadrar()


## Acha as caixinhas pelo nome ou pelo valor escrito; "proxima" anda para a seguinte.
func _procurar_na_regra(proxima: bool) -> void:
	if grafo == null:
		return
	var q := CowBusca.sem_acento(_busca_regra.text.strip_edges())
	for n: CowNoVisual in _nos.values():
		n.modulate = Color.WHITE
	if q == "":
		_achados.clear()
		_busca_regra.tooltip_text = "Acha as caixinhas pelo nome ou pelo que está escrito nelas. Enter vai para a próxima."
		return
	var antes := _achados.duplicate()
	_achados.clear()
	for k: String in grafo.nos:
		var no: Dictionary = grafo.nos[k]
		var m := projeto.meta(grafo, no)
		var txt := CowBusca.sem_acento(str(m["nome"]) + " " + str(m["cat"]) + " " + str(no["v"].values()))
		if txt.contains(q):
			_achados.append(k)
	for k2: String in _achados:
		_abrir_grupo_de(k2)
		if _nos.has(k2):
			_nos[k2].modulate = Color(1.25, 1.25, 1.1)
	if _achados.is_empty():
		_busca_regra.tooltip_text = "Nada com \"%s\" nesta regra." % _busca_regra.text
		return
	if not proxima or antes != _achados:
		_i_achado = 0
	else:
		_i_achado = (_i_achado + 1) % _achados.size()
	_busca_regra.tooltip_text = "%d de %d (Enter: a próxima)" % [_i_achado + 1, _achados.size()]
	var alvo: CowNoVisual = _nos.get(_achados[_i_achado])
	if alvo:
		for n2: CowNoVisual in _nos.values():
			n2.selected = n2 == alvo
		vista.scroll_offset = (alvo.position_offset + alvo.size * 0.5) * vista.zoom - vista.size * 0.5


## Acende os fios de quem está escolhido (para ver de onde vem e para onde vai).
func _acender_fios(sel: Array) -> void:
	for c: Dictionary in vista.get_connection_list():
		var on := sel.has(str(c["from_node"])) or sel.has(str(c["to_node"]))
		vista.set_connection_activity(c["from_node"], c["from_port"], c["to_node"], c["to_port"], 0.8 if on else 0.0)


func _mostrar_legenda() -> void:
	var d := AcceptDialog.new()
	d.title = "Legenda das cores"
	d.ok_button_text = "Fechar"
	var v := VBoxContainer.new()
	v.add_child(CowTema.secao("As caixinhas (pelo papel na regra)"))
	for p: String in CowTema.PAPEIS:
		v.add_child(CowTema.rotulo("%s %s — %s" % [CowNoVisual.ICONES_PAPEL[p], p, CowTema.NOMES_PAPEIS[p]], 14, CowTema.PAPEIS[p]))
	v.add_child(CowTema.secao("Os fios (pelo tipo do valor)"))
	for t: String in ["fluxo", "num", "texto", "sim_nao", "lista", "tabela", "entidade", "ponto", "qualquer"]:
		v.add_child(CowTema.rotulo("━━  " + ("o caminho (o que roda depois)" if t == "fluxo" else CowTipos.nome(t)), 14, CowTipos.cor(t)))
	v.add_child(CowTema.explica("Escolha uma caixinha: os fios dela acendem."))
	d.add_child(v)
	add_child(d)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	d.popup_centered()


# --- em palavras -----------------------------------------------------------------------

func mudar_palavras(modo: String) -> void:
	_modo_palavras = modo
	CowPreferencias.mudar("logica_palavras", modo)
	_palavras.visible = modo != "fechado"
	vista.visible = modo != "grande"
	_palavras.size_flags_horizontal = Control.SIZE_EXPAND_FILL if modo == "grande" else Control.SIZE_FILL
	_b_palavras.set_pressed_no_signal(modo != "fechado")
	_b_palavras_grande.set_pressed_no_signal(modo == "grande")
	_atualizar_palavras()


func _atualizar_palavras() -> void:
	if _palavras_vb == null or not _palavras.visible:
		return
	for c in _palavras_vb.get_children():
		_palavras_vb.remove_child(c)
		c.queue_free()
	if grafo == null:
		_palavras_vb.add_child(CowTema.explica("Abra uma regra para ler o que ela faz."))
		return
	CowPainelGrafo._em_palavras(_palavras_vb, self)


# --- grupos (molduras com nome, que recolhem) ------------------------------------------------

func _desenhar_grupos() -> void:
	for gr: Dictionary in grafo.grupos:
		var f := GraphFrame.new()
		f.name = "grupo_" + str(gr["id"])
		f.title = str(gr.get("nome", "Grupo"))
		f.tint_color_enabled = true
		f.tint_color = Color(1, 1, 1, 0.05)
		f.autoshrink_margin = 30
		vista.add_child(f)
		_molduras[gr["id"]] = f
		var tb := f.get_titlebar_hbox()
		var recolhido := bool(gr.get("recolhido", false))
		var bt := Button.new()
		bt.flat = true
		bt.focus_mode = Control.FOCUS_NONE
		bt.text = "▸" if recolhido else "▾"
		bt.tooltip_text = "Abrir o grupo" if recolhido else "Recolher o grupo (fica só o nome e o que ele faz)"
		var gid: String = gr["id"]
		bt.pressed.connect(func() -> void: _recolher_grupo(gid, not bool(gr.get("recolhido", false))))
		tb.add_child(bt)
		tb.move_child(bt, 0)
		var br := Button.new()
		br.flat = true
		br.focus_mode = Control.FOCUS_NONE
		br.text = "✎"
		br.tooltip_text = "Renomear o grupo"
		br.pressed.connect(func() -> void: _pedir_texto("Renomear o grupo", str(gr.get("nome", "")), func(t: String) -> void:
			_lembrar()
			gr["nome"] = t
			f.title = t
			_mudou()))
		tb.add_child(br)
		var bx := Button.new()
		bx.flat = true
		bx.focus_mode = Control.FOCUS_NONE
		bx.text = "×"
		bx.tooltip_text = "Desfazer o grupo (as caixinhas continuam)"
		bx.pressed.connect(func() -> void: _desfazer_grupo(gid, true))
		tb.add_child(bx)
		var membros: Array = (gr.get("nos", []) as Array).filter(func(k: String) -> bool: return _nos.has(k))
		if recolhido:
			f.set_meta("recolhido", true)
			f.autoshrink_enabled = false
			var pos: Array = gr.get("pos", [0, 0])
			if membros.size() > 0 and not gr.has("pos"):
				var n0: CowNoVisual = _nos[membros[0]]
				pos = [n0.position_offset.x, n0.position_offset.y]
			f.position_offset = Vector2(float(pos[0]), float(pos[1]))
			f.size = Vector2(300, 110)
			for k2: String in membros:
				(_nos[k2] as Control).visible = false
			var resumo := Label.new()
			resumo.text = "%d caixinhas: %s" % [membros.size(), _resumo_grupo(membros)]
			resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			resumo.add_theme_color_override("font_color", CowTema.APAGADO)
			resumo.add_theme_font_size_override("font_size", 13)
			resumo.custom_minimum_size = Vector2(270, 50)
			resumo.mouse_filter = Control.MOUSE_FILTER_PASS
			f.add_child(resumo)
			f.tooltip_text = "Grupo recolhido. ▸ abre de novo."
		else:
			f.autoshrink_enabled = true
			for k3: String in membros:
				vista.attach_graph_element_to_frame(StringName(k3), f.name)


func _resumo_grupo(membros: Array) -> String:
	var nomes: Array = []
	for k: String in membros.slice(0, 4):
		nomes.append(str(projeto.meta(grafo, grafo.nos[k])["nome"]))
	return ", ".join(nomes) + ("…" if membros.size() > 4 else "")


func _pedir_grupo() -> void:
	var sel := _escolhidos()
	if grafo == null or sel.is_empty():
		recado.emit("Escolha as caixinhas do grupo (arraste um retângulo no quadro, ou Ctrl + clique) e depois Agrupar.")
		return
	_pedir_texto("Agrupar", "Grupo %d" % (grafo.grupos.size() + 1), func(t: String) -> void:
		_lembrar()
		_guardar_posicoes()
		# uma caixinha fica num grupo só
		for gr: Dictionary in grafo.grupos:
			gr["nos"] = (gr["nos"] as Array).filter(func(k: String) -> bool: return not sel.has(k))
		grafo.grupos = grafo.grupos.filter(func(gr: Dictionary) -> bool: return not (gr["nos"] as Array).is_empty())
		var gid := "g%d" % Time.get_ticks_usec()
		grafo.grupos.append({"id": gid, "nome": t, "nos": sel.duplicate(), "recolhido": false})
		_redesenhar()
		_mudou()
		recado.emit("Grupo \"%s\" feito. ▾ no título recolhe; × desfaz o grupo." % t))


func _recolher_grupo(gid: String, sim: bool) -> void:
	_guardar_posicoes()
	for gr: Dictionary in grafo.grupos:
		if gr["id"] == gid:
			gr["recolhido"] = sim
			var f: GraphFrame = _molduras.get(gid)
			if f:
				gr["pos"] = [f.position_offset.x, f.position_offset.y]
	_redesenhar()
	_mudou()


func _abrir_grupo_de(no_id: String) -> void:
	for gr: Dictionary in grafo.grupos:
		if bool(gr.get("recolhido", false)) and (gr["nos"] as Array).has(no_id):
			_recolher_grupo(gr["id"], false)
			return


func _desfazer_grupo(gid: String, redesenhar: bool) -> void:
	if redesenhar:
		_lembrar()
		_guardar_posicoes()
	grafo.grupos = grafo.grupos.filter(func(gr: Dictionary) -> bool: return gr["id"] != gid)
	if redesenhar:
		_redesenhar()
		_mudou()


# --- comentários -------------------------------------------------------------------------

func novo_comentario() -> void:
	if grafo == null:
		return
	_lembrar()
	var onde := (vista.scroll_offset + vista.size * 0.35) / vista.zoom
	grafo.notas.append({"texto": "", "pos": [onde.x, onde.y], "tam": [260.0, 120.0]})
	_redesenhar()
	_mudou()
	if not _notas_vis.is_empty():
		var te: TextEdit = (_notas_vis[-1] as Node).get_meta("texto")
		te.grab_focus.call_deferred()


func _desenhar_notas() -> void:
	for i in grafo.notas.size():
		var d: Dictionary = grafo.notas[i]
		var n := GraphNode.new()
		n.name = "nota_%d" % i
		n.title = "💬 Comentário"
		n.resizable = true
		var pos: Array = d.get("pos", [0, 0])
		var tam: Array = d.get("tam", [260.0, 120.0])
		n.position_offset = Vector2(float(pos[0]), float(pos[1]))
		n.size = Vector2(float(tam[0]), float(tam[1]))
		var cor := Color("e8d27a")
		var s := CowTema.caixa(Color(cor, 0.1), Color(cor, 0.5), 8, 8)
		s.border_width_top = 0
		s.corner_radius_top_left = 0
		s.corner_radius_top_right = 0
		n.add_theme_stylebox_override("panel", s)
		var st := CowTema.caixa(Color(cor, 0.25), Color(cor, 0.5), 8, 6)
		st.border_width_bottom = 0
		st.corner_radius_bottom_left = 0
		st.corner_radius_bottom_right = 0
		n.add_theme_stylebox_override("titlebar", st)
		n.add_theme_stylebox_override("titlebar_selected", st)
		n.add_theme_color_override("title_color", cor)
		var te := TextEdit.new()
		te.text = str(d.get("texto", ""))
		te.placeholder_text = "Escreva uma nota para você (o jogo não usa)"
		te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		te.size_flags_vertical = Control.SIZE_EXPAND_FILL
		te.custom_minimum_size = Vector2(180, 60)
		te.add_theme_stylebox_override("normal", CowTema.caixa(Color.TRANSPARENT, Color.TRANSPARENT, 4, 4))
		te.add_theme_color_override("font_color", Color("f3ead0"))
		te.text_changed.connect(func() -> void:
			d["texto"] = te.text
			_mudou())
		n.add_child(te)
		n.set_meta("texto", te)
		n.resize_request.connect(func(novo: Vector2) -> void:
			n.size = novo
			d["tam"] = [novo.x, novo.y])
		vista.add_child(n)
		_notas_vis.append(n)


func _pedir_texto(titulo: String, valor: String, feito: Callable) -> void:
	var d := ConfirmationDialog.new()
	d.title = titulo
	d.ok_button_text = "OK"
	d.cancel_button_text = "Cancelar"
	var le := LineEdit.new()
	le.text = valor
	le.custom_minimum_size.x = 320
	d.add_child(le)
	add_child(d)
	var ok := func() -> void:
		if le.text.strip_edges() != "":
			feito.call(le.text.strip_edges())
		d.queue_free()
	le.text_submitted.connect(func(_t: String) -> void: ok.call())
	d.confirmed.connect(ok)
	d.canceled.connect(d.queue_free)
	d.popup_centered()
	le.grab_focus()
	le.select_all()


# --- sugestões do próximo passo ----------------------------------------------------------

const SUGESTOES_PAPEL := {
	"QUANDO": ["ctl.se", "dado.mudar", "dado.somar", "com.registrar"],
	"SE": ["dado.somar", "dado.mudar", "com.emitir", "ent.destruir"],
	"FAZER": ["ctl.esperar", "ctl.se", "com.registrar", "fx.mostrar"],
	"REPETIR": ["dado.somar", "ent.criar", "ctl.se"],
}


## O que costuma vir depois desta caixinha: um clique põe e já liga no fluxo.
func _sugerir_proximo(k: String, m: Dictionary, pap: String) -> void:
	var saidas: Array = m["fsai"]
	if saidas.is_empty():
		return
	var ops: Array = CowBusca.DEPOIS.get(str(grafo.nos[k]["op"]), SUGESTOES_PAPEL.get(pap, []))
	ops = ops.filter(func(o: String) -> bool: return CowOps.lista().has(o)).slice(0, 4)
	if ops.is_empty():
		return
	_dir.add_child(CowTema.secao("Próximo passo"))
	var porta: String = saidas[0]
	if saidas.size() > 1:
		_dir.add_child(CowTema.rotulo("Depois de \"%s\":" % porta, 13, CowTema.APAGADO))
	var fl := HFlowContainer.new()
	_dir.add_child(fl)
	for op: String in ops:
		var d: Dictionary = CowOps.lista()[op]
		var pap2 := CowNoVisual.papel_de(projeto.meta(grafo, {"op": op, "v": {}}), op)
		var b := CowTema.botao("+ " + str(d["nome"]), str(d["desc"]))
		b.add_theme_color_override("font_color", CowTema.PAPEIS[pap2].lightened(0.25))
		var o := op
		b.pressed.connect(func() -> void: _inserir_op_depois(k, porta, o))
		fl.add_child(b)
	var bo := CowTema.botao_leve("Outra…", "Escolher outra caixinha para pôr depois desta")
	bo.pressed.connect(func() -> void: inserir_depois(k, porta, get_global_mouse_position()))
	fl.add_child(bo)


func _inserir_op_depois(k: String, porta: String, op: String) -> void:
	if grafo == null or not grafo.nos.has(k):
		return
	var pos: Array = grafo.nos[k]["pos"]
	var nv: CowNoVisual = _nos.get(k)
	var largura := nv.size.x if nv else 260.0
	_onde_por = Vector2(float(pos[0]) + largura + 60.0, float(pos[1]))
	_puxando = [k, porta, "saida", "fluxo"]
	_inserir_depois = {}
	var antigos: Array = grafo.alvos(k, porta).duplicate()
	_por_caixinha(op)
	# o que vinha depois passa a vir depois da nova
	var nova := ""
	for n: CowNoVisual in _nos.values():
		if n.selected:
			nova = n.no_id
	if nova != "":
		var mk := projeto.meta(grafo, grafo.nos[nova])
		if mk["entra_fluxo"] and not mk["fsai"].is_empty():
			for velho: String in antigos:
				grafo.desligar(k, porta, velho, ">")
				grafo.ligar(nova, mk["fsai"][0], velho, ">")
			grafo.cache.clear()
			_redesenhar_fios()
	_escolha_mudou()
