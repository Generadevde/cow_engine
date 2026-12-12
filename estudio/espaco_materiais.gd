class_name CowMateriais
extends HBoxContainer
## O espaço Materiais: criar e mudar materiais (quais letras e como reagem à luz) e cores.
## Tudo aparece na hora numa prévia em letras, e vale nas peças, no mundo e no jogo.

signal mudou
signal recado(texto: String)
signal quer_biblioteca  ## abrir a biblioteca do Studio (trazer materiais de outros projetos)

const PRONTAS := [["Metal", ".-=+#HM"], ["Pedra", ".:oc08@"], ["Tecido", ".,;~~x%"], ["Madeira", ".:i||!H"],
	["Cristal", ".'*+o0@"], ["Energia", "'*+=#%@"], ["Escama", ".:xzx%&"], ["Folha", ".,;*&%@"], ["Blocos", "░░▒▒▓▓█"]]

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var projeto: CowProjeto
var vista: CowVistaMundo
var escolhido := 10  ## id do material
var tinta := 2  ## a cor usada na prévia (e a cor sendo editada, quando "editando_cor")
var editando_cor := false
var _lista: VBoxContainer
var _cores: GridContainer
var _dir: VBoxContainer
var _formas: Array = []  ## [nome, cubos]
var em_laboratorio := false
var _previa_op: OptionButton
var _previa_tipo := "formas"  ## "formas", "chao" ou o id de uma peça do projeto
var _medida: Label
var _t_medida := 0.0
var _quadros := 0


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 250
	add_child(esq)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esq.add_child(sc)
	var ev := VBoxContainer.new()
	ev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(ev)
	ev.add_child(CowTema.titulo("Materiais"))
	ev.add_child(CowTema.explica("Material = quais letras e como reage à luz. A cor vem da tinta."))
	_lista = VBoxContainer.new()
	ev.add_child(_lista)
	var bn := CowTema.botao("+ Material novo", "Cria um material seu, começando como pedra")
	bn.pressed.connect(_novo_material)
	ev.add_child(bn)
	ev.add_child(CowTema.titulo("Cores"))
	_cores = GridContainer.new()
	_cores.columns = 6
	_cores.add_theme_constant_override("h_separation", 4)
	_cores.add_theme_constant_override("v_separation", 4)
	ev.add_child(_cores)
	var bc := CowTema.botao("+ Cor nova", "Cria uma cor sua")
	bc.pressed.connect(_nova_cor)
	ev.add_child(bc)

	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	vista = CowVistaMundo.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.orbita_livre = true
	vista.tooltip_text = "Botão direito: gira em volta (para os lados e por cima ou por baixo) · Botão do meio ou Shift + direito: arrasta · Roda: aproxima"
	vista.gui_input.connect(_mouse)
	meio.add_child(vista)
	var hb := HBoxContainer.new()
	meio.add_child(hb)
	hb.add_child(CowTema.rotulo("Hora", 13, CowTema.APAGADO))
	var sh := HSlider.new()
	sh.min_value = 0
	sh.max_value = 24
	sh.step = 0.25
	sh.value = 15
	sh.custom_minimum_size.x = 220
	sh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.value_changed.connect(func(x: float) -> void: vista.hora = x)
	hb.add_child(sh)
	var bl := CowTema.botao("Letras / Formas", "Ver com letras ou só as formas com luz")
	bl.pressed.connect(func() -> void: vista.letras = not vista.letras)
	hb.add_child(bl)
	_previa_op = OptionButton.new()
	_previa_op.tooltip_text = "Onde ver o material: bola, cubo e coluna; o chão (para os chãos); ou uma peça do projeto (com o material escolhido no lugar dos dela)"
	_previa_op.item_selected.connect(func(i: int) -> void:
		_previa_tipo = _previa_op.get_item_metadata(i)
		_montar_prevista())
	hb.add_child(_previa_op)
	var blab := CowTema.botao("Laboratório", "Uma cena de teste com todos os materiais, árvores, água, capim, fogo e um personagem, com a medida de quanto custa desenhar (para comparar estilos, qualidades e jeitos). Não muda o projeto.")
	blab.toggle_mode = true
	blab.toggled.connect(func(on: bool) -> void: laboratorio(on))
	hb.add_child(blab)
	_medida = CowTema.rotulo("", 12, CowTema.APAGADO)
	_medida.visible = false
	vista.add_child(_medida)
	_medida.position = Vector2(10, 8)
	hb.add_child(CowTema.rotulo("   roda do mouse aproxima · Q/E giram", 13, CowTema.APAGADO))

	var sd := ScrollContainer.new()
	sd.custom_minimum_size.x = 320
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pd := PanelContainer.new()
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.add_child(pd)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.add_child(_dir)
	add_child(sd)
	area = CowArea.montar(self, "Materiais", esq, meio, sd)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	vista.projeto = p
	vista.config = p.letras
	vista.usar_terreno(CowTerreno.novo(14, 1.0))
	vista.alvo = Vector3(0, 0.6, 0)
	vista.pular_zoom(5.5)
	vista.luz_de_estudio = true
	vista.hora = 15.0
	_montar_opcoes_previa()
	_montar_lista()
	escolher(escolhido)


func _mouse(ev: InputEvent) -> void:
	vista.mouse_orbita(ev)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if ev.keycode == KEY_Q:
		vista.giro = fposmod(vista.giro - 45.0, 360.0)
	elif ev.keycode == KEY_E:
		vista.giro = fposmod(vista.giro + 45.0, 360.0)


# --- listas -------------------------------------------------------------------------

func _montar_lista() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for id: int in Catalogo.ids():
		var m := Catalogo.material(id)
		var marca := "" if m.get("pronto", false) and not projeto.materiais.has(id) else ("  •" if m.get("pronto", false) else "  ★")
		var b := CowTema.botao("%s%s     %s" % [m["nome"], marca, m["rampa"]], "Pronto" if marca == "" else ("Pronto, mudado neste projeto" if marca == "  •" else "Criado neste projeto"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = id == escolhido and not editando_cor
		b.pressed.connect(func() -> void: escolher(id))
		_lista.add_child(b)
	for c in _cores.get_children():
		c.queue_free()
	for i: int in Catalogo.indices_tintas():
		var tt := Catalogo.tinta(i)
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 28)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tt["nome"]
		var cor: Color = tt["cor"]
		var marcado := i == tinta
		var st := CowTema.caixa(cor, CowTema.AMBAR if marcado else cor.darkened(0.4), 4, 2, 3 if marcado else 1)
		for nome in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(nome, st)
		b.pressed.connect(func() -> void: escolher_cor(i))
		_cores.add_child(b)


func elemento_atual() -> String:
	if editando_cor:
		return "Cor: " + str(Catalogo.tinta(tinta).get("nome", ""))
	if escolhido >= 61:
		return "Chão de terra" if escolhido == 61 else "Chão de grama"
	return "Material: " + str(Catalogo.material(escolhido).get("nome", ""))


func escolher(id: int) -> void:
	escolhido = id
	editando_cor = false
	_montar_lista()
	_montar_prevista()
	_painel_material()


func escolher_cor(i: int) -> void:
	tinta = i
	editando_cor = true
	_montar_lista()
	_montar_prevista()
	_painel_cor()


func _novo_material() -> void:
	for id in range(Catalogo.MATERIAIS.size() + 1, Catalogo.ULTIMO_MATERIAL + 1):
		if not projeto.materiais.has(id):
			projeto.materiais[id] = {"nome": "Material %d" % id, "rampa": ".:oc08@", "rugosidade": 0.8, "metal": 0.0, "emissao": 0.0, "transparencia": 0.0, "brilho": 1.0}
			_refletir()
			escolher(id)
			recado.emit("Material novo criado. Ele já aparece no espaço Peças para pintar cubinhos.")
			return
	recado.emit("Este projeto já tem todos os %d materiais que cabem. Mude um dos que existem." % Catalogo.ULTIMO_MATERIAL)


func _nova_cor() -> void:
	for i in range(Catalogo.PRIMEIRA_COR_LIVRE, Catalogo.MAX_TINTAS):
		if not projeto.cores.has(i):
			projeto.cores[i] = {"nome": "Cor %d" % i, "cor": Color(0.85, 0.35, 0.2)}
			_refletir()
			escolher_cor(i)
			return
	recado.emit("Já existem todas as cores que cabem (%d). Mude uma das cores que você criou." % Catalogo.MAX_TINTAS)


# --- painel da direita ----------------------------------------------------------------

func _limpar() -> void:
	for c in _dir.get_children():
		c.queue_free()


func _campo(id: int, chave: String, valor: Variant) -> void:
	var m: Dictionary = projeto.materiais.get(id, {})
	m[chave] = valor
	projeto.materiais[id] = m
	if chave == "nome":
		mudou.emit()
		return
	_refletir()


const RAMPA_UNICODE := "˙∙•◦○◆●"
const MODOS := [["ascii", "ASCII", "Letras, números e símbolos do teclado"], ["unicode", "Unicode", "Símbolos especiais: pontos, curvas, traços e blocos"],
	["hibrido", "Híbrido", "A superfície com luz e as letras por cima, juntas"], ["grafico", "Gráfico", "Só a superfície com luz, sem letras"]]
var _original := {}  ## o material como estava ao abrir (para comparar antes e depois)
var _original_id := -1
var _comparando := false


func _modo_de(id: int) -> String:
	var inten := float(Catalogo.representacao(id, "intensidade"))
	if inten <= 0.01:
		return "grafico"
	if inten < 0.99:
		return "hibrido"
	var r := str(Catalogo.material(id).get("rampa", ""))
	for ch in r:
		if Catalogo.GLIFOS.find(ch) >= 64:
			return "unicode"
	return "ascii"


func _painel_material() -> void:
	_limpar()
	var id := escolhido
	if id != _original_id:
		_original_id = id
		_original = (projeto.materiais.get(id, {}) as Dictionary).duplicate(true)
		_original["_existia"] = projeto.materiais.has(id)
	var chao := id >= 61
	var m := Catalogo.material(id)
	_dir.add_child(CowTema.titulo("Chão" if chao else "Material"))
	if chao:
		_dir.add_child(CowTema.rotulo("Chão de terra" if id == 61 else "Chão de grama", 19))
		_dir.add_child(CowTema.explica("As letras soltas do chão (terra e grama do terreno). Menos cobertura e menos destaque deixam o chão calmo, e o que está em cima dele aparece."))
	else:
		var nome := LineEdit.new()
		nome.text = m["nome"]
		nome.text_changed.connect(func(t: String) -> void:
			if t.strip_edges() != "":
				_campo(id, "nome", t.strip_edges()))
		nome.text_submitted.connect(func(_t: String) -> void: _montar_lista())
		_dir.add_child(nome)
	# comparar com o de antes e voltar
	var hc := HBoxContainer.new()
	_dir.add_child(hc)
	var bcmp := CowTema.botao("Comparar com o de antes", "Segure apertado para ver como o material estava quando você o abriu")
	bcmp.icon = CowTema.icone("expandir")
	bcmp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bcmp.button_down.connect(func() -> void: _comparar(id, true))
	bcmp.button_up.connect(func() -> void: _comparar(id, false))
	hc.add_child(bcmp)
	var bp := CowTema.botao_leve("Padrão", "Volta o jeito das letras (representação, caracteres, distribuição e aparência) ao padrão deste material")
	bp.pressed.connect(func() -> void:
		var d: Dictionary = projeto.materiais.get(id, {})
		for k: String in Catalogo.REPRESENTACAO:
			d.erase(k)
		_refletir()
		_painel_material())
	hc.add_child(bp)
	# --- biblioteca de jeitos (prontos e os guardados por você), exportar e importar
	var dj := CowTema.dobravel("Jeitos prontos e biblioteca", false)
	_dir.add_child(dj[0])
	var cj: VBoxContainer = dj[1]
	cj.add_child(CowTema.explica("Um clique aplica o jeito neste material (as letras, o movimento, a cor e a luz). Desfaça com Ctrl + Z."))
	var fj := HFlowContainer.new()
	cj.add_child(fj)
	var todos: Array = Catalogo.JEITOS_PRONTOS.duplicate()
	var meus := jeitos_guardados()
	todos.append_array(meus)
	for j: Array in todos:
		var bj := CowTema.botao_leve(str(j[0]), str(j[1]))
		if j in meus:
			bj.add_theme_color_override("font_color", CowTema.DESTAQUE)
		bj.pressed.connect(func() -> void:
			Catalogo.aplicar_jeito(projeto.materiais, id, j[2])
			_refletir()
			_montar_lista()
			_painel_material()
			recado.emit("Jeito \"%s\" aplicado em %s" % [j[0], _nome_curto(id)]))
		fj.add_child(bj)
	var hb := HFlowContainer.new()
	cj.add_child(hb)
	var bg := CowTema.botao("Guardar este jeito…", "Guarda o jeito deste material na sua biblioteca (Documentos/Cow Studio/biblioteca), para usar em outros materiais e projetos")
	bg.pressed.connect(func() -> void: _guardar_jeito(id))
	hb.add_child(bg)
	if meus.size() > 0:
		var bx := CowTema.botao_leve("Tirar um guardado…", "Apaga um jeito que você guardou")
		bx.pressed.connect(_tirar_jeito)
		hb.add_child(bx)
	if not chao:
		var be := CowTema.botao_leve("Exportar material", "Guarda este material como um pacote na biblioteca (para levar a outro projeto ou mandar para alguém)")
		be.pressed.connect(func() -> void: _exportar(id))
		hb.add_child(be)
		var bi := CowTema.botao_leve("Importar…", "Abre a biblioteca para trazer materiais de pacotes e de outros projetos")
		bi.pressed.connect(func() -> void: quer_biblioteca.emit())
		hb.add_child(bi)
	# --- representação
	_dir.add_child(CowTema.secao("Representação"))
	if not chao:
		var hm := HBoxContainer.new()
		hm.add_theme_constant_override("separation", 2)
		_dir.add_child(hm)
		var atual := _modo_de(id)
		for par: Array in MODOS:
			var b := CowTema.botao(par[1], par[2])
			b.toggle_mode = true
			b.button_pressed = atual == par[0]
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var modo: String = par[0]
			b.pressed.connect(func() -> void:
				match modo:
					"ascii":
						_campo(id, "intensidade", 1.0)
						if _modo_de(id) == "unicode":
							var pr: String = Catalogo.MATERIAIS[id - 1]["rampa"] if id <= Catalogo.MATERIAIS.size() else ".:-=+*#"
							_campo(id, "rampa", pr)
					"unicode":
						_campo(id, "intensidade", 1.0)
						_campo(id, "rampa", RAMPA_UNICODE)
					"hibrido":
						_campo(id, "intensidade", 0.55)
					"grafico":
						_campo(id, "intensidade", 0.0)
				_painel_material())
			hm.add_child(b)
	_slider_r(id, "intensidade", 0.05)
	_slider_r(id, "destaque", 0.05)
	# --- caracteres
	if not chao:
		_dir.add_child(CowTema.secao("Caracteres"))
		_dir.add_child(CowTema.rotulo("Letras, da sombra para a luz", 13))
		var letras := LineEdit.new()
		letras.text = m["rampa"]
		letras.max_length = 7
		letras.add_theme_font_size_override("font_size", 20)
		_dir.add_child(letras)
		var aviso := CowTema.rotulo("", 12, CowTema.AMBAR)
		aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dir.add_child(aviso)
		var por_letras := func(t: String) -> void:
			var faltam := ""
			for ch in t:
				if Catalogo.GLIFOS.find(ch) < 0 and not faltam.contains(ch):
					faltam += ch
			aviso.text = ("Estas não existem na folha de letras e viram espaço: " + faltam) if faltam != "" else ("Use 7 letras." if t.length() < 7 else "")
			_campo(id, "rampa", t.rpad(7, t.right(1) if t != "" else " "))
			_montar_lista()
		letras.text_changed.connect(por_letras)
		var pr2 := HFlowContainer.new()
		_dir.add_child(pr2)
		for par: Array in PRONTAS:
			var b2 := CowTema.botao(par[0], par[1])
			b2.pressed.connect(func() -> void:
				letras.text = par[1]
				por_letras.call(par[1]))
			pr2.add_child(b2)
		# escolher as letras por grupo: um clique põe a letra no fim (as de trás andam)
		var dg := CowTema.dobravel("Escolher letras (ASCII e Unicode)", false)
		_dir.add_child(dg[0])
		for gr: Array in Catalogo.GRUPOS_LETRAS:
			(dg[1] as VBoxContainer).add_child(CowTema.rotulo(gr[0], 12, CowTema.APAGADO))
			var fl := HFlowContainer.new()
			(dg[1] as VBoxContainer).add_child(fl)
			for ch: String in str(gr[1]):
				if ch == " ":
					continue
				var bl := Button.new()
				bl.text = ch
				bl.focus_mode = Control.FOCUS_NONE
				bl.custom_minimum_size = Vector2(30, 30)
				bl.tooltip_text = "Põe \"%s\" no fim das letras" % ch
				bl.add_theme_font_size_override("font_size", 17)
				bl.pressed.connect(func() -> void:
					var t2 := (letras.text + ch).right(7)
					letras.text = t2
					por_letras.call(t2))
				fl.add_child(bl)
		_slider_r(id, "espessura", 0.01)
		_slider_r(id, "escala", 0.05)
		_slider_r(id, "proporcao", 0.05)
		_opcoes_r(id, "orientacao", Catalogo.ORIENTACOES, Catalogo.NOMES_ORIENTACOES)
		_slider_r(id, "rotacao", 5.0)
	# --- distribuição
	_dir.add_child(CowTema.secao("Distribuição"))
	_slider_r(id, "densidade", 0.05)
	if chao:
		_slider_r(id, "cobertura", 0.05)
		_slider_r(id, "grupos", 0.05)
		if id == 62:
			_slider_r(id, "vento", 0.05)
			_slider_r(id, "flores", 0.05)
			_dir.add_child(CowTema.secao("Capim de traços"))
			_dir.add_child(CowTema.explica("Folhas de capim em pé, desenhadas em traços (não letras), com altura de verdade: cobrem o pé de quem anda, balançam no vento e deitam quando alguém passa. 0 desliga."))
			_slider_r(id, "tracos", 0.05)
			_slider_r(id, "tracos_altura", 0.05)
			_slider_r(id, "tracos_grossura", 0.5)
			_slider_r(id, "tracos_ponta", 0.1)
	if not chao:
		_dir.add_child(CowTema.secao("Fios (pelo, cabelo)"))
		_dir.add_child(CowTema.explica("Nas peças: fios em traços saindo da superfície deste material, que acompanham a animação (pelo de bicho, cabelo, barba, juba, musgo). 0 desliga. Jeitos prontos: Pelo de traços e Cabelo de traços."))
		_slider_r(id, "fios", 0.05)
		_slider_r(id, "fios_comprimento", 0.01)
		_slider_r(id, "fios_grossura", 0.25)
		_slider_r(id, "fios_ponta", 0.05)
		_slider_r(id, "fios_cair", 0.05)
		_slider_r(id, "fios_espalhar", 0.05)
	_slider_r(id, "desvio", 0.02)
	_slider_r(id, "variacao", 0.05)
	_slider_r(id, "preenchimento", 0.02)
	_slider_r(id, "semente", 1.0)
	# --- aparência
	_dir.add_child(CowTema.secao("Aparência"))
	_slider_r(id, "saturacao", 0.05)
	_slider_r(id, "contraste", 0.05)
	_slider_r(id, "luminosidade", 0.05)
	_cor_r(id)
	_opcoes_r(id, "cor2_jeito", Catalogo.JEITOS_COR2, Catalogo.NOMES_JEITOS_COR2)
	_slider_r(id, "cor2_quanto", 0.05)
	if not chao:
		_slider_r(id, "silhueta", 0.05)
		_slider("Força das letras", "Deixa as letras deste material mais fortes ou mais fracas.", id, "brilho", 0.3, 2.0, 0.05)
	# --- movimento
	_dir.add_child(CowTema.secao("Movimento"))
	_slider_r(id, "cintilar", 0.05)
	if not chao:
		_slider_r(id, "ondulacao", 0.05)
		_slider_r(id, "agitacao", 0.05)
		_slider_r(id, "fluxo", 0.05)
		_slider_r(id, "fluxo_direcao", 5.0)
	# --- iluminação
	_dir.add_child(CowTema.secao("Iluminação"))
	_slider_r(id, "influencia", 0.05)
	if not chao:
		_slider("Liso ↔ áspero", "Áspero espalha a luz; liso mostra o brilho do sol e reflexos.", id, "rugosidade", 0.0, 1.0, 0.05)
		_slider("Metálico", "Metal reflete o ambiente com a cor dele.", id, "metal", 0.0, 1.0, 0.05)
		_slider("Brilha sozinho", "Emite luz própria (fogo, cristal mágico, lava). Brilha também no escuro.", id, "emissao", 0.0, 6.0, 0.1)
		_slider("Transparente", "Dá para ver através (vidro, gelo, fantasma). As letras de trás aparecem no meio.", id, "transparencia", 0.0, 0.9, 0.05)
	# --- avançado
	_dir.add_child(CowTema.secao("Avançado", false))
	_dir.add_child(CowTema.explica("Durante o jogo: a caixinha \"Mudar o jeito de um material\" muda qualquer número daqui, na hora ou aos poucos (estações, a pedra que esquenta, a maldição que chega); \"Trocar material\" troca um material por outro na aparência de uma coisa. A grade da cena inteira (quantas letras por metro, o menor e o maior tamanho) fica em Mundo › Letras e zoom; aqui a densidade é em relação a ela."))
	_dir.add_child(CowTema.explica("Todas as letras que existem:  " + Catalogo.GLIFOS))
	if chao:
		return
	if m.get("pronto", false):
		if projeto.materiais.has(id):
			var bv := CowTema.botao("Voltar ao original", "Desfaz tudo o que este projeto mudou neste material")
			bv.pressed.connect(func() -> void:
				projeto.materiais.erase(id)
				_refletir()
				escolher(id))
			_dir.add_child(bv)
	else:
		var ba := CowTema.botao("Apagar material", "Cubinhos pintados com ele ficam vazios")
		ba.pressed.connect(func() -> void:
			var d := ConfirmationDialog.new()
			d.dialog_text = "Apagar \"%s\"? Cubinhos das peças pintados com ele ficam vazios." % Catalogo.material(id)["nome"]
			d.ok_button_text = "Apagar"
			d.cancel_button_text = "Voltar"
			add_child(d)
			d.confirmed.connect(func() -> void:
				projeto.materiais.erase(id)
				_refletir()
				escolher(10)
				d.queue_free())
			d.canceled.connect(d.queue_free)
			d.popup_centered())
		_dir.add_child(ba)


func _nome_curto(id: int) -> String:
	if id >= 61:
		return "Chão de terra" if id == 61 else "Chão de grama"
	return str(Catalogo.material(id).get("nome", id))


## A segunda cor: um botão de cor e um para tirar.
func _cor_r(id: int) -> void:
	var def: Array = Catalogo.REPRESENTACAO["cor2"]
	var h := HBoxContainer.new()
	_dir.add_child(h)
	var r := CowTema.rotulo(def[3], 13)
	r.custom_minimum_size.x = 130
	r.tooltip_text = def[4]
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var atual := str(Catalogo.representacao(id, "cor2"))
	var cp := ColorPickerButton.new()
	cp.color = Color.from_string(atual, Color("5f7d48")) if atual != "" else Color("5f7d48")
	cp.edit_alpha = false
	cp.custom_minimum_size = Vector2(60, 26)
	cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp.tooltip_text = def[4]
	cp.color_changed.connect(func(c: Color) -> void:
		_campo(id, "cor2", "#" + c.to_html(false))
		if float(Catalogo.representacao(id, "cor2_quanto")) <= 0.0:
			_campo(id, "cor2_quanto", 0.3))
	cp.popup_closed.connect(func() -> void: _painel_material())
	h.add_child(cp)
	var bt := CowTema.botao_leve("Sem", "Tira a segunda cor")
	bt.disabled = atual == ""
	bt.pressed.connect(func() -> void:
		_campo(id, "cor2", "")
		_painel_material())
	h.add_child(bt)


## Os jeitos que você guardou (Documentos/Cow Studio/biblioteca/jeitos.json): [nome, descrição, campos].
static func jeitos_guardados() -> Array:
	var c := CowStudio.pasta_biblioteca().path_join("jeitos.json")
	if not FileAccess.file_exists(c):
		return []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(c))
	if not (d is Dictionary and d.get("jeitos") is Array):
		return []
	var r: Array = []
	for j: Variant in d["jeitos"]:
		if j is Array and j.size() == 3 and j[2] is Dictionary:
			r.append(j)
	return r


static func guardar_jeitos(lista: Array) -> bool:
	DirAccess.make_dir_recursive_absolute(CowStudio.pasta_biblioteca())
	var f := FileAccess.open(CowStudio.pasta_biblioteca().path_join("jeitos.json"), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"jeitos": lista}, "\t"))
	f.close()
	return true


func _guardar_jeito(id: int) -> void:
	var d := ConfirmationDialog.new()
	d.title = "Guardar este jeito"
	d.ok_button_text = "Guardar"
	d.cancel_button_text = "Voltar"
	var v := VBoxContainer.new()
	d.add_child(v)
	v.add_child(CowTema.rotulo("Nome do jeito", 13))
	var n := LineEdit.new()
	n.text = _nome_curto(id) + " (meu)"
	n.custom_minimum_size.x = 320
	v.add_child(n)
	v.add_child(CowTema.rotulo("Para que serve (opcional)", 13))
	var ds := LineEdit.new()
	v.add_child(ds)
	add_child(d)
	d.confirmed.connect(func() -> void:
		var nome := n.text.strip_edges()
		if nome != "":
			var lista := jeitos_guardados().filter(func(j: Array) -> bool: return j[0] != nome)
			lista.append([nome, ds.text.strip_edges(), Catalogo.jeito_de(id)])
			recado.emit(("Jeito \"%s\" guardado na biblioteca" % nome) if guardar_jeitos(lista) else "Não deu para guardar na pasta da biblioteca")
			_painel_material()
		d.queue_free())
	d.canceled.connect(d.queue_free)
	d.popup_centered()
	n.grab_focus()
	n.select_all()


func _tirar_jeito() -> void:
	var meus := jeitos_guardados()
	var p := PopupMenu.new()
	for i in meus.size():
		p.add_item(str(meus[i][0]), i)
	add_child(p)
	p.id_pressed.connect(func(i: int) -> void:
		var nome: String = meus[i][0]
		guardar_jeitos(meus.filter(func(j: Array) -> bool: return j[0] != nome))
		recado.emit("Jeito \"%s\" tirado da biblioteca" % nome)
		_painel_material())
	p.popup_hide.connect(p.queue_free)
	p.popup(Rect2i(Vector2i(get_global_mouse_position()), Vector2i.ZERO))


## Um pacote da biblioteca só com este material (Documentos/Cow Studio/biblioteca).
func _exportar(id: int) -> void:
	if not projeto.materiais.has(id):
		Catalogo.aplicar_jeito(projeto.materiais, id, {})
		Catalogo.do_projeto = projeto.materiais
	var nome := _nome_curto(id)
	var pac := CowBiblioteca.pacote(projeto, [["material", str(id)]], "Material " + nome, "O material \"%s\" do projeto %s" % [nome, projeto.nome])
	var c := CowBiblioteca.salvar(pac, CowStudio.pasta_biblioteca())
	recado.emit(("Material guardado na biblioteca: " + c.get_file()) if c != "" else "Não deu para guardar na pasta da biblioteca")


## Segurando "Comparar": mostra o material como estava ao abrir; soltando, volta para o de agora.
func _comparar(id: int, antes: bool) -> void:
	if antes == _comparando:
		return
	_comparando = antes
	var agora: Dictionary = (projeto.materiais.get(id, {}) as Dictionary).duplicate(true)
	if antes:
		set_meta("comparar_agora", agora)
		var o := _original.duplicate(true)
		var existia := bool(o.get("_existia", false))
		o.erase("_existia")
		if existia:
			projeto.materiais[id] = o
		else:
			projeto.materiais.erase(id)
	else:
		var volta: Dictionary = get_meta("comparar_agora", {})
		if volta.is_empty():
			projeto.materiais.erase(id)
		else:
			projeto.materiais[id] = volta
	Catalogo.do_projeto = projeto.materiais
	vista.atualizar_materiais()
	_montar_prevista()


## Um controle de um campo da representação (nome, limites e explicação vêm do Catalogo).
func _slider_r(id: int, chave: String, passo: float) -> void:
	var def: Array = Catalogo.REPRESENTACAO[chave]
	var h := HBoxContainer.new()
	h.tooltip_text = def[4]
	_dir.add_child(h)
	var r := CowTema.rotulo(def[3], 13)
	r.custom_minimum_size.x = 130
	r.tooltip_text = def[4]
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var s := HSlider.new()
	s.min_value = def[1]
	s.max_value = def[2]
	s.step = passo
	s.value = float(Catalogo.representacao(id, chave))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = def[4]
	h.add_child(s)
	var auto := float(def[0]) < 0.0
	var txt := func(x: float) -> String: return "auto" if auto and x < 0.0 else ("%d" % int(x) if passo >= 1.0 else "%.2f" % x)
	var v := CowTema.rotulo(txt.call(s.value), 13, CowTema.APAGADO)
	v.custom_minimum_size.x = 40
	h.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		v.text = txt.call(x)
		_campo(id, chave, x))


func _opcoes_r(id: int, chave: String, valores: Array, nomes: Dictionary) -> void:
	var def: Array = Catalogo.REPRESENTACAO[chave]
	var h := HBoxContainer.new()
	_dir.add_child(h)
	var r := CowTema.rotulo(def[3], 13)
	r.custom_minimum_size.x = 130
	r.tooltip_text = def[4]
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var ob := OptionButton.new()
	ob.tooltip_text = def[4]
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in valores.size():
		ob.add_item(str(nomes.get(valores[i], valores[i])))
		if str(Catalogo.representacao(id, chave)) == valores[i]:
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void: _campo(id, chave, valores[i]))
	h.add_child(ob)


func _slider(nome: String, dica: String, id: int, chave: String, de: float, ate: float, passo: float) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	_dir.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 120
	r.tooltip_text = dica
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.value = float(Catalogo.material(id).get(chave, 0.0))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = dica
	h.add_child(s)
	var v := CowTema.rotulo("%.2f" % s.value, 13, CowTema.APAGADO)
	v.custom_minimum_size.x = 40
	h.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		v.text = "%.2f" % x
		_campo(id, chave, x))


func _painel_cor() -> void:
	_limpar()
	var i := tinta
	var tt := Catalogo.tinta(i)
	var propria := i >= Catalogo.TINTAS.size()
	_dir.add_child(CowTema.titulo("Cor"))
	var nome := LineEdit.new()
	nome.text = tt["nome"]
	nome.text_changed.connect(func(t: String) -> void:
		if t.strip_edges() != "":
			projeto.cores[i] = {"nome": t.strip_edges(), "cor": Catalogo.tinta(i)["cor"]}
			mudou.emit())
	_dir.add_child(nome)
	var pick := ColorPicker.new()
	pick.color = tt["cor"]
	pick.edit_alpha = false
	pick.presets_visible = false
	pick.sampler_visible = false
	pick.color_changed.connect(func(c: Color) -> void: _mudar_cor(i, nome.text.strip_edges(), c))
	_dir.add_child(pick)
	_dir.add_child(CowTema.explica("A cor vale em todas as peças pintadas com ela, no mundo e no jogo."))
	if propria:
		var ba := CowTema.botao("Apagar cor", "Cubinhos com esta cor ficam pretos")
		ba.pressed.connect(func() -> void:
			projeto.cores.erase(i)
			_refletir()
			escolher(escolhido))
		_dir.add_child(ba)
	elif projeto.cores.has(i):
		var bv := CowTema.botao("Voltar ao original", "Desfaz a mudança desta cor")
		bv.pressed.connect(func() -> void:
			projeto.cores.erase(i)
			_refletir()
			escolher_cor(i))
		_dir.add_child(bv)


func _mudar_cor(i: int, nome: String, c: Color) -> void:
	projeto.cores[i] = {"nome": nome if nome != "" else "Cor %d" % i, "cor": c}
	_refletir()
	_montar_lista()


# --- prévia --------------------------------------------------------------------------

## Uma bola, um cubo e uma coluna feitos com o material escolhido, na cor escolhida.
## As opções de prévia: formas, chão e as peças do projeto.
func _montar_opcoes_previa() -> void:
	if _previa_op == null or projeto == null:
		return
	_previa_op.clear()
	_previa_op.add_item("Prévia: bola, cubo e coluna")
	_previa_op.set_item_metadata(0, "formas")
	_previa_op.add_item("Prévia: o chão")
	_previa_op.set_item_metadata(1, "chao")
	var ids: Array = projeto.pecas.keys().filter(func(k: String) -> bool: return not CowRocha.e_rocha(k))
	ids.sort()
	for pid: String in ids:
		_previa_op.add_item("Prévia: peça \"%s\"" % pid)
		_previa_op.set_item_metadata(_previa_op.item_count - 1, pid)
	for i in _previa_op.item_count:
		if _previa_op.get_item_metadata(i) == _previa_tipo:
			_previa_op.select(i)


func _montar_prevista() -> void:
	if em_laboratorio:
		return
	if _previa_tipo == "chao":
		# o chão: grama, terra, areia e grama escura em faixas, com o material escolhido numa bola no meio
		var t := CowTerreno.novo(14, 1.0)
		for j in t.n:
			for i in t.n:
				t.chao[j * t.n + i] = [0, 0, 1, 1, 2, 5, 5][clampi(int((i + j) / 4.0), 0, 6)]
		vista.usar_terreno(t)
		vista.sincronizar([])
		return
	if _previa_tipo != "formas" and projeto and projeto.pecas.has(_previa_tipo):
		var troca := {}
		for mid: int in Catalogo.ids():
			if mid != escolhido:
				troca[str(mid)] = escolhido
		vista.usar_terreno(CowTerreno.novo(14, 1.0))
		vista.sincronizar([{"chave": "prevpeca", "modelo": "", "props": {"posicao": Vector3.ZERO, "aparencia": _previa_tipo, "troca_material": troca}}])
		return
	if vista.terreno == null or vista.terreno.n != 14 or vista.terreno.chao.count(0) != vista.terreno.chao.size():
		vista.usar_terreno(CowTerreno.novo(14, 1.0))
	var v := escolhido * 64 + tinta
	var bola := {}
	var cubo := {}
	var coluna := {}
	for x in range(-7, 8):
		for y in range(0, 15):
			for z in range(-7, 8):
				if Vector3(x, y - 7, z).length() <= 7.2:
					bola[Vector3i(x, y, z)] = v
				if absi(x) <= 5 and y <= 10 and absi(z) <= 5:
					cubo[Vector3i(x, y, z)] = v
				if Vector2(x, z).length() <= 3.6:
					coluna[Vector3i(x, y, z)] = v
	var lista := []
	var pos := [Vector3(-1.9, 0, 0.6), Vector3(0, 0, 0), Vector3(1.9, 0, -0.6)]
	var i := 0
	for c: Dictionary in [cubo, bola, coluna]:
		lista.append({"chave": "prev%d" % i, "modelo": "", "malha": CowMalhas.de_cubos(c, 0.1), "props": {"posicao": pos[i]}})
		i += 1
	lista.append({"chave": "luz", "modelo": "", "props": {"posicao": Vector3(0, 1.6, 2.2), "luz": 0.0}})
	vista.sincronizar(lista)


## O laboratório de qualidade visual: uma cena de teste (só na prévia, não vai para o projeto) com todos os
## materiais, árvores do gerador, pedras, uma casa com janela acesa, um lago com cachoeira, capim com um
## caminho, fogo, luzes, névoa e folhas no ar, e um personagem do projeto que pode andar. Mostra a medida
## do desenho e compara jeitos de desenhar (como está, ASCII simples, híbrido, gráfico e formas).
const MODOS_LAB := ["Como está", "ASCII simples (sem luz real)", "Híbrido", "Gráfico (convencional)", "Formas"]
var _lab_lista: Array = []
var _lab_andar := false
var _lab_girar := false
var _lab_t := 0.0
var _lab_modo := 0
var _lab_barra: HBoxContainer
var _lab_opcao: OptionButton


func laboratorio(ligar: bool) -> void:
	em_laboratorio = ligar
	_medida.visible = ligar
	if _lab_barra:
		_lab_barra.visible = ligar
	if not ligar:
		modo_laboratorio(0)
		_lab_andar = false
		_lab_girar = false
		vista.usar_terreno(CowTerreno.novo(14, 1.0))
		vista.alvo = Vector3(0, 0.6, 0)
		vista.pular_zoom(5.5)
		vista.luz_de_estudio = true
		_montar_prevista()
		return
	if _lab_barra == null:
		_lab_barra = HBoxContainer.new()
		_medida.get_parent().add_child(_lab_barra)
		_lab_barra.position = Vector2(10, 30)
		var om := OptionButton.new()
		for nm: String in MODOS_LAB:
			om.add_item(nm)
		om.tooltip_text = "Comparar jeitos de desenhar a mesma cena (não muda o projeto)"
		om.item_selected.connect(modo_laboratorio)
		_lab_barra.add_child(om)
		_lab_opcao = om
		var ba := CowTema.botao_leve("Andar", "O personagem anda pelo caminho (para ver as letras em movimento)")
		ba.toggle_mode = true
		ba.toggled.connect(func(on: bool) -> void: _lab_andar = on)
		_lab_barra.add_child(ba)
		var bg := CowTema.botao_leve("Girar a câmera", "A câmera dá a volta devagar")
		bg.toggle_mode = true
		bg.toggled.connect(func(on: bool) -> void: _lab_girar = on)
		_lab_barra.add_child(bg)
	_lab_barra.visible = true
	var t := CowTerreno.novo(40, 1.0)
	t.pintar(Vector3(10, 0, 8), 4.5, CowTerreno.AGUA)
	for i in 30:
		t.pintar(Vector3(-14 + i, 0, -1.5 + sin(i * 0.4) * 1.5), 0.9, 1)
	# um morrinho de pedra na beira do lago (a cachoeira cai dele)
	t.elevar(Vector3(15.5, 0, 12.5), 3.5, 3.0)
	CowMascaras.aplicar(t, [CowMascaras.prontas()[0][2][0], CowMascaras.prontas()[0][2][3]])
	vista.usar_terreno(t)
	vista.luz_de_estudio = false
	var lista := []
	var k := 0
	for id: int in Catalogo.ids():
		var v := id * 64 + 2
		var bola := {}
		for x in range(-4, 5):
			for y in range(0, 9):
				for z in range(-4, 5):
					if Vector3(x, y - 4, z).length() <= 4.3:
						bola[Vector3i(x, y, z)] = v
		lista.append({"chave": "lab%d" % id, "modelo": "", "malha": CowMalhas.de_cubos(bola, 0.12), "props": {"posicao": Vector3(-12.0 + (k % 8) * 1.7, 0, -12.0 + (k / 8) * 1.9)}})
		k += 1
	var j := 0
	for f: String in ["redonda", "pinheiro", "chorao", "arbusto", "seca"]:
		lista.append({"chave": "labarv%d" % j, "modelo": "", "malha": CowMalhas.de_cubos(CowArvore.gerar({"forma": f, "semente": 2 + j}), 0.09), "props": {"posicao": Vector3(-12.0 + j * 4.2, 0, 4.0)}})
		j += 1
	# pedras, meio enterradas
	for r in 4:
		var m := Modelo.new()
		m.forma("rocha", Vector3i.ZERO, Vector3i(9 + r * 3, 6 + r * 2, 8 + r * 2), Modelo.valor(10, 2 + (r % 2)))
		lista.append({"chave": "labpedra%d" % r, "modelo": "", "malha": CowMalhas.de_cubos(m.cubos, 0.1), "props": {"posicao": Vector3(4.0 + r * 1.6, -0.15, 3.0 + (r % 2) * 1.4)}})
	# uma casa: paredes de madeira, telhado de telha, porta e janela acesa
	lista.append({"chave": "labcasa", "modelo": "", "malha": CowMalhas.de_cubos(_casa_lab(), 0.15), "props": {"posicao": Vector3(-6.0, 0, -5.0)}})
	lista.append({"chave": "labjanela", "modelo": "", "props": {"posicao": Vector3(-6.0, 0.8, -3.4), "luz": 1.2}})
	# um personagem do projeto (de preferência um com esqueleto), parado no caminho
	var escolhido_mod := ""
	for mid: String in projeto.modelos:
		var pc := str(projeto.modelos[mid].get("aparencia", ""))
		if pc != "" and (escolhido_mod == "" or projeto.esqueletos.has(pc)):
			escolhido_mod = mid
			if projeto.esqueletos.has(pc):
				break
	if escolhido_mod != "":
		lista.append({"chave": "labpers", "modelo": escolhido_mod, "props": {"posicao": Vector3(0.0, 0, -1.0)}})
	lista.append({"chave": "labfogo", "modelo": "", "props": {"posicao": Vector3(3.0, 0, -1.0), "luz": 2.4}})
	lista.append({"chave": "labmagia", "modelo": "", "props": {"posicao": Vector3(6.5, 0, 4.5), "luz": 1.4}})
	_lab_lista = lista
	vista.sincronizar(lista)
	vista.soltar_efeito(CowEfeito.novo("labfogo", "Fogo", "Fogo"), Vector3(3.0, 0.0, -1.0), 0.0)
	vista.soltar_efeito(CowEfeito.novo("labcach", "Cachoeira", "Cachoeira"), Vector3(14.2, t.altura_em(14.2, 11.2), 11.2), 0.0)
	vista.soltar_efeito(CowEfeito.novo("labnevoa", "Névoa rasteira", "Névoa rasteira"), Vector3(8.0, 0.0, 6.0), 0.0)
	vista.soltar_efeito(CowEfeito.novo("labfolhas", "Folhas ao vento", "Folhas ao vento"), Vector3(-6.0, 0.0, 4.0), 0.0)
	vista.alvo = Vector3(0, 0.5, -1)
	vista.pular_zoom(26.0)


## A casa do laboratório (cubinhos de 15 cm): paredes de madeira, telhado de telha, porta e janela acesa.
func _casa_lab() -> Dictionary:
	var c := {}
	var mad := Modelo.valor(5, 19)
	var tel := Modelo.valor(15, 15)
	var luz := Modelo.valor(17, 7)
	for x in range(-10, 11):
		for z in range(-8, 9):
			for y in range(0, 14):
				var borda := absi(x) == 10 or absi(z) == 8
				if not borda:
					continue
				if z == 8 and absi(x) <= 1 and y < 9:
					continue  # porta
				if z == 8 and x >= 4 and x <= 7 and y >= 5 and y <= 8:
					c[Vector3i(x, y, z)] = luz  # janela acesa
					continue
				c[Vector3i(x, y, z)] = mad
	for y in range(14, 22):
		var w := 22 - y
		for x in range(-12, 13):
			for z in range(-w, w + 1):
				if absi(z) >= w - 1:
					c[Vector3i(x, y, z)] = tel
	return c


## Compara jeitos de desenhar a mesma cena, sem mudar o projeto: como está, ASCII simples (luz simples, sem
## os recursos novos), híbrido (letras por cima da superfície), gráfico (quase só superfície) e formas.
func modo_laboratorio(i: int) -> void:
	_lab_modo = i
	if _lab_opcao and _lab_opcao.selected != i:
		_lab_opcao.select(i)
	Catalogo.por_cima.clear()
	vista.config = projeto.letras if projeto else vista.config
	vista.letras = true
	match i:
		1:
			var c: Dictionary = projeto.letras.duplicate()
			c.merge({"qualidade": "simples", "halo": 0.0, "separacao": 0.0, "transicao": 0.0, "sombra_forca": 0.0, "vinheta": 0.0, "cor_hora": 0.0}, true)
			vista.config = c
		2, 3:
			for id: int in Catalogo.ids() + [61, 62]:
				Catalogo.por_cima[id] = {"intensidade": 0.55 if i == 2 else 0.0}
		4:
			vista.letras = false
	vista.atualizar_materiais()


## O catálogo mudou: prévia, e quem mais usa (o Studio repassa para peças, mundo e jogo).
func _refletir() -> void:
	vista.atualizar_materiais()
	_montar_prevista()
	mudou.emit()
