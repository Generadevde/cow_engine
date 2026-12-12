class_name CowEspacoTelas
extends HBoxContainer
## O espaço Telas (Estúdio de Interfaces): montar HUDs, menus, inventários e janelas arrastando
## elementos na tela, dizer o que cada um mostra ("O que esta barra representa?") e testar na hora
## com valores de mentira; e escrever conversas ramificadas sem caixinhas.

signal mudou
signal ver_cena(cena_id: String)
signal recado(texto: String)

const PROPORCOES := [["16:9 (1920×1080)", 16.0 / 9.0], ["16:10", 1.6], ["4:3", 4.0 / 3.0], ["21:9 (ultrawide)", 21.0 / 9.0], ["Celular deitado (19,5:9)", 19.5 / 9.0]]

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var projeto: CowProjeto
var tela_id := ""
var conversa_id := ""
var modo := "telas"  ## "telas", "conversas", "cenas" ou "missoes"
var _cenas: CowEspacoCenas
var _missoes: CowEspacoMissoes
var _meio: Control
var _direita: Control
var escolhido := -1  ## índice do elemento escolhido
var _interacao := "clique"  ## qual interação o painel do elemento está mostrando
var comp_id := ""  ## o componente sendo editado ("" = a tela tela_id)
var _marcados: Array = []  ## índices escolhidos com Shift (para fazer um componente)
var _ver_junto := false  ## a prévia mostra junto as telas que começam abertas
var _ver_fontes := false  ## o inspetor mostra Letras e fontes
var _sim: CowSim
var _jogador: CowEntidade
var _modelo_teste := ""
var _previa: CowTelasJogo
var _moldura: AspectRatioContainer
var _sobre: Control
var _lista: VBoxContainer
var _dir: VBoxContainer
var _centro_telas: VBoxContainer
var _centro_conversas: ScrollContainer
var _cartas: VBoxContainer
var _testando := false
var _arrasto := ""  ## "mover" ou "tamanho"
var _arrasto_de := Vector2.ZERO
var _arrasto_el := {}
var _guias: Array = []
var _desfazer: Array = []
var _refazer_telas: Array = []  ## o que Ctrl + Z tirou (Ctrl + Y volta)


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 240
	add_child(esq)
	var ev := VBoxContainer.new()
	esq.add_child(ev)
	var abas := HFlowContainer.new()
	ev.add_child(abas)
	var grupo := ButtonGroup.new()
	for par: Array in [["telas", "Telas"], ["conversas", "Conversas"], ["cenas", "Cenas"], ["missoes", "Missões"]]:
		var b := CowTema.botao(par[1], {"telas": "HUD, menus, inventários e janelas", "conversas": "Diálogos com escolhas e consequências", "cenas": "Cinemáticas: câmera, personagens, falas, sons, legendas", "missoes": "Missões com objetivos que o jogo confere sozinho"}[par[0]])
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = par[0] == modo
		b.pressed.connect(func() -> void:
			modo = par[0]
			_montar())
		abas.add_child(b)
	_lista = VBoxContainer.new()
	ev.add_child(_lista)

	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	_meio = meio
	_centro_telas = VBoxContainer.new()
	_centro_telas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_child(_centro_telas)
	var paleta := HFlowContainer.new()
	_centro_telas.add_child(paleta)
	for tipo: String in CowTela.TIPOS:
		var b := CowTema.botao("+ " + CowTela.TIPOS[tipo]["nome"], "Põe um elemento novo na tela (depois arraste)")
		b.pressed.connect(func() -> void: _novo_elemento(tipo))
		paleta.add_child(b)
	var op := OptionButton.new()
	for pr: Array in PROPORCOES:
		op.add_item(pr[0])
	op.tooltip_text = "Ver como fica em outro formato de tela (as âncoras seguram os cantos)"
	op.item_selected.connect(func(i: int) -> void: _moldura.ratio = PROPORCOES[i][1])
	paleta.add_child(op)
	var bt := CowTema.botao("▶ Testar", "Ver funcionando: barras que só aparecem quando mudam, botões que abrem telas")
	bt.toggle_mode = true
	bt.toggled.connect(func(on: bool) -> void:
		_testando = on
		_previa.previa = not on
		bt.text = "■ Parar teste" if on else "▶ Testar")
	paleta.add_child(bt)
	_moldura = AspectRatioContainer.new()
	_moldura.ratio = 16.0 / 9.0
	_moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_centro_telas.add_child(_moldura)
	var fundo := Panel.new()
	fundo.add_theme_stylebox_override("panel", CowTema.caixa(Color("101311"), CowTema.BORDA, 4, 0))
	_moldura.add_child(fundo)
	_previa = CowTelasJogo.new()
	_previa.previa = true
	_previa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(_previa)
	_sobre = Control.new()
	_sobre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sobre.mouse_filter = Control.MOUSE_FILTER_STOP
	_sobre.draw.connect(_desenhar_sobre)
	_sobre.gui_input.connect(_mouse)
	fundo.add_child(_sobre)
	_centro_conversas = ScrollContainer.new()
	_centro_conversas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_centro_conversas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(_centro_conversas)
	_cartas = VBoxContainer.new()
	_cartas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_centro_conversas.add_child(_cartas)

	var sd := ScrollContainer.new()
	sd.custom_minimum_size.x = 340
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pd := PanelContainer.new()
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.add_child(pd)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.add_child(_dir)
	add_child(sd)
	_direita = sd
	_cenas = CowEspacoCenas.new()
	_cenas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cenas.visible = false
	_cenas.mudou.connect(func() -> void: mudou.emit())
	_cenas.ver_no_jogo.connect(func(id: String) -> void: ver_cena.emit(id))
	add_child(_cenas)
	_missoes = CowEspacoMissoes.new()
	_missoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missoes.visible = false
	_missoes.mudou.connect(func() -> void:
		mudou.emit()
		if modo == "missoes":
			_montar_lista_missoes())
	add_child(_missoes)

	var centro := VBoxContainer.new()
	for c: Control in [meio, _cenas, _missoes]:
		remove_child(c)
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		centro.add_child(c)
	area = CowArea.montar(self, "Telas", esq, centro, sd)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	tela_id = ""
	comp_id = ""
	_marcados.clear()
	conversa_id = ""
	for k: String in p.telas:
		tela_id = k
		break
	for k: String in p.conversas:
		conversa_id = k
		break
	_novo_laboratorio()
	_cenas.usar_projeto(p)
	_montar()


func _process(_d: float) -> void:
	if is_visible_in_tree() and _sim and _testando:
		_sim.avancar(get_process_delta_time())
	if is_visible_in_tree():
		_sobre.queue_redraw()


# --- laboratório: um jogador de mentira com valores que dá para mudar ---------------------------

func _novo_laboratorio() -> void:
	_sim = CowSim.new(projeto, 1)
	if _modelo_teste == "" or not projeto.modelos.has(_modelo_teste):
		_modelo_teste = ""
		for k: String in projeto.modelos:
			if k != CowProjeto.MUNDO and not projeto.propriedades_de(k).is_empty():
				_modelo_teste = k
				break
	_jogador = _sim.criar(_modelo_teste, {"posicao": Vector3.ZERO}) if _modelo_teste != "" else null
	_sim.camera["seguir"] = _jogador
	_previa.sim = _sim
	_previa.telas_previa = [tela_id]
	_previa.componente_previa = comp_id


# --- montar --------------------------------------------------------------------------------

func _montar() -> void:
	for c in _lista.get_children():
		c.queue_free()
	_meio.visible = modo != "cenas" and modo != "missoes"
	_direita.visible = modo != "cenas" and modo != "missoes"
	_cenas.visible = modo == "cenas"
	_missoes.visible = modo == "missoes"
	if modo == "cenas":
		_montar_cenas()
		return
	if modo == "missoes":
		_missoes.projeto = projeto
		_montar_lista_missoes()
		_missoes.montar()
		return
	_centro_telas.visible = modo == "telas"
	_centro_conversas.visible = modo == "conversas"
	var d: Dictionary = projeto.telas if modo == "telas" else projeto.conversas
	var atual := tela_id if modo == "telas" else conversa_id
	for k: String in d:
		var b := CowTema.botao(str(d[k].get("nome", k)), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = k == atual and (modo != "telas" or comp_id == "")
		b.pressed.connect(func() -> void:
			if modo == "telas":
				tela_id = k
				comp_id = ""
				escolhido = -1
				_marcados.clear()
				_previa.telas_previa = _telas_para_ver()
				_previa.componente_previa = ""
			else:
				conversa_id = k
			_montar())
		_lista.add_child(b)
	var bn := CowTema.botao("+ Tela nova" if modo == "telas" else "+ Conversa nova", "")
	bn.pressed.connect(func() -> void:
		if modo == "telas":
			var id := CowProjeto.id_de("Tela", projeto.telas)
			projeto.telas[id] = CowTela.nova(id, "Tela %d" % (projeto.telas.size() + 1))
			tela_id = id
			comp_id = ""
			escolhido = -1
			_marcados.clear()
			_previa.telas_previa = [id]
			_previa.componente_previa = ""
		else:
			var id2 := CowProjeto.id_de("Conversa", projeto.conversas)
			projeto.conversas[id2] = CowConversa.nova(id2, "Conversa %d" % (projeto.conversas.size() + 1))
			conversa_id = id2
		mudou.emit()
		_montar())
	_lista.add_child(bn)
	if modo == "telas":
		_lista.add_child(CowTema.rotulo("\nComponentes", 14, CowTema.AMBAR))
		for kc: String in projeto.componentes:
			var bc := CowTema.botao("◆ " + str(projeto.componentes[kc].get("nome", kc)), "Um conjunto de elementos feito uma vez e usado em muitas telas")
			bc.alignment = HORIZONTAL_ALIGNMENT_LEFT
			bc.toggle_mode = true
			bc.button_pressed = kc == comp_id
			bc.pressed.connect(func() -> void: abrir_componente(kc))
			_lista.add_child(bc)
		var bnc := CowTema.botao("+ Componente novo", "Um slot, uma barra com nome, uma carta, uma notificação: faça uma vez e use em todas as telas")
		bnc.pressed.connect(func() -> void:
			var idc := CowProjeto.id_de("Componente", projeto.componentes)
			projeto.componentes[idc] = CowTela.novo_componente(idc, "Componente %d" % (projeto.componentes.size() + 1))
			mudou.emit()
			abrir_componente(idc))
		_lista.add_child(bnc)
		_montar_camadas_ui()
		_lista.add_child(CowTema.explica("\nNo jogo: telas que começam abertas aparecem sozinhas. Caixinhas \"Abrir tela\", \"Fechar tela\", \"Aviso na tela\" e \"Balão de fala\" (grupo Interface)."))
		_painel_tela()
	else:
		_lista.add_child(CowTema.explica("\nNo jogo: caixinha \"Começar conversa\" (por exemplo em \"Ao interagir\" no NPC). Números escolhem a resposta; Enter continua. Duas entidades conversando sozinhas, em balões: caixinha \"Conversa entre NPCs\"."))
		_montar_conversa()


## Escolhe algo pelo explorador: muda o modo (telas, conversas, cenas, missões) e abre.
func escolher_recurso(cat: String, id: String) -> void:
	match cat:
		"telas":
			modo = "telas"
			tela_id = id
			comp_id = ""
			escolhido = -1
			_marcados.clear()
			_previa.telas_previa = _telas_para_ver()
			_previa.componente_previa = ""
			_montar()
		"componentes":
			modo = "telas"
			_montar()
			abrir_componente(id)
		"conversas":
			modo = "conversas"
			conversa_id = id
			_montar()
		"cenas":
			modo = "cenas"
			_cenas.escolher(id)
			_montar()
		"missoes":
			modo = "missoes"
			_missoes.projeto = projeto
			_missoes.missao_id = id
			_montar()


## Cria pelo explorador (ou pela pesquisa) e abre.
func novo_recurso(cat: String) -> void:
	match cat:
		"telas":
			var id := CowProjeto.id_de("Tela", projeto.telas)
			projeto.telas[id] = CowTela.nova(id, "Tela %d" % (projeto.telas.size() + 1))
			mudou.emit()
			escolher_recurso("telas", id)
		"componentes":
			var idc := CowProjeto.id_de("Componente", projeto.componentes)
			projeto.componentes[idc] = CowTela.novo_componente(idc, "Componente %d" % (projeto.componentes.size() + 1))
			mudou.emit()
			escolher_recurso("componentes", idc)
		"conversas":
			var id2 := CowProjeto.id_de("Conversa", projeto.conversas)
			projeto.conversas[id2] = CowConversa.nova(id2, "Conversa %d" % (projeto.conversas.size() + 1))
			mudou.emit()
			escolher_recurso("conversas", id2)
		"cenas":
			modo = "cenas"
			_cenas.nova_cena()
			_montar()
		"missoes":
			modo = "missoes"
			_missoes.projeto = projeto
			_missoes.nova()
			_montar()


## Uma barra ligada à vida do jogador (pela pesquisa "mostrar uma barra de vida"): na tela aberta, ou
## numa tela HUD nova.
func barra_de_vida() -> void:
	if modo != "telas" or _tela().is_empty() or comp_id != "":
		var achou := ""
		for k: String in projeto.telas:
			if bool(projeto.telas[k].get("comeca_aberta", true)):
				achou = k
				break
		if achou == "":
			achou = CowProjeto.id_de("HUD", projeto.telas)
			projeto.telas[achou] = CowTela.nova(achou, "HUD")
		escolher_recurso("telas", achou)
	_novo_elemento("barra")
	var el: Dictionary = _tela()["elementos"][escolhido]
	el["texto"] = "Vida: {vida}"
	el["liga"] = {"quem": "jogador", "nome": "", "propriedade": "vida", "maximo": "100"}
	el["tam"] = [300.0, 26.0]
	mudou.emit()
	_painel_tela()
	recado.emit("Barra de vida posta: ela mostra a propriedade \"vida\" do jogador (mude no inspetor, à direita).")


func elemento_atual() -> String:
	if projeto == null:
		return ""
	match modo:
		"telas":
			if comp_id != "" and projeto.componentes.has(comp_id):
				return "Componente: " + str(projeto.componentes[comp_id].get("nome", comp_id))
			return "Tela: " + str(_tela().get("nome", tela_id)) if not _tela().is_empty() else ""
		"conversas":
			return "Conversa: " + str(projeto.conversas[conversa_id].get("nome", conversa_id)) if projeto.conversas.has(conversa_id) else ""
		"cenas":
			return "Cena: " + str(projeto.cenas[_cenas.cena_id].get("nome", "")) if projeto.cenas.has(_cenas.cena_id) else ""
		"missoes":
			return "Missão: " + str(projeto.missoes[_missoes.missao_id].get("nome", "")) if projeto.missoes.has(_missoes.missao_id) else ""
	return ""


func _tela() -> Dictionary:
	if comp_id != "":
		return projeto.componentes.get(comp_id, {})
	return projeto.telas.get(tela_id, {})


## Camadas de interface: nome, ordem, se começa aparecendo, transparência.
func _montar_camadas_ui(onde: Control = null) -> void:
	if onde == null:
		return  # a lista da esquerda virou o explorador: as camadas estão no inspetor
	var cams: Array = projeto.camadas_ui
	for i in range(cams.size() - 1, -1, -1):  # a de cima primeiro, como numa pilha
		var c: Dictionary = cams[i]
		var h := HBoxContainer.new()
		var ln := LineEdit.new()
		ln.text = str(c.get("nome", ""))
		ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ln.tooltip_text = "O nome da camada (as caixinhas \"Camada de interface\" usam)"
		var nome_antes := str(c.get("nome", ""))
		ln.text_submitted.connect(func(x: String) -> void:
			if x.strip_edges() == "":
				return
			for t: Dictionary in projeto.telas.values():
				if Catalogo.simples(str(t.get("grupo", ""))) == Catalogo.simples(nome_antes):
					t["grupo"] = x.strip_edges()
			c["nome"] = x.strip_edges()
			mudou.emit()
			_montar())
		h.add_child(ln)
		var olho := CowTema.botao("●" if bool(c.get("comeca_visivel", true)) else "○", "Começa aparecendo no jogo (desligada: só aparece quando uma regra mostrar)")
		olho.pressed.connect(func() -> void:
			c["comeca_visivel"] = not bool(c.get("comeca_visivel", true))
			mudou.emit()
			_montar())
		h.add_child(olho)
		var bs := CowTema.botao("▲", "Mais para a frente")
		bs.disabled = i == cams.size() - 1
		bs.pressed.connect(func() -> void:
			cams.remove_at(i)
			cams.insert(i + 1, c)
			mudou.emit()
			_montar())
		h.add_child(bs)
		var bd := CowTema.botao("▼", "Mais para trás")
		bd.disabled = i == 0
		bd.pressed.connect(func() -> void:
			cams.remove_at(i)
			cams.insert(i - 1, c)
			mudou.emit()
			_montar())
		h.add_child(bd)
		var bx := CowTema.botao("×", "Apagar a camada (as telas dela ficam sem camada)")
		bx.pressed.connect(func() -> void:
			cams.remove_at(i)
			mudou.emit()
			_montar())
		h.add_child(bx)
		onde.add_child(h)
	var hn := HBoxContainer.new()
	var bn := CowTema.botao("+ Camada", "Fundo, HUD, inventário, menus, diálogos, notificações, cinemática... as suas")
	bn.pressed.connect(func() -> void:
		var n := "Camada %d" % (cams.size() + 1)
		cams.append({"nome": n, "comeca_visivel": true, "alfa": 1.0})
		mudou.emit()
		_montar())
	hn.add_child(bn)
	if cams.is_empty():
		var bp := CowTema.botao("Começar com as comuns", "Fundo, HUD, Inventário, Menus, Diálogos, Notificações e Cinemática (você muda depois)")
		bp.pressed.connect(func() -> void:
			for n2: String in ["Fundo", "HUD", "Inventário", "Menus", "Diálogos", "Notificações", "Cinemática"]:
				cams.append({"nome": n2, "comeca_visivel": true, "alfa": 1.0})
			mudou.emit()
			_montar())
		hn.add_child(bp)
	onde.add_child(hn)


## Abre um componente no editor (os mesmos botões e arrastos de uma tela).
func abrir_componente(id: String) -> void:
	if not projeto.componentes.has(id):
		return
	comp_id = id
	escolhido = -1
	_marcados.clear()
	_previa.componente_previa = id
	_previa.telas_previa = []
	_montar()


## As telas que a prévia mostra: a escolhida, e (com "ver junto") as que começam abertas.
func _telas_para_ver() -> Array:
	if not _ver_junto:
		return [tela_id]
	var r: Array = [tela_id]
	for k: String in projeto.telas:
		if k != tela_id and bool(projeto.telas[k].get("comeca_aberta", true)) and CowTela.caixa_mundo(projeto.telas[k]) == Vector2.ZERO:
			r.append(k)
	return r


## Os índices escolhidos agora: os marcados com Shift e o escolhido.
func _escolhidos() -> Array:
	var r: Array = _marcados.duplicate()
	if escolhido >= 0 and not r.has(escolhido):
		r.append(escolhido)
	var n: int = (_tela().get("elementos", []) as Array).size()
	return r.filter(func(i: int) -> bool: return i >= 0 and i < n)


## Faz um componente com os elementos escolhidos e põe um elemento componente no lugar deles.
func _fazer_componente() -> void:
	var idx := _escolhidos()
	if idx.is_empty():
		return
	_lembrar()
	idx.sort()
	var els: Array = _tela()["elementos"]
	var juntos: Array = idx.map(func(i: int) -> Dictionary: return els[i])
	var idc := CowProjeto.id_de("Componente", projeto.componentes)
	var par := CowTela.de_elementos(juntos, _base(), idc, "Componente %d" % (projeto.componentes.size() + 1))
	projeto.componentes[idc] = par[0]
	var inst: Dictionary = par[1]
	inst["id"] = "%s_%d" % [idc, els.size()]
	var lugar: int = idx[0]
	idx.reverse()
	for i: int in idx:
		els.remove_at(i)
	els.insert(lugar, inst)
	escolhido = lugar
	_marcados.clear()
	mudou.emit()
	recado.emit("Pronto: \"%s\" na lista à esquerda. Mude o componente e todas as telas que o usam mudam juntas." % par[0]["nome"])
	_montar()


func _lembrar() -> void:
	if not _tela().is_empty():
		_desfazer.append(["c:" + comp_id if comp_id != "" else tela_id, (_tela() as Dictionary).duplicate(true)])
		if _desfazer.size() > 60:
			_desfazer.pop_front()
		_refazer_telas.clear()


## Troca a tela (ou o componente) guardada pela de agora e devolve a de agora (para a outra pilha).
func _trocar_tela(u: Array) -> Array:
	var chave := str(u[0])
	var atual: Variant = projeto.componentes.get(chave.substr(2)) if chave.begins_with("c:") else projeto.telas.get(chave)
	if chave.begins_with("c:"):
		projeto.componentes[chave.substr(2)] = u[1]
	else:
		projeto.telas[chave] = u[1]
	return [chave, (atual as Dictionary).duplicate(true) if atual is Dictionary else {}]


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit:
		return
	var refaz: bool = ev.ctrl_pressed and (ev.keycode == KEY_Y or (ev.keycode == KEY_Z and ev.shift_pressed))
	var desfaz: bool = ev.ctrl_pressed and ev.keycode == KEY_Z and not ev.shift_pressed
	if modo == "telas" and ((desfaz and not _desfazer.is_empty()) or (refaz and not _refazer_telas.is_empty())):
		if desfaz:
			_refazer_telas.append(_trocar_tela(_desfazer.pop_back()))
		else:
			_desfazer.append(_trocar_tela(_refazer_telas.pop_back()))
		escolhido = -1
		_marcados.clear()
		mudou.emit()
		_montar()
		get_viewport().set_input_as_handled()
	elif ev.keycode == KEY_DELETE and (escolhido >= 0 or not _marcados.is_empty()):
		_lembrar()
		var tirar := _escolhidos()
		tirar.sort()
		tirar.reverse()
		for i: int in tirar:
			(_tela()["elementos"] as Array).remove_at(i)
		escolhido = -1
		_marcados.clear()
		mudou.emit()
		_painel_tela()
		get_viewport().set_input_as_handled()


func _novo_elemento(tipo: String) -> void:
	if _tela().is_empty():
		recado.emit("Crie uma tela primeiro (à esquerda).")
		return
	if tipo == "componente" and projeto.componentes.keys().filter(func(k: String) -> bool: return k != comp_id).is_empty():
		recado.emit("Ainda não há componente. Faça um à esquerda (\"+ Componente novo\"), ou escolha elementos com Shift + clique e use \"Fazer componente\".")
		return
	_lembrar()
	var els: Array = _tela()["elementos"]
	var el := CowTela.elemento(tipo, "%s_%d" % [tipo, els.size() + 1])
	if tipo == "componente":
		for kc: String in projeto.componentes:
			if kc != comp_id:
				el["componente"] = kc
				el["valores"] = {}
				el["tam"] = (projeto.componentes[kc].get("tam", [200.0, 80.0]) as Array).duplicate()
				break
	el["pos"] = [40.0 + els.size() * 12.0, 40.0 + els.size() * 12.0]
	els.append(el)
	escolhido = els.size() - 1
	mudou.emit()
	_painel_tela()


# --- arrastar e redimensionar na tela ----------------------------------------------------------

## Onde os elementos se arrumam: a tela inteira, ou a caixa de uma tela no mundo (no meio da prévia).
func _base() -> Vector2:
	var cx := CowTela.caixa_mundo(_tela())
	return cx if cx != Vector2.ZERO else _previa.size / _previa.escala()


func _desl() -> Vector2:
	var cx := CowTela.caixa_mundo(_tela())
	return Vector2.ZERO if cx == Vector2.ZERO else (_previa.size / _previa.escala() - cx) * 0.5 * _previa.escala()


func _ret(el: Dictionary) -> Rect2:
	var k := _previa.escala()
	return Rect2(_desl() + CowTela.posicao(el, _base()) * k, Vector2(float(el["tam"][0]), float(el["tam"][1])) * k)


func _mouse(ev: InputEvent) -> void:
	if _testando:
		_previa._gui_input(ev)
		return
	var els: Array = _tela().get("elementos", [])
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if escolhido >= 0 and escolhido < els.size():
				var r := _ret(els[escolhido])
				if Rect2(r.end - Vector2(14, 14), Vector2(18, 18)).has_point(ev.position):
					_lembrar()
					_arrasto = "tamanho"
					_arrasto_de = ev.position
					_arrasto_el = (els[escolhido] as Dictionary).duplicate(true)
					return
			var achou := -1
			for i in range(els.size() - 1, -1, -1):
				if _ret(els[i]).has_point(ev.position):
					achou = i
					break
			if ev.shift_pressed:
				if escolhido >= 0 and not _marcados.has(escolhido):
					_marcados.append(escolhido)
				if achou >= 0:
					if _marcados.has(achou):
						_marcados.erase(achou)
					else:
						_marcados.append(achou)
				escolhido = -1
				_painel_tela()
				return
			_marcados.clear()
			escolhido = achou
			if escolhido >= 0:
				_lembrar()
				_arrasto = "mover"
				_arrasto_de = ev.position
				_arrasto_el = (els[escolhido] as Dictionary).duplicate(true)
			_painel_tela()
		else:
			if _arrasto != "":
				mudou.emit()
				_painel_tela()
			_arrasto = ""
			_guias.clear()
	elif ev is InputEventMouseMotion and _arrasto != "" and escolhido >= 0 and escolhido < els.size():
		var k := _previa.escala()
		var el: Dictionary = els[escolhido]
		var d: Vector2 = (ev.position - _arrasto_de) / k
		if _arrasto == "tamanho":
			el["tam"] = [maxf(snappedf(float(_arrasto_el["tam"][0]) + d.x, 4.0), 12.0), maxf(snappedf(float(_arrasto_el["tam"][1]) + d.y, 4.0), 12.0)]
			return
		var base := _base()
		var canto := CowTela.posicao(_arrasto_el, base) + d
		canto = _alinhar(el, canto, base)
		el["pos"] = CowTela.pos_de(el, canto, base)


## Alinhamento automático: encosta nas bordas e no meio da tela e nas bordas das outras peças.
func _alinhar(el: Dictionary, canto: Vector2, base: Vector2) -> Vector2:
	_guias.clear()
	var t := Vector2(float(el["tam"][0]), float(el["tam"][1]))
	var xs := [0.0, base.x * 0.5, base.x]
	var ys := [0.0, base.y * 0.5, base.y]
	for o: Dictionary in _tela().get("elementos", []):
		if o == el:
			continue
		var op := CowTela.posicao(o, base)
		var ot := Vector2(float(o["tam"][0]), float(o["tam"][1]))
		xs.append_array([op.x, op.x + ot.x, op.x + ot.x * 0.5])
		ys.append_array([op.y, op.y + ot.y, op.y + ot.y * 0.5])
	var perto := 8.0
	for lado: Array in [[0.0, "x"], [0.5, "x"], [1.0, "x"]]:
		var v := canto.x + t.x * float(lado[0])
		for x: float in xs:
			if absf(v - x) < perto:
				canto.x = x - t.x * float(lado[0])
				_guias.append(["x", x])
				break
	for lado2: Array in [[0.0, "y"], [0.5, "y"], [1.0, "y"]]:
		var v2 := canto.y + t.y * float(lado2[0])
		for y: float in ys:
			if absf(v2 - y) < perto:
				canto.y = y - t.y * float(lado2[0])
				_guias.append(["y", y])
				break
	return Vector2(snappedf(canto.x, 2.0), snappedf(canto.y, 2.0))


func _desenhar_sobre() -> void:
	if _testando or modo != "telas":
		return
	var els: Array = _tela().get("elementos", [])
	var k := _previa.escala()
	for i in els.size():
		var r := _ret(els[i])
		_sobre.draw_rect(r, Color(1, 1, 1, 0.12) if not _marcados.has(i) else CowTema.AZUL, false, 1.0 if not _marcados.has(i) else 2.0)
	if escolhido >= 0 and escolhido < els.size():
		var r2 := _ret(els[escolhido])
		_sobre.draw_rect(r2, CowTema.AMBAR, false, 2.0)
		_sobre.draw_rect(Rect2(r2.end - Vector2(10, 10), Vector2(12, 12)), CowTema.AMBAR)
	for g: Array in _guias:
		var dl := _desl()
		if g[0] == "x":
			_sobre.draw_line(Vector2(dl.x + float(g[1]) * k, 0), Vector2(dl.x + float(g[1]) * k, _sobre.size.y), Color(CowTema.VERDE, 0.7), 1.0)
		else:
			_sobre.draw_line(Vector2(0, dl.y + float(g[1]) * k), Vector2(_sobre.size.x, dl.y + float(g[1]) * k), Color(CowTema.VERDE, 0.7), 1.0)
	if els.is_empty():
		_sobre.draw_string(get_theme_default_font(), Vector2(30, 50), ("Componente vazio" if comp_id != "" else "Tela vazia") + ": use os botões \"+\" acima para pôr uma barra, um texto, um botão...", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CowTema.APAGADO)


func _montar_lista_missoes() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for k: String in projeto.missoes:
		var b := CowTema.botao(str(projeto.missoes[k].get("nome", k)), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = k == _missoes.missao_id
		b.pressed.connect(func() -> void:
			_missoes.missao_id = k
			_montar_lista_missoes()
			_missoes.montar())
		_lista.add_child(b)
	var bn := CowTema.botao("+ Missão nova", "")
	bn.pressed.connect(func() -> void:
		_missoes.projeto = projeto
		_missoes.nova()
		_montar_lista_missoes())
	_lista.add_child(bn)
	_lista.add_child(CowTema.explica("\nNo jogo: \"Começar missão\" (grupo Missões), uma resposta de conversa, ou \"Próxima missão\" de outra. Nas telas: {missão} e {objetivo}."))


func _montar_cenas() -> void:
	for k: String in projeto.cenas:
		var b := CowTema.botao(str(projeto.cenas[k].get("nome", k)), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = k == _cenas.cena_id
		b.pressed.connect(func() -> void:
			_cenas.escolher(k)
			_montar())
		_lista.add_child(b)
	var bn := CowTema.botao("+ Cena nova", "")
	bn.pressed.connect(func() -> void:
		_cenas.nova_cena()
		_montar())
	_lista.add_child(bn)
	var ba := CowTema.botao("Apagar cena", "")
	ba.pressed.connect(func() -> void:
		projeto.cenas.erase(_cenas.cena_id)
		var prox := ""
		for k2: String in projeto.cenas:
			prox = k2
			break
		_cenas.escolher(prox)
		mudou.emit()
		_montar())
	_lista.add_child(ba)
	_lista.add_child(CowTema.explica("\nNo jogo: caixinha \"Tocar cena\" (grupo Cenas) e o evento \"Ao terminar a cena\"."))
	_cenas.montar()


# --- painel da direita (telas) ----------------------------------------------------------------

func _limpar() -> void:
	for c in _dir.get_children():
		c.queue_free()
	_assentar.call_deferred()


## Textos que quebram linha mudam de altura depois de o painel se arrumar, e o Godot às vezes não
## arruma de novo (um campo fica por baixo do botão seguinte). Dois quadros depois, arruma tudo de novo.
func _assentar() -> void:
	for i in 2:
		await get_tree().process_frame
	if not is_instance_valid(_dir):
		return
	var fila: Array = [_dir]
	var todos: Array = []
	while not fila.is_empty():
		var c: Node = fila.pop_back()
		if c is Container:
			todos.append(c)
		fila.append_array(c.get_children())
	todos.reverse()
	for c2: Container in todos:
		c2.update_minimum_size()
		c2.queue_sort()


func _campo(rotulo: String, valor: String, f: Callable, dica := "") -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	var r := CowTema.rotulo(rotulo, 13)
	r.custom_minimum_size.x = 96
	h.add_child(r)
	var le := LineEdit.new()
	le.text = valor
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.tooltip_text = dica
	le.text_changed.connect(func(t: String) -> void:
		f.call(t)
		mudou.emit())
	h.add_child(le)
	_dir.add_child(h)


func _opcoes(rotulo: String, nomes: Array, chaves: Array, atual: String, f: Callable) -> void:
	var h := HBoxContainer.new()
	var r := CowTema.rotulo(rotulo, 13)
	r.custom_minimum_size.x = 96
	h.add_child(r)
	var o := OptionButton.new()
	o.clip_text = true
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n: String in nomes:
		o.add_item(n)
	o.select(maxi(chaves.find(atual), 0))
	o.item_selected.connect(func(i: int) -> void:
		f.call(chaves[i])
		mudou.emit())
	h.add_child(o)
	_dir.add_child(h)


func _cor(rotulo: String, el: Dictionary, chave: String) -> void:
	var h := HBoxContainer.new()
	var r := CowTema.rotulo(rotulo, 13)
	r.custom_minimum_size.x = 96
	h.add_child(r)
	var c := ColorPickerButton.new()
	c.color = Color.from_string(str(el.get(chave, "#ffffff")), Color.WHITE)
	c.custom_minimum_size = Vector2(80, 28)
	c.color_changed.connect(func(cc: Color) -> void:
		el[chave] = "#" + cc.to_html(true)
		mudou.emit())
	h.add_child(c)
	_dir.add_child(h)


func _botao_fontes() -> void:
	var b := CowTema.botao("Letras e fontes…", "Trazer fontes (.ttf, .otf), estilos de letra com contorno e sombra, e qual vale em cada uso")
	b.pressed.connect(func() -> void:
		_ver_fontes = true
		_painel_tela())
	_dir.add_child(b)
	var bc := CowTema.botao("Tela pronta: criação de personagem", "Uma tela nova com retrato que gira, nome, seletores (corpo, cores, cabeça, classe, origem, poder), atributos com pontos e botão de começar. Tudo nela se muda ou apaga.")
	bc.pressed.connect(criacao_pronta)
	_dir.add_child(bc)
	var bp := CowTema.botao("Tela pronta: menu de pausa", "A tela \"Pausa\" (P abre e fecha; o jogo para enquanto ela está aberta) com Continuar, Salvar, Novo jogo e Sair")
	bp.pressed.connect(func() -> void: menu_pronto("pausa"))
	_dir.add_child(bp)
	var bi := CowTema.botao("Tela pronta: menu inicial", "A tela que abre no começo (o jogo espera) com o nome do jogo, Novo jogo, Continuar (o último save) e Sair")
	bi.pressed.connect(func() -> void: menu_pronto("inicio"))
	_dir.add_child(bi)


## Menus prontos ("pausa" ou "inicio"): a tela, os botões e as regras que ela precisa (no Mundo). Tudo
## comum: dá para mudar ou apagar.
func menu_pronto(qual: String) -> void:
	var pausa := qual == "pausa"
	var id := CowProjeto.id_de("Pausa" if pausa else "Menu inicial", projeto.telas)
	var t := CowTela.nova(id, "Pausa" if pausa else "Menu inicial")
	t["comeca_aberta"] = not pausa
	t["bloqueia"] = true
	t["pausa"] = true
	t["fecha_ao_cancelar"] = pausa
	t["camada"] = 50.0
	var fundo := CowTela.elemento("painel", "fundo")
	fundo["ancora"] = "meio"
	fundo["pos"] = [0.0, 0.0]
	fundo["tam"] = [2400.0, 1400.0]
	fundo["fundo"] = "#000000b0" if pausa else "#0b0d10f2"
	t["elementos"].append(fundo)
	var titulo := CowTela.elemento("texto", "titulo")
	titulo["ancora"] = "meio"
	titulo["pos"] = [0.0, -170.0]
	titulo["tam"] = [700.0, 80.0]
	titulo["texto"] = "Pausado" if pausa else projeto.nome
	titulo["fonte"] = 54.0
	titulo["alinhar"] = "meio"
	titulo["cor"] = "#f2b84b"
	t["elementos"].append(titulo)
	var botoes: Array = [["continuar", "Continuar", {"acao": "fechar", "alvo": ""}], ["salvar", "Salvar", {"acao": "evento", "alvo": "salvar_menu"}], ["novo", "Novo jogo", {"acao": "novo_jogo", "alvo": ""}], ["sair", "Sair", {"acao": "sair", "alvo": ""}]] if pausa \
		else [["novo", "Novo jogo", {"acao": "fechar", "alvo": ""}], ["continuar", "Continuar", {"acao": "evento", "alvo": "continuar_menu"}], ["sair", "Sair", {"acao": "sair", "alvo": ""}]]
	for i in botoes.size():
		var b := CowTela.elemento("botao", str(botoes[i][0]))
		b["ancora"] = "meio"
		b["pos"] = [0.0, -60.0 + i * 70.0]
		b["tam"] = [320.0, 56.0]
		b["texto"] = str(botoes[i][1])
		b["fonte"] = 24.0
		b["alinhar"] = "meio"
		b["clique"] = botoes[i][2]
		t["elementos"].append(b)
	projeto.telas[id] = t
	# as regras, no Mundo: a tecla P (pausa); salvar e continuar pelo save "automático"
	var mundo: Dictionary = projeto.modelos.get(CowProjeto.MUNDO, {})
	var g := CowGrafo.new()
	g.id = CowProjeto.id_de("menu_pausa" if pausa else "menu_inicial", projeto.regras)
	g.nome = "Menu de pausa" if pausa else "Menu inicial"
	if pausa:
		g.descricao = "P abre e fecha a pausa; Salvar grava no save \"automático\"."
		var tc := g.novo_no("ev.tecla", {"tecla": "P"}, Vector2(40, 40))
		var alt := g.novo_no("ui.alternar", {"tela": str(t["nome"])}, Vector2(300, 40))
		g.ligar(tc, "então", alt, ">")
		var rs := g.novo_no("ev.receber", {"evento": "salvar_menu"}, Vector2(40, 200))
		var sv := g.novo_no("dado.salvar_jogo", {"espaço": "automático"}, Vector2(300, 200))
		var av := g.novo_no("ui.aviso", {"texto": "Jogo salvo"}, Vector2(560, 200))
		g.ligar(rs, "então", sv, ">")
		g.ligar(sv, "salvou", av, ">")
	else:
		g.descricao = "Continuar carrega o save \"automático\" (se não tem, começa do zero) e fecha o menu."
		var rc := g.novo_no("ev.receber", {"evento": "continuar_menu"}, Vector2(40, 40))
		var fe := g.novo_no("ui.fechar", {"tela": str(t["nome"])}, Vector2(300, 40))
		var ca := g.novo_no("dado.carregar_jogo", {"espaço": "automático"}, Vector2(560, 40))
		g.ligar(rc, "então", fe, ">")
		g.ligar(fe, "então", ca, ">")
	projeto.regras[g.id] = g
	if not mundo.is_empty():
		(mundo.get("regras", []) as Array).append(g.id)
	mudou.emit()
	escolher_recurso("telas", id)
	recado.emit(("Menu de pausa posto: P abre e fecha, e o jogo para enquanto ele está aberto. A regra \"Menu de pausa\" fica no Mundo." if pausa else "Menu inicial posto: abre no começo e o jogo espera. A regra \"Menu inicial\" (Continuar) fica no Mundo.") + " Mude à vontade.")


## O modelo que a câmera segue (o do jogador): o que tem uma caixinha "Câmera seguir" nas regras.
func _modelo_do_jogador() -> String:
	for k: String in projeto.modelos:
		for r: Variant in projeto.modelos[k].get("regras", []):
			var g: Variant = projeto.regras.get(str(r))
			if g is CowGrafo:
				for n: Variant in (g as CowGrafo).nos.values():
					if n is Dictionary and str((n as Dictionary).get("op", "")) == "jog.camera":
						return k
	return ""


## Faz a tela pronta de criação de personagem, com o que o projeto já tem: o corpo e as cores da peça do
## jogador e o primeiro encaixe do esqueleto dela.
func criacao_pronta() -> void:
	var mj := _modelo_do_jogador()
	var peca := str(projeto.modelos.get(mj, {}).get("aparencia", "")) if mj != "" else ""
	var corpos := [["Corpo 1", peca]] if peca != "" else []
	var cores := []
	var m := Modelo.abrir(str(projeto.pecas.get(peca, ""))) if peca != "" else null
	if m:
		var conta := {}
		for c: Vector3i in m.cubos:
			var ti: int = m.cubos[c] % 64
			conta[ti] = int(conta.get(ti, 0)) + 1
		var ordem := conta.keys()
		ordem.sort_custom(func(a: int, b: int) -> bool: return conta[a] > conta[b])
		for ti: int in ordem.slice(0, 3):
			var ops := [ti]
			for o: int in [4, 0, 15, 25, 22, 19]:
				if o != ti and ops.size() < 6:
					ops.append(o)
			cores.append(["Cor %d" % (cores.size() + 1), ti, ops])
	var enc := ""
	if peca != "" and projeto.esqueletos.has(peca):
		var es: Array = CowEsqueleto.encaixes(projeto.esqueletos[peca])
		if not es.is_empty():
			enc = str(es[0].get("nome", ""))
	var id := CowProjeto.id_de("Criacao", projeto.telas)
	var t := CowCriacao.tela_pronta(id, corpos, cores, [["Nada", "nada"]] if enc != "" else [], enc, str(projeto.modelos.get(mj, {}).get("nome", "")) if mj != "" else "")
	t["nome"] = "Criação de personagem"
	projeto.telas[id] = t
	mudou.emit()
	escolher_recurso("telas", id)
	recado.emit("Tela de criação posta. Nada nela é obrigatório: apague o que não quiser e mude as opções no inspetor. Os atributos gastam a propriedade \"pontos_livres\" do jogador (se ele não tiver, não há limite).")


func _painel_tela() -> void:
	_painel_tela_conteudo()
	if modo == "telas" and comp_id == "":
		# as camadas valem para todas as telas: ficam no fim do inspetor
		_dir.add_child(CowTema.secao("Camadas da interface", false))
		_montar_camadas_ui(_dir)


func _painel_tela_conteudo() -> void:
	_limpar()
	if _ver_fontes:
		var pf := CowPainelFontes.new()
		_dir.add_child(pf)
		pf.montar(projeto)
		pf.mudou.connect(func() -> void:
			mudou.emit()
			CowFontes.esquecer()
			_previa.queue_redraw())
		pf.voltar.connect(func() -> void:
			_ver_fontes = false
			_painel_tela())
		return
	var t := _tela()
	if t.is_empty():
		_dir.add_child(CowTema.titulo("Telas"))
		_dir.add_child(CowTema.explica("Uma tela é tudo o que aparece por cima do jogo: o HUD, um menu, o inventário, uma janela de comércio. Crie uma à esquerda e ponha elementos nela."))
		_botao_fontes()
		return
	var els: Array = t["elementos"]
	if escolhido < 0 and not _escolhidos().is_empty():
		_painel_marcados()
		return
	if (escolhido < 0 or escolhido >= els.size()) and comp_id != "":
		_painel_componente(t)
		return
	if escolhido < 0 or escolhido >= els.size():
		_dir.add_child(CowTema.titulo("Tela"))
		_campo("Nome", str(t.get("nome", "")), func(x: String) -> void: t["nome"] = x, "As caixinhas abrem e fecham a tela por este nome")
		_opcoes("Uso", ["Interface e menu", "HUD", "Inventário", "Diálogo"], ["", "hud", "inventarios", "dialogos"], str(t.get("uso", "")), func(x: String) -> void:
			t["uso"] = x
			_previa.queue_redraw())
		_botao_fontes()
		var ca := CheckBox.new()
		ca.text = "Começa aberta (HUD)"
		ca.button_pressed = bool(t.get("comeca_aberta", true))
		ca.toggled.connect(func(on: bool) -> void:
			t["comeca_aberta"] = on
			mudou.emit())
		_dir.add_child(ca)
		var cb := CheckBox.new()
		cb.text = "Segura os cliques (menu, janela)"
		cb.tooltip_text = "Com ela aberta, clicar fora dela não chega no jogo"
		cb.button_pressed = bool(t.get("bloqueia", false))
		cb.toggled.connect(func(on: bool) -> void:
			t["bloqueia"] = on
			mudou.emit()
			_painel_tela())
		_dir.add_child(cb)
		var cpz := CheckBox.new()
		cpz.text = "Pausa o jogo enquanto aberta"
		cpz.tooltip_text = "Menu de pausa, inventário, mapa: com ela aberta o tempo do jogo para (nada anda); fechou, continua"
		cpz.button_pressed = bool(t.get("pausa", false))
		cpz.toggled.connect(func(on: bool) -> void:
			t["pausa"] = on
			mudou.emit())
		_dir.add_child(cpz)
		if bool(t.get("bloqueia", false)):
			var cc := CheckBox.new()
			cc.text = "Cancelar fecha esta tela"
			cc.tooltip_text = "Backspace ou o botão B do controle fecham a tela (e avisam o evento \"cancelar\" com o nome dela). Sem isso, só avisam."
			cc.button_pressed = bool(t.get("fecha_ao_cancelar", true))
			cc.toggled.connect(func(on: bool) -> void:
				t["fecha_ao_cancelar"] = on
				mudou.emit())
			_dir.add_child(cc)
		var nomes_cam: Array = projeto.camadas_ui.map(func(c: Dictionary) -> String: return str(c.get("nome", "")))
		_opcoes("Camada", ["(nenhuma)"] + nomes_cam, [""] + nomes_cam, str(t.get("grupo", "")), func(x: String) -> void:
			t["grupo"] = x
			mudou.emit())
		_campo("Ordem na camada", str(t.get("camada", 0.0)), func(x: String) -> void: t["camada"] = x.to_float(), "Dentro da mesma camada, número maior fica na frente")
		var cj := CheckBox.new()
		cj.text = "Ver com as outras telas abertas no começo"
		cj.tooltip_text = "Mostra por baixo e por cima as telas que começam abertas, na ordem das camadas (só para ver como ficam juntas)"
		cj.button_pressed = _ver_junto
		cj.toggled.connect(func(on: bool) -> void:
			_ver_junto = on
			_previa.telas_previa = _telas_para_ver())
		_dir.add_child(cj)
		if not (t.get("no_mundo") is Dictionary):
			t["no_mundo"] = {"ligado": false, "modelo": "", "altura": 2.6, "distancia": 30.0, "tam": [200.0, 60.0]}
		var nm: Dictionary = t["no_mundo"]
		var cm := CheckBox.new()
		cm.text = "No mundo, em cima das entidades"
		cm.tooltip_text = "A tela aparece em cima de cada entidade de um modelo (a vida em cima da cabeça dos inimigos, o nome dos NPCs). Nos elementos, \"De quem\" = \"A entidade onde a tela está\"."
		cm.button_pressed = bool(nm.get("ligado", false))
		cm.toggled.connect(func(on: bool) -> void:
			nm["ligado"] = on
			mudou.emit()
			_painel_tela())
		_dir.add_child(cm)
		if bool(nm.get("ligado", false)):
			var mods: Array = projeto.modelos.keys().filter(func(k2: String) -> bool: return k2 != CowProjeto.MUNDO)
			_opcoes("Modelo", mods.map(func(k2: String) -> String: return str(projeto.modelos[k2]["nome"])), mods.map(func(k2: String) -> String: return str(projeto.modelos[k2]["nome"])), str(nm.get("modelo", "")), func(x: String) -> void: nm["modelo"] = x)
			_campo("Altura (m)", str(nm.get("altura", 2.6)), func(x: String) -> void: nm["altura"] = x.to_float(), "Quantos metros acima do pé da entidade")
			_campo("Até (m)", str(nm.get("distancia", 30.0)), func(x: String) -> void: nm["distancia"] = x.to_float(), "Só aparece nas entidades até esta distância do meio da tela")
			for par: Array in [["sumir", true, "Some aos poucos perto da distância máxima", "Em vez de sumir de uma vez"], ["escala_zoom", false, "Fica menor quando a câmera se afasta", "Como se estivesse presa no mundo (placas, nomes)"]]:
				var cbm := CheckBox.new()
				cbm.text = par[2]
				cbm.tooltip_text = par[3]
				cbm.button_pressed = bool(nm.get(par[0], par[1]))
				cbm.toggled.connect(func(on: bool) -> void:
					nm[par[0]] = on
					mudou.emit())
				_dir.add_child(cbm)
			var tm: Array = nm.get("tam", [200.0, 60.0])
			_campo("Caixa (px)", "%d x %d" % [int(tm[0]), int(tm[1])], func(x: String) -> void:
				var pc := x.replace("×", "x").split("x")
				if pc.size() == 2 and pc[0].strip_edges().is_valid_float() and pc[1].strip_edges().is_valid_float():
					nm["tam"] = [maxf(pc[0].to_float(), 20.0), maxf(pc[1].to_float(), 10.0)], "O tamanho da área dos elementos, em cima da entidade (largura x altura)")
		_opcoes("Ao abrir", CowTela.ENTRADAS, CowTela.ENTRADAS, str(t.get("entrada", "nenhuma")), func(x: String) -> void:
			t["entrada"] = x
			mudou.emit())
		_campo("Entrada (s)", str(t.get("entrada_s", 0.25)), func(x: String) -> void: t["entrada_s"] = maxf(x.to_float(), 0.01), "Quanto tempo a tela leva para entrar")
		_dir.add_child(CowTema.explica("Clique num elemento para mudar. Arraste para mover; o quadradinho do canto muda o tamanho. Delete apaga; Ctrl+Z desfaz. Shift + clique escolhe vários (para fazer um componente)."))
		_problemas(t)
		_laboratorio()
		var ba := CowTema.botao("Apagar tela", "")
		ba.pressed.connect(func() -> void:
			projeto.telas.erase(tela_id)
			tela_id = ""
			mudou.emit()
			_montar())
		_dir.add_child(ba)
		return
	var el: Dictionary = els[escolhido]
	var tipo := str(el["tipo"])
	_dir.add_child(CowTema.titulo(CowTela.TIPOS[tipo]["nome"]))
	if tipo == "componente":
		_painel_instancia(el)
	if tipo == "efeito":
		var nomes_ef: Array = [""] + projeto.efeitos.keys().map(func(k: String) -> String: return str(projeto.efeitos[k].get("nome", k)))
		_opcoes("Efeito", nomes_ef.map(func(x: String) -> String: return x if x != "" else "(nenhum)"), nomes_ef, str(el.get("efeito", "")), func(x: String) -> void:
			el["efeito"] = x
			mudou.emit())
		_campo("Tamanho (px por metro)", str(el.get("px_por_metro", 60.0)), func(x: String) -> void: el["px_por_metro"] = maxf(x.to_float(), 1.0), "Quantos pixels da tela tem um metro do efeito (o efeito nasce embaixo, no meio da caixa)")
		var cr := CheckBox.new()
		cr.text = "Começa de novo quando acaba"
		cr.tooltip_text = "Para efeitos com duração (uma explosão). Os sem fim (fogo) rodam sempre. Quando o elemento some e aparece de novo (Quando aparece), o efeito começa do zero."
		cr.button_pressed = bool(el.get("repetir", true))
		cr.toggled.connect(func(on: bool) -> void:
			el["repetir"] = on
			mudou.emit())
		_dir.add_child(cr)
		_dir.add_child(CowTema.explica("Um efeito do espaço Efeitos dentro da tela: brilho num item raro, fogo num retrato, estrelas ao subir de nível. Junto com \"Recortado pela caixa de\", fica dentro de um painel."))
	if tipo not in ["componente", "efeito", "mapa", "tabela", "camera", "turnos", "campo"]:
		var dica_txt := "Use {propriedade} para mostrar valores: \"Vida: {vida}/{vida_max}\", \"Ouro: {ouro}\". Em Letras, várias linhas formam um desenho."
		var te := TextEdit.new()
		te.text = str(el.get("texto", ""))
		te.custom_minimum_size.y = 60 if tipo != "letras" else 120
		te.tooltip_text = dica_txt
		te.text_changed.connect(func() -> void:
			el["texto"] = te.text
			mudou.emit())
		_dir.add_child(CowTema.rotulo("Texto", 13))
		_dir.add_child(te)
	_dir.add_child(CowTema.secao("O que ele mostra?"))
	var l: Dictionary = el["liga"]
	_opcoes("De quem", CowTela.QUEM.map(func(q: String) -> String: return CowTela.NOMES_QUEM[q]), CowTela.QUEM, str(l.get("quem", "jogador")), func(x: String) -> void:
		l["quem"] = x
		_painel_tela())
	if str(l.get("quem")) in ["nome", "modelo"]:
		_campo("Qual", str(l.get("nome", "")), func(x: String) -> void: l["nome"] = x, "O nome da entidade, ou o nome do modelo")
	var props := ["", "nome"]
	for k: String in projeto.modelos:
		for pr: Dictionary in projeto.propriedades_de(k):
			if not props.has(pr["nome"]):
				props.append(pr["nome"])
	if tipo == "tabela":
		_opcoes("Linhas de", CowTela.FONTES_TABELA.map(func(x: String) -> String: return CowTela.NOMES_FONTES_TABELA[x]), CowTela.FONTES_TABELA, str(el.get("fonte_tabela", "lista")), func(x: String) -> void:
			el["fonte_tabela"] = x
			mudou.emit()
			_painel_tela())
		match str(el.get("fonte_tabela", "lista")):
			"modelo":
				var nomes_m: Array = projeto.modelos.keys().filter(func(k: String) -> bool: return k != CowProjeto.MUNDO).map(func(k: String) -> String: return str(projeto.modelos[k].get("nome", k)))
				_opcoes("Modelo", nomes_m, nomes_m, str(el.get("modelo_tabela", "")), func(x: String) -> void: el["modelo_tabela"] = x)
			"banco":
				var nomes_b: Array = projeto.bancos.values().map(func(b: Dictionary) -> String: return str(b.get("nome", "")))
				_opcoes("Banco", nomes_b, nomes_b, str(el.get("banco", "")), func(x: String) -> void: el["banco"] = x)
			_:
				_opcoes("Propriedade", props.map(func(x: String) -> String: return x if x != "" else "(nenhuma)"), props, str(l.get("propriedade", "")), func(x: String) -> void: l["propriedade"] = x)
		_campo("Colunas", str(el.get("colunas_tabela", "Nome=nome")), func(x: String) -> void: el["colunas_tabela"] = x, "Título=campo, separadas por vírgula: Nome=nome, Vida=vida, Ouro=ouro:direita (\":direita\" ou \":meio\" alinha)")
		_dir.add_child(CowTema.explica("Mostra uma lista em colunas: comércio, ranking, lista de NPCs (todas de um modelo), estatísticas, um banco de dados. No jogo, clicar no título ordena, a roda rola, e clicar numa linha faz a interação \"Ao clicar\" (o evento traz o item e a posição)."))
	if tipo == "mapa":
		_campo("Metros", str(el.get("metros", 60.0)), func(x: String) -> void: el["metros"] = x.to_float(), "Quantos metros de mundo cabem na largura. 0 = o mundo todo.")
		var cg := CheckBox.new()
		cg.text = "Gira com a câmera"
		cg.tooltip_text = "Desligado: o norte fica em cima. Ligado: o mapa gira como a vista do jogo."
		cg.button_pressed = bool(el.get("gira", false))
		cg.toggled.connect(func(on: bool) -> void:
			el["gira"] = on
			mudou.emit())
		_dir.add_child(cg)
		var ce := CheckBox.new()
		ce.text = "Só o que já foi explorado"
		ce.tooltip_text = "O resto fica escuro até o jogador passar perto (fica guardado no save)."
		ce.button_pressed = bool(el.get("explorar", false))
		ce.toggled.connect(func(on: bool) -> void:
			el["explorar"] = on
			mudou.emit()
			_painel_tela())
		_dir.add_child(ce)
		if bool(el.get("explorar", false)):
			_campo("Vê (m)", str(el.get("visao", 15.0)), func(x: String) -> void: el["visao"] = x.to_float(), "Até onde o jogador descobre o mapa em volta dele")
		_campo("Marcas", str(el.get("marcas", "")), func(x: String) -> void: el["marcas"] = x, "Modelo=letra[:cor], separadas por vírgula: Lobo=L:#ff4040, Vila=V:#ffd060, Baú=B")
		_dir.add_child(CowTema.explica("O mapa se desenha sozinho do chão do mundo (cor de cada tipo de chão, mais claro no alto), com \"@\" em quem ele segue (De quem) e as marcas dos modelos que você escolher."))
	if tipo == "seletor":
		_opcoes("Muda", CowCriacao.APLICA.map(func(x: Array) -> String: return str(x[1])), CowCriacao.APLICA.map(func(x: Array) -> String: return str(x[0])), str(el.get("aplica", "propriedade")), func(x: String) -> void:
			el["aplica"] = x
			_painel_tela.call_deferred())
		var rotulo_alvo: String = {"propriedade": "Propriedade", "cor": "Cor de (tinta nº)", "equipar": "Encaixe", "material": "Material de", "poder": "Lista", "evento": "Evento", "aparencia": ""}.get(str(el.get("aplica", "propriedade")), "Propriedade")
		if rotulo_alvo != "":
			_campo(rotulo_alvo, str(el.get("alvo", "")), func(x: String) -> void: el["alvo"] = x, "Propriedade: classe, origem, raca... · Cor: o número da tinta que muda (as opções são as tintas novas) · Encaixe: o do esqueleto (cabeça, mão) · Material: o que muda · Lista: onde os poderes ficam")
		_opcoes("Jeito", CowCriacao.MODOS.map(func(x: Array) -> String: return str(x[1])), CowCriacao.MODOS.map(func(x: Array) -> String: return str(x[0])), str(el.get("modo", "setas")), func(x: String) -> void: el["modo"] = x)
		_dir.add_child(CowTema.rotulo("Opções (uma por linha: Nome = valor)", 13, CowTema.APAGADO))
		var te := TextEdit.new()
		te.text = str(el.get("opcoes", ""))
		te.custom_minimum_size.y = 96
		te.tooltip_text = "Uma opção por linha. \"Nome = valor\": o nome aparece, o valor vai para a entidade (uma peça, uma tinta, um número, um texto). Sem \"=\", o nome é o valor."
		te.text_changed.connect(func() -> void:
			el["opcoes"] = te.text
			mudou.emit())
		_dir.add_child(te)
	if tipo == "contador":
		_campo("Propriedade", str(el.get("alvo", "forca")), func(x: String) -> void: el["alvo"] = x)
		_campo("Mínimo", str(el.get("minimo", 1.0)), func(x: String) -> void: el["minimo"] = x.to_float())
		_campo("Máximo", str(el.get("maximo", 10.0)), func(x: String) -> void: el["maximo"] = x.to_float())
		_campo("Pontos de", str(el.get("pontos", "pontos_livres")), func(x: String) -> void: el["pontos"] = x, "A propriedade com os pontos para distribuir (+ gasta, − devolve); vazio = sem limite")
	if tipo == "campo":
		_campo("Propriedade", str(el.get("alvo", "nome")), func(x: String) -> void: el["alvo"] = x, "\"nome\" muda o nome da entidade; outra palavra guarda numa propriedade")
		_campo("Máximo de letras", str(el.get("maximo", 20.0)), func(x: String) -> void: el["maximo"] = x.to_float())
	if tipo == "turnos":
		_campo("Fila", str(el.get("fila", "Combate")), func(x: String) -> void: el["fila"] = x, "O nome da fila de turnos (Criar fila de turnos)")
		_cor("Destaque", el, "destaque")
		_dir.add_child(CowTema.explica("Mostra a ordem da fila: quem joga agora em destaque, quem vem depois, a rodada e a fase."))
	if tipo == "camera":
		var nomes_c: Array = projeto.cameras.values().map(func(c: Dictionary) -> String: return str(c.get("nome", "")))
		for pr: Array in CowCamera.PRONTAS:
			nomes_c.append(str(pr[0]))
		_opcoes("Câmera", nomes_c, nomes_c, str(el.get("camera", "Vista superior")), func(x: String) -> void: el["camera"] = x)
		_campo("Zoom", str(el.get("zoom", 0.0)), func(x: String) -> void: el["zoom"] = x.to_float(), "Metros que ela mostra (0 = o zoom da câmera)")
		_campo("Quadros", str(el.get("quadros", 6.0)), func(x: String) -> void: el["quadros"] = x.to_float(), "Quantas vezes por segundo ela se refaz (de 1 a 60). Poucas = mais leve: 4 a 8 servem para câmera de segurança e espelho")
		_campo("Raio (m)", str(el.get("raio", 30.0)), func(x: String) -> void: el["raio"] = x.to_float(), "Só as coisas até esta distância do que ela olha aparecem nela (mais leve)")
		_campo("Resolução", str(el.get("resolucao", 1.0)), func(x: String) -> void: el["resolucao"] = x.to_float(), "De 0,25 a 1: menos = letras maiores e mais leve")
		_campo("Girar (°/s)", str(el.get("girar", 0.0)), func(x: String) -> void: el["girar"] = x.to_float(), "A câmera dá voltas em quem ela segue (vitrine, retrato na criação de personagem); 0 = parada")
		_campo("Só estes modelos", str(el.get("so_modelos", "")), func(x: String) -> void: el["so_modelos"] = x, "Só as coisas destes modelos aparecem nela (separados por vírgula: Herói, Inimigo); vazio = tudo. Bom para radar e retrato")
		var cq := CheckBox.new()
		cq.text = "Só se refaz quando algo muda"
		cq.tooltip_text = "Parada enquanto nada se mexe na frente dela (fogo e vento também param): bom para câmera de segurança e retrato"
		cq.button_pressed = bool(el.get("so_quando_muda", false))
		cq.toggled.connect(func(on: bool) -> void:
			el["so_quando_muda"] = on
			mudou.emit())
		_dir.add_child(cq)
		_opcoes("Luz", ["Leve (sombra, sem efeitos caros)", "Simples (a mais leve)", "A mesma do jogo"], ["leve", "simples", "a do jogo"], str(el.get("luz", "leve")), func(x: String) -> void: el["luz"] = x)
		_dir.add_child(CowTema.explica("Outra câmera do mesmo mundo dentro da tela: câmera de segurança, espelho, retrato do personagem, o que acontece longe, um minimapa em 3D. Ela segue \"De quem\" (abaixo) com a câmera escolhida (as suas de Mundo › Câmeras ou as prontas). Para pesar pouco ela se refaz poucas vezes por segundo, só com o que está perto e com a luz leve; até 4 aparecem ao mesmo tempo; quando a tela fecha, ela para e sai. O painel de teste (F4 › Desempenho) mostra quanto cada uma gasta. Para um minimapa simples, o elemento Mapa desenha com os dados do mundo, sem outra vista."))
	if tipo in ["barra", "grade"]:
		_opcoes("Propriedade", props.map(func(x: String) -> String: return x if x != "" else "(nenhuma)"), props, str(l.get("propriedade", "")), func(x: String) -> void: l["propriedade"] = x)
	if tipo == "barra":
		_campo("Máximo", str(l.get("maximo", "100")), func(x: String) -> void: l["maximo"] = x, "Um número (100) ou o nome de outra propriedade (vida_max)")
	if tipo == "grade":
		_campo("Colunas", str(el.get("colunas", 6.0)), func(x: String) -> void: el["colunas"] = x.to_float())
		_campo("Slot (px)", str(el.get("slot", 48.0)), func(x: String) -> void: el["slot"] = x.to_float())
		_dir.add_child(CowTema.explica("A grade mostra uma lista (inventário, hotbar, baú): itens que são entidades ou tabelas com nome, quantidade e ícone (uma letra)."))
		var cids: Array = projeto.componentes.keys().filter(func(k2: String) -> bool: return k2 != comp_id)
		_opcoes("Casa", ["(a casa padrão)"] + cids.map(func(k2: String) -> String: return "◆ " + str(projeto.componentes[k2].get("nome", k2))), [""] + cids, str(el.get("celula", "")), func(x: String) -> void:
			el["celula"] = x
			mudou.emit())
		_dir.add_child(CowTema.explica("Com um componente como casa, cada casa é desenhada por ele: [item], [icone], [qtd] (vazio quando é 1), [posição] e [vazio] (\"sim\" na casa sem item) entram nos textos dele."))
		var ca := CheckBox.new()
		ca.text = "Itens podem ser arrastados"
		ca.tooltip_text = "No jogo, dá para arrastar um item para outra casa ou outra grade (outro inventário, um baú). Depois acontece o evento \"item arrastado\" (Ao receber evento), com o item, de onde e para onde; soltar fora de uma grade dá \"item solto fora\"."
		ca.button_pressed = bool(el.get("arrastar", false))
		ca.toggled.connect(func(on: bool) -> void:
			el["arrastar"] = on
			mudou.emit())
		_dir.add_child(ca)
	_dir.add_child(CowTema.secao("Quando aparece"))
	var q: Dictionary = el["quando"]
	_opcoes("Aparece", ["Sempre", "Quando a propriedade muda", "Quando a propriedade compara", "Quando o texto não está vazio"], ["sempre", "mudou", "compara", "tem_texto"], str(q.get("modo", "sempre")), func(x: String) -> void:
		q["modo"] = x
		_painel_tela())
	if str(q.get("modo")) == "tem_texto":
		_dir.add_child(CowTema.explica("Some quando o texto, já com os valores, fica vazio (a quantidade [qtd] de um item que é 1, um aviso sem nada)."))
	elif str(q.get("modo")) != "sempre":
		_opcoes("Propriedade", props.map(func(x: String) -> String: return x if x != "" else "(nenhuma)"), props, str(q.get("propriedade", "")), func(x: String) -> void: q["propriedade"] = x)
		if str(q.get("modo")) == "mudou":
			_campo("Por (s)", str(q.get("segundos", 3.0)), func(x: String) -> void: q["segundos"] = x.to_float(), "Fica aparecendo este tempo depois de mudar (barra de vida que aparece ao levar dano)")
		else:
			_opcoes("Comparação", CowOps.COMPARA, CowOps.COMPARA, str(q.get("comparacao", ">")), func(x: String) -> void: q["comparacao"] = x)
			_campo("Valor", CowTipos.texto(q.get("valor", 0.0)), func(x: String) -> void: q["valor"] = x.to_float() if x.is_valid_float() else x)
	if tipo in ["botao", "grade", "painel", "texto", "componente", "letras", "efeito", "tabela"]:
		_dir.add_child(CowTema.secao("Interações"))
		var nomes_int := {"clique": "Ao clicar", "clique_duplo": "Clique duplo", "clique_direito": "Clique direito", "segurar": "Apertar e segurar", "passar": "Passar o mouse"}
		var marcas: Array = CowTelasJogo.INTERACOES.map(func(q: String) -> String: return nomes_int[q] + (" ●" if str(el.get(q, {}).get("acao", "")) != "" else ""))
		_opcoes("Quando", marcas, CowTelasJogo.INTERACOES, _interacao, func(x: String) -> void:
			_interacao = x
			_painel_tela())
		if not el.has(_interacao) or not (el[_interacao] is Dictionary):
			el[_interacao] = {"acao": "", "alvo": ""}
		var cl: Dictionary = el[_interacao]
		_opcoes("Faz", ["Nada", "Avisa um evento", "Abre uma tela", "Fecha uma tela", "Abre ou fecha", "Pausa ou continua o jogo", "Novo jogo", "Sai do jogo"], ["", "evento", "abrir", "fechar", "alternar", "pausar", "novo_jogo", "sair"], str(cl.get("acao", "")), func(x: String) -> void:
			cl["acao"] = x
			mudou.emit()
			_painel_tela())
		if _interacao == "segurar" and str(cl.get("acao", "")) != "":
			_campo("Segurar (s)", str(cl.get("segundos", 0.6)), func(x: String) -> void: cl["segundos"] = maxf(x.to_float(), 0.1), "Quanto tempo apertado até acontecer")
		if str(cl.get("acao", "")) in ["evento", "abrir", "fechar", "alternar"]:
			_campo("Qual", str(cl.get("alvo", "")), func(x: String) -> void: cl["alvo"] = x, "O nome do evento (as regras usam \"Ao receber evento\"; numa grade vem o item e a posição) ou da tela")
		var nomes_sons := [""]
		for ks: String in projeto.sons:
			nomes_sons.append(str(projeto.sons[ks].get("nome", ks)))
		_opcoes("Som", nomes_sons.map(func(x: String) -> String: return x if x != "" else "(nenhum)"), nomes_sons, str(cl.get("som", "")), func(x: String) -> void: cl["som"] = x)
		_campo("Tecla de atalho", str(el.get("tecla", "")), func(x: String) -> void: el["tecla"] = x.strip_edges(), "Uma tecla que faz o mesmo que clicar, enquanto o elemento aparece (I, M, F1, Tab...)")
		_campo("Dica", str(el.get("dica", "")), func(x: String) -> void: el["dica"] = x, "O texto que aparece ao parar o mouse em cima (pode ter {propriedade})")
		_dir.add_child(CowTema.explica("No jogo, com uma tela que bloqueia aberta: setas ou direcional mudam o foco, Enter ou A confirmam, Backspace ou B cancelam (avisa o evento \"cancelar\"). A rodinha do mouse rola o que está recortado por um painel."))
	_dir.add_child(CowTema.secao("Movimento"))
	if not el.has("mov"):
		el["mov"] = {"tipo": "nenhum", "forca": 1.0, "vel": 1.0, "quando": {"modo": "sempre", "propriedade": "", "comparacao": ">", "valor": 0.0, "segundos": 1.0}}
	var mv: Dictionary = el["mov"]
	_opcoes("Mexe", CowTela.MOVIMENTOS, CowTela.MOVIMENTOS, str(mv.get("tipo", "nenhum")), func(x: String) -> void:
		mv["tipo"] = x
		mudou.emit()
		_painel_tela())
	if str(mv.get("tipo", "nenhum")) != "nenhum":
		var mq: Dictionary = mv["quando"]
		_opcoes("Quando", ["Sempre", "Quando a propriedade muda", "Quando a propriedade compara"], ["sempre", "mudou", "compara"], str(mq.get("modo", "sempre")), func(x: String) -> void:
			mq["modo"] = x
			mudou.emit()
			_painel_tela())
		if str(mq.get("modo")) != "sempre":
			_opcoes("Propriedade", props.map(func(x: String) -> String: return x if x != "" else "(nenhuma)"), props, str(mq.get("propriedade", "")), func(x: String) -> void: mq["propriedade"] = x)
			if str(mq.get("modo")) == "mudou":
				_campo("Por (s)", str(mq.get("segundos", 1.0)), func(x: String) -> void: mq["segundos"] = x.to_float(), "Mexe este tempo depois de o valor mudar (a vida que treme ao levar dano)")
			else:
				_opcoes("Comparação", CowOps.COMPARA, CowOps.COMPARA, str(mq.get("comparacao", ">")), func(x: String) -> void: mq["comparacao"] = x)
				_campo("Valor", CowTipos.texto(mq.get("valor", 0.0)), func(x: String) -> void: mq["valor"] = x.to_float() if x.is_valid_float() else x, "Ex.: pulsar quando \"recarga\" = 0 (a habilidade está pronta)")
		_campo("Força", str(mv.get("forca", 1.0)), func(x: String) -> void: mv["forca"] = x.to_float())
		_campo("Rapidez", str(mv.get("vel", 1.0)), func(x: String) -> void: mv["vel"] = x.to_float())
	var tp_el := str(el.get("tipo", ""))
	if tp_el == "respostas":
		_dir.add_child(CowTema.explica("No texto, {n} é o número da resposta e {resposta} o que ela diz. Use esta tela como caixa das conversas (Conversas › Caixa)."))
		_cor("Destaque", el, "destaque")
		_campo("Sem respostas", str(el.get("continuar", "continuar ▸")), func(x: String) -> void: el["continuar"] = x, "O que aparece para seguir quando a fala não tem respostas")
	elif tp_el in ["texto", "botao"] and str(el.get("texto", "")).contains("{fala}"):
		_campo("Digitar (letras/s)", str(el.get("digitar", 0.0)), func(x: String) -> void: el["digitar"] = maxf(x.to_float(), 0.0), "A fala aparece letra por letra (0 = de uma vez). Continuar mostra tudo.")
		var sids: Array = projeto.sons.keys()
		_opcoes("Som das letras", ["(nenhum)"] + sids.map(func(k: String) -> String: return str(projeto.sons[k].get("nome", k))), [""] + sids.map(func(k: String) -> String: return str(projeto.sons[k].get("nome", k))), str(el.get("som_letra", "")), func(x: String) -> void: el["som_letra"] = x)
	var dob := CowTema.dobravel("Aparência e lugar")
	_dir.add_child(dob[0])
	var m: VBoxContainer = dob[1]
	var antes := _dir
	_dir = m
	_opcoes("Âncora", CowTela.ANCORAS.map(func(a: String) -> String: return CowTela.NOMES_ANCORAS[a]), CowTela.ANCORAS, str(el.get("ancora", "topo_esq")), func(x: String) -> void:
		var base := _base()
		var canto := CowTela.posicao(el, base)
		el["ancora"] = x
		el["pos"] = CowTela.pos_de(el, canto, base))
	var outros: Array = els.filter(func(e: Dictionary) -> bool: return e != el and str(e.get("id", "")) != "")
	var ids_outros: Array = outros.map(func(e: Dictionary) -> String: return str(e["id"]))
	_opcoes("Recortado pela caixa de", ["(nada)"] + ids_outros, [""] + ids_outros, str(el.get("dentro", "")), func(x: String) -> void:
		el["dentro"] = x
		mudou.emit())
	if tipo == "painel" and str(el.get("id", "")) != "":
		var brc := CowTema.botao("Recortar o que está em cima dela", "Os elementos que vêm depois deste painel e encostam na caixa dele passam a ser cortados na borda dele (lista que rola, mapa, retrato)")
		_dir.add_child(brc)
		brc.pressed.connect(func() -> void:
			_lembrar()
			var base := _base()
			var caixa := Rect2(CowTela.posicao(el, base), Vector2(float(el["tam"][0]), float(el["tam"][1])))
			var depois := false
			for e: Dictionary in els:
				if e == el:
					depois = true
					continue
				if depois and Rect2(CowTela.posicao(e, base), Vector2(float(e["tam"][0]), float(e["tam"][1]))).intersects(caixa):
					e["dentro"] = str(el["id"])
			mudou.emit()
			_painel_tela())
	_cor("Cor", el, "cor")
	_cor("Fundo", el, "fundo")
	_cor("Borda", el, "borda")
	_campo("Letra (px)", str(el.get("fonte", 22.0)), func(x: String) -> void: el["fonte"] = x.to_float())
	var ids_l: Array = ["", "titulo"] + projeto.estilos_letra.keys()
	var nomes_l: Array = ["Automática (o uso da tela)", "A dos títulos"] + projeto.estilos_letra.keys().map(func(kl: String) -> String: return str(projeto.estilos_letra[kl].get("nome", kl)))
	_opcoes("Letra", nomes_l, ids_l, str(el.get("letra", "")), func(x: String) -> void: el["letra"] = x)
	_opcoes("Alinhar", ["Esquerda", "Meio", "Direita"], ["esquerda", "meio", "direita"], str(el.get("alinhar", "esquerda")), func(x: String) -> void: el["alinhar"] = x)
	_campo("Nome", str(el.get("id", "")), func(x: String) -> void: el["id"] = x, "Para as regras acharem este elemento")
	_dir = antes
	var hb := HBoxContainer.new()
	_dir.add_child(hb)
	var bd := CowTema.botao("Duplicar", "")
	bd.pressed.connect(func() -> void:
		_lembrar()
		var c: Dictionary = el.duplicate(true)
		c["pos"] = [float(el["pos"][0]) + 16.0, float(el["pos"][1]) + 16.0]
		c["id"] = str(el["id"]) + "_2"
		els.append(c)
		escolhido = els.size() - 1
		mudou.emit()
		_painel_tela())
	hb.add_child(bd)
	var ba2 := CowTema.botao("Apagar", "")
	ba2.pressed.connect(func() -> void:
		_lembrar()
		els.remove_at(escolhido)
		escolhido = -1
		mudou.emit()
		_painel_tela())
	hb.add_child(ba2)
	var bfc := CowTema.botao("Fazer componente", "Este elemento (e os escolhidos com Shift) viram um componente para usar em outras telas")
	bfc.pressed.connect(_fazer_componente)
	hb.add_child(bfc)
	_laboratorio()


## O que parece errado na tela (clicar escolhe o elemento).
func _problemas(t: Dictionary) -> void:
	var ps := CowTela.problemas(projeto, t)
	if ps.is_empty():
		_dir.add_child(CowTema.rotulo("Nenhum problema encontrado.", 12, CowTema.VERDE))
		return
	_dir.add_child(CowTema.rotulo("Problemas (%d)" % ps.size(), 13, CowTema.VERMELHO))
	for pr: Array in ps:
		var b := CowTema.botao("⚠ " + str(pr[1]), "Clique para escolher o elemento" if int(pr[0]) >= 0 else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_color_override("font_color", CowTema.VERMELHO)
		var i: int = pr[0]
		b.pressed.connect(func() -> void:
			if i >= 0:
				escolhido = i
				_marcados.clear()
				_painel_tela())
		_dir.add_child(b)


## Vários elementos escolhidos com Shift.
func _painel_marcados() -> void:
	var idx := _escolhidos()
	_dir.add_child(CowTema.titulo("%d escolhidos" % idx.size()))
	_dir.add_child(CowTema.explica("Shift + clique põe ou tira elementos. Clique sem Shift volta a escolher um só."))
	_dir.add_child(CowTema.secao("Alinhar"))
	var ha := HFlowContainer.new()
	for par: Array in [["Esquerda", "esq"], ["Meio", "meio_x"], ["Direita", "dir"], ["Em cima", "topo"], ["No meio", "meio_y"], ["Embaixo", "baixo"]]:
		var b := CowTema.botao(par[0], "Alinha os escolhidos pela borda (ou pelo meio) do grupo")
		b.pressed.connect(func() -> void: _arrumar(idx, par[1]))
		ha.add_child(b)
	_dir.add_child(ha)
	_dir.add_child(CowTema.secao("Distribuir"))
	var hd := HFlowContainer.new()
	for par2: Array in [["Espaço igual na horizontal", "dist_x"], ["Espaço igual na vertical", "dist_y"], ["Mesmo tamanho", "tam"]]:
		var b2 := CowTema.botao(par2[0], "Com 3 ou mais: o mesmo espaço entre eles, do primeiro ao último. \"Mesmo tamanho\": todos do tamanho do primeiro escolhido.")
		b2.pressed.connect(func() -> void: _arrumar(idx, par2[1]))
		hd.add_child(b2)
	_dir.add_child(hd)
	var bf := CowTema.botao("Fazer componente com os escolhidos", "Viram um componente (lista à esquerda); no lugar deles fica um elemento que usa o componente")
	bf.pressed.connect(_fazer_componente)
	_dir.add_child(bf)
	var ba := CowTema.botao("Apagar os escolhidos", "")
	ba.pressed.connect(func() -> void:
		_lembrar()
		idx.sort()
		idx.reverse()
		for i: int in idx:
			(_tela()["elementos"] as Array).remove_at(i)
		_marcados.clear()
		escolhido = -1
		mudou.emit()
		_painel_tela())
	_dir.add_child(ba)


## Alinha ou distribui os elementos escolhidos (em pixels da tela; cada um continua com a âncora dele).
func _arrumar(idx: Array, modo: String) -> void:
	var els: Array = _tela()["elementos"]
	var base := _base()
	if not base.is_finite() or base.x <= 0.0:
		return
	var caixas: Array = []
	for i: int in idx:
		var el: Dictionary = els[i]
		caixas.append([el, Rect2(CowTela.posicao(el, base), Vector2(float(el["tam"][0]), float(el["tam"][1])))])
	if caixas.size() < 2:
		return
	_lembrar()
	var tudo: Rect2 = caixas[0][1]
	for c: Array in caixas:
		tudo = tudo.merge(c[1])
	match modo:
		"dist_x", "dist_y":
			var eixo := 0 if modo == "dist_x" else 1
			caixas.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Rect2).position[eixo] < (b[1] as Rect2).position[eixo])
			var soma := 0.0
			for c2: Array in caixas:
				soma += (c2[1] as Rect2).size[eixo]
			var vao := (tudo.size[eixo] - soma) / float(caixas.size() - 1)
			var p := tudo.position[eixo]
			for c3: Array in caixas:
				var r: Rect2 = c3[1]
				r.position[eixo] = p
				p += r.size[eixo] + vao
				c3[1] = r
		"tam":
			var t0: Vector2 = (caixas[0][1] as Rect2).size
			for c4: Array in caixas:
				c4[1] = Rect2((c4[1] as Rect2).position, t0)
				c4[0]["tam"] = [t0.x, t0.y]
		_:
			for c5: Array in caixas:
				var r2: Rect2 = c5[1]
				match modo:
					"esq":
						r2.position.x = tudo.position.x
					"dir":
						r2.position.x = tudo.end.x - r2.size.x
					"meio_x":
						r2.position.x = tudo.get_center().x - r2.size.x * 0.5
					"topo":
						r2.position.y = tudo.position.y
					"baixo":
						r2.position.y = tudo.end.y - r2.size.y
					"meio_y":
						r2.position.y = tudo.get_center().y - r2.size.y * 0.5
				c5[1] = r2
	for c6: Array in caixas:
		c6[0]["pos"] = CowTela.pos_de(c6[0], (c6[1] as Rect2).position, base)
	mudou.emit()


## O componente aberto, sem elemento escolhido: nome, caixa e parâmetros.
func _painel_componente(c: Dictionary) -> void:
	_dir.add_child(CowTema.titulo("Componente"))
	_dir.add_child(CowTema.explica("Feito uma vez, usado em muitas telas (\"+ Componente\" numa tela, ou como casa de uma grade). Mudou aqui, muda em todas."))
	_campo("Nome", str(c.get("nome", "")), func(x: String) -> void:
		c["nome"] = x
		mudou.emit(), "As telas acham o componente por este nome")
	var tm: Array = c.get("tam", [200.0, 80.0])
	_campo("Caixa (px)", "%d x %d" % [int(tm[0]), int(tm[1])], func(x: String) -> void:
		var pc := x.replace("×", "x").split("x")
		if pc.size() == 2 and pc[0].strip_edges().is_valid_float() and pc[1].strip_edges().is_valid_float():
			c["tam"] = [maxf(pc[0].to_float(), 8.0), maxf(pc[1].to_float(), 8.0)]
			mudou.emit(), "O tamanho dele (largura x altura). Numa tela ele estica junto: maior fica tudo maior, e as âncoras seguram os cantos.")
	_dir.add_child(CowTema.secao("Parâmetros"))
	_dir.add_child(CowTema.explica("O que muda de uma tela para outra. Escreva [nome] num texto, numa propriedade, numa cor ou num evento dos elementos: \"[título]\", \"{[atributo]}\", \"comprar [item]\"."))
	var pars: Array = c.get("parametros", [])
	c["parametros"] = pars
	for i in pars.size():
		var pr: Dictionary = pars[i]
		var h := HBoxContainer.new()
		var ln := LineEdit.new()
		ln.text = str(pr.get("nome", ""))
		ln.placeholder_text = "nome"
		ln.custom_minimum_size.x = 100
		ln.text_changed.connect(func(x: String) -> void:
			pr["nome"] = x.strip_edges()
			mudou.emit())
		h.add_child(ln)
		var lp := LineEdit.new()
		lp.text = str(pr.get("padrao", ""))
		lp.placeholder_text = "valor se a tela não disser"
		lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lp.text_changed.connect(func(x: String) -> void:
			pr["padrao"] = x
			mudou.emit())
		h.add_child(lp)
		var bx := CowTema.botao("×", "Tirar")
		bx.pressed.connect(func() -> void:
			pars.remove_at(i)
			mudou.emit()
			_painel_tela())
		h.add_child(bx)
		_dir.add_child(h)
	var bp := CowTema.botao("+ Parâmetro", "")
	bp.pressed.connect(func() -> void:
		pars.append({"nome": "parametro_%d" % (pars.size() + 1), "padrao": ""})
		mudou.emit()
		_painel_tela())
	_dir.add_child(bp)
	var faltam := CowTela.parametros_usados(c)
	if not faltam.is_empty():
		var bf := CowTema.botao("+ Os que os elementos usam: " + ", ".join(faltam), "Os elementos já escrevem estes [nomes]; põe na lista")
		bf.pressed.connect(func() -> void:
			for n: String in faltam:
				pars.append({"nome": n, "padrao": ""})
			mudou.emit()
			_painel_tela())
		_dir.add_child(bf)
	var us := CowTela.usos(projeto, comp_id)
	_dir.add_child(CowTema.rotulo("Usado em: " + (", ".join(us.map(func(u: Array) -> String: return str(u[1]))) if not us.is_empty() else "nenhuma tela ainda"), 12, CowTema.APAGADO))
	_dir.add_child(CowTema.explica("Clique num elemento para mudar. Shift + clique escolhe vários. \"De quem\" = \"Quem o componente mostra\" lê a entidade que a tela dá a ele."))
	_laboratorio()
	var ba := CowTema.botao("Apagar componente", "As telas que o usam mostram um aviso no lugar")
	ba.pressed.connect(func() -> void:
		projeto.componentes.erase(comp_id)
		comp_id = ""
		_previa.componente_previa = ""
		_previa.telas_previa = [tela_id]
		mudou.emit()
		_montar())
	_dir.add_child(ba)


## Um elemento que usa um componente: qual, os valores dos parâmetros, abrir e soltar.
func _painel_instancia(el: Dictionary) -> void:
	var cids: Array = projeto.componentes.keys().filter(func(k: String) -> bool: return k != comp_id)
	_opcoes("Componente", cids.map(func(k: String) -> String: return "◆ " + str(projeto.componentes[k].get("nome", k))), cids, CowTela.achar_componente(projeto, str(el.get("componente", ""))), func(x: String) -> void:
		el["componente"] = x
		mudou.emit()
		_painel_tela())
	var cid := CowTela.achar_componente(projeto, str(el.get("componente", "")))
	if cid == "":
		_dir.add_child(CowTema.explica("Este componente não existe mais. Escolha outro."))
		return
	var comp: Dictionary = projeto.componentes[cid]
	if not (el.get("valores") is Dictionary):
		el["valores"] = {}
	var vals: Dictionary = el["valores"]
	for pr: Dictionary in comp.get("parametros", []):
		var nome := str(pr.get("nome", ""))
		if nome == "":
			continue
		_campo(nome, str(vals.get(nome, pr.get("padrao", ""))), func(x: String) -> void:
			vals[nome] = x
			mudou.emit(), "Parâmetro do componente (padrão: \"%s\"). As regras mudam no jogo com \"Mudar parâmetro\"." % str(pr.get("padrao", "")))
	if (comp.get("parametros", []) as Array).is_empty():
		_dir.add_child(CowTema.explica("Este componente não tem parâmetros: ele é igual em todo lugar."))
	var h := HBoxContainer.new()
	var bo := CowTema.botao("Abrir o componente", "Mudar o componente (muda em todas as telas)")
	bo.pressed.connect(func() -> void: abrir_componente(cid))
	h.add_child(bo)
	var bs := CowTema.botao("Soltar", "Vira elementos comuns de novo, só nesta tela (o componente fica)")
	bs.pressed.connect(func() -> void:
		_lembrar()
		var els: Array = _tela()["elementos"]
		var i := els.find(el)
		if i < 0:
			return
		var soltos := CowTela.soltar(el, comp, _base())
		els.remove_at(i)
		for j in soltos.size():
			els.insert(i + j, soltos[j])
		escolhido = -1
		_marcados = range(i, i + soltos.size())
		mudou.emit()
		_painel_tela())
	h.add_child(bs)
	_dir.add_child(h)


## Laboratório: escolher de que modelo é o "jogador de teste" e mudar os valores dele na hora.
func _laboratorio() -> void:
	var dob := CowTema.dobravel("Laboratório (valores de teste)", true)
	_dir.add_child(dob[0])
	var m: VBoxContainer = dob[1]
	m.add_child(CowTema.explica("Mude os valores e veja a tela mudar. Com \"▶ Testar\", as condições e os cliques funcionam."))
	var mods := []
	for k: String in projeto.modelos:
		if k != CowProjeto.MUNDO:
			mods.append(k)
	var o := OptionButton.new()
	for k: String in mods:
		o.add_item("Jogador de teste: " + str(projeto.modelos[k]["nome"]))
	o.select(mods.find(_modelo_teste))
	o.item_selected.connect(func(i: int) -> void:
		_modelo_teste = mods[i]
		_novo_laboratorio()
		_painel_tela())
	m.add_child(o)
	if _jogador == null:
		return
	for pr: Dictionary in projeto.propriedades_de(_modelo_teste):
		var nome: String = pr["nome"]
		if pr.get("tipo") == "num":
			var h := HBoxContainer.new()
			var r := CowTema.rotulo(nome, 13)
			r.custom_minimum_size.x = 96
			h.add_child(r)
			var s := HSlider.new()
			var mx := maxf(float(pr.get("max", 0.0)) if pr.get("max") != null else 0.0, maxf(float(_jogador.props.get(nome, 0.0)) * 2.0, 100.0))
			s.min_value = float(pr.get("min", 0.0)) if pr.get("min") != null else 0.0
			s.max_value = mx
			s.step = 1.0
			s.value = float(_jogador.props.get(nome, 0.0))
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			s.value_changed.connect(func(v: float) -> void: _sim.mudar(_jogador, nome, v))
			h.add_child(s)
			m.add_child(h)
		elif pr.get("tipo") == "lista":
			var hl := HFlowContainer.new()
			var b := CowTema.botao("Encher %s" % nome, "Cinco itens de teste")
			b.pressed.connect(func() -> void:
				var l := []
				for it: Array in [["Espada", 1, "/"], ["Poção", 3, "!"], ["Maçã", 12, "o"], ["Escudo", 1, "#"], ["Moeda", 40, "$"]]:
					l.append({"nome": it[0], "quantidade": float(it[1]), "icone": it[2]})
				_sim.mudar(_jogador, nome, l))
			hl.add_child(b)
			var b1 := CowTema.botao("+1 item", "Como receber um item (a grade mostra a casa nova)")
			b1.pressed.connect(func() -> void:
				var l2: Array = (_jogador.props.get(nome, []) as Array).duplicate() if _jogador.props.get(nome) is Array else []
				var n := l2.size() + 1
				l2.append({"nome": "Item %d" % n, "quantidade": 1.0, "icone": str(n % 10)})
				_sim.mudar(_jogador, nome, l2))
			hl.add_child(b1)
			var b0 := CowTema.botao("Esvaziar", "Como ficar sem nada (a grade vazia)")
			b0.pressed.connect(func() -> void: _sim.mudar(_jogador, nome, []))
			hl.add_child(b0)
			var bc := CowTema.botao("Encher até não caber", "40 itens: vê o que acontece com a grade cheia")
			bc.pressed.connect(func() -> void:
				var l3 := []
				for k in 40:
					l3.append({"nome": "Item %d" % (k + 1), "quantidade": float(1 + k % 5), "icone": char(65 + k % 26)})
				_sim.mudar(_jogador, nome, l3))
			hl.add_child(bc)
			m.add_child(CowTema.rotulo(nome, 13))
			m.add_child(hl)


# --- conversas ----------------------------------------------------------------------------------

func _conv() -> Dictionary:
	return projeto.conversas.get(conversa_id, {})


func _montar_conversa() -> void:
	for c in _cartas.get_children():
		c.queue_free()
	_limpar()
	var c := _conv()
	if c.is_empty():
		_dir.add_child(CowTema.titulo("Conversas"))
		_dir.add_child(CowTema.explica("Uma conversa é uma lista de falas. Cada fala pode ter respostas que levam a outras falas, com condições (só aparece se...) e consequências (muda um valor, avisa um evento). Textos com | variam ao acaso: \"Olá!|Oi, viajante!\". Crie uma à esquerda."))
		return
	_dir.add_child(CowTema.titulo("Conversa"))
	_campo("Nome", str(c.get("nome", "")), func(x: String) -> void: c["nome"] = x, "A caixinha \"Começar conversa\" usa este nome")
	var ids: Array = (c["falas"] as Dictionary).keys()
	_opcoes("Começa em", ids, ids, str(c.get("inicio", "")), func(x: String) -> void: c["inicio"] = x)
	_dir.add_child(CowTema.explica("Use {nome} e {propriedade} nos textos para mostrar valores de quem fala (ou do jogador, nas respostas)."))
	var tids: Array = projeto.telas.keys()
	var tnomes: Array = tids.map(func(k: String) -> String: return str(projeto.telas[k].get("nome", k)))
	_opcoes("Caixa desta", ["(a de todas)"] + tnomes, [""] + tids, str(c.get("tela", "")), func(x: String) -> void: c["tela"] = x)
	_opcoes("Caixa de todas", ["(a padrão)"] + tnomes, [""] + tids, projeto.conversa_tela, func(x: String) -> void: projeto.conversa_tela = x)
	_dir.add_child(CowTema.explica("A caixa da conversa pode ser uma tela sua (aba Telas): use {falante} e {fala} nos textos, o elemento \"Respostas da conversa\" e \"Quem está falando\" para ligar um retrato. Ela só aparece durante as conversas."))
	var bt := CowTema.botao("Testar conversa", "Roda a conversa aqui, com o jogador de teste")
	bt.pressed.connect(func() -> void:
		CowConversa.comecar(_sim, c, _jogador, _jogador)
		_teste_conversa())
	_dir.add_child(bt)
	var bapaga := CowTema.botao("Apagar conversa", "")
	bapaga.pressed.connect(func() -> void:
		projeto.conversas.erase(conversa_id)
		conversa_id = ""
		mudou.emit()
		_montar())
	_dir.add_child(bapaga)
	var destinos := ["", ] + ids
	var nomes_dest := ["(fim)"] + ids
	for fid: String in ids:
		var f: Dictionary = c["falas"][fid]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, CowTema.AMBAR.darkened(0.5) if fid == c.get("inicio") else CowTema.BORDA, 8, 10))
		_cartas.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)
		var h := HBoxContainer.new()
		v.add_child(h)
		h.add_child(CowTema.rotulo(fid + ("  (começo)" if fid == c.get("inicio") else ""), 14, CowTema.AMBAR))
		var oq := OptionButton.new()
		var quems := ["npc", "jogador", "narrador"]
		for q: String in ["Quem conversa (NPC)", "O jogador", "Narrador"]:
			oq.add_item(q)
		oq.select(maxi(quems.find(str(f.get("quem", "npc"))), 0))
		oq.item_selected.connect(func(i: int) -> void:
			f["quem"] = quems[i]
			mudou.emit())
		h.add_child(oq)
		var bx := CowTema.botao("✕", "Apagar esta fala")
		bx.pressed.connect(func() -> void:
			(c["falas"] as Dictionary).erase(fid)
			mudou.emit()
			_montar_conversa())
		h.add_child(bx)
		var te := TextEdit.new()
		te.text = str(f.get("texto", ""))
		te.custom_minimum_size.y = 54
		te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		te.text_changed.connect(func() -> void:
			f["texto"] = te.text
			mudou.emit())
		v.add_child(te)
		var rs: Array = f.get("respostas", [])
		for i in rs.size():
			var r: Dictionary = rs[i]
			var hr := HBoxContainer.new()
			v.add_child(hr)
			hr.add_child(CowTema.rotulo("→", 14, CowTema.APAGADO))
			var le := LineEdit.new()
			le.text = str(r.get("texto", ""))
			le.placeholder_text = "resposta do jogador"
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.text_changed.connect(func(t: String) -> void:
				r["texto"] = t
				mudou.emit())
			hr.add_child(le)
			var ov := OptionButton.new()
			for n: String in nomes_dest:
				ov.add_item("vai para " + n if n != "(fim)" else "termina")
			ov.select(maxi(destinos.find(str(r.get("vai", ""))), 0))
			ov.item_selected.connect(func(k: int) -> void:
				r["vai"] = destinos[k]
				mudou.emit())
			hr.add_child(ov)
			var bxr := CowTema.botao("✕", "Tirar esta resposta")
			bxr.pressed.connect(func() -> void:
				rs.remove_at(i)
				mudou.emit()
				_montar_conversa())
			hr.add_child(bxr)
			var mais := CowTema.dobravel("condição e consequência" + (" ●" if not (r.get("se", {}) as Dictionary).is_empty() or not (r.get("muda", {}) as Dictionary).is_empty() or str(r.get("evento", "")) != "" or not (r.get("missao", {}) as Dictionary).is_empty() or not (r.get("se_missao", {}) as Dictionary).is_empty() else ""))
			v.add_child(mais[0])
			var mv: VBoxContainer = mais[1]
			var se: Dictionary = r.get("se", {})
			r["se"] = se
			var hs := HBoxContainer.new()
			mv.add_child(hs)
			hs.add_child(CowTema.rotulo("Só aparece se", 12, CowTema.APAGADO))
			for par: Array in [["propriedade", 90], ["comparacao", 44], ["valor", 60]]:
				var ce := LineEdit.new()
				ce.placeholder_text = {"propriedade": "reputação", "comparacao": ">", "valor": "5"}[par[0]]
				ce.text = CowTipos.texto(se.get(par[0], "")) if se.has(par[0]) else ""
				ce.custom_minimum_size.x = par[1]
				var chave: String = par[0]
				ce.text_changed.connect(func(t: String) -> void:
					if t.strip_edges() == "":
						se.erase(chave)
					else:
						se[chave] = t.to_float() if (chave == "valor" and t.is_valid_float()) else t
					se["de"] = "jogador"
					mudou.emit())
				hs.add_child(ce)
			var hm := HBoxContainer.new()
			mv.add_child(hm)
			hm.add_child(CowTema.rotulo("Soma no jogador", 12, CowTema.APAGADO))
			var md: Dictionary = r.get("muda", {})
			r["muda"] = md
			for par2: Array in [["propriedade", 90], ["soma", 50]]:
				var ce2 := LineEdit.new()
				ce2.placeholder_text = {"propriedade": "amizade", "soma": "1"}[par2[0]]
				ce2.text = CowTipos.texto(md.get(par2[0], "")) if md.has(par2[0]) else ""
				ce2.custom_minimum_size.x = par2[1]
				var chave2: String = par2[0]
				ce2.text_changed.connect(func(t: String) -> void:
					if t.strip_edges() == "":
						md.erase(chave2)
					else:
						md[chave2] = t.to_float() if chave2 == "soma" else t
					md["de"] = "jogador"
					mudou.emit())
				hm.add_child(ce2)
			var he := HBoxContainer.new()
			mv.add_child(he)
			he.add_child(CowTema.rotulo("Avisa o evento", 12, CowTema.APAGADO))
			var cev := LineEdit.new()
			cev.text = str(r.get("evento", ""))
			cev.placeholder_text = "missão aceita"
			cev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cev.text_changed.connect(func(t: String) -> void:
				r["evento"] = t
				mudou.emit())
			he.add_child(cev)
			if not projeto.missoes.is_empty():
				var nomes_m: Array = [""] + projeto.missoes.values().map(func(mi: Dictionary) -> String: return str(mi.get("nome", "")))
				var hq := HBoxContainer.new()
				mv.add_child(hq)
				hq.add_child(CowTema.rotulo("Só se a missão", 12, CowTema.APAGADO))
				var sm: Dictionary = r.get("se_missao", {})
				var om := OptionButton.new()
				om.clip_text = true
				om.custom_minimum_size.x = 110
				for nmm: String in nomes_m:
					om.add_item(nmm if nmm != "" else "(qualquer)")
				om.select(maxi(nomes_m.find(str(sm.get("nome", ""))), 0))
				hq.add_child(om)
				var oes := OptionButton.new()
				for es: String in CowMissao.ESTADOS:
					oes.add_item({"nenhum": "não começou", "ativa": "está ativa", "concluída": "foi concluída", "falhou": "falhou"}[es])
				oes.select(maxi(CowMissao.ESTADOS.find(str(sm.get("estado", "ativa"))), 0))
				hq.add_child(oes)
				var guarda_se := func() -> void:
					if om.selected <= 0:
						r.erase("se_missao")
					else:
						r["se_missao"] = {"nome": nomes_m[om.selected], "estado": CowMissao.ESTADOS[oes.selected]}
					mudou.emit()
				om.item_selected.connect(func(_i: int) -> void: guarda_se.call())
				oes.item_selected.connect(func(_i: int) -> void: guarda_se.call())
				var hq2 := HBoxContainer.new()
				mv.add_child(hq2)
				var mc: Dictionary = r.get("missao", {})
				var oa := OptionButton.new()
				var acoes_m := ["", "comecar", "concluir", "falhar"]
				for ac: String in acoes_m:
					oa.add_item({"": "(não mexe em missão)", "comecar": "Começa a missão", "concluir": "Conclui a missão", "falhar": "Falha a missão"}[ac])
				oa.select(maxi(acoes_m.find(str(mc.get("acao", ""))), 0))
				hq2.add_child(oa)
				var om2 := OptionButton.new()
				om2.clip_text = true
				om2.custom_minimum_size.x = 110
				for nmm2: String in nomes_m:
					om2.add_item(nmm2 if nmm2 != "" else "(escolha)")
				om2.select(maxi(nomes_m.find(str(mc.get("nome", ""))), 0))
				hq2.add_child(om2)
				var guarda_mc := func() -> void:
					if oa.selected <= 0 or om2.selected <= 0:
						r.erase("missao")
					else:
						r["missao"] = {"acao": acoes_m[oa.selected], "nome": nomes_m[om2.selected]}
					mudou.emit()
				oa.item_selected.connect(func(_i: int) -> void: guarda_mc.call())
				om2.item_selected.connect(func(_i: int) -> void: guarda_mc.call())
		var hb := HBoxContainer.new()
		v.add_child(hb)
		var br := CowTema.botao("+ Resposta", "")
		br.pressed.connect(func() -> void:
			rs.append(CowConversa.resposta("", ""))
			f["respostas"] = rs
			mudou.emit()
			_montar_conversa())
		hb.add_child(br)
		if rs.is_empty():
			var od := OptionButton.new()
			for n: String in nomes_dest:
				od.add_item("depois: " + n if n != "(fim)" else "depois: termina")
			od.select(maxi(destinos.find(str(f.get("depois", ""))), 0))
			od.item_selected.connect(func(k: int) -> void:
				f["depois"] = destinos[k]
				mudou.emit())
			hb.add_child(od)
	var bn := CowTema.botao("+ Fala", "Mais uma fala nesta conversa")
	bn.pressed.connect(func() -> void:
		var n := 1
		while (c["falas"] as Dictionary).has("f%d" % n):
			n += 1
		c["falas"]["f%d" % n] = CowConversa.fala("f%d" % n, "npc", "")
		mudou.emit()
		_montar_conversa())
	_cartas.add_child(bn)


## Mostra a conversa de teste no painel da direita.
func _teste_conversa() -> void:
	var dob := CowTema.dobravel("Teste", true)
	_dir.add_child(dob[0])
	var v: VBoxContainer = dob[1]
	var ag := CowConversa.agora(_sim)
	if ag.is_empty():
		v.add_child(CowTema.explica("Fim da conversa."))
		return
	v.add_child(CowTema.rotulo(str(ag["quem"]), 14, CowTema.AMBAR))
	var t := CowTema.explica(str(ag["texto"]))
	v.add_child(t)
	var rs: Array = ag["respostas"]
	if rs.is_empty():
		var b := CowTema.botao("continuar ▸", "")
		b.pressed.connect(func() -> void:
			CowConversa.escolher(_sim, 0)
			_montar_conversa()
			_teste_conversa())
		v.add_child(b)
	for i in rs.size():
		var b2 := CowTema.botao("%d. %s" % [i + 1, rs[i]], "")
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.pressed.connect(func() -> void:
			CowConversa.escolher(_sim, i)
			_montar_conversa()
			_teste_conversa())
		v.add_child(b2)
