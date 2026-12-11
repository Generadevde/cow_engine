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


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var corte := VSplitContainer.new()
	corte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(corte)
	var cima := HSplitContainer.new()
	cima.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corte.add_child(cima)
	cima.add_child(_painel_esquerdo())
	var meio_dir := HSplitContainer.new()
	meio_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cima.add_child(meio_dir)
	meio_dir.add_child(_meio())
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = 340
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(pc)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(_dir)
	meio_dir.add_child(sc)
	lab = CowLaboratorio.new()
	lab.logica = self
	lab.custom_minimum_size.y = 260
	corte.add_child(lab)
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
	var cab := HBoxContainer.new()
	vb.add_child(cab)
	_b_voltar = CowTema.botao("‹ Voltar", "Volta para onde você estava antes de abrir esta caixinha")
	_b_voltar.visible = false
	_b_voltar.pressed.connect(_voltar)
	cab.add_child(_b_voltar)
	_cab_nome = CowTema.rotulo("", 20)
	cab.add_child(_cab_nome)
	_cab_uso = CowTema.rotulo("", 13, CowTema.APAGADO)
	_cab_uso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cab_uso.clip_text = true
	cab.add_child(_cab_uso)
	var bp := CowTema.botao("+ Pôr caixinha", "Abre a lista de caixinhas (ou aperte Espaço no quadro, ou clique com o botão direito)")
	bp.pressed.connect(func() -> void:
		_puxando = []
		_onde_por = (vista.scroll_offset + vista.size * 0.4) / vista.zoom
		_abrir_busca(vista.get_screen_position() + vista.size * 0.3))
	cab.add_child(bp)
	_b_agrupar = CowTema.botao("Fazer caixinha", "Transforma as caixinhas escolhidas numa caixinha nova sua, que você pode usar em qualquer lugar. Escolha várias arrastando um retângulo no quadro, ou com Ctrl + clique.")
	_b_agrupar.disabled = true
	_b_agrupar.pressed.connect(_pedir_nome_para_agrupar)
	cab.add_child(_b_agrupar)
	var bpal := CowTema.botao("Em palavras", "Mostra no painel da direita o que esta regra faz, escrito em frases (QUANDO, SE, SENÃO)")
	bpal.pressed.connect(func() -> void:
		for n: CowNoVisual in _nos.values():
			n.selected = false
		_escolha_esq = {"tipo": grafo.tipo, "id": grafo.id} if grafo else {}
		_no_escolhido = ""
		_mostrar_dir())
	cab.add_child(bpal)
	var bo := CowTema.botao("Organizar", "Arruma as caixinhas em colunas, seguindo os fios. As escolhidas, ou todas se nenhuma estiver escolhida. Dá para desfazer.")
	bo.pressed.connect(organizar)
	cab.add_child(bo)
	var bd := CowTema.botao("↶", "Desfazer (Ctrl + Z)")
	bd.pressed.connect(desfazer)
	cab.add_child(bd)
	var bf := CowTema.botao("↷", "Refazer (Ctrl + Y)")
	bf.pressed.connect(refazer)
	cab.add_child(bf)
	vista = GraphEdit.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.right_disconnects = true
	vista.snapping_enabled = true
	vista.snapping_distance = 20
	vista.minimap_enabled = true
	vista.minimap_size = Vector2(180, 110)
	vista.show_arrange_button = false
	vista.show_menu = false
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
	vb.add_child(vista)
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
	_redesenhar()
	_marcar_na_lista()
	_mostrar_dir()
	vista.scroll_offset = Vector2(-40, -40)


func _limpar_vista() -> void:
	vista.clear_connections()
	for n in _nos.values():
		vista.remove_child(n)
		n.queue_free()
	_nos.clear()
	_cab_nome.text = ""
	_cab_uso.text = ""


func _redesenhar() -> void:
	_limpar_vista()
	if grafo == null:
		return
	_cab_nome.text = ("▣ " if grafo.tipo == "caixinha" else "") + grafo.nome
	if grafo.tipo == "regra":
		var d := _donos_da_regra(grafo.id)
		_cab_uso.text = ("   regra de " + d) if d != "" else "   regra solta: prenda ela num modelo para funcionar"
	else:
		_cab_uso.text = "   caixinha de %s · versão %d" % ["ação" if grafo.fluxo else "cálculo", grafo.versao]
	for k: String in grafo.nos:
		_criar_visual(k)
	_redesenhar_fios()
	_checar()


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
		if a == null or b == null:
			continue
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
		var s: StyleBox = CowTema.caixa(CowTema.PAINEL_2, CowTema.VERMELHO if com.has(k) else CowTema.BORDA_FORTE, 10, 8, 2 if com.has(k) else 1)
		nv.add_theme_stylebox_override("panel", s)
		nv.tooltip_text = nv.m["desc"]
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
					for bn3: String in CowMente.nomes_comportamentos(mt3):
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
			var ids := projeto.pecas.keys()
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
	for campo in ["nome", "descricao", "nos", "fios", "notas", "categoria", "cor", "icone", "entradas", "saidas", "fluxo", "fluxo_saidas", "versao"]:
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
		if grafo.nos.has(k) and grafo.nos[k]["op"] == "cx.entrada":
			nao = true
			continue
		grafo.apagar_no(k)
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
		if grafo.nos.has(k):
			var p: Vector2 = _nos[k].position_offset
			grafo.nos[k]["pos"] = [p.x, p.y]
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
	_dir.add_child(CowTema.titulo(m["cat"]))
	_dir.add_child(CowTema.rotulo(m["nome"], 19))
	_dir.add_child(CowTema.explica(m["desc"] if m["desc"] != "" else "Esta caixinha ainda não tem descrição."))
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
