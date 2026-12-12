class_name CowEspacoMundo
extends HBoxContainer
## O espaço Mundo: pintar o chão, subir e descer o terreno, carimbar entidades e arrumar o lugar.
## Tudo o que se põe aqui existe quando o jogo começa (aperte ▶ Testar para andar dentro).

signal mudou
signal recado(texto: String)
signal testar_regiao(regiao: Dictionary)

enum F { ESCOLHER, PINTAR, TERRENO, CARIMBAR, APAGAR, AREA, PINCEL, CARIMBO, CONSTRUIR, REGIAO, GERAR, BIOMA, CAMERA, CAMINHO, ROCHA, CAPIM }
const NOMES := ["Escolher e mover", "Pintar o chão", "Esculpir", "Pôr uma coisa", "Apagar", "Selecionar área", "Pincel de coisas", "Carimbos", "Construir", "Regiões", "Gerar", "Biomas", "Câmeras", "Caminhos", "Rocha escavável", "Capim"]
const MODOS_CAPIM := [["crescer", "Mais alto", "Cada passada deixa o capim mais alto"], ["encurtar", "Mais baixo", "Cada passada deixa o capim mais baixo"],
	["cortar", "Cortar", "Tira o capim (caminho, clareira, gramado aparado)"], ["altura", "Altura certa", "Deixa o capim na altura escolhida"], ["normal", "Normal", "Volta à altura normal do Chão de grama"]]
const DICAS := [
	"Clique numa coisa para escolher. Arraste para mudar de lugar. Delete apaga. R gira.",
	"Clique e arraste para pintar o chão do tipo escolhido.",
	"Arraste para esculpir com o modo escolhido. Botão direito faz o contrário (subir ↔ descer). Shift alisa.",
	"Clique para pôr uma entidade do modelo escolhido. Ela gira um pouco ao acaso, para ficar natural.",
	"Clique numa coisa para tirar ela do mundo.",
	"Arraste para marcar uma área. Depois: copiar, mover, apagar, subir, pintar ou trocar o que tem dentro.",
	"Arraste para espalhar as coisas do pincel (os pontinhos mostram onde vão cair). Botão direito tira.",
	"Clique para pôr o carimbo. R gira 90 graus. O contorno mostra onde ele fica.",
	"Sala, piso e telhado: arraste um retângulo. Parede: arraste de uma ponta à outra. Porta e janela: clique numa parede. Escada: clique (R gira).",
	"Arraste para desenhar uma região (cidade, reino, zona perigosa). Clique numa região para escolher e dar valores a ela.",
	"Gera o mundo (ou a área marcada) com as suas regras \"Ao gerar o mundo\". As áreas protegidas não mudam.",
	"Os seus biomas (à direita). Arraste para pintar o bioma escolhido; \"Gerar com os biomas\" faz o mundo todo.",
	"As câmeras do jogo: crie, ajuste e veja por elas. Arraste no mapa para marcar até onde a câmera vai; com a câmera fixa, clique para pôr onde ela olha.",
	"Caminhos (trajetórias): clique no mapa para pôr pontos, arraste um ponto para mover, Delete apaga o escolhido. Arcos, espirais e órbitas: clique para pôr o meio.",
	"Cave, encha ou pinte a rocha: cavernas, túneis, arcos. Botão direito faz o contrário (cavar ↔ encher). Para começar: Selecionar área › Virar rocha escavável.",
	"Arraste para mudar a altura do capim de traços (mais alto, mais baixo, cortar). Botão direito faz o contrário."]
## As ferramentas agrupadas pelo que se quer fazer.
const GRUPOS := [["Escolher", [F.ESCOLHER, F.AREA]], ["Esculpir", [F.TERRENO, F.ROCHA]], ["Pintar", [F.PINTAR, F.CAPIM]], ["Pôr coisas", [F.CARIMBAR, F.PINCEL, F.CARIMBO]], ["Construir", [F.CONSTRUIR]], ["Regiões e geração", [F.REGIAO, F.GERAR, F.BIOMA]], ["Câmeras e caminhos", [F.CAMERA, F.CAMINHO]], ["Apagar", [F.APAGAR]]]
const MODOS_CONSTRUIR := [["sala", "Sala", "Piso com quatro paredes (arraste)"], ["parede", "Parede", "Uma parede (arraste de uma ponta à outra)"],
	["piso", "Piso", "Só o piso (arraste)"], ["telhado", "Telhado", "Telhado de duas águas em cima das paredes deste andar (arraste)"],
	["porta", "Porta", "Clique numa parede: abre um buraco e põe uma porta que abre com E"], ["janela", "Janela", "Clique numa parede: abre um buraco com janela"],
	["escada", "Escada", "Clique: uma escada até o próximo andar (R gira)"]]
const MODOS := [["subir", "Subir"], ["descer", "Descer"], ["alisar", "Alisar"], ["nivelar", "Nivelar"], ["ruido", "Ruído"], ["erosao", "Erosão"]]
const CAMADAS_PADRAO := ["Terreno", "Vegetação", "Construções", "Objetos", "Criaturas", "Efeitos", "Regiões"]

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var painel_letras: CowPainelLetras
var projeto: CowProjeto
var mundo_id := ""
var vista: CowVistaMundo
var ferramenta: int = F.ESCOLHER
var tipo_chao := 0
var pincel := 3.0
var modelo_carimbo := ""
var modo_esculpir := "subir"
var forca := 0.12
var formato := "redondo"
var suave := 1.0
var _alvo_nivelar := 0.0
var _mouse_chao: Variant = null  ## onde o mouse está no chão (para desenhar o pincel)
var _sobre: Control  ## desenha o pincel e a área por cima da vista
var _area_a: Variant = null  ## cantos da área marcada (x, z)
var _area_b: Variant = null
var _area_filtro := ""  ## só um modelo, ou "" = tudo
var _area_copia: Dictionary = {}  ## o que foi copiado: {"entidades", "terreno", "tam"}
var _colando := false
var _caixa_camadas: VBoxContainer
var pincel_id := ""
var carimbo_id := ""
var carimbo_giro := 0.0
var carimbo_escala := 1.0
var carimbo_chao := false
var _semente_carimbo := 1
var _previa: Array = []  ## o que o pincel ou o carimbo poria onde o mouse está
var _previa_onde := Vector3(INF, 0, INF)
var _sim_pincel: CowSim
var encaixar_pecas := false
var grade_pecas := 1.0
var giro_pecas := 0.0
var altura_pecas := 0.0
var modo_construir := "sala"
var andar := 0
var altura_andar := 3.0
var espessura := 0.2
var grade := 0.5
var nivelar_chao := true
var ver_um_andar := true
var inclinacao := 0.7
var escada_giro := 0.0
var materiais_con := {"parede": [5, 19], "piso": [5, 18], "telhado": [15, 16]}  ## material e tinta
var forma_regiao := "retangulo"
var regiao_escolhida := -1
var semente_gerar := 1
var limpar_antes := true
var _reg_a: Variant = null
var _reg_b: Variant = null
var camera_escolhida := ""  ## id da câmera do projeto escolhida em Câmeras
var _ver_camera := false  ## a vista do editor olha pela câmera escolhida
var _cam_teste := {}  ## o teste de transição andando: {"t0", "de", "para", "dur"}
var caminho_escolhido := ""  ## id do caminho escolhido em Caminhos
var _cmh_ponto := -1  ## o ponto escolhido do caminho
var _cmh_arrastando := -1
var _cmh_altura := 0.5  ## a altura dos pontos novos (metros acima do chão)
var _cmh_previa := -1.0  ## o ponto da prévia andando (metros; -1 = parada)
var _cmh_vel := 3.0
var _cam_a: Variant = null  ## o canto do limite sendo arrastado
var _cam_b: Variant = null
var _con_a: Variant = null
var _con_b: Variant = null
var _semente := 1
var suave_pintar := 0.0
var capim_modo := "crescer"
var capim_altura := 1.0  ## a "Altura certa", em relação à normal

var _terreno: CowTerreno
var _b_ferr := {}  ## ferramenta -> botão
var _dir: VBoxContainer
var _esq_extra: VBoxContainer
var _pe: Label
var _seletor: OptionButton
var _arrastando := false
var _botao := 0
var _escolhido := -1
var _cond_teste := false  ## o inspetor mostra as condições do teste de uma parte
var _ligando := {}  ## a ligação esperando o clique na outra ponta
var _marcando_nascer := false  ## o próximo clique no mapa marca onde o jogador nasce no teste
var _t_malha := 0.0
var _malha_suja := false
var _desfazer: Array = []
var _refazer: Array = []
var _girar_ao_acaso: CheckBox
var _panando := false
var ver_bloqueios := false
var ver_ar_bioma := false
var clima_previa := ""  ## o clima que aparece na vista (só no editor)
var liquido_id := ""  ## o líquido que "Pintar o chão" põe na água ("" = água comum)
var _busca_carimbar := ""
var rocha_modo := "cavar"  ## "cavar", "encher" ou "pintar"
var rocha_raio := 1.5
var rocha_material := 0  ## índice em CowRocha.MATERIAIS
var rocha_lisa := 1
var _rocha_antes: Variant = null  ## o traço de agora: peça -> como estava (vai junto do desfazer)
var _rocha_suja := false
var _rocha_t := 0.0
var _rocha_ultimo := Vector3(INF, 0, INF)
var _rocha_mira: Variant = null  ## onde o pincel da rocha está (para desenhar)
var _caixa_lista: VBoxContainer  ## "O que tem no mundo" (por modelo, com busca)
var _lista_busca := ""
var _lista_abertos := {}  ## modelo -> aberto na lista
var _lista_marca := -1  ## quantas coisas havia quando a lista foi montada (mudou: monta de novo)
var _lista_escolhido := -2
var _recentes_carimbar: Array = []


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 230
	add_child(esq)
	var ev := VBoxContainer.new()
	esq.add_child(ev)
	ev.add_child(CowTema.titulo("Mundo"))
	_seletor = OptionButton.new()
	_seletor.tooltip_text = "Qual mundo você está editando. Um projeto pode ter vários (fases, cidades, masmorras)."
	_seletor.item_selected.connect(func(i: int) -> void: abrir_mundo(_seletor.get_item_metadata(i)))
	ev.add_child(_seletor)
	var hm := HBoxContainer.new()
	ev.add_child(hm)
	var bn := CowTema.botao("+ Mundo", "Cria outro mundo, com chão vazio")
	bn.pressed.connect(_novo_mundo)
	hm.add_child(bn)
	var bi := CowTema.botao("Começa aqui", "O jogo começa neste mundo")
	bi.pressed.connect(func() -> void:
		projeto.mundo_inicial = mundo_id
		_atualizar_seletor()
		mudou.emit()
		recado.emit("O jogo agora começa em \"%s\"." % projeto.mundos[mundo_id].get("nome", mundo_id)))
	hm.add_child(bi)
	for g: Array in GRUPOS:
		ev.add_child(CowTema.rotulo(g[0], 12, CowTema.APAGADO))
		for f: int in g[1]:
			var b := CowTema.botao(("%d  " % (f + 1) if f < 5 else "    ") + NOMES[f], DICAS[f])
			b.toggle_mode = true
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func() -> void: escolher_ferramenta(f))
			ev.add_child(b)
			_b_ferr[f] = b
	# as opções da ferramenta e o "Ver" ficam no inspetor (à direita); aqui, as ferramentas e a lista
	_esq_extra = VBoxContainer.new()
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(sp)
	var dl := CowTema.dobravel("O que tem no mundo")
	(dl[0] as Control).tooltip_text = "Tudo o que está neste mundo, por modelo: clique para escolher e ir até a coisa"
	ev.add_child(dl[0])
	_caixa_lista = dl[1]
	var dc := CowTema.dobravel("Camadas")
	ev.add_child(dc[0])
	_caixa_camadas = dc[1]
	var vv := VBoxContainer.new()
	var hl := HBoxContainer.new()
	vv.add_child(hl)
	var bl := CowTema.botao("Letras", "Ver em letras, como no jogo")
	bl.toggle_mode = true
	bl.button_pressed = true
	var bf := CowTema.botao("Formas", "Ver as formas lisas, para enxergar melhor enquanto edita")
	bf.toggle_mode = true
	bl.pressed.connect(func() -> void:
		vista.letras = true
		bl.button_pressed = true
		bf.button_pressed = false)
	bf.pressed.connect(func() -> void:
		vista.letras = false
		bf.button_pressed = true
		bl.button_pressed = false)
	hl.add_child(bl)
	hl.add_child(bf)
	var bz := CowTema.botao("Letras e zoom…", "Quanto as letras crescem e diminuem quando a câmera chega perto ou se afasta")
	bz.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bz.pressed.connect(func() -> void:
		painel_letras.visible = not painel_letras.visible
		painel_letras.atualizar())
	vv.add_child(bz)
	var hh := HBoxContainer.new()
	vv.add_child(hh)
	hh.add_child(CowTema.rotulo("Hora", 13, CowTema.APAGADO))
	var sh := HSlider.new()
	sh.min_value = 0
	sh.max_value = 24
	sh.step = 0.25
	sh.value = 10
	sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.tooltip_text = "Só para ver como fica de dia e de noite. No jogo, a hora anda sozinha."
	sh.value_changed.connect(func(v: float) -> void: vista.hora = v)
	hh.add_child(sh)
	var hv := HBoxContainer.new()
	vv.add_child(hv)
	hv.add_child(CowTema.rotulo("Vista", 13, CowTema.APAGADO))
	var ov := OptionButton.new()
	for par: Array in [["Isométrica", 35.264], ["De cima", 89.0], ["Mais de lado", 20.0], ["Perspectiva", 35.0]]:
		ov.add_item(par[0])
	ov.tooltip_text = "De onde a câmera olha enquanto você edita (Q e E giram; F vai até o escolhido)"
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov.item_selected.connect(func(i: int) -> void:
		vista.inclinacao = [35.264, 89.0, 20.0, 35.0][i]
		vista.perspectiva = i == 3)
	hv.add_child(ov)
	var hc := HBoxContainer.new()
	vv.add_child(hc)
	hc.add_child(CowTema.rotulo("Clima", 13, CowTema.APAGADO))
	var oc := OptionButton.new()
	oc.add_item("(limpo)")
	oc.tooltip_text = "Só para ver como fica com chuva, neve, neblina (os climas ficam em Biomas). No jogo, o clima muda sozinho."
	oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oc.button_down.connect(func() -> void:
		oc.clear()
		oc.add_item("(limpo)")
		for k: String in projeto.climas:
			oc.add_item(str(projeto.climas[k].get("nome", k)))
			oc.set_item_metadata(oc.item_count - 1, k)
			if k == clima_previa:
				oc.select(oc.item_count - 1))
	oc.item_selected.connect(func(i: int) -> void:
		clima_previa = str(oc.get_item_metadata(i)) if i > 0 else ""
		_ar_previa())
	hc.add_child(oc)
	var cb := CheckBox.new()
	cb.text = "Mostrar o que bloqueia"
	cb.tooltip_text = "Por cima: coisas sólidas (vermelho), água (azul) e chão muito íngreme (laranja), onde não dá para andar"
	cb.toggled.connect(func(on: bool) -> void:
		ver_bloqueios = on
		_sobre.queue_redraw())
	vv.add_child(cb)

	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	vista = CowVistaMundo.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.focus_mode = Control.FOCUS_CLICK
	vista.gui_input.connect(_mouse)
	vista.pecas_mudaram.connect(func() -> void:
		if projeto and projeto.mundos.has(mundo_id):
			_sincronizar())
	meio.add_child(vista)
	_sobre = Control.new()
	_sobre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobre.draw.connect(_desenhar_sobre)
	vista.add_child(_sobre)
	_sobre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	painel_letras = CowPainelLetras.new()
	painel_letras.vista = vista
	painel_letras.visible = false
	painel_letras.mudou.connect(func() -> void: mudou.emit())
	painel_letras.recado.connect(func(t: String) -> void: recado.emit(t))
	vista.add_child(painel_letras)
	painel_letras.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	painel_letras.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_pe = CowTema.rotulo("", 13, CowTema.APAGADO)
	_pe.clip_text = true
	_pe.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pe.custom_minimum_size.x = 100
	meio.add_child(_pe)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = 300
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(pc)
	# o inspetor: as opções da ferramenta, o "Ver" (dobrável) e o que está escolhido
	var insp := VBoxContainer.new()
	insp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(insp)
	insp.add_child(_esq_extra)
	var dv := CowTema.dobravel("Ver (letras ou formas, hora, vista, clima)")
	(dv[0] as Control).tooltip_text = "Como a vista do editor mostra o mundo (não muda o jogo)"
	insp.add_child(dv[0])
	(dv[1] as VBoxContainer).add_child(vv)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp.add_child(_dir)
	add_child(sc)
	# a escolha do mundo fica no explorador (Mundos): aqui só as ferramentas, numa coluna ao lado da vista
	ev.get_child(0).visible = false
	_seletor.visible = false
	hm.visible = false
	remove_child(esq)
	remove_child(meio)
	var col := ScrollContainer.new()
	col.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.custom_minimum_size.x = 196
	esq.custom_minimum_size.x = 0
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, Color.TRANSPARENT, 10, 8))
	col.add_child(esq)
	var centro := HBoxContainer.new()
	centro.add_theme_constant_override("separation", 8)
	centro.add_child(col)
	centro.add_child(meio)
	area = CowArea.montar(self, "Mundo", Control.new(), centro, sc)
	escolher_ferramenta(F.ESCOLHER)


func usar_projeto(p: CowProjeto, mid := "") -> void:
	projeto = p
	vista.projeto = p
	vista.config = p.letras
	painel_letras.atualizar()
	CowMalhas.esquecer()
	CowVolume.esquecer()
	if mid == "" or not p.mundos.has(mid):
		mid = p.mundo_inicial
	if mid == "" or not p.mundos.has(mid):
		for k in p.mundos:
			mid = k
			break
	if mid == "":
		mid = "inicio"
		p.mundos[mid] = {"id": mid, "nome": "Início", "entidades": []}
	abrir_mundo(mid)


func abrir_mundo(mid: String) -> void:
	mundo_id = mid
	var w: Dictionary = projeto.mundos[mid]
	if not w.has("terreno"):
		w["terreno"] = CowTerreno.novo(48, 1.0).para_json()
	_terreno = CowTerreno.de_json(w["terreno"])
	vista.bordas_organicas = str(w.get("bordas_chao", "organica")) != "quadrada"
	vista.usar_terreno(_terreno)
	vista.alvo = Vector3(_terreno.centro().x, 0, _terreno.centro().y)
	_escolhido = -1
	_desfazer.clear()
	_refazer.clear()
	_atualizar_seletor()
	_montar_camadas(_caixa_camadas)
	_area_a = null
	_area_b = null
	_colando = false
	_sincronizar()
	_mostrar_dir()


func _atualizar_seletor() -> void:
	_seletor.clear()
	var i := 0
	for k in projeto.mundos:
		_seletor.add_item(str(projeto.mundos[k].get("nome", k)) + ("  ★" if k == projeto.mundo_inicial else ""))
		_seletor.set_item_metadata(i, k)
		if k == mundo_id:
			_seletor.selected = i
		i += 1


func _novo_mundo() -> void:
	var id := CowProjeto.id_de("Mundo novo", projeto.mundos)
	projeto.mundos[id] = {"id": id, "nome": "Mundo novo", "entidades": [], "terreno": CowTerreno.novo(48, 1.0).para_json()}
	abrir_mundo(id)
	mudou.emit()
	recado.emit("Mundo novo criado. Pinte o chão e carimbe coisas nele.")


func _entidades() -> Array:
	return projeto.mundos[mundo_id]["entidades"]


func _sincronizar() -> void:
	var lista := []
	var ents := _entidades()
	for i in ents.size():
		var e: Dictionary = ents[i]
		if not _camada_info(camada_de(e)).get("visivel", true):
			continue
		var ent := {"chave": i, "modelo": projeto.resolver_modelo(str(e.get("modelo", ""))), "props": e.get("props", {})}
		if bool(e.get("props", {}).get("rocha", false)):
			# a rocha escavável: a malha de agora (muda enquanto cava), com o fundo no lugar
			var peca_r := str(e["props"].get("aparencia", ""))
			var mr := CowRocha.modelo(projeto, peca_r)
			if mr:
				CowRocha.acertar_altura(e, mr, _terreno)
				ent["malha"] = CowRocha.malha(projeto, peca_r)
		lista.append(ent)
	vista.escolhido = _escolhido
	vista.cortar_acima = andar * altura_andar + 0.05 if (ferramenta == F.CONSTRUIR and ver_um_andar) else INF
	vista.cortar_pecas = (andar + 1) * altura_andar - 0.05 if (ferramenta == F.CONSTRUIR and ver_um_andar) else INF
	vista.sincronizar(lista)


## Abre um bioma, clima, líquido, pincel ou carimbo (pelo explorador), na ferramenta que mexe nele.
func escolher_recurso(cat: String, id: String) -> void:
	match cat:
		"pinceis":
			pincel_id = id
			escolher_ferramenta(F.PINCEL)
		"carimbos":
			carimbo_id = id
			escolher_ferramenta(F.CARIMBO)
		"biomas":
			bioma_id = id
			escolher_ferramenta(F.BIOMA)
		"liquidos":
			liquido_id = id
			escolher_ferramenta(F.PINTAR)
		"climas":
			escolher_ferramenta(F.BIOMA)
		"cameras":
			camera_escolhida = id
			escolher_ferramenta(F.CAMERA)
			_mostrar_dir()


## Cria pelo explorador.
func novo_recurso(cat: String) -> void:
	match cat:
		"pinceis":
			var id := CowProjeto.id_de("Pincel", projeto.pinceis)
			projeto.pinceis[id] = CowPincel.novo(id, "Pincel %d" % (projeto.pinceis.size() + 1))
			mudou.emit()
			escolher_recurso("pinceis", id)
		"carimbos", "biomas", "climas", "liquidos":
			escolher_recurso(cat, "")
			recado.emit("Crie no inspetor, à direita (o botão \"+\" da ferramenta).")
		"cameras":
			var idc := CowProjeto.id_de("Camera", projeto.cameras)
			projeto.cameras[idc] = CowCamera.nova("Câmera %d" % (projeto.cameras.size() + 1), "Terceira pessoa")
			mudou.emit()
			escolher_recurso("cameras", idc)


func elemento_atual() -> String:
	var w := str(projeto.mundos.get(mundo_id, {}).get("nome", mundo_id)) if projeto else ""
	return w + "  ›  " + NOMES[ferramenta] if w != "" else NOMES[ferramenta]


func escolher_ferramenta(f: int) -> void:
	if f != F.CAMERA and (_ver_camera or not _cam_teste.is_empty()):
		_ver_camera = false
		_cam_teste = {}
		_vista_camera_normal()
	ferramenta = f
	if f != F.BIOMA and ver_ar_bioma:
		ver_ar_bioma = false
		_ar_previa()
	for k: int in _b_ferr:
		_b_ferr[k].button_pressed = k == f
	for c in _esq_extra.get_children():
		c.queue_free()
	var tf := CowTema.titulo(NOMES[f])
	tf.add_theme_color_override("font_color", CowTema.TEXTO)
	_esq_extra.add_child(tf)
	match f:
		F.ROCHA:
			_painel_rocha_esq()
		F.PINTAR:
			_esq_extra.add_child(CowTema.titulo("Tipo de chão"))
			var g := GridContainer.new()
			g.columns = 2
			_esq_extra.add_child(g)
			for i in CowTerreno.TIPOS.size():
				var tp: Dictionary = CowTerreno.TIPOS[i]
				var b := CowTema.botao(tp["nome"], "Pintar com " + tp["nome"].to_lower(), tp["cor"])
				if tp["cor"].get_luminance() < 0.45:
					b.add_theme_color_override("font_color", Color.WHITE)
					b.add_theme_color_override("font_hover_color", Color.WHITE)
				if i == tipo_chao:
					b.text = "● " + tp["nome"]
				b.pressed.connect(func() -> void:
					tipo_chao = i
					escolher_ferramenta(F.PINTAR)
					_mostrar_dir())
				g.add_child(b)
			_controle_pincel()
		F.BIOMA:
			_controle_pincel()
		F.CAPIM:
			if float(Catalogo.representacao(62, "tracos")) <= 0.001:
				_esq_extra.add_child(CowTema.explica("O capim de traços está desligado: o pincel muda a altura, mas só dá para ver com ele ligado."))
				var bl := CowTema.botao("Ligar o capim de traços", "Liga no Chão de grama (Materiais) com o jeito pronto \"Capim de traços\"")
				bl.pressed.connect(func() -> void:
					var mg: Dictionary = projeto.materiais.get(62, {})
					for par: Array in Catalogo.JEITOS_PRONTOS:
						if str(par[0]) == "Capim de traços":
							for k: String in par[2]:
								mg[k] = par[2][k]
					projeto.materiais[62] = mg
					projeto.aplicar_catalogo()
					vista.atualizar_materiais()
					mudou.emit()
					escolher_ferramenta(F.CAPIM))
				_esq_extra.add_child(bl)
			var gc := GridContainer.new()
			gc.columns = 3
			_esq_extra.add_child(gc)
			for mdc: Array in MODOS_CAPIM:
				var b := CowTema.botao(mdc[1], mdc[2])
				b.toggle_mode = true
				b.button_pressed = mdc[0] == capim_modo
				b.pressed.connect(func() -> void:
					capim_modo = mdc[0]
					escolher_ferramenta(F.CAPIM))
				gc.add_child(b)
			if capim_modo == "altura":
				var alt_m := float(Catalogo.representacao(62, "tracos_altura"))
				_deslizante(_esq_extra, "Altura", "A altura do capim em relação à normal do Chão de grama (1 = normal, %.2f m)" % alt_m, capim_altura, 0.0, 2.5, 0.05, func(v: float) -> void: capim_altura = v)
			_controle_pincel()
		F.TERRENO:
			_esq_extra.add_child(CowTema.titulo("Modo"))
			var gm := GridContainer.new()
			gm.columns = 3
			_esq_extra.add_child(gm)
			for md: Array in MODOS:
				var b := CowTema.botao(md[1], {"subir": "Levanta o chão", "descer": "Abaixa o chão", "alisar": "Deixa mais liso",
					"nivelar": "Deixa na mesma altura do ponto onde começou a arrastar", "ruido": "Calombos ao acaso, para parecer natural",
					"erosao": "A terra escorre dos lugares íngremes, como a chuva faria"}[md[0]])
				b.toggle_mode = true
				b.button_pressed = md[0] == modo_esculpir
				b.pressed.connect(func() -> void:
					modo_esculpir = md[0]
					escolher_ferramenta(F.TERRENO))
				gm.add_child(b)
			_controle_pincel()
		F.CONSTRUIR:
			_painel_construir_esq()
		F.CAMERA:
			_cameras_esq()
		F.CAMINHO:
			_caminhos_esq()
		F.REGIAO:
			var hf := HBoxContainer.new()
			_esq_extra.add_child(hf)
			for fm: Array in [["retangulo", "Retângulo"], ["circulo", "Círculo"]]:
				var b := CowTema.botao(fm[1], "Formato da região nova")
				b.toggle_mode = true
				b.button_pressed = fm[0] == forma_regiao
				b.pressed.connect(func() -> void:
					forma_regiao = fm[0]
					escolher_ferramenta(F.REGIAO))
				hf.add_child(b)
			var regs := _regioes()
			for i in regs.size():
				var b2 := CowTema.botao(("● " if i == regiao_escolhida else "") + str(regs[i].get("nome", "")), "")
				b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b2.pressed.connect(func() -> void:
					regiao_escolhida = i
					escolher_ferramenta(F.REGIAO))
				_esq_extra.add_child(b2)
		F.PINCEL:
			_lista_recursos(projeto.pinceis, pincel_id, "+ Pincel novo", func(id: String) -> void:
				pincel_id = id
				escolher_ferramenta(F.PINCEL), func() -> void:
				var id := CowProjeto.id_de("Pincel", projeto.pinceis)
				projeto.pinceis[id] = CowPincel.novo(id, "Pincel %d" % (projeto.pinceis.size() + 1))
				projeto.pinceis[id]["elementos"][0]["modelo"] = modelo_carimbo if modelo_carimbo != "" else _primeiro_modelo()
				pincel_id = id
				mudou.emit()
				escolher_ferramenta(F.PINCEL))
			_deslizante(_esq_extra, "Tamanho", "Tamanho do pincel, em metros ( [ e ] também mudam)", pincel, 0.5, 30.0, 0.5, func(v: float) -> void:
				pincel = v
				_previa_onde = Vector3(INF, 0, INF))
		F.CARIMBO:
			_lista_recursos(projeto.carimbos, carimbo_id, "", func(id: String) -> void:
				carimbo_id = id
				escolher_ferramenta(F.CARIMBO), Callable())
			if projeto.carimbos.is_empty():
				_esq_extra.add_child(CowTema.explica("Ainda não há carimbos. Marque uma área com \"Selecionar área\" e aperte \"Virar carimbo\"."))
			_deslizante(_esq_extra, "Giro", "Para que lado o carimbo fica (R gira 90 graus)", carimbo_giro, 0.0, 345.0, 15.0, func(v: float) -> void:
				carimbo_giro = v
				_previa_onde = Vector3(INF, 0, INF))
			_deslizante(_esq_extra, "Tamanho", "1 = como foi guardado", carimbo_escala, 0.25, 4.0, 0.05, func(v: float) -> void:
				carimbo_escala = v
				_previa_onde = Vector3(INF, 0, INF))
			var cc := CheckBox.new()
			cc.text = "Levar o chão junto"
			cc.tooltip_text = "Cola também as alturas e o chão guardados (só sem giro e no tamanho 1)"
			cc.button_pressed = carimbo_chao
			cc.toggled.connect(func(on: bool) -> void: carimbo_chao = on)
			_esq_extra.add_child(cc)
		F.CARIMBAR:
			_girar_ao_acaso = CheckBox.new()
			_girar_ao_acaso.text = "Girar ao acaso"
			_girar_ao_acaso.button_pressed = not encaixar_pecas
			_esq_extra.add_child(_girar_ao_acaso)
			var ce := CheckBox.new()
			ce.text = "Encaixar (construção modular)"
			ce.tooltip_text = "Para montar com peças suas: a peça encaixa na grade e encosta certinho na peça vizinha. R gira 90 graus. Pontos de conexão: no Esqueleto da peça (espaço Animação), encaixes com nome começando por \"conexão\"; um ponto da peça nova gruda no ponto mais perto de uma vizinha."
			ce.button_pressed = encaixar_pecas
			ce.toggled.connect(func(on: bool) -> void:
				encaixar_pecas = on
				escolher_ferramenta(F.CARIMBAR))
			_esq_extra.add_child(ce)
			if encaixar_pecas:
				_deslizante(_esq_extra, "Grade", "Tamanho da grade de encaixe, em metros", grade_pecas, 0.1, 4.0, 0.1, func(v: float) -> void: grade_pecas = v)
				_deslizante(_esq_extra, "Giro", "Para que lado a peça fica (R gira 90 graus)", giro_pecas, 0.0, 270.0, 90.0, func(v: float) -> void: giro_pecas = v)
				_deslizante(_esq_extra, "Altura", "Quanto acima do chão (para empilhar e fazer andares)", altura_pecas, -10.0, 30.0, 0.1, func(v: float) -> void: altura_pecas = v)
	_pe.text = "  " + DICAS[f] + "      Botão do meio (ou espaço + arrastar) move a vista · roda aproxima · Q e E giram"
	_mostrar_dir()


func _controle_pincel() -> void:
	_deslizante(_esq_extra, "Tamanho", "Tamanho do pincel, em metros ( [ e ] também mudam)", pincel, 0.5, 20.0, 0.5, func(v: float) -> void: pincel = v)
	if ferramenta == F.TERRENO:
		_deslizante(_esq_extra, "Força", "Quanto muda a cada passada", forca, 0.01, 1.0, 0.01, func(v: float) -> void: forca = v)
	var dob := CowTema.dobravel("Mais")
	_esq_extra.add_child(dob[0])
	var m: VBoxContainer = dob[1]
	var hf := HBoxContainer.new()
	m.add_child(hf)
	for fm: String in ["redondo", "quadrado"]:
		var b := CowTema.botao(fm.capitalize(), "Formato do pincel")
		b.toggle_mode = true
		b.button_pressed = fm == formato
		b.pressed.connect(func() -> void:
			formato = fm
			escolher_ferramenta(ferramenta))
		hf.add_child(b)
	if ferramenta == F.PINTAR:
		_deslizante(m, "Beira suave", "0 = beira dura; mais = a beira mistura com o chão de antes", suave_pintar, 0.0, 1.0, 0.05, func(v: float) -> void: suave_pintar = v)
		var co := CheckBox.new()
		co.text = "Beira ondulada entre chãos"
		co.tooltip_text = "A divisa entre dois chãos (água e grama, terra e areia) fica ondulada e natural. Desligado: a escadinha de quadrados (visual de bloquinho). Vale para o mundo todo."
		co.button_pressed = vista.bordas_organicas
		co.toggled.connect(func(on: bool) -> void:
			projeto.mundos[mundo_id]["bordas_chao"] = "organica" if on else "quadrada"
			vista.bordas_organicas = on
			vista.usar_terreno(_terreno)
			mudou.emit())
		m.add_child(co)
	else:
		_deslizante(m, "Beira suave", "0 = beira dura; 1 = vai sumindo desde o meio", suave, 0.0, 1.0, 0.05, func(v: float) -> void: suave = v)


func _deslizante(pai: Control, nome: String, dica: String, valor: float, de: float, ate: float, passo: float, quando: Callable) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	var r := CowTema.rotulo(nome, 13, CowTema.APAGADO)
	r.custom_minimum_size.x = 70
	h.add_child(r)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.value = valor
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = dica
	s.value_changed.connect(quando)
	h.add_child(s)
	pai.add_child(h)


# --- mouse e teclado no mundo --------------------------------------------------------

func _mouse(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			vista.aproximar(0.85, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			vista.aproximar(1.0 / 0.85, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_MIDDLE:
			_panando = ev.pressed
			return
		if ev.pressed and (ev.button_index == MOUSE_BUTTON_LEFT or (ev.button_index == MOUSE_BUTTON_RIGHT and (ferramenta == F.TERRENO or ferramenta == F.PINCEL or ferramenta == F.ROCHA or ferramenta == F.CAPIM))):
			_botao = ev.button_index
			_arrastando = true
			_comecar(ev.position)
		elif not ev.pressed and _arrastando:
			_arrastando = false
			_terminar()
	elif ev is InputEventMouseMotion:
		if _panando or (Input.is_key_pressed(KEY_SPACE) and ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
			var g := deg_to_rad(vista.giro)
			var lado := Vector3(cos(g), 0, -sin(g))
			var frente := Vector3(-sin(g), 0, -cos(g))
			var k := vista.zoom / maxf(vista.size.y, 1.0)
			vista.alvo -= lado * ev.relative.x * k + frente * (-ev.relative.y) * k / sin(deg_to_rad(clampf(vista.inclinacao, 10.0, 89.9)))
			return
		if _arrastando:
			_continuar(ev.position)
		var p: Variant = vista.chao_em(ev.position)
		_mouse_chao = p
		_sobre.queue_redraw()
		if p != null:
			_pe.text = "  %s      x %.1f · z %.1f · altura %.1f      Q/E giram · roda aproxima · botão do meio move" % [DICAS[ferramenta], p.x, p.z, p.y]


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit:
		return
	match ev.keycode:
		KEY_F:
			# vai até o escolhido (ou o meio do chão)
			if _escolhido >= 0 and _escolhido < _entidades().size():
				var p0: Variant = _entidades()[_escolhido].get("props", {}).get("posicao")
				if p0 is Vector3:
					vista.alvo = Vector3(p0.x, 0, p0.z)
					vista.zoom_alvo = minf(vista.zoom_alvo, 20.0)
			else:
				vista.alvo = Vector3(_terreno.centro().x, 0, _terreno.centro().y)
		KEY_Q:
			vista.giro = fposmod(vista.giro - 90.0, 360.0)
		KEY_E:
			vista.giro = fposmod(vista.giro + 90.0, 360.0)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			escolher_ferramenta(ev.keycode - KEY_1)
		KEY_BRACKETLEFT:
			if ferramenta == F.ROCHA:
				rocha_raio = maxf(rocha_raio - 0.25, 0.5)
				escolher_ferramenta(F.ROCHA)
			else:
				pincel = maxf(pincel - 0.5, 1.0)
		KEY_BRACKETRIGHT:
			if ferramenta == F.ROCHA:
				rocha_raio = minf(rocha_raio + 0.25, 6.0)
				escolher_ferramenta(F.ROCHA)
			else:
				pincel = minf(pincel + 0.5, 10.0)
		KEY_ESCAPE:
			if _colando or _area_a != null:
				_colando = false
				_area_a = null
				_area_b = null
				_sobre.queue_redraw()
				_mostrar_dir()
		KEY_DELETE when ferramenta == F.CAMINHO:
			var cd := _caminho_atual()
			if not cd.is_empty() and _cmh_ponto >= 0 and _cmh_ponto < (cd["pontos"] as Array).size():
				_lembrar()
				(cd["pontos"] as Array).remove_at(_cmh_ponto)
				_cmh_ponto = -1
				mudou.emit()
				_sobre.queue_redraw()
				_mostrar_dir()
		KEY_DELETE:
			if _escolhido >= 0:
				_lembrar()
				_entidades().remove_at(_escolhido)
				_escolhido = -1
				_sincronizar()
				_mostrar_dir()
				mudou.emit()
		KEY_R:
			if ferramenta == F.CARIMBAR and encaixar_pecas:
				giro_pecas = fposmod(giro_pecas + 90.0, 360.0)
				escolher_ferramenta(F.CARIMBAR)
			elif ferramenta == F.CONSTRUIR:
				escada_giro = fposmod(escada_giro + 90.0, 360.0)
				recado.emit("Escada virada para %d graus." % int(escada_giro))
			elif ferramenta == F.CARIMBO:
				carimbo_giro = fposmod(carimbo_giro + 90.0, 360.0)
				_previa_onde = Vector3(INF, 0, INF)
				escolher_ferramenta(F.CARIMBO)
			elif _escolhido >= 0:
				_lembrar()
				var pr: Dictionary = _entidades()[_escolhido]["props"]
				pr["giro"] = fposmod(float(pr.get("giro", 0.0)) + 45.0, 360.0)
				_sincronizar()
				mudou.emit()
		KEY_Z:
			if ev.ctrl_pressed:
				desfazer()
		KEY_Y:
			if ev.ctrl_pressed:
				refazer()
		_:
			return
	get_viewport().set_input_as_handled()


func _comecar(pos: Vector2) -> void:
	_lembrar()
	_semente = randi()
	if ferramenta == F.ROCHA:
		_rocha_antes = {}
		_desfazer.back()["_rocha"] = _rocha_antes
		_rocha_ultimo = Vector3(INF, 0, INF)
		_rocha_aplicar(pos)
		return
	var no_chao: Variant = vista.chao_em(pos)
	if no_chao != null:
		_alvo_nivelar = _terreno.altura_em(no_chao.x, no_chao.z)
	if (ferramenta == F.TERRENO or ferramenta == F.PINTAR or ferramenta == F.CAPIM) and _camada_info("Terreno").get("travada", false):
		recado.emit("A camada Terreno está travada. Destrave em Camadas, à esquerda.")
		_arrastando = false
		return
	if _marcando_nascer and no_chao != null:
		var pn: Vector3 = no_chao
		_cond()["nascer"] = [snappedf(pn.x, 0.1), 0.0, snappedf(pn.z, 0.1)]
		_marcando_nascer = false
		mudou.emit()
		recado.emit("No teste, o jogador nasce em (%.1f, %.1f)." % [pn.x, pn.z])
		_mostrar_dir()
		return
	match ferramenta:
		F.CAMINHO:
			_caminho_clique(pos, no_chao)
			return
		F.CAMERA:
			if no_chao == null or not projeto.cameras.has(camera_escolhida):
				return
			_cam_a = Vector2(no_chao.x, no_chao.z)
			_cam_b = _cam_a
			return
		F.REGIAO:
			if no_chao == null:
				return
			_reg_a = Vector2(no_chao.x, no_chao.z)
			_reg_b = _reg_a
			return
		F.CONSTRUIR:
			if no_chao == null:
				return
			_construir_clique(no_chao)
			return
		F.CARIMBO:
			if no_chao == null:
				return
			_por_carimbo(no_chao)
			return
		F.AREA:
			if no_chao == null:
				return
			if _colando:
				_colar_em(Vector2(no_chao.x, no_chao.z))
				return
			_area_a = Vector2(no_chao.x, no_chao.z)
			_area_b = _area_a
			_sobre.queue_redraw()
		F.ESCOLHER:
			var k: Variant = _entidade_livre(pos)
			if not _ligando.is_empty():
				# o clique termina a ligação: noutra coisa (presa a ela) ou num ponto do chão
				var d := _ligando.duplicate()
				if k != null and int(k) != int(d["a"]):
					d["b"] = int(k)
					var pb: Variant = _entidades()[int(k)].get("props", {}).get("posicao")
					d["ancora"] = [float(pb.x), float(pb.y), float(pb.z)] if pb is Vector3 else [0.0, 0.0, 0.0]
				elif no_chao != null:
					d["b"] = -1
					d["ancora"] = [snappedf(no_chao.x, 0.1), 0.0, snappedf(no_chao.z, 0.1)]
				else:
					return
				_ligacoes_mundo().append(d)
				_ligando = {}
				mudou.emit()
				recado.emit("Ligação feita. Ajuste à direita.")
				_sobre.queue_redraw()
				_mostrar_dir()
				return
			_escolhido = k if k != null else -1
			_sincronizar()
			_mostrar_dir()
		F.APAGAR:
			var k: Variant = _entidade_livre(pos)
			if k != null:
				_entidades().remove_at(k)
				_escolhido = -1
				_sincronizar()
				mudou.emit()
		F.CARIMBAR:
			var toque: Variant = vista.pisavel_em(pos, _entidades())
			if toque == null:
				return
			var p: Vector3 = toque[0]
			if modelo_carimbo == "" or not projeto.modelos.has(modelo_carimbo):
				recado.emit("Escolha no painel da direita o que carimbar.")
				return
			# em cima de uma ponte, um piso, uma ilha ou dentro de uma caverna: fica lá em cima
			var props := {"posicao": Vector3(snappedf(p.x, 0.1), snappedf(float(toque[1]), 0.01), snappedf(p.z, 0.1))}
			if encaixar_pecas:
				props["posicao"] = _posicao_encaixada(modelo_carimbo, Vector3(p.x, altura_pecas, p.z))
				props["giro"] = giro_pecas
			elif _girar_ao_acaso and _girar_ao_acaso.button_pressed:
				props["giro"] = randf() * 360.0
				props["tamanho"] = randf_range(0.9, 1.1)
			var nova := {"modelo": modelo_carimbo, "nome": "", "props": props}
			# posta dentro de uma cópia de carimbo ligado: faz parte dela (vai para o carimbo ao mandar)
			var cid := CowCarimbo.copia_em(projeto.mundos[mundo_id], projeto.carimbos, Vector2(p.x, p.z))
			if cid != "":
				CowCarimbo.juntar(projeto.mundos[mundo_id], nova, cid)
			_entidades().append(nova)
			_sincronizar()
			mudou.emit()
		_:
			_continuar(pos)


func _continuar(pos: Vector2) -> void:
	if ferramenta == F.ROCHA:
		_rocha_aplicar(pos)
		return
	var p: Variant = vista.chao_em(pos)
	if p == null:
		return
	match ferramenta:
		F.CAMINHO:
			_caminho_arraste(p)
		F.CAMERA:
			if _cam_a != null:
				_cam_b = Vector2(p.x, p.z)
		F.REGIAO:
			if _reg_a != null:
				_reg_b = Vector2(p.x, p.z)
		F.CONSTRUIR:
			if _con_a != null:
				_con_b = _encaixar(Vector2(p.x, p.z))
		F.AREA:
			if not _colando and _area_a != null:
				_area_b = Vector2(p.x, p.z)
				_sobre.queue_redraw()
		F.ESCOLHER:
			if _escolhido >= 0 and _escolhido < _entidades().size():
				var pr: Dictionary = _entidades()[_escolhido]["props"]
				var y: float = pr.get("posicao", Vector3.ZERO).y
				pr["posicao"] = Vector3(snappedf(p.x, 0.1), y, snappedf(p.z, 0.1))
				_sincronizar()
		F.PINTAR:
			_terreno.pintar_pincel(p, pincel, tipo_chao, formato, suave_pintar, _semente, liquido_id if projeto.liquidos.has(liquido_id) else "")
			_malha_suja = true
		F.BIOMA:
			if projeto.biomas.has(bioma_id):
				CowBioma.pintar(projeto, _terreno, p, pincel, bioma_id)
				_malha_suja = true
		F.CAPIM:
			var mc := capim_modo
			if _botao == MOUSE_BUTTON_RIGHT:
				mc = {"crescer": "encurtar", "encurtar": "crescer", "cortar": "normal", "altura": "normal", "normal": "cortar"}.get(mc, mc)
			_terreno.mudar_capim(p, pincel, mc, capim_altura if mc == "altura" else 0.06, formato)
		F.PINCEL:
			_passar_pincel(p)
		F.TERRENO:
			var md := modo_esculpir
			if Input.is_key_pressed(KEY_SHIFT):
				md = "alisar"
			elif _botao == MOUSE_BUTTON_RIGHT:
				md = {"subir": "descer", "descer": "subir"}.get(md, md)
			_terreno.esculpir(md, p, pincel, forca, formato, suave, _alvo_nivelar, _semente)
			_malha_suja = true


## A luz e o ar de um bioma: cor da luz, névoa, efeito no ar; e ver aqui no editor.
func _luz_e_ar_bioma(b: Dictionary) -> void:
	_dir.add_child(CowTema.secao("Luz e ar"))
	var ver := func() -> void:
		if ver_ar_bioma:
			_ar_previa()
	ver.call()
	var hl := HBoxContainer.new()
	hl.add_child(CowTema.rotulo("Cor da luz", 13, CowTema.APAGADO))
	var cl := ColorPickerButton.new()
	cl.color = Color.from_string(str(b.get("luz", "#ffffff")), Color.WHITE)
	cl.custom_minimum_size = Vector2(60, 28)
	cl.color_changed.connect(func(c: Color) -> void:
		b["luz"] = "#" + c.to_html(false)
		ver.call()
		mudou.emit())
	hl.add_child(cl)
	hl.add_child(CowTema.rotulo("da névoa", 13, CowTema.APAGADO))
	var cn := ColorPickerButton.new()
	cn.color = Color.from_string(str(b.get("nevoa_cor", "#b8c4cc")), Color.GRAY)
	cn.custom_minimum_size = Vector2(60, 28)
	cn.color_changed.connect(func(c: Color) -> void:
		b["nevoa_cor"] = "#" + c.to_html(false)
		ver.call()
		mudou.emit())
	hl.add_child(cn)
	_dir.add_child(hl)
	_deslizante(_dir, "Força da luz", "Quanto a cor da luz tinge tudo (0 = nada)", float(b.get("luz_forca", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
		b["luz_forca"] = v
		ver.call()
		mudou.emit())
	_deslizante(_dir, "Névoa", "0 = ar limpo, 1 = névoa fechada", float(b.get("nevoa", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
		b["nevoa"] = v
		ver.call()
		mudou.emit())
	_deslizante(_dir, "Vento", "0 = calmo, 1 = forte, 1.5 = vendaval (balança o capim, as folhas e os panos)", float(b.get("vento", 0.3)), 0.0, 1.5, 0.05, func(v: float) -> void:
		b["vento"] = v
		ver.call()
		mudou.emit())
	_sliders_cor_cena(b, ver)
	var he := HBoxContainer.new()
	he.add_child(CowTema.rotulo("Efeito no ar", 13, CowTema.APAGADO))
	var nomes_ef: Array = [""] + projeto.efeitos.keys().map(func(k: String) -> String: return str(projeto.efeitos[k].get("nome", k)))
	var oe := OptionButton.new()
	for n: String in nomes_ef:
		oe.add_item(n if n != "" else "(nenhum)")
	oe.select(maxi(nomes_ef.find(str(b.get("efeito_ar", ""))), 0))
	oe.tooltip_text = "Um efeito do espaço Efeitos que fica no ar em volta da câmera (folhas, neve, poeira, vaga-lumes)"
	oe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oe.item_selected.connect(func(j: int) -> void:
		b["efeito_ar"] = nomes_ef[j]
		ver.call()
		mudou.emit())
	he.add_child(oe)
	_dir.add_child(he)
	var cv := CheckBox.new()
	cv.text = "Ver aqui a luz e o ar deste bioma"
	cv.tooltip_text = "Só no editor. No jogo, a luz e o ar trocam devagar quando quem a câmera segue muda de bioma (e as regras podem mudar com \"Luz e ar\")."
	cv.button_pressed = ver_ar_bioma
	cv.toggled.connect(func(on: bool) -> void:
		ver_ar_bioma = on
		_ar_previa())
	_dir.add_child(cv)
	_lista_climas(b, "climas", "Climas aqui", "Quais climas acontecem neste bioma e com que chance (\"limpo\" = sem nenhum). Com a lista vazia vale a do Mundo.")


## A lista de modelos para carimbar: favoritos, depois os usados há pouco, depois o resto (filtrada pela busca).
func _lista_carimbar(lista: VBoxContainer) -> void:
	for c in lista.get_children():
		c.queue_free()
	var filtro := Catalogo.simples(_busca_carimbar)
	var ids: Array = projeto.modelos.keys().filter(func(k: String) -> bool:
		return k != CowProjeto.MUNDO and (filtro == "" or Catalogo.simples(str(projeto.modelos[k]["nome"])).contains(filtro)))
	var grupos: Array = [["Favoritos", ids.filter(func(k: String) -> bool: return projeto.favoritos.has(k))],
		["Usados há pouco", _recentes_carimbar.filter(func(k: String) -> bool: return ids.has(k) and not projeto.favoritos.has(k))]]
	var ja := {}
	for g: Array in grupos:
		for k2: String in g[1]:
			ja[k2] = true
	grupos.append(["Todos" if ja.is_empty() else "Os outros", ids.filter(func(k: String) -> bool: return not ja.has(k))])
	for g2: Array in grupos:
		if (g2[1] as Array).is_empty():
			continue
		lista.add_child(CowTema.rotulo(g2[0], 13, CowTema.AMBAR))
		for k3: String in g2[1]:
			var m: Dictionary = projeto.modelos[k3]
			var tem: bool = str(vista._herdado(k3, "aparencia")) != ""
			var h := HBoxContainer.new()
			var b := CowTema.botao(("● " if k3 == modelo_carimbo else "") + m["nome"] + ("" if tem else "   (sem aparência)"), "Carimbar " + m["nome"])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if not tem:
				b.add_theme_color_override("font_color", CowTema.APAGADO)
			b.pressed.connect(func() -> void:
				modelo_carimbo = k3
				_recentes_carimbar.erase(k3)
				_recentes_carimbar.push_front(k3)
				if _recentes_carimbar.size() > 6:
					_recentes_carimbar.resize(6)
				_mostrar_dir())
			h.add_child(b)
			var fav := projeto.favoritos.has(k3)
			var bs := CowTema.botao("★" if fav else "☆", "Tirar dos favoritos" if fav else "Marcar como favorito")
			bs.pressed.connect(func() -> void:
				if projeto.favoritos.has(k3):
					projeto.favoritos.erase(k3)
				else:
					projeto.favoritos.append(k3)
				mudou.emit()
				_lista_carimbar(lista))
			h.add_child(bs)
			lista.add_child(h)


## Os líquidos: qual pintar (com "Água") e o editor deles (cor, ondas, correnteza, reflexo, brilho, espuma).
func _painel_liquidos() -> void:
	_dir.add_child(CowTema.titulo("Água e líquidos"))
	_dir.add_child(CowTema.explica("A água que você pinta pode ser um líquido seu: rio com correnteza, pântano, lava, mar agitado. Cada líquido com uma cor sua. As regras leem com \"Líquido em\" e \"Valor do líquido\" (o dano da lava) e pintam com \"Pintar líquido\"."))
	var hl := HFlowContainer.new()
	var bc := CowTema.botao(("● " if liquido_id == "" else "") + "Água comum", "")
	bc.pressed.connect(func() -> void:
		liquido_id = ""
		_mostrar_dir())
	hl.add_child(bc)
	for k: String in projeto.liquidos:
		var l: Dictionary = projeto.liquidos[k]
		var t: Dictionary = Catalogo.tinta(int(l.get("tinta", 25)))
		var cor: Color = t.get("cor", Color.GRAY)
		var b := CowTema.botao(("● " if k == liquido_id else "") + str(l.get("nome", k)), "Pintar com este líquido", cor)
		if cor.get_luminance() < 0.45:
			b.add_theme_color_override("font_color", Color.WHITE)
		b.pressed.connect(func() -> void:
			liquido_id = k
			_mostrar_dir())
		hl.add_child(b)
	_dir.add_child(hl)
	var bn := CowTema.botao("+ Líquido", "")
	bn.pressed.connect(func() -> void:
		var id := CowProjeto.id_de("Liquido", projeto.liquidos)
		var novo := CowLiquido.novo(id, "Líquido %d" % (projeto.liquidos.size() + 1))
		var usadas := projeto.liquidos.values().map(func(x: Dictionary) -> int: return int(x.get("tinta", -1)))
		for tt: int in [24, 23, 17, 26, 27, 21, 15, 7]:
			if not usadas.has(tt) and tt != CowLiquido.TINTA_AGUA:
				novo["tinta"] = tt
				break
		projeto.liquidos[id] = novo
		liquido_id = id
		mudou.emit()
		_mostrar_dir())
	_dir.add_child(bn)
	if projeto.liquidos.is_empty():
		_botao_dir("Começar com 4 líquidos de exemplo", "Rio (com correnteza), Pântano, Lava (brilha; propriedade dano) e Mar agitado. Você muda tudo depois.", func() -> void:
			for l2: Dictionary in CowLiquido.exemplos():
				projeto.liquidos[l2["id"]] = l2
			liquido_id = "rio"
			mudou.emit()
			_mostrar_dir())
	if not projeto.liquidos.has(liquido_id):
		return
	var l3: Dictionary = projeto.liquidos[liquido_id]
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowPainelModelo._campo_texto(str(l3.get("nome", "")), func(t2: String) -> void:
		if t2.strip_edges() != "":
			l3["nome"] = t2.strip_edges()
			mudou.emit(), 200, "O nome do líquido (as regras usam: \"Líquido em\", \"Pintar líquido\")"))
	var hc := HBoxContainer.new()
	hc.add_child(CowTema.rotulo("Cor", 13, CowTema.APAGADO))
	var oc := OptionButton.new()
	var tintas: Array = Catalogo.indices_tintas()
	for ti: int in tintas:
		oc.add_item(str(Catalogo.tinta(ti).get("nome", ti)))
	oc.select(maxi(tintas.find(int(l3.get("tinta", 24))), 0))
	oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oc.tooltip_text = "Uma cor do projeto. Cada líquido com uma cor sua (o Azul é o da água comum)."
	oc.item_selected.connect(func(j: int) -> void:
		l3["tinta"] = tintas[j]
		mudou.emit()
		_mostrar_dir())
	hc.add_child(oc)
	_dir.add_child(hc)
	var repetida := projeto.liquidos.values().any(func(x: Dictionary) -> bool: return x != l3 and int(x.get("tinta", -1)) == int(l3.get("tinta", -2))) or int(l3.get("tinta", -1)) == CowLiquido.TINTA_AGUA
	if repetida:
		_dir.add_child(CowTema.rotulo("Outro líquido (ou a água comum) já usa esta cor: os dois ficam iguais.", 12, CowTema.VERMELHO))
	_deslizante(_dir, "Ondas", "0 = parada, 1 = normal, 2 = agitada", float(l3.get("ondas", 1.0)), 0.0, 2.0, 0.05, func(v: float) -> void:
		l3["ondas"] = v
		mudou.emit())
	_deslizante(_dir, "Rapidez", "Quão rápido as ondas mexem", float(l3.get("rapidez", 1.0)), 0.0, 3.0, 0.05, func(v: float) -> void:
		l3["rapidez"] = v
		mudou.emit())
	var corr: Array = l3.get("correnteza", [0.0, 0.0])
	l3["correnteza"] = corr
	_deslizante(_dir, "Correnteza x", "Para onde a água corre (metros por segundo), de oeste para leste", float(corr[0]), -4.0, 4.0, 0.1, func(v: float) -> void:
		corr[0] = v
		mudou.emit())
	_deslizante(_dir, "Correnteza z", "De norte para sul", float(corr[1]), -4.0, 4.0, 0.1, func(v: float) -> void:
		corr[1] = v
		mudou.emit())
	_deslizante(_dir, "Reflexo", "0 = não reflete (lava, lama), 1 = espelho", float(l3.get("reflexo", 1.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
		l3["reflexo"] = v
		mudou.emit())
	_deslizante(_dir, "Brilho", "Brilha sozinho e ilumina em volta (lava)", float(l3.get("brilho", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
		l3["brilho"] = v
		mudou.emit())
	_deslizante(_dir, "Fundo", "Quanto o meio escurece e a beira clareia (raso × fundo). 0 = tudo igual", float(l3.get("fundo", 0.6)), 0.0, 1.0, 0.05, func(v: float) -> void:
		l3["fundo"] = v
		mudou.emit())
	var ce := CheckBox.new()
	ce.text = "Espuma na beira"
	ce.button_pressed = bool(l3.get("espuma", true))
	ce.toggled.connect(func(on: bool) -> void:
		l3["espuma"] = on
		mudou.emit())
	_dir.add_child(ce)
	_dir.add_child(CowTema.secao("Propriedades suas"))
	var props: Dictionary = l3.get("propriedades", {})
	l3["propriedades"] = props
	for pk: String in props.keys():
		var hp := HBoxContainer.new()
		hp.add_child(CowTema.rotulo(pk, 13))
		var sp := SpinBox.new()
		sp.min_value = -100000.0
		sp.max_value = 100000.0
		sp.step = 0.1
		sp.value = float(props[pk]) if props[pk] is float else 0.0
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.value_changed.connect(func(x: float) -> void:
			props[pk] = x
			mudou.emit())
		hp.add_child(sp)
		var bx := CowTema.botao("×", "")
		bx.pressed.connect(func() -> void:
			props.erase(pk)
			mudou.emit()
			_mostrar_dir())
		hp.add_child(bx)
		_dir.add_child(hp)
	var hnp := HBoxContainer.new()
	var ln := LineEdit.new()
	ln.placeholder_text = "nome da propriedade (dano, frio, cura...)"
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hnp.add_child(ln)
	var bnp := CowTema.botao("+", "As regras leem com \"Valor do líquido\"")
	bnp.pressed.connect(func() -> void:
		if ln.text.strip_edges() != "":
			props[ln.text.strip_edges()] = 0.0
			mudou.emit()
			_mostrar_dir())
	hnp.add_child(bnp)
	_dir.add_child(hnp)
	_botao_dir("Apagar este líquido", "A água pintada com ele volta a ser água comum", func() -> void:
		projeto.liquidos.erase(liquido_id)
		liquido_id = ""
		mudou.emit()
		_mostrar_dir())


## A luz e o ar que aparecem na vista do editor: o bioma escolhido (se "Ver aqui") e o clima da prévia.
func _ar_previa() -> void:
	if vista == null or projeto == null:
		return
	var lugar: Dictionary = projeto.biomas.get(bioma_id, {}) if ver_ar_bioma else {}
	var cl: Dictionary = projeto.climas.get(clima_previa, {})
	vista.ar = CowBioma.ar_normal(CowClima.juntar(lugar, cl)) if (ver_ar_bioma or not cl.is_empty()) else {}


## Uma lista de climas com chance (de um bioma ou do Mundo): [{"clima", "chance"}] em dono[chave].
func _lista_climas(dono: Dictionary, chave: String, titulo: String, dica: String) -> void:
	_dir.add_child(CowTema.rotulo(titulo, 13, CowTema.AMBAR))
	var lista: Array = dono.get(chave, [])
	dono[chave] = lista
	if projeto.climas.is_empty():
		_dir.add_child(CowTema.explica("Ainda não há climas (chuva, neve, neblina): crie em \"Climas do projeto\", mais abaixo."))
		return
	var nomes: Array = [""] + projeto.climas.keys().map(func(k: String) -> String: return str(projeto.climas[k].get("nome", k)))
	for i in lista.size():
		var c: Dictionary = lista[i]
		var h := HBoxContainer.new()
		var oc := OptionButton.new()
		for n: String in nomes:
			oc.add_item(n if n != "" else "(limpo)")
		oc.select(maxi(nomes.find(str(c.get("clima", ""))), 0))
		oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oc.item_selected.connect(func(j: int) -> void:
			c["clima"] = nomes[j]
			mudou.emit())
		h.add_child(oc)
		var sp := SpinBox.new()
		sp.min_value = 0.0
		sp.max_value = 100.0
		sp.step = 0.5
		sp.value = float(c.get("chance", 1.0))
		sp.tooltip_text = "A chance, contra as outras da lista (2 sai duas vezes mais que 1)"
		sp.value_changed.connect(func(x: float) -> void:
			c["chance"] = x
			mudou.emit())
		h.add_child(sp)
		var le := CowPainelModelo._campo_texto(str(c.get("estacoes", "")), func(t: String) -> void:
			c["estacoes"] = t.strip_edges()
			mudou.emit(), 70, "Só nestas estações (\"Inverno\", ou \"Outono, Inverno\"); vazio = em todas. As estações ficam em Lógica › Mundo (o jogo todo) › Tempo do jogo.")
		le.placeholder_text = "todas"
		h.add_child(le)
		var bx := CowTema.botao("×", "")
		bx.pressed.connect(func() -> void:
			lista.remove_at(i)
			mudou.emit()
			_mostrar_dir())
		h.add_child(bx)
		_dir.add_child(h)
	_botao_dir("+ Clima " + ("aqui" if chave == "climas" and dono.has("relevo") else "no Mundo"), dica, func() -> void:
		if lista.is_empty():
			lista.append({"clima": "", "chance": 3.0})
		lista.append({"clima": nomes[1], "chance": 1.0})
		mudou.emit()
		_mostrar_dir())


## Os climas do projeto: luz e ar, efeito, som e quanto duram. E os do Mundo (lugares sem bioma).
func _painel_climas_projeto() -> void:
	var dob := CowTema.dobravel("Climas do projeto (chuva, neve, neblina…)", not projeto.climas.is_empty())
	_dir.add_child(dob[0])
	var antes := _dir
	_dir = dob[1]
	if projeto.climas.is_empty():
		_dir.add_child(CowTema.explica("Um clima é luz e ar (cor da luz, névoa, efeito no ar), um som de fundo e quanto tempo dura. Cada bioma diz quais acontecem nele. No jogo o clima muda sozinho; as regras usam \"Mudar clima\", \"Clima agora\" e \"Ao mudar o clima\"."))
		_botao_dir("Começar com 4 climas de exemplo", "Chuva, Neve caindo, Neblina e Tempestade (e o efeito Chuva, se o projeto não tem). Você muda tudo depois.", func() -> void:
			for c: Dictionary in CowClima.exemplos():
				var ef := str(c.get("efeito_ar", ""))
				if ef != "" and projeto.resolver_efeito(ef).is_empty():
					var fid := CowProjeto.id_de(ef, projeto.efeitos)
					projeto.efeitos[fid] = CowEfeito.novo(fid, ef, ef)
				projeto.climas[c["id"]] = c
			mudou.emit()
			_mostrar_dir())
	var nomes_ef: Array = [""] + projeto.efeitos.keys().map(func(k: String) -> String: return str(projeto.efeitos[k].get("nome", k)))
	var nomes_som: Array = [""] + projeto.sons.keys().map(func(k: String) -> String: return str(projeto.sons[k].get("nome", k)))
	for k: String in projeto.climas.keys():
		var c: Dictionary = projeto.climas[k]
		_dir.add_child(HSeparator.new())
		var hn := HBoxContainer.new()
		var tn := LineEdit.new()
		tn.text = str(c.get("nome", k))
		tn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tn.text_submitted.connect(func(t: String) -> void:
			if t.strip_edges() != "":
				c["nome"] = t.strip_edges()
				mudou.emit())
		tn.focus_exited.connect(func() -> void:
			if tn.text.strip_edges() != "":
				c["nome"] = tn.text.strip_edges()
				mudou.emit())
		hn.add_child(tn)
		var bp := CowTema.botao("Ver", "Mostra este clima na vista do editor")
		bp.pressed.connect(func() -> void:
			clima_previa = "" if clima_previa == k else k
			_ar_previa())
		hn.add_child(bp)
		var bx := CowTema.botao("×", "Apagar este clima")
		bx.pressed.connect(func() -> void:
			projeto.climas.erase(k)
			if clima_previa == k:
				clima_previa = ""
				_ar_previa()
			mudou.emit()
			_mostrar_dir())
		hn.add_child(bx)
		_dir.add_child(hn)
		var hl := HBoxContainer.new()
		hl.add_child(CowTema.rotulo("Luz", 13, CowTema.APAGADO))
		for par: Array in [["luz", "#ffffff"], ["nevoa_cor", "#b8c4cc"]]:
			var cp := ColorPickerButton.new()
			cp.color = Color.from_string(str(c.get(par[0], par[1])), Color.WHITE)
			cp.custom_minimum_size = Vector2(50, 26)
			cp.tooltip_text = "A cor da luz" if par[0] == "luz" else "A cor da névoa"
			cp.color_changed.connect(func(cc: Color) -> void:
				c[par[0]] = "#" + cc.to_html(false)
				_ar_previa()
				mudou.emit())
			hl.add_child(cp)
			if par[0] == "luz":
				hl.add_child(CowTema.rotulo("névoa", 13, CowTema.APAGADO))
		_dir.add_child(hl)
		_deslizante(_dir, "Força da luz", "Quanto a cor da luz tinge tudo", float(c.get("luz_forca", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
			c["luz_forca"] = v
			_ar_previa()
			mudou.emit())
		_deslizante(_dir, "Névoa", "0 = ar limpo, 1 = névoa fechada", float(c.get("nevoa", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
			c["nevoa"] = v
			_ar_previa()
			mudou.emit())
		_deslizante(_dir, "Vento", "0 = calmo, 1 = forte, 1.5 = vendaval. Vale se for mais forte que o do lugar", float(c.get("vento", 0.3)), 0.0, 1.5, 0.05, func(v: float) -> void:
			c["vento"] = v
			_ar_previa()
			mudou.emit())
		_deslizante(_dir, "Molhado", "0 = seco; 1 = chuva forte: o chão escurece e a água ganha os anéis das gotas (o efeito no ar é que mostra as gotas caindo)", float(c.get("chuva", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
			c["chuva"] = v
			_ar_previa()
			mudou.emit())
		_sliders_cor_cena(c, _ar_previa)
		var he := HBoxContainer.new()
		var oe := OptionButton.new()
		for n: String in nomes_ef:
			oe.add_item("Efeito: " + (n if n != "" else "(nenhum)"))
		oe.select(maxi(nomes_ef.find(str(c.get("efeito_ar", ""))), 0))
		oe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oe.tooltip_text = "O efeito no ar em volta da câmera (gotas, flocos)"
		oe.item_selected.connect(func(j: int) -> void:
			c["efeito_ar"] = nomes_ef[j]
			_ar_previa()
			mudou.emit())
		he.add_child(oe)
		var os := OptionButton.new()
		for n2: String in nomes_som:
			os.add_item("Som: " + (n2 if n2 != "" else "(nenhum)"))
		os.select(maxi(nomes_som.find(str(c.get("som", ""))), 0))
		os.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		os.tooltip_text = "Toca repetindo enquanto o clima durar (por cima do som do bioma)"
		os.item_selected.connect(func(j: int) -> void:
			c["som"] = nomes_som[j]
			mudou.emit())
		he.add_child(os)
		_dir.add_child(he)
		var hh := HBoxContainer.new()
		hh.add_child(CowTema.rotulo("Dura (horas do jogo)", 13, CowTema.APAGADO))
		for par2: Array in [["horas_min", 1.0], ["horas_max", 4.0]]:
			var sp := SpinBox.new()
			sp.min_value = 0.0
			sp.max_value = 240.0
			sp.step = 0.25
			sp.value = float(c.get(par2[0], par2[1]))
			sp.tooltip_text = "No mínimo" if par2[0] == "horas_min" else "No máximo"
			sp.value_changed.connect(func(x: float) -> void:
				c[par2[0]] = maxf(x, 0.1)
				mudou.emit())
			hh.add_child(sp)
		_dir.add_child(hh)
	if not projeto.climas.is_empty():
		_botao_dir("+ Clima", "", func() -> void:
			var id := CowProjeto.id_de("Clima", projeto.climas)
			projeto.climas[id] = CowClima.novo(id, "Clima %d" % (projeto.climas.size() + 1))
			mudou.emit()
			_mostrar_dir())
		_dir.add_child(HSeparator.new())
		_lista_climas(projeto.mundos[mundo_id], "climas", "No Mundo (lugares sem bioma)", "Os climas dos lugares sem bioma (ou de biomas sem lista)")
	_dir = antes


## O que bloqueia, por cima da vista: água, chão íngreme (por casa, em volta do meio da tela) e coisas sólidas.
func _desenhar_bloqueios() -> void:
	var c := vista.alvo
	var raio := minf(vista.zoom * 1.2, 90.0)
	var passo := maxf(_terreno.cel, raio / 45.0)
	var x := c.x - raio
	while x <= c.x + raio:
		var z := c.z - raio
		while z <= c.z + raio:
			if _terreno.dentro(x, z):
				var cor := Color(0, 0, 0, 0)
				if _terreno.tipo_em(x, z) == CowTerreno.AGUA:
					cor = Color(CowTema.AZUL, 0.45)
				elif _terreno.inclinacao_em(x, z) > 1.0:
					cor = Color(1.0, 0.55, 0.1, 0.45)
				if cor.a > 0.0:
					var pt := vista.posicao_na_tela(Vector3(x, _terreno.altura_em(x, z) + 0.05, z))
					_sobre.draw_circle(pt, maxf(2.0, passo / maxf(vista.zoom, 0.01) * vista.size.y * 0.35), cor)
			z += passo
		x += passo
	for e: Dictionary in _entidades():
		var pr: Dictionary = e.get("props", {})
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		var solido: Variant = pr.get("solido")
		if solido == null:
			for d: Dictionary in projeto.propriedades_de(mid):
				if d["nome"] == "solido":
					solido = d.get("inicial")
		var p: Variant = pr.get("posicao")
		if not (solido is bool and solido) or not (p is Vector3) or Vector2(p.x - c.x, p.z - c.z).length() > raio:
			continue
		var forma := str(projeto.modelos.get(mid, {}).get("aparencia", ""))
		var pts := PackedVector2Array()
		if forma == "@parede" or forma == "@porta":
			var gi := deg_to_rad(float(pr.get("giro", 0.0)))
			var meia := float(pr.get("comprimento", pr.get("largura", 2.0))) * 0.5
			var ax := Vector3(cos(gi), 0, -sin(gi)) * meia
			var h := _terreno.altura_em(p.x, p.z) + 0.1
			_sobre.draw_line(vista.posicao_na_tela(Vector3(p.x, h, p.z) - ax), vista.posicao_na_tela(Vector3(p.x, h, p.z) + ax), Color(CowTema.VERMELHO, 0.85), 3.0)
			continue
		var r := float(pr.get("raio_solido", 0.5))
		for k in 17:
			var a := k / 16.0 * TAU
			pts.append(vista.posicao_na_tela(Vector3(p.x + cos(a) * r, _terreno.altura_em(p.x, p.z) + 0.1, p.z + sin(a) * r)))
		_sobre.draw_polyline(pts, Color(CowTema.VERMELHO, 0.85), 2.0)


## A entidade sob o mouse, se a camada dela não está travada.
func _entidade_livre(pos: Vector2) -> Variant:
	var k: Variant = vista.entidade_em(pos)
	if k == null or k >= _entidades().size():
		return null
	if _camada_info(camada_de(_entidades()[k])).get("travada", false):
		recado.emit("Essa coisa está numa camada travada (%s)." % camada_de(_entidades()[k]))
		return null
	return k


func _terminar() -> void:
	if ferramenta == F.ROCHA and _rocha_antes != null:
		CowRocha.salvar(projeto)
		_rocha_antes = null
		_rocha_suja = false
	if ferramenta == F.CONSTRUIR and _con_a != null:
		_construir_arraste()
	if ferramenta == F.REGIAO and _reg_a != null:
		_regiao_arraste()
	if ferramenta == F.CAMERA and _cam_a != null:
		_camera_arraste()
	if ferramenta == F.CAMINHO and _cmh_arrastando >= 0:
		_cmh_arrastando = -1
		mudou.emit()
	if _malha_suja:
		vista.usar_terreno(_terreno)
		_malha_suja = false
	projeto.mundos[mundo_id]["terreno"] = _terreno.para_json()
	_sincronizar()
	_mostrar_dir()
	mudou.emit()


func _process(delta: float) -> void:
	_acompanhar_geracao()
	if not is_visible_in_tree():
		return
	if not _cam_teste.is_empty():
		_passo_teste_camera()
	if _cmh_previa >= 0.0:
		var cp := _caminho_atual()
		var L := CowCaminho.comprimento(cp) if not cp.is_empty() else 0.0
		_cmh_previa = fposmod(_cmh_previa + delta * _cmh_vel, maxf(L, 0.01)) if L > 0.0 else -1.0
		_sobre.queue_redraw()
	_sobre.queue_redraw()
	_rocha_t += delta
	if _rocha_suja and _rocha_t > 0.1:
		_rocha_suja = false
		_rocha_t = 0.0
		_sincronizar()
	if ferramenta == F.ROCHA and not _arrastando:
		_rocha_mira = _rocha_onde(get_viewport().get_mouse_position() - vista.get_global_rect().position) if vista.get_global_rect().has_point(get_viewport().get_mouse_position()) else null
	if _caixa_lista and _caixa_lista.is_visible_in_tree() and (_entidades().size() != _lista_marca or _escolhido != _lista_escolhido):
		_montar_lista()
	_t_malha -= delta
	if _malha_suja and _t_malha <= 0.0:
		_t_malha = 0.08
		vista.usar_terreno(_terreno)
		_sincronizar()
		_malha_suja = false
	# andar a vista com as setas
	var mv := Vector2(float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP)))
	if mv.length() > 0.0:
		var g := deg_to_rad(vista.giro)
		vista.alvo += (Vector3(cos(g), 0, -sin(g)) * mv.x - Vector3(-sin(g), 0, -cos(g)) * mv.y) * vista.zoom * delta * 0.6


# --- desfazer ----------------------------------------------------------------------

func _lembrar() -> void:
	var w: Dictionary = projeto.mundos[mundo_id]
	w["terreno"] = _terreno.para_json()
	_desfazer.append(CowTipos.para_json(w).duplicate(true))
	if _desfazer.size() > 60:
		_desfazer.pop_front()
	_refazer.clear()


func desfazer() -> void:
	if _desfazer.is_empty():
		recado.emit("Nada para desfazer.")
		return
	var d: Dictionary = _desfazer.pop_back()
	_refazer.append(_agora_com_rocha(d))
	_restaurar(d)


func refazer() -> void:
	if _refazer.is_empty():
		return
	var d: Dictionary = _refazer.pop_back()
	_desfazer.append(_agora_com_rocha(d))
	_restaurar(d)


## O mundo de agora para desfazer ou refazer; se "d" mexe em pedaços de rocha, leva como eles estão agora.
func _agora_com_rocha(d: Dictionary) -> Dictionary:
	var atual: Dictionary = CowTipos.para_json(projeto.mundos[mundo_id]).duplicate(true)
	if d.get("_rocha") is Dictionary:
		var r := {}
		for peca: String in d["_rocha"]:
			var m := CowRocha.modelo(projeto, peca) if not CowRocha.entidade(projeto.mundos[mundo_id], peca).is_empty() else null
			r[peca] = CowRocha.lista(m) if m else ""
		atual["_rocha"] = r
	return atual


func _restaurar(d: Dictionary) -> void:
	if d.get("_rocha") is Dictionary:
		var rocha: Dictionary = d["_rocha"]
		d = d.duplicate()
		d.erase("_rocha")
		projeto.mundos[mundo_id] = CowTipos.de_json(d)
		for peca: String in rocha:
			CowRocha.restaurar(projeto, peca, rocha[peca])
		CowRocha.salvar(projeto)
	projeto.mundos[mundo_id] = CowTipos.de_json(d)
	_terreno = CowTerreno.de_json(projeto.mundos[mundo_id]["terreno"])
	vista.usar_terreno(_terreno)
	_escolhido = -1
	_sincronizar()
	_mostrar_dir()
	mudou.emit()


# --- painel da direita -------------------------------------------------------------

func _mostrar_dir() -> void:
	if _dir == null or projeto == null:
		return
	for c in _dir.get_children():
		_dir.remove_child(c)
		c.queue_free()
	var w: Dictionary = projeto.mundos[mundo_id]
	if _cond_teste:
		_painel_condicoes()
		return
	if ferramenta == F.AREA:
		_painel_area()
		return
	if ferramenta == F.PINCEL:
		_painel_pincel()
		return
	if ferramenta == F.CONSTRUIR:
		_painel_construir_dir()
		return
	if ferramenta == F.REGIAO:
		_painel_regiao()
		return
	if ferramenta == F.CAMERA:
		_painel_camera()
		return
	if ferramenta == F.CAMINHO:
		_painel_caminho()
		return
	if ferramenta == F.GERAR:
		_painel_gerar()
		return
	if ferramenta == F.BIOMA:
		_painel_biomas()
		return
	if ferramenta == F.PINTAR and tipo_chao == CowTerreno.AGUA:
		_painel_liquidos()
		return
	if ferramenta == F.PINTAR:
		_painel_regras_chao()
		return
	if ferramenta == F.CARIMBO:
		_painel_carimbo()
		return
	if ferramenta == F.ROCHA:
		_painel_rocha_dir()
		return
	if ferramenta == F.CARIMBAR:
		_dir.add_child(CowTema.titulo("O que carimbar"))
		_dir.add_child(CowTema.explica("Os modelos do projeto. A aparência é a peça de cubinhos escolhida no modelo (espaço Lógica, clique no modelo). ☆ marca como favorito (fica em cima)."))
		var busca := LineEdit.new()
		busca.placeholder_text = "Procurar…"
		busca.text = _busca_carimbar
		busca.clear_button_enabled = true
		_dir.add_child(busca)
		var lista := VBoxContainer.new()
		_dir.add_child(lista)
		busca.text_changed.connect(func(t: String) -> void:
			_busca_carimbar = t
			_lista_carimbar(lista))
		_lista_carimbar(lista)
		return
	if _escolhido >= 0 and _escolhido < _entidades().size():
		var e: Dictionary = _entidades()[_escolhido]
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		_dir.add_child(CowTema.titulo("Escolhido"))
		_dir.add_child(CowTema.rotulo(projeto.modelos[mid]["nome"] if projeto.modelos.has(mid) else str(e.get("modelo")), 19))
		_botoes_teste({"tipo": "coisa", "def": _escolhido, "margem": 8.0}, "▶ Testar só isto (e o que está a 8 m)", "Joga só com esta coisa e o que está perto dela (a margem muda em Condições do teste)")
		_painel_copia_carimbo(e)
		_painel_ligacoes(_escolhido)
		_dir.add_child(CowTema.rotulo("Nome (opcional)", 13, CowTema.APAGADO))
		_dir.add_child(CowPainelModelo._campo_texto(str(e.get("nome", "")), func(t: String) -> void:
			e["nome"] = t
			mudou.emit(), 200))
		var pr: Dictionary = e["props"]
		var pos: Vector3 = pr.get("posicao", Vector3.ZERO)
		_dir.add_child(CowTema.explica("Em x %.1f, z %.1f. Arraste para mudar; R gira; Delete apaga." % [pos.x, pos.z]))
		_deslizante(_dir, "Giro", "Para que lado está virada (graus)", float(pr.get("giro", 0.0)), 0.0, 360.0, 1.0, func(v: float) -> void:
			pr["giro"] = v
			_sincronizar()
			mudou.emit())
		_deslizante(_dir, "Tamanho", "1 = o tamanho da peça", float(pr.get("tamanho", 1.0)), 0.1, 5.0, 0.05, func(v: float) -> void:
			pr["tamanho"] = v
			_sincronizar()
			mudou.emit())
		_deslizante(_dir, "Altura", "Quanto acima (ou abaixo) do chão", pos.y, -10.0, 30.0, 0.1, func(v: float) -> void:
			var p0: Vector3 = pr.get("posicao", Vector3.ZERO)
			pr["posicao"] = Vector3(p0.x, v, p0.z)
			_sincronizar()
			mudou.emit())
		var hc := HBoxContainer.new()
		hc.add_child(CowTema.rotulo("Camada", 13, CowTema.APAGADO))
		var oc := OptionButton.new()
		oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nomes_c := _camadas().keys()
		for c: String in nomes_c:
			oc.add_item(c)
		oc.select(maxi(nomes_c.find(camada_de(e)), 0))
		oc.item_selected.connect(func(i: int) -> void:
			e["camada"] = nomes_c[i]
			_sincronizar()
			mudou.emit())
		hc.add_child(oc)
		_dir.add_child(hc)
		_dir.add_child(CowTema.titulo("Valores só desta"))
		_dir.add_child(CowTema.explica("Por padrão ela começa com os valores do modelo. Escreva aqui para esta ser diferente."))
		for pdef: Dictionary in projeto.propriedades_de(mid):
			if not (pdef.get("tipo") in ["num", "texto"]):
				continue
			var nome: String = pdef["nome"]
			var h := HBoxContainer.new()
			var l := CowTema.rotulo(nome, 13, CowTema.TEXTO if pr.has(nome) else CowTema.APAGADO)
			l.custom_minimum_size.x = 110
			h.add_child(l)
			var cam := CowPainelModelo._campo_texto(CowTipos.texto(pr[nome]) if pr.has(nome) else "", func(t: String) -> void:
				if t.strip_edges() == "":
					pr.erase(nome)
				else:
					pr[nome] = t.replace(",", ".").to_float() if pdef.get("tipo") == "num" else t
				mudou.emit(), 90)
			cam.placeholder_text = CowTipos.texto(pdef.get("inicial"))
			h.add_child(cam)
			_dir.add_child(h)
		return
	_dir.add_child(CowTema.titulo("Mundo"))
	_dir.add_child(CowPainelModelo._campo_texto(str(w.get("nome", mundo_id)), func(t: String) -> void:
		if t.strip_edges() != "":
			w["nome"] = t.strip_edges()
			_atualizar_seletor()
			mudou.emit(), 200, "O nome deste mundo"))
	var conta := {}
	for e: Dictionary in _entidades():
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		var n: String = projeto.modelos[mid]["nome"] if projeto.modelos.has(mid) else "?"
		conta[n] = conta.get(n, 0) + int(e.get("quantidade", 1))
	var linhas := []
	for k in conta:
		linhas.append("%d %s" % [conta[k], k])
	_dir.add_child(CowTema.explica("Aqui existem: " + (", ".join(linhas) if not linhas.is_empty() else "nada ainda") + "."))
	_dir.add_child(CowTema.explica("Escolha uma ferramenta à esquerda. Para andar dentro do mundo, aperte ▶ Testar lá em cima.\n\nO que não tem lugar (sem posição) também existe no jogo, só não aparece: edite em Lógica › Quem existe no começo."))
	_painel_aberto(w)
	if CowMundoAberto.ligado(w):
		return
	_dir.add_child(CowTema.titulo("Tamanho do chão"))
	var ht := HBoxContainer.new()
	for n in [32, 48, 64, 96]:
		var b := CowTema.botao("%d m" % n, "Faz o chão ter %d por %d metros. Diminuir corta as beiras." % [n, n])
		b.pressed.connect(func() -> void:
			_lembrar()
			var novo := CowTerreno.novo(n, 1.0)
			for j in n + 1:
				for i in n + 1:
					var x: float = i - n * 0.5
					var z: float = j - n * 0.5
					novo.alturas[j * (n + 1) + i] = _terreno.altura_em(x, z) if _terreno.dentro(x, z) else 0.0
			for j in n:
				for i in n:
					novo.chao[j * n + i] = _terreno.tipo_em(i - n * 0.5 + 0.5, j - n * 0.5 + 0.5) if _terreno.dentro(i - n * 0.5 + 0.5, j - n * 0.5 + 0.5) else 0
			_terreno = novo
			_terminar())
		ht.add_child(b)
	_dir.add_child(ht)



# --- camadas ------------------------------------------------------------------------

## As camadas deste mundo: nome -> {"visivel", "travada"}.
func _camadas() -> Dictionary:
	var w: Dictionary = projeto.mundos[mundo_id]
	if not (w.get("camadas") is Dictionary):
		w["camadas"] = {}
	var c: Dictionary = w["camadas"]
	for nome: String in CAMADAS_PADRAO:
		if not c.has(nome):
			c[nome] = {"visivel": true, "travada": false}
	return c


func _camada_info(nome: String) -> Dictionary:
	return _camadas().get(nome, {"visivel": true, "travada": false})


## A camada de uma entidade do mundo: a dela, a do modelo, ou "Objetos".
func camada_de(e: Dictionary) -> String:
	if str(e.get("camada", "")) != "":
		return str(e["camada"])
	var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
	var m: Dictionary = projeto.modelos.get(mid, {})
	if str(m.get("camada", "")) != "":
		return str(m["camada"])
	return "Objetos"


func _montar_camadas(pai: VBoxContainer) -> void:
	for c in pai.get_children():
		c.queue_free()
	var cs := _camadas()
	for nome: String in cs:
		var info: Dictionary = cs[nome]
		var h := HBoxContainer.new()
		var olho := CheckBox.new()
		olho.button_pressed = info.get("visivel", true)
		olho.tooltip_text = "Mostrar"
		olho.toggled.connect(func(on: bool) -> void:
			info["visivel"] = on
			_sincronizar()
			mudou.emit())
		h.add_child(olho)
		var r := CowTema.rotulo(nome, 13)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(r)
		var trava := CheckBox.new()
		trava.text = "trava"
		trava.button_pressed = info.get("travada", false)
		trava.tooltip_text = "Travada: nada nesta camada é escolhido, mexido ou apagado sem querer"
		trava.toggled.connect(func(on: bool) -> void:
			info["travada"] = on
			mudou.emit())
		h.add_child(trava)
		pai.add_child(h)
	var hn := HBoxContainer.new()
	var le := LineEdit.new()
	le.placeholder_text = "camada nova"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hn.add_child(le)
	var b := CowTema.botao("+", "Criar camada")
	b.pressed.connect(func() -> void:
		if le.text.strip_edges() != "":
			cs[le.text.strip_edges()] = {"visivel": true, "travada": false}
			_montar_camadas(pai)
			mudou.emit())
	hn.add_child(b)
	pai.add_child(hn)


# --- o que tem no mundo ----------------------------------------------------------------------

## A lista do que está no mundo, por modelo (com quantas), com busca pelo nome ou modelo. Clicar numa
## coisa escolhe ela (ferramenta Escolher) e leva a vista até lá; clicar no modelo abre e fecha.
func _montar_lista() -> void:
	if _caixa_lista == null or projeto == null or not projeto.mundos.has(mundo_id):
		return
	var ents := _entidades()
	_lista_marca = ents.size()
	_lista_escolhido = _escolhido
	for c in _caixa_lista.get_children():
		_caixa_lista.remove_child(c)
		c.queue_free()
	var busca := LineEdit.new()
	busca.placeholder_text = "Procurar (nome ou modelo)…"
	busca.text = _lista_busca
	busca.clear_button_enabled = true
	busca.text_changed.connect(func(t: String) -> void:
		_lista_busca = t
		_montar_lista.call_deferred())
	_caixa_lista.add_child(busca)
	if _lista_busca != "":
		busca.call_deferred("grab_focus")
		busca.call_deferred("set_caret_column", _lista_busca.length())
	var grupos := {}  ## modelo -> [índices]
	var q := Catalogo.simples(_lista_busca) if _lista_busca != "" else ""
	for i in ents.size():
		var e: Dictionary = ents[i]
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		var nome_m := str(projeto.modelos.get(mid, {}).get("nome", mid))
		if q != "" and not Catalogo.simples(nome_m).contains(q) and not Catalogo.simples(str(e.get("nome", ""))).contains(q) and not Catalogo.simples(mid).contains(q):
			continue
		if not grupos.has(mid):
			grupos[mid] = []
		(grupos[mid] as Array).append(i)
	if grupos.is_empty():
		_caixa_lista.add_child(CowTema.rotulo("nada" if q != "" else "o mundo está vazio", 12, CowTema.APAGADO))
		return
	var rolar := ScrollContainer.new()
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolar.custom_minimum_size.y = 240
	_caixa_lista.add_child(rolar)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	rolar.add_child(v)
	var ids := grupos.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return str(projeto.modelos.get(a, {}).get("nome", a)).naturalnocasecmp_to(str(projeto.modelos.get(b, {}).get("nome", b))) < 0)
	var alvo_linha: Control = null
	for mid: String in ids:
		var idx: Array = grupos[mid]
		var tem_escolhido := idx.has(_escolhido)
		var aberto := bool(_lista_abertos.get(mid, false)) or q != "" or tem_escolhido
		var nome_m := str(projeto.modelos.get(mid, {}).get("nome", mid))
		var bg := Button.new()
		bg.flat = true
		bg.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bg.text = ("▾ " if aberto else "▸ ") + "%s  (%d)" % [nome_m, idx.size()]
		bg.add_theme_font_size_override("font_size", 13)
		bg.pressed.connect(func() -> void:
			_lista_abertos[mid] = not aberto
			_montar_lista.call_deferred())
		v.add_child(bg)
		if not aberto:
			continue
		var n := 0
		for i: int in idx:
			n += 1
			if n > 200:
				v.add_child(CowTema.rotulo("    … e mais %d (procure pelo nome)" % (idx.size() - 200), 12, CowTema.APAGADO))
				break
			var e: Dictionary = ents[i]
			var p: Variant = e.get("props", {}).get("posicao")
			var onde := " · %d, %d" % [roundi((p as Vector3).x), roundi((p as Vector3).z)] if p is Vector3 else ""
			var oculta := not bool(_camada_info(camada_de(e)).get("visivel", true))
			var b := Button.new()
			b.flat = i != _escolhido
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text = "    %s%s%s" % [str(e.get("nome", "")) if str(e.get("nome", "")) != "" else "%s %d" % [nome_m, n], onde, "  (escondida)" if oculta else ""]
			b.add_theme_font_size_override("font_size", 12)
			b.tooltip_text = "Escolher e ir até ela (F também vai)"
			var qual := i
			b.pressed.connect(func() -> void: ir_ate_entidade(qual))
			v.add_child(b)
			if i == _escolhido:
				alvo_linha = b
	if alvo_linha:
		rolar.ensure_control_visible.call_deferred(alvo_linha)


# --- rocha escavável ----------------------------------------------------------------------------

func _painel_rocha_esq() -> void:
	_esq_extra.add_child(CowTema.titulo("Rocha"))
	var g := GridContainer.new()
	g.columns = 3
	_esq_extra.add_child(g)
	for par: Array in [["cavar", "Cavar", "Tira pedra: cavernas, túneis, buracos"], ["encher", "Encher", "Põe pedra: paredes, arcos, pontes de pedra (no chão, cria rocha nova)"], ["pintar", "Pintar", "Muda a cor da pedra que já existe"]]:
		var b := CowTema.botao(("● " if rocha_modo == par[0] else "") + par[1], par[2])
		var m: String = par[0]
		b.pressed.connect(func() -> void:
			rocha_modo = m
			escolher_ferramenta(F.ROCHA))
		g.add_child(b)
	_esq_extra.add_child(CowTema.explica("Botão direito: o contrário (cavar ↔ encher)."))
	_deslizante(_esq_extra, "Tamanho", "O raio da bola do pincel, em metros ([ e ] também)", rocha_raio, 0.5, 6.0, 0.25, func(v: float) -> void: rocha_raio = v)
	var o := OptionButton.new()
	o.tooltip_text = "Com que pedra enche e pinta"
	for mt: Array in CowRocha.MATERIAIS:
		o.add_item(str(mt[0]))
	o.select(clampi(rocha_material, 0, CowRocha.MATERIAIS.size() - 1))
	o.item_selected.connect(func(i: int) -> void: rocha_material = i)
	_esq_extra.add_child(o)


func _painel_rocha_dir() -> void:
	_dir.add_child(CowTema.titulo("Rocha escavável"))
	_dir.add_child(CowTema.explica("O chão do mundo tem uma altura em cada ponto (não tem \"dentro\"). A rocha escavável é pedra de cubinhos de 50 cm junto do chão: dá para cavar cavernas e túneis, fazer arcos e paredes que dobram por cima. Quem anda entra nela e sobe nela; o teto some quando o jogador entra."))
	_dir.add_child(CowTema.secao("Começar"))
	_dir.add_child(CowTema.explica("Um morro que já existe: Selecionar área › marque › Virar rocha escavável. Ou encha (botão direito) em cima do chão: nasce pedra ali."))
	var w: Dictionary = projeto.mundos[mundo_id]
	var n := CowRocha.pedacos(w).size()
	_dir.add_child(CowTema.explica("%d pedaços de rocha neste mundo (cada um 8 × 8 m)." % n))
	_dir.add_child(CowTema.secao("Superfície"))
	var o := OptionButton.new()
	for t: String in ["Cubinhos", "Lisa", "Bem lisa"]:
		o.add_item(t)
	o.select(clampi(rocha_lisa, 0, 2))
	o.tooltip_text = "Lisa: a pedra fica arredondada, sem cara de blocos (vale para toda a rocha deste mundo)"
	o.item_selected.connect(func(i: int) -> void:
		rocha_lisa = i
		_lembrar()
		CowRocha.usar_lisa(projeto, w, i)
		CowRocha.salvar(projeto)
		_sincronizar()
		mudou.emit())
	_dir.add_child(o)


## Onde o pincel da rocha pega na tela "pos": [centro (mundo), é rocha] ou null.
func _rocha_onde(pos: Vector2) -> Variant:
	var r := vista.raio_em(pos)
	var w: Dictionary = projeto.mundos[mundo_id]
	var hit := CowRocha.raio(projeto, w, r[0], r[1])
	var chao: Variant = vista.chao_em(pos)
	var t_chao := (chao as Vector3).distance_to(r[0]) if chao is Vector3 else INF
	if not hit.is_empty() and float(hit["t"]) <= t_chao + 0.3:
		return [hit["ponto"], true, Vector3(hit["normal"])]
	if chao is Vector3:
		return [chao, false, Vector3.UP]
	return null


func _rocha_aplicar(pos: Vector2) -> void:
	var onde: Variant = _rocha_onde(pos)
	_rocha_mira = onde
	if onde == null:
		return
	var modo := rocha_modo
	if _botao == MOUSE_BUTTON_RIGHT:
		modo = {"cavar": "encher", "encher": "cavar"}.get(rocha_modo, "")
		if modo == "":
			return
	var p: Vector3 = onde[0]
	var nrm: Vector3 = onde[2]
	if modo == "cavar" and not bool(onde[1]):
		recado.emit("Aqui não tem rocha. Selecionar área › Virar rocha escavável, ou encha (botão direito) para criar.")
		return
	# cava um pouco para dentro, enche um pouco para fora
	var centro := p - nrm * CowRocha.VOX * 0.5 if modo == "cavar" else (p + nrm * CowRocha.VOX * 0.5 if modo == "encher" else p)
	if centro.distance_to(_rocha_ultimo) < rocha_raio * 0.35:
		return
	_rocha_ultimo = centro
	var mt: Array = CowRocha.MATERIAIS[clampi(rocha_material, 0, CowRocha.MATERIAIS.size() - 1)]
	var mud := CowRocha.mexer(projeto, projeto.mundos[mundo_id], mundo_id, _terreno, centro, rocha_raio, modo, Modelo.valor(int(mt[1]), int(mt[2])), rocha_lisa, _rocha_antes)
	if not mud.is_empty():
		_rocha_suja = true
		mudou.emit()


## O morro de uma área vira rocha escavável (Selecionar área › Virar rocha escavável).
func virar_rocha(a: Variant, b: Variant) -> void:
	if not (a is Vector2 and b is Vector2):
		recado.emit("Marque a área primeiro (arraste no mundo).")
		return
	_lembrar()
	var antes := {}
	_desfazer.back()["_rocha"] = antes
	var w: Dictionary = projeto.mundos[mundo_id]
	var r := CowRocha.do_chao(projeto, w, mundo_id, _terreno, a, b, rocha_lisa, antes)
	CowRocha.salvar(projeto)
	w["terreno"] = _terreno.para_json()
	vista.usar_terreno(_terreno)
	_area_a = null
	_area_b = null
	escolher_ferramenta(F.ROCHA)
	_sincronizar()
	_mostrar_dir()
	mudou.emit()
	recado.emit("%d colunas viraram rocha (%d pedaços). Cave com o botão esquerdo; o direito enche." % [int(r[1]), int(r[0])])


## Escolhe uma coisa do mundo (pelo índice) e leva a vista até ela.
func ir_ate_entidade(i: int) -> void:
	if i < 0 or i >= _entidades().size():
		return
	if ferramenta != F.ESCOLHER:
		escolher_ferramenta(F.ESCOLHER)
	_escolhido = i
	var p0: Variant = _entidades()[i].get("props", {}).get("posicao")
	if p0 is Vector3:
		vista.alvo = Vector3(p0.x, 0, p0.z)
		vista.zoom_alvo = minf(vista.zoom_alvo, 20.0)
	_sincronizar()
	_mostrar_dir()


# --- área marcada -------------------------------------------------------------------

func _area_rect() -> Rect2:
	if _area_a == null or _area_b == null:
		return Rect2()
	var a: Vector2 = _area_a
	var b: Vector2 = _area_b
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (a - b).abs())


## Os índices das entidades dentro da área (sem as de camadas travadas ou escondidas).
func _na_area() -> Array:
	var r := []
	var ret := _area_rect()
	if ret.size == Vector2.ZERO:
		return r
	var ents := _entidades()
	for i in ents.size():
		var e: Dictionary = ents[i]
		var p: Variant = e.get("props", {}).get("posicao")
		if not (p is Vector3) or not ret.has_point(Vector2(p.x, p.z)):
			continue
		var info := _camada_info(camada_de(e))
		if info.get("travada", false) or not info.get("visivel", true):
			continue
		if _area_filtro != "" and projeto.resolver_modelo(str(e.get("modelo", ""))) != _area_filtro:
			continue
		r.append(i)
	return r


func _apagar_indices(idx: Array) -> void:
	idx.sort()
	idx.reverse()
	for i: int in idx:
		_entidades().remove_at(i)
	_escolhido = -1


func _copiar_area(com_terreno: bool) -> void:
	var ret := _area_rect()
	var ents := []
	for i: int in _na_area():
		var e: Dictionary = (CowTipos.de_json(CowTipos.para_json(_entidades()[i])) as Dictionary)
		e.erase("carimbo")  # a cópia colada não é a mesma cópia do carimbo
		var p: Vector3 = e["props"]["posicao"]
		e["props"]["posicao"] = Vector3(p.x - ret.position.x, p.y, p.z - ret.position.y)
		ents.append(e)
	_area_copia = {"entidades": ents, "tam": ret.size, "terreno": _terreno.copiar_regiao(ret.position, ret.end) if com_terreno else {}}


func _colar_em(centro: Vector2) -> void:
	if _area_copia.is_empty():
		return
	var tam: Vector2 = _area_copia["tam"]
	var canto := centro - tam * 0.5
	if not (_area_copia["terreno"] as Dictionary).is_empty():
		_terreno.colar_regiao(_area_copia["terreno"], canto)
		_malha_suja = true
	for e0: Dictionary in _area_copia["entidades"]:
		var e: Dictionary = CowTipos.de_json(CowTipos.para_json(e0))
		var p: Vector3 = e["props"]["posicao"]
		e["props"]["posicao"] = Vector3(p.x + canto.x, p.y, p.z + canto.y)
		_entidades().append(e)
	_colando = false
	_area_a = canto
	_area_b = canto + tam
	_terminar()
	recado.emit("Colado. Clique em \"Colar\" de novo para mais uma cópia.")


func _painel_area() -> void:
	_dir.add_child(CowTema.titulo("Área marcada"))
	if _colando:
		_dir.add_child(CowTema.explica("Clique no mundo onde a cópia deve ficar (o meio dela vai no clique). Esc desiste."))
		return
	var ret := _area_rect()
	if ret.size == Vector2.ZERO:
		_dir.add_child(CowTema.explica("Arraste no mundo para marcar uma área. Depois aparecem aqui as coisas que dá para fazer com ela."))
		if not _area_copia.is_empty():
			_botao_dir("Colar o que foi copiado", "Clique no mundo depois", func() -> void:
				_colando = true
				_mostrar_dir())
		return
	var idx := _na_area()
	_dir.add_child(CowTema.explica("%.0f × %.0f m · %d coisas dentro%s." % [ret.size.x, ret.size.y, idx.size(), "" if _area_filtro == "" else " (só %s)" % projeto.modelos[_area_filtro]["nome"]]))
	if _area_filtro == "":
		_botoes_teste({"tipo": "area", "rect": [ret.position.x, ret.position.y, ret.end.x, ret.end.y]}, "▶ Testar só esta área", "Uma construção, uma masmorra, uma cena de combate: joga só com o que está dentro da área")
	else:
		_botoes_teste({"tipo": "modelos", "modelos": str(projeto.modelos[_area_filtro]["nome"])}, "▶ Testar só este grupo", "Joga só com as coisas deste modelo (no mundo todo)")
	var of := OptionButton.new()
	of.add_item("Tudo")
	var mods := []
	for i: int in range(_entidades().size()):
		var mid := projeto.resolver_modelo(str(_entidades()[i].get("modelo", "")))
		if mid != "" and not mods.has(mid):
			mods.append(mid)
	for mid: String in mods:
		of.add_item("Só " + str(projeto.modelos[mid]["nome"]))
	of.select(mods.find(_area_filtro) + 1)
	of.tooltip_text = "Escolher só um tipo de coisa dentro da área"
	of.item_selected.connect(func(i: int) -> void:
		_area_filtro = "" if i == 0 else mods[i - 1]
		_mostrar_dir())
	_dir.add_child(of)
	_dir.add_child(CowTema.secao("Copiar e mover"))
	_botao_dir("Copiar coisas", "Guarda as coisas da área para colar em outro lugar", func() -> void:
		_copiar_area(false)
		recado.emit("Copiado: %d coisas. Agora \"Colar\"." % (_area_copia["entidades"] as Array).size())
		_mostrar_dir())
	_botao_dir("Copiar coisas e chão", "Guarda também as alturas e o chão pintado", func() -> void:
		_copiar_area(true)
		recado.emit("Copiado com o chão. Agora \"Colar\".")
		_mostrar_dir())
	if not _area_copia.is_empty():
		_botao_dir("Colar", "Clique no mundo onde a cópia deve ficar", func() -> void:
			_colando = true
			_mostrar_dir())
	_botao_dir("Mover (recortar)", "Tira daqui e deixa para colar em outro lugar", func() -> void:
		_lembrar()
		_copiar_area(false)
		_apagar_indices(_na_area())
		_colando = true
		_sincronizar()
		_mostrar_dir()
		mudou.emit())
	_dir.add_child(CowTema.secao("Mudar o que tem dentro"))
	_botao_dir("Apagar coisas", "Tira do mundo as coisas da área", func() -> void:
		_lembrar()
		_apagar_indices(_na_area())
		_terminar())
	_botao_dir("Menos coisas", "Tira 1 de cada 4, ao acaso, para ficar mais espaçado", func() -> void:
		_lembrar()
		var tirar := []
		for i: int in _na_area():
			if randf() < 0.25:
				tirar.append(i)
		_apagar_indices(tirar)
		_terminar())
	_botao_dir("Girar ao acaso", "Cada coisa vira para um lado", func() -> void:
		_lembrar()
		for i: int in _na_area():
			_entidades()[i]["props"]["giro"] = randf() * 360.0
		_terminar())
	_dir.add_child(CowTema.rotulo("Trocar as coisas por:", 13, CowTema.APAGADO))
	var ht := HBoxContainer.new()
	var ot := OptionButton.new()
	ot.clip_text = true
	ot.custom_minimum_size.x = 120
	ot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var todos := []
	for k: String in projeto.modelos:
		if k != CowProjeto.MUNDO:
			todos.append(k)
			ot.add_item(projeto.modelos[k]["nome"])
	ht.add_child(ot)
	var bt := CowTema.botao("Trocar", "Troca o modelo de todas as coisas escolhidas na área (use o filtro para só um tipo)")
	bt.pressed.connect(func() -> void:
		if ot.selected < 0:
			return
		_lembrar()
		for i: int in _na_area():
			_entidades()[i]["modelo"] = todos[ot.selected]
		_terminar())
	ht.add_child(bt)
	_dir.add_child(ht)
	_dir.add_child(CowTema.secao("Chão da área"))
	var hs := HBoxContainer.new()
	_dir.add_child(hs)
	for par: Array in [["Subir ½ m", 0.5], ["Descer ½ m", -0.5]]:
		var b := CowTema.botao(par[0], "Sobe ou desce todo o chão da área, com a beira suave")
		b.pressed.connect(func() -> void:
			_lembrar()
			_terreno.elevar_regiao(ret.position, ret.end, par[1], 1.5)
			_malha_suja = true
			_terminar())
		hs.add_child(b)
	var hp := HBoxContainer.new()
	var op := OptionButton.new()
	op.clip_text = true
	op.custom_minimum_size.x = 120
	for tp: Dictionary in CowTerreno.TIPOS:
		op.add_item(tp["nome"])
	op.select(tipo_chao)
	op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp.add_child(op)
	var bp := CowTema.botao("Pintar área", "Pinta todo o chão da área")
	bp.pressed.connect(func() -> void:
		_lembrar()
		var c := ret.get_center()
		_terreno.pintar_pincel(Vector3(c.x, 0, c.y), maxf(ret.size.x, ret.size.y) * 0.5, op.selected, "quadrado", 0.0)
		_malha_suja = true
		_terminar())
	hp.add_child(bp)
	_dir.add_child(hp)
	_botao_dir("Virar rocha escavável", "O morro da área vira rocha de cubinhos de 50 cm, que dá para cavar (cavernas, túneis, arcos) com Esculpir › Rocha escavável", func() -> void:
		virar_rocha(_area_a, _area_b))
	_botao_dir("Virar carimbo", "Guarda o que tem na área (e o chão) como um carimbo para pôr de novo em qualquer lugar", func() -> void:
		_copiar_area(true)
		var id := CowProjeto.id_de("Carimbo", projeto.carimbos)
		projeto.carimbos[id] = CowCarimbo.novo(id, "Carimbo %d" % (projeto.carimbos.size() + 1), _area_copia["entidades"], _area_copia["tam"], _area_copia["terreno"])
		carimbo_id = id
		mudou.emit()
		escolher_ferramenta(F.CARIMBO)
		recado.emit("Carimbo criado. Clique no mundo para pôr; dê um nome a ele no painel da direita."))
	_botao_dir("Tirar a marca", "", func() -> void:
		_area_a = null
		_area_b = null
		_sobre.queue_redraw()
		_mostrar_dir())


## A cor da cena de um bioma ou clima (exposição, temperatura, saturação, contraste, vinheta, névoa baixa).
func _sliders_cor_cena(d: Dictionary, ver: Callable) -> void:
	var dob := CowTema.dobravel("Cor da cena", false)
	_dir.add_child(dob[0])
	var c: VBoxContainer = dob[1]
	for par: Array in [["Exposição", "exposicao", 0.3, 2.0, "Mais claro ou mais escuro"], ["Temperatura", "temperatura", -1.0, 1.0, "-1 frio (azul), 1 quente (laranja)"],
			["Saturação", "saturacao", 0.0, 2.0, "0 = cinza, 1 = normal"], ["Contraste", "contraste", 0.4, 1.8, "A diferença entre o claro e o escuro"],
			["Vinheta", "vinheta", 0.0, 1.0, "Escurece os cantos da tela"], ["Névoa baixa", "nevoa_baixa", 0.0, 1.0, "Névoa perto do chão (pântano, vale, manhã fria)"],
			["Altura da névoa baixa", "nevoa_baixa_altura", 0.3, 10.0, "Até quantos metros do chão ela vai"]]:
		var k: String = par[1]
		var tem := d.has(k)
		var padrao := float(CowBioma.COR_CENA[k])
		_deslizante(c, par[0], par[4] + ("" if tem else " (padrão)"), float(d.get(k, padrao)), par[2], par[3], 0.05, func(v: float) -> void:
			d[k] = v
			ver.call()
			mudou.emit())


## Pintar o chão por regras (máscaras): altura, inclinação, água, manchas, bioma, sobre qual chão.
func _painel_regras_chao() -> void:
	var w: Dictionary = projeto.mundos[mundo_id]
	if not (w.get("chao_regras") is Array):
		w["chao_regras"] = []
	var regras: Array = w["chao_regras"]
	_dir.add_child(CowTema.titulo("Pintar por regras"))
	_dir.add_child(CowTema.explica("Em vez de pintar à mão, diga onde vai cada chão: areia na beira da água, pedra nas encostas, neve no alto, manchas de terra. A regra de baixo pinta por cima da de cima."))
	var hp := HFlowContainer.new()
	_dir.add_child(hp)
	for pr: Array in CowMascaras.prontas():
		var bp := CowTema.botao_leve(str(pr[0]), str(pr[1]))
		bp.pressed.connect(func() -> void:
			w["chao_regras"] = (pr[2] as Array).duplicate(true)
			mudou.emit()
			_mostrar_dir())
		hp.add_child(bp)
	var nomes_tipos: Array = CowTerreno.TIPOS.map(func(tp: Dictionary) -> String: return str(tp["nome"]))
	for idx in regras.size():
		var r: Dictionary = regras[idx]
		var titulo := "%d. %s%s" % [idx + 1, nomes_tipos[clampi(int(r.get("tipo", 1)), 0, nomes_tipos.size() - 1)], "" if bool(r.get("ativa", true)) else " (desligada)"]
		var dob := CowTema.dobravel(titulo, false)
		_dir.add_child(dob[0])
		var c: VBoxContainer = dob[1]
		var ht := HBoxContainer.new()
		c.add_child(ht)
		var ot := OptionButton.new()
		for nm: String in nomes_tipos:
			ot.add_item(nm)
		ot.select(clampi(int(r.get("tipo", 1)), 0, nomes_tipos.size() - 1))
		ot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ot.tooltip_text = "O chão que esta regra pinta"
		ot.item_selected.connect(func(i: int) -> void:
			r["tipo"] = i
			mudou.emit()
			_mostrar_dir())
		ht.add_child(ot)
		var ca := CheckBox.new()
		ca.text = "Ligada"
		ca.button_pressed = bool(r.get("ativa", true))
		ca.toggled.connect(func(on: bool) -> void:
			r["ativa"] = on
			mudou.emit())
		ht.add_child(ca)
		var campo := func(nome: String, dica: String, chave: String, de: float, ate: float, passo: float, padrao: float) -> void:
			_deslizante(c, nome, dica, float(r.get(chave, padrao)), de, ate, passo, func(v: float) -> void:
				r[chave] = v
				mudou.emit())
		campo.call("Altura mín.", "Só acima desta altura (metros)", "altura_min", -20.0, 60.0, 0.5, -100.0)
		campo.call("Altura máx.", "Só abaixo desta altura (metros)", "altura_max", -20.0, 100.0, 0.5, 100.0)
		campo.call("Inclinação mín.", "Só onde o chão é mais íngreme que isto (1 = 45 graus): encostas", "inclinacao_min", 0.0, 3.0, 0.05, 0.0)
		campo.call("Inclinação máx.", "Só onde o chão é mais plano que isto", "inclinacao_max", 0.0, 9.0, 0.05, 9.0)
		campo.call("Perto da água", "Só até estes metros da água (0 = tanto faz)", "agua_max", 0.0, 40.0, 0.5, 0.0)
		campo.call("Longe da água", "Só a pelo menos estes metros da água (0 = tanto faz)", "agua_min", 0.0, 40.0, 0.5, 0.0)
		campo.call("Manchas", "1 = em todo lugar que bate; menos = só em manchas (essa parte do chão)", "manchas", 0.0, 1.0, 0.05, 1.0)
		campo.call("Tamanho das manchas", "Metros, mais ou menos", "manchas_tamanho", 1.0, 40.0, 0.5, 6.0)
		campo.call("Borda", "Quantos metros de beira sorteada (passagem natural de um chão para o outro)", "borda", 0.0, 4.0, 0.1, 0.6)
		c.add_child(CowTema.rotulo("Só sobre (nenhum = qualquer chão):", 12, CowTema.APAGADO))
		var gs := GridContainer.new()
		gs.columns = 3
		c.add_child(gs)
		var sobre: Array = r.get("sobre", [])
		r["sobre"] = sobre
		for i in nomes_tipos.size():
			var cb := CheckBox.new()
			cb.text = nomes_tipos[i]
			cb.button_pressed = sobre.has(i) or sobre.has(float(i))
			cb.toggled.connect(func(on: bool) -> void:
				sobre.erase(i)
				sobre.erase(float(i))
				if on:
					sobre.append(i)
				mudou.emit())
			gs.add_child(cb)
		if not projeto.biomas.is_empty():
			var hb := HBoxContainer.new()
			c.add_child(hb)
			hb.add_child(CowTema.rotulo("Só no bioma", 13, CowTema.APAGADO))
			var ob := OptionButton.new()
			ob.add_item("(qualquer)")
			var ids: Array = projeto.biomas.keys()
			for k: String in ids:
				ob.add_item(str(projeto.biomas[k].get("nome", k)))
				if k == str(r.get("bioma", "")):
					ob.select(ob.item_count - 1)
			ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ob.item_selected.connect(func(i: int) -> void:
				r["bioma"] = "" if i == 0 else ids[i - 1]
				mudou.emit())
			hb.add_child(ob)
		var hm := HBoxContainer.new()
		c.add_child(hm)
		for par: Array in [["↑", -1, "Sobe (pinta antes)"], ["↓", 1, "Desce (pinta depois, por cima)"]]:
			var bm := CowTema.botao_leve(par[0], par[2])
			var d: int = par[1]
			bm.disabled = idx + d < 0 or idx + d >= regras.size()
			bm.pressed.connect(func() -> void:
				var tmp: Dictionary = regras[idx + d]
				regras[idx + d] = regras[idx]
				regras[idx] = tmp
				mudou.emit()
				_mostrar_dir())
			hm.add_child(bm)
		var bs := CowTema.botao_leve("Outro sorteio", "Muda a semente das manchas e das bordas")
		bs.pressed.connect(func() -> void:
			r["semente"] = randi() % 100000
			mudou.emit())
		hm.add_child(bs)
		var bx := CowTema.botao_leve("Tirar", "Apaga esta regra")
		bx.pressed.connect(func() -> void:
			regras.remove_at(idx)
			mudou.emit()
			_mostrar_dir())
		hm.add_child(bx)
	var hb2 := HBoxContainer.new()
	_dir.add_child(hb2)
	var bn := CowTema.botao("+ Regra", "Uma regra nova (pinta o chão escolhido à esquerda)")
	bn.pressed.connect(func() -> void:
		regras.append(CowMascaras.regra(tipo_chao))
		mudou.emit()
		_mostrar_dir())
	hb2.add_child(bn)
	var ba := CowTema.botao("Aplicar no mundo todo", "Pinta o chão do mundo inteiro pelas regras (Ctrl + Z desfaz)", CowTema.DESTAQUE)
	ba.disabled = regras.is_empty()
	ba.pressed.connect(func() -> void:
		_lembrar()
		var n := CowMascaras.aplicar(_terreno, regras)
		_malha_suja = true
		projeto.mundos[mundo_id]["terreno"] = _terreno.para_json()
		mudou.emit()
		recado.emit("Chão pintado pelas regras: %d casas mudaram." % n))
	hb2.add_child(ba)
	_dir.add_child(CowTema.explica("Na geração (espaço Lógica), a caixinha \"Pintar o chão pelas regras\" faz o mesmo."))


func _botao_dir(texto: String, dica: String, f: Callable) -> void:
	var b := CowTema.botao(texto, dica)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(f)
	_dir.add_child(b)


# --- desenho por cima da vista (pincel e área) ----------------------------------------

func _desenhar_sobre() -> void:
	if _terreno == null:
		return
	if ferramenta == F.CAMERA:
		_desenhar_camera()
	if ferramenta == F.CAMINHO or _cmh_previa >= 0.0:
		_desenhar_caminhos()
	if ferramenta == F.ESCOLHER:
		_desenhar_ligacoes()
	if ver_bloqueios:
		_desenhar_bloqueios()
	var cor := Color(CowTema.AMBAR, 0.9)
	if ferramenta == F.ROCHA and _rocha_mira is Array:
		# a bola do pincel, vista de frente: um círculo em volta do ponto
		var mc: Vector3 = _rocha_mira[0]
		var lado_t := vista.posicao_na_tela(mc + Vector3(cos(deg_to_rad(vista.giro)), 0, -sin(deg_to_rad(vista.giro))) * rocha_raio)
		var meio_t := vista.posicao_na_tela(mc)
		var rr := maxf(meio_t.distance_to(lado_t), 3.0)
		var cor_r := Color(0.95, 0.45, 0.35, 0.9) if rocha_modo == "cavar" else (Color(0.5, 0.85, 0.5, 0.9) if rocha_modo == "encher" else cor)
		_sobre.draw_arc(meio_t, rr, 0.0, TAU, 48, cor_r, 1.5, true)
		_sobre.draw_circle(meio_t, 2.0, cor_r)
	if (ferramenta == F.TERRENO or ferramenta == F.PINTAR or ferramenta == F.BIOMA or ferramenta == F.CAPIM) and _mouse_chao is Vector3:
		var c: Vector3 = _mouse_chao
		var pts := PackedVector2Array()
		for k in 49:
			var a := k / 48.0 * TAU
			var o := Vector2(cos(a), sin(a)) * pincel
			if formato == "quadrado":
				var m := maxf(absf(cos(a)), absf(sin(a)))
				o = Vector2(cos(a), sin(a)) / m * pincel
			pts.append(vista.posicao_na_tela(Vector3(c.x + o.x, _terreno.altura_em(c.x + o.x, c.z + o.y) + 0.05, c.z + o.y)))
		_sobre.draw_polyline(pts, cor, 1.5, true)
	if (ferramenta == F.PINCEL or ferramenta == F.CARIMBO) and _mouse_chao is Vector3:
		_atualizar_previa()
		if ferramenta == F.PINCEL:
			var c2: Vector3 = _mouse_chao
			var pts3 := PackedVector2Array()
			for k in 49:
				var a3 := k / 48.0 * TAU
				var o3 := Vector2(cos(a3), sin(a3)) * pincel
				pts3.append(vista.posicao_na_tela(Vector3(c2.x + o3.x, _terreno.altura_em(c2.x + o3.x, c2.z + o3.y) + 0.05, c2.z + o3.y)))
			_sobre.draw_polyline(pts3, cor, 1.5, true)
		elif projeto.carimbos.has(carimbo_id):
			var cs := CowCarimbo.cantos(projeto.carimbos[carimbo_id], Vector2(_mouse_chao.x, _mouse_chao.z), carimbo_giro, carimbo_escala)
			cs.append(cs[0])
			var pts4 := PackedVector2Array()
			for k in 4:
				for t2 in 9:
					var q2: Vector2 = (cs[k] as Vector2).lerp(cs[k + 1], t2 / 8.0)
					pts4.append(vista.posicao_na_tela(Vector3(q2.x, _terreno.altura_em(q2.x, q2.y) + 0.05, q2.y)))
			_sobre.draw_polyline(pts4, Color(CowTema.VERDE, 0.9), 2.0, true)
		for e: Dictionary in _previa:
			var pp: Vector3 = e["props"]["posicao"]
			var sp := vista.posicao_na_tela(Vector3(pp.x, _terreno.altura_em(pp.x, pp.z) + pp.y + 0.05, pp.z))
			_sobre.draw_circle(sp, 3.0, Color(CowTema.VERDE, 0.95))
	if ferramenta == F.REGIAO or ferramenta == F.GERAR:
		var regs := _regioes()
		for i in regs.size():
			var r: Dictionary = regs[i]
			var pts6 := PackedVector2Array()
			var cont := CowRegiao.contorno(r)
			for k in cont.size() - 1:
				for t4 in 5:
					var q4 := cont[k].lerp(cont[k + 1], t4 / 4.0)
					pts6.append(vista.posicao_na_tela(Vector3(q4.x, _terreno.altura_em(q4.x, q4.y) + 0.05, q4.y)))
			if pts6.size() > 1:
				var corr := CowTema.AMBAR if i == regiao_escolhida else (Color("e0675c") if r.get("protegida", false) else Color("6fb0d0"))
				_sobre.draw_polyline(pts6, corr, 2.0, true)
				var mm := pts6[0]
				for q5 in pts6:
					if q5.y < mm.y:
						mm = q5
				_sobre.draw_string(get_theme_default_font(), mm + Vector2(-20, -6), str(r.get("nome", "")) + ("  (protegida)" if r.get("protegida", false) else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, corr)
		if _reg_a != null and _reg_b != null:
			var prev := CowRegiao.nova("", "", forma_regiao, [[_reg_a.x, _reg_a.y], [_reg_b.x, _reg_b.y]])
			var cont2 := CowRegiao.contorno(prev)
			var pts7 := PackedVector2Array()
			for q6 in cont2:
				pts7.append(vista.posicao_na_tela(Vector3(q6.x, _terreno.altura_em(q6.x, q6.y) + 0.05, q6.y)))
			if pts7.size() > 1:
				_sobre.draw_polyline(pts7, CowTema.VERDE, 2.0, true)
	if ferramenta == F.CONSTRUIR and _con_a != null and _con_b != null:
		var a: Vector2 = _con_a
		var b: Vector2 = _con_b
		var y0 := andar * altura_andar
		var cantos: Array = [a, b] if modo_construir == "parede" else [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]
		var pts5 := PackedVector2Array()
		for k in cantos.size() - 1:
			for t3 in 9:
				var q3: Vector2 = (cantos[k] as Vector2).lerp(cantos[k + 1], t3 / 8.0)
				pts5.append(vista.posicao_na_tela(Vector3(q3.x, _terreno.altura_em(q3.x, q3.y) + y0 + 0.05, q3.y)))
		_sobre.draw_polyline(pts5, Color(CowTema.VERDE, 0.95), 2.5, true)
		var tam := (b - a).abs()
		_sobre.draw_string(get_theme_default_font(), pts5[pts5.size() / 2] + Vector2(8, -8), ("%.1f m" % a.distance_to(b)) if modo_construir == "parede" else ("%.1f × %.1f m" % [tam.x, tam.y]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CowTema.VERDE)
	if ferramenta == F.AREA:
		var ret := _area_rect()
		if _colando and _mouse_chao is Vector3 and not _area_copia.is_empty():
			var tam: Vector2 = _area_copia["tam"]
			ret = Rect2(Vector2(_mouse_chao.x, _mouse_chao.z) - tam * 0.5, tam)
			cor = Color(CowTema.VERDE, 0.9)
		if ret.size != Vector2.ZERO:
			var cantos := [ret.position, Vector2(ret.end.x, ret.position.y), ret.end, Vector2(ret.position.x, ret.end.y), ret.position]
			var pts2 := PackedVector2Array()
			for k in 4:
				var a: Vector2 = cantos[k]
				var b: Vector2 = cantos[k + 1]
				for t in 13:
					var q := a.lerp(b, t / 12.0)
					pts2.append(vista.posicao_na_tela(Vector3(q.x, _terreno.altura_em(q.x, q.y) + 0.05, q.y)))
			_sobre.draw_polyline(pts2, cor, 2.0, true)



# --- pincéis e carimbos -----------------------------------------------------------------

func _primeiro_modelo() -> String:
	for k: String in projeto.modelos:
		if k != CowProjeto.MUNDO and str(vista._herdado(k, "aparencia")) != "":
			return k
	return ""


## Uma lista de botões (pincéis ou carimbos) no painel da esquerda.
func _lista_recursos(d: Dictionary, atual: String, texto_novo: String, ao_escolher: Callable, ao_criar: Callable) -> void:
	for k: String in d:
		var b := CowTema.botao(("● " if k == atual else "") + str(d[k].get("nome", k)), str(d[k].get("descricao", "")))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: ao_escolher.call(k))
		_esq_extra.add_child(b)
	if texto_novo != "":
		var bn := CowTema.botao(texto_novo, "Cria um pincel seu: o que ele espalha, quanto, onde e como")
		bn.pressed.connect(ao_criar)
		_esq_extra.add_child(bn)


## Calcula o que o pincel (ou o carimbo) poria onde o mouse está, para mostrar antes.
func _atualizar_previa() -> void:
	var m: Vector3 = _mouse_chao
	if m.distance_to(_previa_onde) < 0.25:
		return
	_previa_onde = m
	_previa = []
	if ferramenta == F.PINCEL and projeto.pinceis.has(pincel_id):
		_previa = CowPincel.planejar(projeto, projeto.pinceis[pincel_id], _terreno, _entidades(), m, pincel, _sim_do_pincel())
	elif ferramenta == F.CARIMBO and projeto.carimbos.has(carimbo_id):
		_previa = CowCarimbo.planejar(projeto.carimbos[carimbo_id], Vector2(m.x, m.z), carimbo_giro, carimbo_escala, _semente_carimbo)


func _sim_do_pincel() -> CowSim:
	var p: Dictionary = projeto.pinceis.get(pincel_id, {})
	if str(p.get("caixinha", "")) == "" or not projeto.caixinhas.has(str(p["caixinha"])):
		return null
	if _sim_pincel == null or _sim_pincel.projeto != projeto:
		_sim_pincel = CowSim.new(projeto, 1)
	return _sim_pincel


func _passar_pincel(p: Vector3) -> void:
	if not projeto.pinceis.has(pincel_id):
		recado.emit("Crie ou escolha um pincel à esquerda.")
		return
	var pc: Dictionary = projeto.pinceis[pincel_id]
	if _botao == MOUSE_BUTTON_RIGHT:
		if CowPincel.apagar(projeto, pc, _entidades(), p, pincel) > 0:
			_sincronizar()
		return
	var novos := CowPincel.planejar(projeto, pc, _terreno, _entidades(), p, pincel, _sim_do_pincel())
	if novos.size() > 400:
		novos = novos.slice(0, 400)
		recado.emit("Muita coisa de uma vez: pus 400 nesta passada.")
	for e: Dictionary in novos:
		_entidades().append(e)
	var chao := int(pc.get("chao", -1))
	if chao >= 0 and not _camada_info("Terreno").get("travada", false):
		_terreno.pintar_pincel(p, pincel, chao, "redondo", float(pc.get("chao_mistura", 0.5)), int(pc.get("semente", 1)))
		_malha_suja = true
	if not novos.is_empty():
		_sincronizar()
	_previa_onde = Vector3(INF, 0, INF)


func _por_carimbo(p: Vector3) -> void:
	if not projeto.carimbos.has(carimbo_id):
		recado.emit("Escolha um carimbo à esquerda (ou crie um em Selecionar área › Virar carimbo).")
		return
	var c: Dictionary = projeto.carimbos[carimbo_id]
	var centro := Vector2(p.x, p.z)
	if carimbo_chao and not (c.get("terreno", {}) as Dictionary).is_empty():
		if is_zero_approx(carimbo_giro) and is_equal_approx(carimbo_escala, 1.0):
			var t: Array = c["tam"]
			_terreno.colar_regiao(c["terreno"], centro - Vector2(float(t[0]), float(t[1])) * 0.5)
			_malha_suja = true
		else:
			recado.emit("O chão só vai junto sem giro e no tamanho 1. As coisas foram postas.")
	# ligado: as coisas lembram de que cópia são, e mudar o carimbo muda todas (veja CowCarimbo)
	for e: Dictionary in CowCarimbo.por_ligado(projeto.mundos[mundo_id], c, centro, carimbo_giro, carimbo_escala, _semente_carimbo):
		_entidades().append(e)
	_semente_carimbo = randi()
	_previa_onde = Vector3(INF, 0, INF)
	_terminar()


func _painel_pincel() -> void:
	if not projeto.pinceis.has(pincel_id):
		_dir.add_child(CowTema.titulo("Pincel de coisas"))
		_dir.add_child(CowTema.explica("Um pincel espalha coisas do jeito que você quiser: uma floresta com árvores de tamanhos diferentes, pedras e flores; um pântano; ruínas. Crie um à esquerda."))
		return
	var p: Dictionary = projeto.pinceis[pincel_id]
	var mexeu := func() -> void:
		_previa_onde = Vector3(INF, 0, INF)
		mudou.emit()
	_dir.add_child(CowTema.titulo("Pincel"))
	_dir.add_child(CowPainelModelo._campo_texto(str(p.get("nome", "")), func(t: String) -> void:
		if t.strip_edges() != "":
			p["nome"] = t.strip_edges()
			mudou.emit(), 200, "Nome do pincel"))
	_dir.add_child(CowTema.secao("O que ele espalha"))
	var els: Array = p.get("elementos", [])
	var mods := []
	for k: String in projeto.modelos:
		if k != CowProjeto.MUNDO:
			mods.append(k)
	for i in els.size():
		var el: Dictionary = els[i]
		var caixa := VBoxContainer.new()
		_dir.add_child(caixa)
		var h := HBoxContainer.new()
		caixa.add_child(h)
		var om := OptionButton.new()
		om.clip_text = true
		om.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k: String in mods:
			om.add_item(projeto.modelos[k]["nome"])
		om.select(mods.find(projeto.resolver_modelo(str(el.get("modelo", "")))))
		om.item_selected.connect(func(k: int) -> void:
			el["modelo"] = mods[k]
			mexeu.call())
		h.add_child(om)
		var bx := CowTema.botao("✕", "Tirar este elemento")
		bx.pressed.connect(func() -> void:
			els.remove_at(i)
			mexeu.call()
			_mostrar_dir())
		h.add_child(bx)
		_deslizante(caixa, "Chance", "Peso deste elemento: 2 sai duas vezes mais que 1", float(el.get("chance", 1.0)), 0.0, 10.0, 0.1, func(v: float) -> void:
			el["chance"] = v
			mexeu.call())
		_deslizante(caixa, "Menor", "Tamanho mínimo (1 = normal)", float(el.get("tamanho_min", 1.0)), 0.1, 4.0, 0.05, func(v: float) -> void:
			el["tamanho_min"] = v
			mexeu.call())
		_deslizante(caixa, "Maior", "Tamanho máximo", float(el.get("tamanho_max", 1.0)), 0.1, 4.0, 0.05, func(v: float) -> void:
			el["tamanho_max"] = v
			mexeu.call())
		var cg := CheckBox.new()
		cg.text = "Girar ao acaso"
		cg.button_pressed = bool(el.get("girar", true))
		cg.toggled.connect(func(on: bool) -> void:
			el["girar"] = on
			mexeu.call())
		caixa.add_child(cg)
		caixa.add_child(HSeparator.new())
	_botao_dir("+ Elemento", "Mais um tipo de coisa para este pincel espalhar", func() -> void:
		els.append(CowPincel.elemento(_primeiro_modelo()))
		p["elementos"] = els
		mexeu.call()
		_mostrar_dir())
	_dir.add_child(CowTema.secao("Quanto e com que espaço"))
	_deslizante(_dir, "Densidade", "Quantas coisas por metro quadrado (0,1 = uma a cada 10 m²)", float(p.get("densidade", 0.25)), 0.01, 3.0, 0.01, func(v: float) -> void:
		p["densidade"] = v
		mexeu.call())
	_deslizante(_dir, "Distância", "Distância mínima entre as coisas, em metros (evita uma em cima da outra)", float(p.get("espaco", 1.5)), 0.0, 10.0, 0.1, func(v: float) -> void:
		p["espaco"] = v
		mexeu.call())
	_botao_dir("Sortear outro arranjo", "Muda a semente: as coisas caem em outros lugares", func() -> void:
		p["semente"] = randi() % 100000
		mexeu.call())
	_dir.add_child(CowTema.secao("Onde pode"))
	_deslizante(_dir, "Inclinação", "Inclinação máxima do chão (1 = 45 graus)", float(p.get("inclinacao_max", 0.7)), 0.0, 3.0, 0.05, func(v: float) -> void:
		p["inclinacao_max"] = v
		mexeu.call())
	_deslizante(_dir, "Altura mín.", "Só põe acima desta altura", float(p.get("altura_min", -100.0)), -20.0, 40.0, 0.5, func(v: float) -> void:
		p["altura_min"] = v
		mexeu.call())
	_deslizante(_dir, "Altura máx.", "Só põe abaixo desta altura", float(p.get("altura_max", 100.0)), -20.0, 100.0, 0.5, func(v: float) -> void:
		p["altura_max"] = v
		mexeu.call())
	_deslizante(_dir, "Em grupos", "0 = espalhado por igual; mais = em moitas e bosques, com clareiras entre eles", float(p.get("agrupar", 0.0)), 0.0, 0.9, 0.05, func(v: float) -> void:
		p["agrupar"] = v
		mexeu.call())
	_deslizante(_dir, "Tamanho dos grupos", "Quantos metros tem cada moita ou bosque (mais ou menos)", float(p.get("grupo_tamanho", 8.0)), 2.0, 60.0, 1.0, func(v: float) -> void:
		p["grupo_tamanho"] = v
		mexeu.call())
	_deslizante(_dir, "Longe da água", "Só põe a pelo menos estes metros da água (0 = tanto faz)", float(p.get("agua_min", 0.0)), 0.0, 30.0, 0.5, func(v: float) -> void:
		p["agua_min"] = v
		mexeu.call())
	_deslizante(_dir, "Perto da água", "Só põe até estes metros da água: junco, salgueiro, taboa (0 = tanto faz)", float(p.get("agua_max", 0.0)), 0.0, 30.0, 0.5, func(v: float) -> void:
		p["agua_max"] = v
		mexeu.call())
	_dir.add_child(CowTema.explica("Só nestes chãos (nenhum marcado = qualquer um):"))
	var gc := GridContainer.new()
	gc.columns = 2
	_dir.add_child(gc)
	var so: Array = p.get("so_chao", [])
	for i in CowTerreno.TIPOS.size():
		var cb := CheckBox.new()
		cb.text = CowTerreno.TIPOS[i]["nome"]
		cb.button_pressed = so.has(i) or so.has(float(i))
		cb.toggled.connect(func(on: bool) -> void:
			so.erase(i)
			so.erase(float(i))
			if on:
				so.append(i)
			p["so_chao"] = so
			mexeu.call())
		gc.add_child(cb)
	var ca := CheckBox.new()
	ca.text = "Pode pôr na água"
	ca.button_pressed = bool(p.get("na_agua", false))
	ca.toggled.connect(func(on: bool) -> void:
		p["na_agua"] = on
		mexeu.call())
	_dir.add_child(ca)
	_dir.add_child(CowTema.secao("Pintar o chão junto"))
	var oc := OptionButton.new()
	oc.add_item("Não pinta")
	for tp: Dictionary in CowTerreno.TIPOS:
		oc.add_item(tp["nome"])
	oc.select(int(p.get("chao", -1)) + 1)
	oc.item_selected.connect(func(k: int) -> void:
		p["chao"] = k - 1
		mexeu.call())
	_dir.add_child(oc)
	var dob := CowTema.dobravel("Caixinha (avançado)")
	_dir.add_child(dob[0])
	var av: VBoxContainer = dob[1]
	av.add_child(CowTema.explica("Uma caixinha sua pode decidir ponto por ponto. Ela pode receber: ponto, altura, inclinação, chão. E devolver: colocar (sim/não), modelo (texto), tamanho (número) e giro."))
	var ox := OptionButton.new()
	ox.add_item("Nenhuma")
	var cxs := []
	for k: String in projeto.caixinhas:
		var g: CowGrafo = projeto.caixinhas[k]
		if not g.fluxo:
			cxs.append(k)
			ox.add_item(g.nome)
	ox.select(cxs.find(str(p.get("caixinha", ""))) + 1)
	ox.item_selected.connect(func(k: int) -> void:
		p["caixinha"] = "" if k == 0 else cxs[k - 1]
		mexeu.call())
	av.add_child(ox)
	var hb := HBoxContainer.new()
	_dir.add_child(hb)
	var bd := CowTema.botao("Duplicar", "")
	bd.pressed.connect(func() -> void:
		var id := CowProjeto.id_de(str(p["nome"]) + " cópia", projeto.pinceis)
		var c: Dictionary = p.duplicate(true)
		c["id"] = id
		c["nome"] = str(p["nome"]) + " (cópia)"
		projeto.pinceis[id] = c
		pincel_id = id
		mudou.emit()
		escolher_ferramenta(F.PINCEL))
	hb.add_child(bd)
	var ba := CowTema.botao("Apagar pincel", "")
	ba.pressed.connect(func() -> void:
		projeto.pinceis.erase(pincel_id)
		pincel_id = ""
		mudou.emit()
		escolher_ferramenta(F.PINCEL))
	hb.add_child(ba)


func _painel_carimbo() -> void:
	_dir.add_child(CowTema.titulo("Carimbo"))
	if not projeto.carimbos.has(carimbo_id):
		_dir.add_child(CowTema.explica("Um carimbo põe de uma vez um conjunto de coisas: uma casa mobiliada, uma vila, um acampamento. Para criar: Selecionar área › marque › Virar carimbo."))
		return
	var c: Dictionary = projeto.carimbos[carimbo_id]
	_dir.add_child(CowPainelModelo._campo_texto(str(c.get("nome", "")), func(t: String) -> void:
		if t.strip_edges() != "":
			c["nome"] = t.strip_edges()
			mudou.emit(), 200, "Nome do carimbo"))
	var t: Array = c.get("tam", [1, 1])
	_dir.add_child(CowTema.explica("%.0f × %.0f m · %d coisas%s." % [float(t[0]), float(t[1]), (c.get("entidades", []) as Array).size(), " · com o chão" if not (c.get("terreno", {}) as Dictionary).is_empty() else ""]))
	_dir.add_child(CowTema.secao("Cada vez diferente"))
	var var_: Dictionary = c.get("variar", {})
	c["variar"] = var_
	var cg := CheckBox.new()
	cg.text = "Girar o carimbo todo ao acaso"
	cg.button_pressed = bool(var_.get("girar_tudo", false))
	cg.toggled.connect(func(on: bool) -> void:
		var_["girar_tudo"] = on
		_previa_onde = Vector3(INF, 0, INF)
		mudou.emit())
	_dir.add_child(cg)
	_deslizante(_dir, "Faltar", "Chance de cada coisa não aparecer (0,2 = falta 1 de cada 5)", float(var_.get("faltar", 0.0)), 0.0, 0.9, 0.05, func(v: float) -> void:
		var_["faltar"] = v
		_previa_onde = Vector3(INF, 0, INF)
		mudou.emit())
	_deslizante(_dir, "Tamanhos", "Quanto o tamanho de cada coisa varia", float(var_.get("tamanho", 0.0)), 0.0, 0.8, 0.05, func(v: float) -> void:
		var_["tamanho"] = v
		_previa_onde = Vector3(INF, 0, INF)
		mudou.emit())
	_dir.add_child(CowTema.secao("Cópias ligadas"))
	var w: Dictionary = projeto.mundos[mundo_id]
	CowCarimbo.limpar_copias(w)
	var nc := CowCarimbo.quantas_copias(w, carimbo_id)
	_dir.add_child(CowTema.explica("%d neste mundo. Cada cópia posta acompanha o carimbo: mexa numa delas, escolha uma coisa dela e aperte \"Mandar esta cópia para o carimbo\"; as outras mudam juntas." % nc))
	_botao_dir("Refazer todas as cópias", "Põe de novo todas as cópias deste mundo do jeito que o carimbo está (o que foi solto fica)", func() -> void:
		_lembrar()
		var n := CowCarimbo.atualizar_copias(w, c)
		_escolhido = -1
		_sincronizar()
		mudou.emit()
		recado.emit("%d cópias refeitas." % n))
	_botao_dir("Apagar carimbo", "", func() -> void:
		projeto.carimbos.erase(carimbo_id)
		carimbo_id = ""
		mudou.emit()
		escolher_ferramenta(F.CARIMBO))



## No inspector de uma coisa posta por um carimbo ligado: mandar a cópia para o carimbo (as outras
## acompanham), desfazer o que mudou nesta cópia, ou soltar.
func _painel_copia_carimbo(e: Dictionary) -> void:
	var cid := CowCarimbo.copia_de(e)
	var w: Dictionary = projeto.mundos[mundo_id]
	if cid == "":
		# solta, mas dentro do contorno de uma cópia: pode passar a fazer parte dela
		var p0: Variant = e.get("props", {}).get("posicao")
		var dentro := CowCarimbo.copia_em(w, projeto.carimbos, Vector2(p0.x, p0.z)) if p0 is Vector3 else ""
		if dentro != "":
			var nome_c := str(projeto.carimbos.get(str(CowCarimbo.copias_de(w)[dentro].get("carimbo", "")), {}).get("nome", ""))
			_dir.add_child(CowTema.secao("Carimbo ligado"))
			_dir.add_child(CowTema.explica("Está dentro de uma cópia de \"%s\", mas não faz parte dela." % nome_c))
			_botao_dir("Fazer parte desta cópia", "Ela vai para o carimbo quando esta cópia for mandada para ele", func() -> void:
				_lembrar()
				CowCarimbo.juntar(w, e, dentro)
				mudou.emit()
				_mostrar_dir())
		return
	var info: Dictionary = CowCarimbo.copias_de(w).get(cid, {})
	var id := str(info.get("carimbo", ""))
	if info.is_empty() or not projeto.carimbos.has(id):
		return
	var c: Dictionary = projeto.carimbos[id]
	_dir.add_child(CowTema.secao("Carimbo ligado"))
	var outras := CowCarimbo.quantas_copias(w, id) - 1
	_dir.add_child(CowTema.explica("Faz parte de uma cópia de \"%s\" (mais %d neste mundo). Mexa nesta cópia (mova, apague, ponha coisas dentro do contorno) e mande para o carimbo: as outras mudam juntas." % [str(c.get("nome", id)), outras]))
	_botao_dir("Mandar esta cópia para o carimbo", "O carimbo fica igual a esta cópia, e todas as outras cópias se refazem", func() -> void:
		_lembrar()
		var n := CowCarimbo.guardar_copia(w, c, cid)
		var r := CowCarimbo.atualizar_copias(w, c, cid)
		_escolhido = -1
		_sincronizar()
		mudou.emit()
		_mostrar_dir()
		recado.emit("Carimbo \"%s\" agora tem %d coisas; %d outras cópias mudaram junto." % [str(c.get("nome", id)), n, r]))
	_botao_dir("Desfazer o que mudei nesta cópia", "Põe esta cópia de novo do jeito que o carimbo está", func() -> void:
		_lembrar()
		var guarda: Dictionary = CowCarimbo.copias_de(w).duplicate()
		# refaz só esta: as outras saem da conta por um instante
		for k: String in guarda:
			if k != cid:
				CowCarimbo.copias_de(w).erase(k)
		CowCarimbo.atualizar_copias(w, c)
		for k: String in guarda:
			CowCarimbo.copias_de(w)[k] = guarda[k]
		_escolhido = -1
		_sincronizar()
		mudou.emit()
		_mostrar_dir())
	_botao_dir("Soltar só esta coisa", "Ela fica como está e não muda mais com o carimbo", func() -> void:
		_lembrar()
		e.erase("carimbo")
		mudou.emit()
		_mostrar_dir())
	_botao_dir("Soltar a cópia toda", "As coisas desta cópia ficam como estão e não acompanham mais o carimbo", func() -> void:
		_lembrar()
		CowCarimbo.soltar_copia(w, cid)
		mudou.emit()
		_mostrar_dir())


# --- construir -----------------------------------------------------------------------

func _encaixar(v: Vector2) -> Vector2:
	if grade <= 0.0:
		return v
	return Vector2(snappedf(v.x, grade), snappedf(v.y, grade))


func _painel_construir_esq() -> void:
	_esq_extra.add_child(CowTema.titulo("O que construir"))
	var gm := GridContainer.new()
	gm.columns = 3
	_esq_extra.add_child(gm)
	for md: Array in MODOS_CONSTRUIR:
		var b := CowTema.botao(md[1], md[2])
		b.toggle_mode = true
		b.button_pressed = md[0] == modo_construir
		b.pressed.connect(func() -> void:
			modo_construir = md[0]
			escolher_ferramenta(F.CONSTRUIR))
		gm.add_child(b)
	var ha := HBoxContainer.new()
	ha.add_child(CowTema.rotulo("Andar", 13, CowTema.APAGADO))
	var sa := SpinBox.new()
	sa.min_value = -5
	sa.max_value = 30
	sa.value = andar
	sa.tooltip_text = "0 = térreo; 1 = primeiro andar; -1 = subsolo"
	sa.value_changed.connect(func(v: float) -> void:
		andar = int(v)
		_sincronizar())
	ha.add_child(sa)
	_esq_extra.add_child(ha)
	var cv := CheckBox.new()
	cv.text = "Ver só até este andar"
	cv.button_pressed = ver_um_andar
	cv.toggled.connect(func(on: bool) -> void:
		ver_um_andar = on
		_sincronizar())
	_esq_extra.add_child(cv)
	var dob := CowTema.dobravel("Mais")
	_esq_extra.add_child(dob[0])
	var m: VBoxContainer = dob[1]
	_deslizante(m, "Pé-direito", "Altura de cada andar (e das paredes)", altura_andar, 2.0, 8.0, 0.1, func(v: float) -> void: altura_andar = v)
	_deslizante(m, "Espessura", "Espessura das paredes", espessura, 0.05, 1.5, 0.05, func(v: float) -> void: espessura = v)
	_deslizante(m, "Telhado", "Inclinação do telhado (1 = 45 graus)", inclinacao, 0.1, 2.0, 0.05, func(v: float) -> void: inclinacao = v)
	var og := OptionButton.new()
	var grades := [0.0, 0.25, 0.5, 1.0, 2.0]
	for g: float in grades:
		og.add_item("Grade livre" if g == 0.0 else "Grade de %s m" % str(g))
	og.select(grades.find(grade))
	og.tooltip_text = "As pontas encaixam nesta grade"
	og.item_selected.connect(func(i: int) -> void: grade = grades[i])
	m.add_child(og)
	var cn := CheckBox.new()
	cn.text = "Nivelar o chão embaixo"
	cn.tooltip_text = "Salas e pisos no térreo deixam o chão plano embaixo"
	cn.button_pressed = nivelar_chao
	cn.toggled.connect(func(on: bool) -> void: nivelar_chao = on)
	m.add_child(cn)
	for parte: String in ["parede", "piso", "telhado"]:
		m.add_child(CowTema.rotulo({"parede": "Paredes", "piso": "Piso", "telhado": "Telhado"}[parte], 13, CowTema.AMBAR))
		var hm := HBoxContainer.new()
		m.add_child(hm)
		var om := OptionButton.new()
		om.clip_text = true
		om.custom_minimum_size.x = 90
		var ids := Catalogo.ids()
		for id: int in ids:
			om.add_item(Catalogo.material(id)["nome"])
		om.select(ids.find(materiais_con[parte][0]))
		om.item_selected.connect(func(i: int) -> void: materiais_con[parte][0] = ids[i])
		hm.add_child(om)
		var ot := OptionButton.new()
		ot.clip_text = true
		ot.custom_minimum_size.x = 90
		var ts := Catalogo.indices_tintas()
		for i: int in ts:
			ot.add_item(Catalogo.tinta(i)["nome"])
		ot.select(ts.find(materiais_con[parte][1]))
		ot.item_selected.connect(func(i: int) -> void: materiais_con[parte][1] = ts[i])
		hm.add_child(ot)


func _painel_construir_dir() -> void:
	_dir.add_child(CowTema.titulo("Construir"))
	_dir.add_child(CowTema.explica("Cada parte (parede, piso, telhado, porta, janela, escada) é uma coisa do mundo: dá para escolher, mudar os valores, apagar, copiar e pôr regras nela (estruturas que quebram, portas trancadas)."))
	_dir.add_child(CowTema.explica("Andares: troque o Andar à esquerda; com \"Ver só até este andar\" os de cima somem enquanto você constrói. No jogo, o telhado e os andares de cima somem quando o jogador entra."))
	_dir.add_child(CowTema.explica("Para reaproveitar uma casa pronta: Selecionar área › Virar carimbo."))
	_dir.add_child(CowTema.explica("Nas regras: caixinhas do grupo Construção (Construir parede, piso, telhado, Abrir porta ou janela, Cabe aqui?) servem para geradores de casas ou para o jogador construir, com os custos que você inventar."))
	var n := 0
	for e: Dictionary in _entidades():
		if camada_de(e) == "Construções":
			n += 1
	_dir.add_child(CowTema.rotulo("%d partes de construção neste mundo." % n, 13, CowTema.APAGADO))


func _nova_parte(modelo: String, props: Dictionary) -> void:
	_entidades().append({"modelo": modelo, "nome": "", "props": props})


func _construir_clique(p: Vector3) -> void:
	CowConstrucao.preparar(projeto)
	vista.esquecer_modelos()
	var y0 := andar * altura_andar
	match modo_construir:
		"porta", "janela":
			var melhor := -1
			var md := 1.5
			for i in _entidades().size():
				var e: Dictionary = _entidades()[i]
				if projeto.resolver_modelo(str(e.get("modelo", ""))) != "parede":
					continue
				var pr: Dictionary = e.get("props", {})
				var pos: Vector3 = pr.get("posicao", Vector3.ZERO)
				if absf(pos.y - y0) > 0.5:
					continue
				var g := deg_to_rad(float(pr.get("giro", 0.0)))
				var u := Vector2(cos(g), -sin(g))
				var rel := Vector2(p.x - pos.x, p.z - pos.z)
				var L := float(pr.get("comprimento", 4.0))
				var d := absf(rel.dot(Vector2(-u.y, u.x)))
				if absf(rel.dot(u)) <= L * 0.5 and d < md:
					md = d
					melhor = i
			if melhor < 0:
				recado.emit("Clique em cima de uma parede deste andar.")
				return
			var w: Dictionary = _entidades()[melhor]
			var r := CowConstrucao.abrir(projeto, w["props"], p, modo_construir)
			if r.is_empty():
				recado.emit("Não cabe aqui: muito perto da ponta ou de outra porta/janela.")
				return
			w["props"]["aberturas"] = r["aberturas"]
			_nova_parte(r["modelo"], r["props"])
		"escada":
			var q := _encaixar(Vector2(p.x, p.z))
			_nova_parte("escada", {"posicao": Vector3(q.x, y0, q.y), "giro": escada_giro, "altura": altura_andar,
				"comprimento": altura_andar * 1.3, "material": float(materiais_con["piso"][0]), "tinta": float(materiais_con["piso"][1])})
		_:
			_con_a = _encaixar(Vector2(p.x, p.z))
			_con_b = _con_a
			return
	_terminar()


func _construir_arraste() -> void:
	var a: Vector2 = _con_a
	var b: Vector2 = _con_b if _con_b != null else _con_a
	_con_a = null
	_con_b = null
	var y0 := andar * altura_andar
	var mn := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var mx := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	var tam := mx - mn
	var c := (mn + mx) * 0.5
	var mp: Array = materiais_con["parede"]
	var mpi: Array = materiais_con["piso"]
	var mt: Array = materiais_con["telhado"]
	if modo_construir == "parede":
		var d := b - a
		if d.length() < 0.3:
			recado.emit("Arraste de uma ponta da parede até a outra.")
			return
		_nova_parte("parede", {"posicao": Vector3((a.x + b.x) * 0.5, y0, (a.y + b.y) * 0.5), "giro": rad_to_deg(atan2(-d.y, d.x)), "comprimento": d.length(),
			"altura": altura_andar, "espessura": espessura, "material": float(mp[0]), "tinta": float(mp[1])})
		_terminar()
		return
	if tam.x < 0.9 or tam.y < 0.9:
		recado.emit("Arraste um retângulo de pelo menos 1 por 1 metro.")
		return
	if nivelar_chao and andar == 0 and modo_construir != "telhado":
		var h := _terreno.nivelar_regiao(mn, mx)
		_malha_suja = true
		recado.emit("Chão nivelado em %.1f m embaixo da construção." % h)
	match modo_construir:
		"piso", "sala":
			_nova_parte("piso", {"posicao": Vector3(c.x, y0, c.y), "largura": tam.x, "fundo": tam.y, "material": float(mpi[0]), "tinta": float(mpi[1])})
			if modo_construir == "sala":
				var t := espessura
				for lado: Array in [[Vector2(c.x, mn.y), 0.0, tam.x + t], [Vector2(c.x, mx.y), 0.0, tam.x + t], [Vector2(mn.x, c.y), 90.0, tam.y - t], [Vector2(mx.x, c.y), 90.0, tam.y - t]]:
					var pc: Vector2 = lado[0]
					_nova_parte("parede", {"posicao": Vector3(pc.x, y0, pc.y), "giro": lado[1], "comprimento": lado[2], "altura": altura_andar,
						"espessura": t, "material": float(mp[0]), "tinta": float(mp[1])})
		"telhado":
			var largo := tam.x >= tam.y
			_nova_parte("telhado", {"posicao": Vector3(c.x, y0 + altura_andar, c.y), "giro": 0.0 if largo else 90.0,
				"largura": tam.x if largo else tam.y, "fundo": tam.y if largo else tam.x, "inclinacao": inclinacao, "material": float(mt[0]), "tinta": float(mt[1])})
	_terminar()



# --- construção modular (encaixe) --------------------------------------------------------

## A caixa (meia largura x, meia altura y, meio fundo z) de uma peça de um modelo com um giro.
func _meia_caixa(modelo: String, giro: float, tamanho := 1.0) -> Vector3:
	var peca := str(vista._herdado(modelo, "aparencia"))
	var mm := CowMalhas.da_peca(projeto, peca) if peca != "" and not peca.begins_with("@") else []
	if mm.is_empty():
		return Vector3(0.5, 0.5, 0.5)
	var bb: AABB = mm[1]
	var h := bb.size * 0.5 * tamanho
	if int(round(giro / 90.0)) % 2 != 0:
		h = Vector3(h.z, h.y, h.x)
	return h


## Os pontos de conexão de um modelo (CowConstrucao.conexoes).
func _conexoes(modelo: String) -> Array:
	return CowConstrucao.conexoes(projeto, modelo)


## A posição em que um ponto de conexão da peça nova gruda no de uma vizinha, ou null.
func _por_conexao(modelo: String, p: Vector3, giro: float) -> Variant:
	var viz: Array = _entidades().map(func(e: Dictionary) -> Array: return [projeto.resolver_modelo(str(e.get("modelo", ""))), e.get("props", {})])
	return CowConstrucao.por_conexao(projeto, modelo, p, giro, viz, func(x: float, z: float) -> float: return _terreno.altura_em(x, z))


## Onde a peça fica: na grade e, se tiver vizinha perto, encostada nela (face com face, alinhada).
func _posicao_encaixada(modelo: String, p: Vector3) -> Vector3:
	var pc: Variant = _por_conexao(modelo, p, giro_pecas)
	if pc != null:
		return pc
	var g := maxf(grade_pecas, 0.05)
	var r := Vector3(snappedf(p.x, g), p.y, snappedf(p.z, g))
	var minha := _meia_caixa(modelo, giro_pecas)
	var melhor := INF
	var alvo := r
	for e: Dictionary in _entidades():
		var pr: Dictionary = e.get("props", {})
		var q: Variant = pr.get("posicao")
		if not (q is Vector3) or absf(q.y - p.y) > 0.5:
			continue
		var d2 := Vector2(q.x - p.x, q.z - p.z)
		if d2.length() > 4.0:
			continue
		var mid := projeto.resolver_modelo(str(e.get("modelo", "")))
		var dela := _meia_caixa(mid, float(pr.get("giro", 0.0)), float(pr.get("tamanho", 1.0)) if pr.get("tamanho") is float else 1.0)
		var cand: Vector3
		if absf(d2.x) / maxf(dela.x + minha.x, 0.01) > absf(d2.y) / maxf(dela.z + minha.z, 0.01):
			cand = Vector3(q.x - signf(d2.x) * (dela.x + minha.x), p.y, q.z)
		else:
			cand = Vector3(q.x, p.y, q.z - signf(d2.y) * (dela.z + minha.z))
		var dist := Vector2(cand.x - p.x, cand.z - p.z).length()
		if dist < melhor and dist < maxf(minha.x, minha.z) * 1.5:
			melhor = dist
			alvo = cand
	return alvo



# --- regiões ----------------------------------------------------------------------------

func _regioes() -> Array:
	var w: Dictionary = projeto.mundos[mundo_id]
	if not (w.get("regioes") is Array):
		w["regioes"] = []
	return w["regioes"]


func _regiao_arraste() -> void:
	var a: Vector2 = _reg_a
	var b: Vector2 = _reg_b if _reg_b != null else _reg_a
	_reg_a = null
	_reg_b = null
	var regs := _regioes()
	if a.distance_to(b) < 0.4:
		# clique: escolhe a região de cima que tem o ponto
		regiao_escolhida = -1
		var melhor := -INF
		for i in regs.size():
			if CowRegiao.contem(regs[i], a) and float(regs[i].get("prioridade", 0.0)) > melhor:
				melhor = float(regs[i].get("prioridade", 0.0))
				regiao_escolhida = i
		escolher_ferramenta(F.REGIAO)
		return
	var nome := "Região %d" % (regs.size() + 1)
	regs.append(CowRegiao.nova(CowProjeto.id_de(nome, {}), nome, forma_regiao, [[a.x, a.y], [b.x, b.y]]))
	regiao_escolhida = regs.size() - 1
	mudou.emit()
	escolher_ferramenta(F.REGIAO)


func _painel_regiao() -> void:
	_dir.add_child(CowTema.titulo("Região"))
	var regs := _regioes()
	if regiao_escolhida < 0 or regiao_escolhida >= regs.size():
		_dir.add_child(CowTema.explica("Regiões são áreas com nome e valores seus: uma cidade, um reino, uma zona de combate, uma floresta mágica. As regras sabem quando alguém entra ou sai (\"Ao entrar na região\") e leem os valores (\"Valor da região\"). Arraste no mapa para desenhar uma."))
		return
	var r: Dictionary = regs[regiao_escolhida]
	_dir.add_child(CowPainelModelo._campo_texto(str(r.get("nome", "")), func(t: String) -> void:
		if t.strip_edges() != "":
			r["nome"] = t.strip_edges()
			_sobre.queue_redraw()
			mudou.emit(), 200, "Nome da região (as regras usam este nome)"))
	_botoes_teste({"tipo": "regiao", "regiao": r}, "▶ Testar só esta região", "Joga o mundo só com o que está dentro dela (o resto fica de fora); quem a câmera segue começa no meio dela")
	_deslizante(_dir, "Prioridade", "Quando regiões se sobrepõem, a de prioridade maior vem primeiro", float(r.get("prioridade", 0.0)), -10.0, 10.0, 1.0, func(v: float) -> void:
		r["prioridade"] = v
		mudou.emit())
	_dir.add_child(CowTema.explica("Altura: para a região ser uma caixa (o andar de cima, o porão, o céu sobre a cidade). Metros acima do chão; \"até\" 0 = sem limite."))
	_deslizante(_dir, "Altura: de", "A região começa tantos metros acima do chão", float(r.get("baixo", 0.0)), 0.0, 60.0, 0.5, func(v: float) -> void:
		r["baixo"] = v
		mudou.emit())
	_deslizante(_dir, "Altura: até", "A região vai até tantos metros acima do chão (0 = sem limite)", float(r.get("alto", 0.0)), 0.0, 120.0, 0.5, func(v: float) -> void:
		r["alto"] = v
		mudou.emit())
	var cp := CheckBox.new()
	cp.text = "Protegida (a geração não mexe aqui)"
	cp.tooltip_text = "Para guardar o que você fez à mão quando gerar ou regenerar o mundo"
	cp.button_pressed = bool(r.get("protegida", false))
	cp.toggled.connect(func(on: bool) -> void:
		r["protegida"] = on
		_sobre.queue_redraw()
		mudou.emit())
	_dir.add_child(cp)
	_dir.add_child(CowTema.secao("Valores da região"))
	_dir.add_child(CowTema.explica("Invente o que quiser: temperatura, perigo, dono, música, gravidade..."))
	var props: Dictionary = r.get("props", {})
	r["props"] = props
	for k: String in props.keys():
		var h := HBoxContainer.new()
		var ln := CowTema.rotulo(k, 13)
		ln.custom_minimum_size.x = 100
		h.add_child(ln)
		var cv := CowPainelModelo._campo_texto(CowTipos.texto(props[k]), func(t: String) -> void:
			props[k] = t.replace(",", ".").to_float() if t.replace(",", ".").is_valid_float() else t
			mudou.emit(), 110)
		h.add_child(cv)
		var bx := CowTema.botao("✕", "Tirar este valor")
		bx.pressed.connect(func() -> void:
			props.erase(k)
			mudou.emit()
			_mostrar_dir())
		h.add_child(bx)
		_dir.add_child(h)
	var hn := HBoxContainer.new()
	var nn := LineEdit.new()
	nn.placeholder_text = "nome do valor"
	nn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hn.add_child(nn)
	var bn := CowTema.botao("+", "Pôr um valor novo nesta região")
	bn.pressed.connect(func() -> void:
		if nn.text.strip_edges() != "":
			props[nn.text.strip_edges()] = 0.0
			mudou.emit()
			_mostrar_dir())
	hn.add_child(bn)
	_dir.add_child(hn)
	_botao_dir("Apagar região", "", func() -> void:
		regs.remove_at(regiao_escolhida)
		regiao_escolhida = -1
		mudou.emit()
		escolher_ferramenta(F.REGIAO))


# --- gerar --------------------------------------------------------------------------------

## As regras do Mundo que têm "Ao gerar o mundo".
func _regras_de_gerar() -> Array:
	var r := []
	for rid: String in projeto.regras_de(CowProjeto.MUNDO):
		var g: CowGrafo = projeto.regras.get(rid)
		if g and g.nos.values().any(func(n: Dictionary) -> bool: return n["op"] == "ev.gerar"):
			r.append(g)
	return r


func _painel_gerar() -> void:
	_dir.add_child(CowTema.titulo("Gerar"))
	var regras := _regras_de_gerar()
	if regras.is_empty():
		_dir.add_child(CowTema.explica("Gerar usa regras suas: no espaço Lógica, uma regra do Mundo com \"Ao gerar o mundo\" e as caixinhas de Terreno (Para cada casa do chão, Ruído, Mudar altura, Pintar o chão, Usar pincel, Usar carimbo)."))
		_botao_dir("Criar um gerador para começar", "Cria uma regra simples (morros, lagos, pedras e árvores) para você mudar como quiser", func() -> void:
			_gerador_exemplo()
			_mostrar_dir())
		return
	_dir.add_child(CowTema.explica("Regras que geram: " + ", ".join(regras.map(func(g: CowGrafo) -> String: return g.nome)) + ". Mude-as no espaço Lógica."))
	var hs := HBoxContainer.new()
	hs.add_child(CowTema.rotulo("Semente", 13, CowTema.APAGADO))
	var sp := SpinBox.new()
	sp.min_value = 0
	sp.max_value = 999999
	sp.value = semente_gerar
	sp.tooltip_text = "A mesma semente gera o mesmo mundo"
	sp.value_changed.connect(func(v: float) -> void: semente_gerar = int(v))
	hs.add_child(sp)
	var bs := CowTema.botao("Sortear", "")
	bs.pressed.connect(func() -> void:
		semente_gerar = randi() % 1000000
		_mostrar_dir())
	hs.add_child(bs)
	_dir.add_child(hs)
	var cl := CheckBox.new()
	cl.text = "Tirar as coisas antes (fora das protegidas)"
	cl.button_pressed = limpar_antes
	cl.toggled.connect(func(on: bool) -> void: limpar_antes = on)
	_dir.add_child(cl)
	var wg: Dictionary = projeto.mundos[mundo_id]
	if CowMundoAberto.ligado(wg) and not (wg.get("guardadas", {}) as Dictionary).is_empty():
		_botao_dir("Esquecer as %d regiões guardadas" % (wg["guardadas"] as Dictionary).size(), "Depois de mudar a semente ou as regras: as regiões fora daqui nascem de novo quando você (ou o jogador) chegar nelas. O que você fez à mão nelas some.", func() -> void:
			wg["guardadas"] = {}
			mudou.emit()
			_mostrar_dir())
	_botao_dir("Gerar o mundo todo", "Ctrl+Z desfaz", func() -> void: _gerar(Rect2()))
	var ret := _area_rect()
	if ret.size != Vector2.ZERO:
		_botao_dir("Gerar só na área marcada (%.0f × %.0f m)" % [ret.size.x, ret.size.y], "A área marcada com Selecionar área", func() -> void: _gerar(ret))
	else:
		_dir.add_child(CowTema.explica("Para gerar só um pedaço: marque uma área com \"Selecionar área\" e volte aqui."))
	var prot := _regioes().filter(func(r: Dictionary) -> bool: return r.get("protegida", false)).size()
	_dir.add_child(CowTema.explica("Regiões protegidas: %d (desenhe em Regiões e marque \"Protegida\" para guardar o que você fez à mão)." % prot))


## Biomas: a lista, o bioma escolhido (chão, clima, relevo, vegetação, criaturas, som, propriedades),
## pintar e gerar.
var bioma_id := ""


func _painel_biomas() -> void:
	_dir.add_child(CowTema.titulo("Biomas"))
	if projeto.biomas.is_empty():
		_dir.add_child(CowTema.explica("Um bioma é um tipo de lugar seu: chão, relevo, clima (onde ele nasce), vegetação, criaturas que aparecem perto do jogador (de dia ou de noite), som de fundo e propriedades suas (a Floresta Temporal com o tempo mais lento). Comece com alguns e mude tudo."))
		_botao_dir("Começar com 5 biomas de exemplo", "Floresta, Campo, Deserto, Montanha e Neve (você muda tudo depois)", func() -> void:
			for b: Dictionary in CowBioma.exemplos():
				projeto.biomas[b["id"]] = b
			bioma_id = "floresta"
			mudou.emit()
			_mostrar_dir())
	var hl := HFlowContainer.new()
	for k: String in projeto.biomas:
		var b2: Dictionary = projeto.biomas[k]
		var cor := Color.from_string(str(b2.get("cor", "#4f8a4b")), Color.GRAY)
		var bt := CowTema.botao(("● " if k == bioma_id else "") + str(b2.get("nome", k)), "Escolher para pintar e mudar", cor)
		if cor.get_luminance() < 0.45:
			bt.add_theme_color_override("font_color", Color.WHITE)
		bt.pressed.connect(func() -> void:
			bioma_id = k
			_mostrar_dir())
		hl.add_child(bt)
	var bn := CowTema.botao("+ Bioma", "")
	bn.pressed.connect(func() -> void:
		var id := CowProjeto.id_de("Bioma", projeto.biomas)
		projeto.biomas[id] = CowBioma.novo(id, "Bioma %d" % (projeto.biomas.size() + 1))
		bioma_id = id
		mudou.emit()
		_mostrar_dir())
	hl.add_child(bn)
	_dir.add_child(hl)
	if _mouse_chao is Vector3:
		var aqui := _terreno.bioma_em(_mouse_chao.x, _mouse_chao.z)
		_dir.add_child(CowTema.rotulo("Aqui: " + (str(projeto.biomas.get(aqui, {}).get("nome", aqui)) if aqui != "" else "sem bioma"), 12, CowTema.APAGADO))
	if not projeto.biomas.is_empty():
		_botao_dir("Gerar o mundo com os biomas", "Cria (se falta) a regra \"Gerar biomas\" no Mundo e gera: clima, chão, relevo e vegetação de cada bioma. Ctrl+Z desfaz.", func() -> void:
			_regra_biomas()
			_gerar(Rect2()))
	if not projeto.biomas.has(bioma_id):
		_painel_climas_projeto()
		return
	var b: Dictionary = projeto.biomas[bioma_id]
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowPainelModelo._campo_texto(str(b.get("nome", "")), func(t: String) -> void:
		if t.strip_edges() != "":
			b["nome"] = t.strip_edges()
			mudou.emit(), 200, "O nome do bioma (as regras usam: \"Bioma em\", \"Ao entrar num bioma\")"))
	var hc := HBoxContainer.new()
	hc.add_child(CowTema.rotulo("Cor no mapa", 13, CowTema.APAGADO))
	var cp := ColorPickerButton.new()
	cp.color = Color.from_string(str(b.get("cor", "#4f8a4b")), Color.GRAY)
	cp.custom_minimum_size = Vector2(60, 28)
	cp.color_changed.connect(func(c: Color) -> void:
		b["cor"] = "#" + c.to_html(false)
		mudou.emit())
	hc.add_child(cp)
	var oc := OptionButton.new()
	for i in CowTerreno.TIPOS.size():
		oc.add_item(str(CowTerreno.TIPOS[i]["nome"]))
	oc.select(clampi(int(b.get("chao", 0)), 0, CowTerreno.TIPOS.size() - 1))
	oc.tooltip_text = "O chão do bioma"
	oc.item_selected.connect(func(i: int) -> void:
		b["chao"] = i
		mudou.emit())
	hc.add_child(oc)
	_dir.add_child(hc)
	_deslizante(_dir, "Temperatura", "Onde ele nasce no clima: 0 = frio, 1 = quente", float(b.get("temperatura", 0.5)), 0.0, 1.0, 0.05, func(v: float) -> void:
		b["temperatura"] = v
		mudou.emit())
	_deslizante(_dir, "Umidade", "0 = seco, 1 = úmido", float(b.get("umidade", 0.5)), 0.0, 1.0, 0.05, func(v: float) -> void:
		b["umidade"] = v
		mudou.emit())
	var rel: Dictionary = b.get("relevo", {})
	b["relevo"] = rel
	_deslizante(_dir, "Altura", "A altura do chão no meio do bioma (m)", float(rel.get("altura", 0.0)), -5.0, 15.0, 0.5, func(v: float) -> void:
		rel["altura"] = v
		mudou.emit())
	_deslizante(_dir, "Morros", "Quanto o chão sobe e desce (m)", float(rel.get("variacao", 1.5)), 0.0, 15.0, 0.5, func(v: float) -> void:
		rel["variacao"] = v
		mudou.emit())
	_deslizante(_dir, "Largura", "De quantos em quantos metros os morros mudam", float(rel.get("escala", 30.0)), 4.0, 120.0, 2.0, func(v: float) -> void:
		rel["escala"] = v
		mudou.emit())
	var mods: Array = projeto.modelos.keys().filter(func(k2: String) -> bool: return k2 != CowProjeto.MUNDO)
	var nomes_mod: Array = mods.map(func(k2: String) -> String: return str(projeto.modelos[k2]["nome"]))
	_dir.add_child(CowTema.secao("Vegetação e coisas"))
	var veg: Array = b.get("vegetacao", [])
	b["vegetacao"] = veg
	for i2 in veg.size():
		var v: Dictionary = veg[i2]
		var h := HBoxContainer.new()
		var om := OptionButton.new()
		for n2: String in nomes_mod:
			om.add_item(n2)
		om.select(maxi(nomes_mod.find(str(v.get("modelo", ""))), 0))
		om.item_selected.connect(func(j: int) -> void:
			v["modelo"] = nomes_mod[j]
			mudou.emit())
		om.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(om)
		var sp := SpinBox.new()
		sp.min_value = 0.0
		sp.max_value = 100.0
		sp.step = 0.1
		sp.value = float(v.get("por_100m2", 1.0))
		sp.tooltip_text = "Quantas a cada 100 m² (um quadrado de 10 por 10)"
		sp.value_changed.connect(func(x: float) -> void:
			v["por_100m2"] = x
			mudou.emit())
		h.add_child(sp)
		var bx := CowTema.botao("×", "")
		bx.pressed.connect(func() -> void:
			veg.remove_at(i2)
			mudou.emit()
			_mostrar_dir())
		h.add_child(bx)
		_dir.add_child(h)
	if not nomes_mod.is_empty():
		_botao_dir("+ Vegetação", "Árvores, pedras, flores: o que nasce espalhado neste bioma", func() -> void:
			veg.append({"modelo": nomes_mod[0], "por_100m2": 2.0, "chao": -1})
			mudou.emit()
			_mostrar_dir())
	_dir.add_child(CowTema.secao("Criaturas (aparecem perto do jogador)"))
	var cri: Array = b.get("criaturas", [])
	b["criaturas"] = cri
	for i3 in cri.size():
		var c3: Dictionary = cri[i3]
		var h3 := HBoxContainer.new()
		var om3 := OptionButton.new()
		for n3: String in nomes_mod:
			om3.add_item(n3)
		om3.select(maxi(nomes_mod.find(str(c3.get("modelo", ""))), 0))
		om3.item_selected.connect(func(j: int) -> void:
			c3["modelo"] = nomes_mod[j]
			mudou.emit())
		om3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h3.add_child(om3)
		var sq := SpinBox.new()
		sq.min_value = 0
		sq.max_value = 50
		sq.value = int(c3.get("quantas", 2))
		sq.tooltip_text = "Quantas ficam por perto ao mesmo tempo"
		sq.value_changed.connect(func(x: float) -> void:
			c3["quantas"] = int(x)
			mudou.emit())
		h3.add_child(sq)
		var oq := OptionButton.new()
		for q: String in CowBioma.QUANDO:
			oq.add_item(q)
		oq.select(maxi(CowBioma.QUANDO.find(str(c3.get("quando", "sempre"))), 0))
		oq.item_selected.connect(func(j: int) -> void:
			c3["quando"] = CowBioma.QUANDO[j]
			mudou.emit())
		h3.add_child(oq)
		var bx3 := CowTema.botao("×", "")
		bx3.pressed.connect(func() -> void:
			cri.remove_at(i3)
			mudou.emit()
			_mostrar_dir())
		h3.add_child(bx3)
		_dir.add_child(h3)
	if not nomes_mod.is_empty():
		_botao_dir("+ Criatura", "Aparecem perto de quem a câmera segue, neste bioma, longe da vista (e somem quando ficam longe ou fora da hora)", func() -> void:
			cri.append({"modelo": nomes_mod[0], "quantas": 2, "quando": "sempre"})
			mudou.emit()
			_mostrar_dir())
	var hs := HBoxContainer.new()
	hs.add_child(CowTema.rotulo("Som de fundo", 13, CowTema.APAGADO))
	var nomes_som: Array = [""] + projeto.sons.keys().map(func(k3: String) -> String: return str(projeto.sons[k3].get("nome", k3)))
	var osm := OptionButton.new()
	for n4: String in nomes_som:
		osm.add_item(n4 if n4 != "" else "(nenhum)")
	osm.select(maxi(nomes_som.find(str(b.get("som", ""))), 0))
	osm.tooltip_text = "Toca repetindo enquanto quem a câmera segue está neste bioma (vento, grilos, ondas)"
	osm.item_selected.connect(func(j: int) -> void:
		b["som"] = nomes_som[j]
		mudou.emit())
	hs.add_child(osm)
	_dir.add_child(hs)
	_luz_e_ar_bioma(b)
	_dir.add_child(CowTema.secao("Propriedades suas"))
	var props: Dictionary = b.get("propriedades", {})
	b["propriedades"] = props
	for pk: String in props.keys():
		var hp := HBoxContainer.new()
		hp.add_child(CowTema.rotulo(pk, 13))
		var lv := LineEdit.new()
		lv.text = CowTipos.texto(props[pk])
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.text_changed.connect(func(x: String) -> void:
			props[pk] = x.replace(",", ".").to_float() if x.replace(",", ".").is_valid_float() else x
			mudou.emit())
		hp.add_child(lv)
		var bxp := CowTema.botao("×", "")
		bxp.pressed.connect(func() -> void:
			props.erase(pk)
			mudou.emit()
			_mostrar_dir())
		hp.add_child(bxp)
		_dir.add_child(hp)
	var hnp := HBoxContainer.new()
	var ln := LineEdit.new()
	ln.placeholder_text = "nome da propriedade (frio, perigo, tempo...)"
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hnp.add_child(ln)
	var bnp := CowTema.botao("+", "As regras leem com \"Valor do bioma\"")
	bnp.pressed.connect(func() -> void:
		if ln.text.strip_edges() != "":
			props[ln.text.strip_edges()] = 0.0
			mudou.emit()
			_mostrar_dir())
	hnp.add_child(bnp)
	_dir.add_child(hnp)
	_botao_dir("Apagar este bioma", "", func() -> void:
		projeto.biomas.erase(bioma_id)
		bioma_id = ""
		mudou.emit()
		_mostrar_dir())
	_painel_climas_projeto()


## A regra do Mundo que gera com os biomas (Ao gerar o mundo -> Gerar biomas), criada se falta.
func _regra_biomas() -> void:
	for g0: CowGrafo in _regras_de_gerar():
		for no: Dictionary in g0.nos.values():
			if str(no.get("op", "")) == "ter.gerar_biomas":
				return
	var g := CowGrafo.new()
	g.id = CowProjeto.id_de("Gerar biomas", projeto.regras)
	g.nome = "Gerar biomas"
	g.descricao = "Gera clima, chão, relevo e vegetação com os biomas do espaço Mundo › Biomas. Ponha mais coisas depois (rios, vilas)."
	var ev := g.novo_no("ev.gerar", {}, Vector2(0, 0))
	var gb := g.novo_no("ter.gerar_biomas", {}, Vector2(280, 0))
	g.ligar(ev, "então", gb, ">")
	g.ligar(ev, "canto_a", gb, "canto_a")
	g.ligar(ev, "canto_b", gb, "canto_b")
	g.ligar(ev, "semente", gb, "semente")
	projeto.regras[g.id] = g
	var m: Dictionary = projeto.modelos[CowProjeto.MUNDO]
	if not (m["regras"] as Array).has(g.id):
		m["regras"].append(g.id)
	mudou.emit()
	recado.emit("Regra \"Gerar biomas\" criada no Mundo (espaço Lógica). Gerando...")


## Mundo aberto: ligar, andar a janela do editor, onde o jogo começa.
var _aberto_tam := 64
var _aberto_raio := 2


func _painel_aberto(w: Dictionary) -> void:
	_dir.add_child(CowTema.titulo("Mundo aberto"))
	if not CowMundoAberto.ligado(w):
		_dir.add_child(CowTema.explica("Para mundos maiores que a memória: o mundo vira regiões quadradas, e só as que estão em volta do jogador ficam carregadas. As outras dormem no disco com o que mudou, e as que ninguém fez nascem das suas regras \"Ao gerar o mundo\" quando o jogador chega."))
		var h := HBoxContainer.new()
		h.add_child(CowTema.rotulo("Região", 13, CowTema.APAGADO))
		var ot := OptionButton.new()
		for tam: int in CowMundoAberto.TAMANHOS:
			ot.add_item("%d m" % tam)
		ot.select(CowMundoAberto.TAMANHOS.find(_aberto_tam))
		ot.item_selected.connect(func(i: int) -> void: _aberto_tam = CowMundoAberto.TAMANHOS[i])
		ot.tooltip_text = "O lado de cada região"
		h.add_child(ot)
		h.add_child(CowTema.rotulo("Em volta", 13, CowTema.APAGADO))
		var sr := SpinBox.new()
		sr.min_value = 1
		sr.max_value = 4
		sr.value = _aberto_raio
		sr.tooltip_text = "Quantas regiões ficam carregadas para cada lado do jogador (2 = 5 × 5 regiões)"
		sr.value_changed.connect(func(v: float) -> void: _aberto_raio = int(v))
		h.add_child(sr)
		_dir.add_child(h)
		_botao_dir("Fazer este mundo aberto", "O chão de agora fica no meio da região do começo; o resto é gerado ou plano", func() -> void:
			w["terreno"] = _terreno.para_json()
			CowMundoAberto.ligar(projeto, mundo_id, _aberto_tam, _aberto_raio)
			abrir_mundo(mundo_id)
			mudou.emit()
			recado.emit("Mundo aberto: regiões de %d m, %d × %d carregadas em volta do jogador." % [_aberto_tam, 2 * _aberto_raio + 1, 2 * _aberto_raio + 1]))
		return
	var c := CowMundoAberto.config(w)
	var tam := int(c["regiao"])
	var r := int(c["raio"])
	var ce := CowMundoAberto.v2i(c.get("centro", [0, 0]))
	var co := CowMundoAberto.v2i(c.get("comeco", [0, 0]))
	var g: Dictionary = w.get("guardadas", {})
	_dir.add_child(CowTema.explica("Regiões de %d m. Aqui aparecem %d × %d regiões em volta da região %d, %d (no jogo, em volta do jogador). Feitas e guardadas fora daqui: %d. O jogo começa na região %d, %d." % [tam, 2 * r + 1, 2 * r + 1, ce.x, ce.y, g.size(), co.x, co.y]))
	var grade := GridContainer.new()
	grade.columns = 3
	for par: Array in [["", Vector2i.ZERO], ["▲", Vector2i(0, -1)], ["", Vector2i.ZERO], ["◀", Vector2i(-1, 0)], ["•", Vector2i.ZERO], ["▶", Vector2i(1, 0)], ["", Vector2i.ZERO], ["▼", Vector2i(0, 1)], ["", Vector2i.ZERO]]:
		if str(par[0]) == "":
			grade.add_child(Control.new())
			continue
		var b := CowTema.botao(str(par[0]), "Andar a parte do mundo que aparece aqui uma região (%d m)" % tam if par[1] != Vector2i.ZERO else "Ir para a região do começo do jogo")
		b.custom_minimum_size = Vector2(44, 34)
		var d: Vector2i = par[1]
		b.pressed.connect(func() -> void: _mover_janela(co if d == Vector2i.ZERO else ce + d))
		grade.add_child(b)
	_dir.add_child(grade)
	var hi := HBoxContainer.new()
	hi.add_child(CowTema.rotulo("Ir para", 13, CowTema.APAGADO))
	var si := SpinBox.new()
	si.min_value = -100000
	si.max_value = 100000
	si.value = ce.x
	si.tooltip_text = "Região (leste-oeste)"
	hi.add_child(si)
	var sj := SpinBox.new()
	sj.min_value = -100000
	sj.max_value = 100000
	sj.value = ce.y
	sj.tooltip_text = "Região (norte-sul)"
	hi.add_child(sj)
	var bi := CowTema.botao("Ir", "")
	bi.pressed.connect(func() -> void: _mover_janela(Vector2i(int(si.value), int(sj.value))))
	hi.add_child(bi)
	_dir.add_child(hi)
	_botao_dir("O jogo começa na região do meio daqui", "O herói e o que há perto dele precisam estar nesta parte do mundo", func() -> void:
		w["aberto"]["comeco"] = [ce.x, ce.y]
		mudou.emit()
		_mostrar_dir())
	_painel_limite(w, c, co)
	_dir.add_child(CowTema.explica("Andar a janela não tem Ctrl+Z (o que saiu fica guardado). Regiões novas usam a semente %d das regras de gerar. Modelos com \"Nunca dorme\" (no painel do modelo) ficam sempre carregados." % int(c.get("semente", 1))))
	_botao_dir("Voltar a ser um mundo comum", "O chão fica só a parte que aparece aqui (as regiões guardadas não somem: ligar de novo as traz)", func() -> void:
		CowMundoAberto.desligar(projeto, mundo_id)
		mudou.emit()
		_mostrar_dir())


## O limite do mundo aberto: sem fim, ou largura × comprimento em regiões em volta do começo, com o
## que se vê depois da beira (mar, montanhas, chão vazio). O jogador não passa da beira.
func _painel_limite(w: Dictionary, c: Dictionary, co: Vector2i) -> void:
	var tam := int(c["regiao"])
	var lim := CowMundoAberto.limite_de(c)
	_dir.add_child(CowTema.titulo("Limite do mundo"))
	var ob := OptionButton.new()
	ob.add_item("Sem fim (cresce para sempre)")
	ob.add_item("Com fim (tamanho fixo)")
	ob.select(1 if lim.has_area() else 0)
	ob.tooltip_text = "Com fim: o mundo tem um tamanho, e ninguém passa da beira"
	ob.item_selected.connect(func(i: int) -> void:
		_aplicar_limite(CowMundoAberto.limite_em_volta(co, 5, 5) if i == 1 else [], str(c.get("borda", "mar"))))
	_dir.add_child(ob)
	if not lim.has_area():
		return
	var h := HBoxContainer.new()
	var sl := SpinBox.new()
	sl.min_value = 1
	sl.max_value = 500
	sl.value = lim.size.x
	sl.tooltip_text = "Largura: quantas regiões de leste a oeste"
	h.add_child(sl)
	h.add_child(CowTema.rotulo("×", 13, CowTema.APAGADO))
	var sc := SpinBox.new()
	sc.min_value = 1
	sc.max_value = 500
	sc.value = lim.size.y
	sc.tooltip_text = "Comprimento: quantas regiões de norte a sul"
	h.add_child(sc)
	h.add_child(CowTema.rotulo("regiões", 13, CowTema.APAGADO))
	_dir.add_child(h)
	_dir.add_child(CowTema.explica("= %d × %d m, das regiões %d, %d até %d, %d. O começo do jogo fica no meio." % [lim.size.x * tam, lim.size.y * tam, lim.position.x, lim.position.y, lim.end.x - 1, lim.end.y - 1]))
	var hb := HBoxContainer.new()
	hb.add_child(CowTema.rotulo("Depois da beira", 13, CowTema.APAGADO))
	var obb := OptionButton.new()
	for par: Array in CowMundoAberto.BORDAS:
		obb.add_item(str(par[1]))
		if str(par[0]) == str(c.get("borda", "mar")):
			obb.select(obb.item_count - 1)
	obb.tooltip_text = "O que se vê depois da beira: mar com praia, montanhas que sobem, ou chão vazio. Ninguém passa de qualquer jeito."
	obb.item_selected.connect(func(i: int) -> void:
		_aplicar_limite(w["aberto"]["limite"], str(CowMundoAberto.BORDAS[i][0])))
	hb.add_child(obb)
	_dir.add_child(hb)
	_botao_dir("Mudar o tamanho", "Põe o limite em largura × comprimento regiões em volta do começo", func() -> void:
		_aplicar_limite(CowMundoAberto.limite_em_volta(co, int(sl.value), int(sc.value)), str(c.get("borda", "mar"))))
	_dir.add_child(CowTema.explica("O que ficar fora não se perde: fica guardado e volta se o limite crescer."))


func _aplicar_limite(limite: Array, borda: String) -> void:
	var w: Dictionary = projeto.mundos[mundo_id]
	w["terreno"] = _terreno.para_json()
	var velho: Array = (w["aberto"].get("limite", []) as Array).duplicate()
	w["aberto"]["limite"] = limite
	w["aberto"]["borda"] = borda
	CowMundoAberto.editor_aplicar_limite(projeto, mundo_id, velho)
	abrir_mundo(mundo_id)
	mudou.emit()
	var c := CowMundoAberto.config(w)
	var l := CowMundoAberto.limite_de(c)
	recado.emit("Mundo com fim: %d × %d m." % [l.size.x * int(c["regiao"]), l.size.y * int(c["regiao"])] if l.has_area() else "Mundo sem fim: cresce para todo lado.")


func _mover_janela(para: Vector2i) -> void:
	var w: Dictionary = projeto.mundos[mundo_id]
	w["terreno"] = _terreno.para_json()
	var t0 := Time.get_ticks_msec()
	var n := CowMundoAberto.editor_mover(projeto, mundo_id, para)
	abrir_mundo(mundo_id)
	mudou.emit()
	recado.emit("Região %d, %d no meio (%d ms%s)." % [para.x, para.y, Time.get_ticks_msec() - t0, "; %d regiões novas geradas" % n if n > 0 else ""])


## Gera noutra linha (o Studio não trava): uma janela mostra o andamento e deixa cancelar.
var _geracao := {}


func _gerar(area: Rect2) -> void:
	if not _geracao.is_empty():
		return
	_lembrar()
	var w: Dictionary = projeto.mundos[mundo_id]
	w["terreno"] = _terreno.para_json()
	if CowMundoAberto.ligado(w):
		w["aberto"]["semente"] = semente_gerar  # as regiões novas nascem com a mesma semente
	var prot := _regioes().filter(func(r: Dictionary) -> bool: return r.get("protegida", false))
	var sim := CowGerador.novo_sim(projeto, mundo_id, semente_gerar)
	var th := Thread.new()
	var cobre := ColorRect.new()
	cobre.color = Color(0, 0, 0, 0.45)
	cobre.mouse_filter = Control.MOUSE_FILTER_STOP
	cobre.top_level = true  # por cima do espaço todo, fora da arrumação das colunas
	add_child(cobre)
	cobre.global_position = get_global_rect().position
	cobre.size = size
	var cx := PanelContainer.new()
	cx.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, CowTema.AMBAR, 12, 16, 2))
	cx.custom_minimum_size = Vector2(420, 0)
	cobre.add_child(cx)
	(func() -> void: cx.position = (cobre.size - cx.size) * 0.5).call_deferred()
	var vb := VBoxContainer.new()
	cx.add_child(vb)
	vb.add_child(CowTema.rotulo("Gerando o mundo…", 16))
	var barra := ProgressBar.new()
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.custom_minimum_size.y = 22
	vb.add_child(barra)
	var info := CowTema.rotulo("", 13, CowTema.APAGADO)
	vb.add_child(info)
	var bc := CowTema.botao("Cancelar", "Para a geração; o mundo fica como estava")
	bc.pressed.connect(func() -> void:
		sim.cancelar = true
		bc.disabled = true
		bc.text = "Cancelando…")
	vb.add_child(bc)
	_geracao = {"thread": th, "sim": sim, "area": area, "prot": prot, "cobre": cobre, "barra": barra, "info": info, "t0": Time.get_ticks_msec()}
	var proj := projeto
	var mid := mundo_id
	var sem := semente_gerar
	th.start(func() -> Dictionary: return CowGerador.gerar(proj, mid, sem, area, prot, sim))


## Acompanha a geração (chamado a cada quadro) e aplica o resultado quando ela termina.
func _acompanhar_geracao() -> void:
	if _geracao.is_empty():
		return
	var sim: CowSim = _geracao["sim"]
	var th: Thread = _geracao["thread"]
	(_geracao["barra"] as ProgressBar).value = sim.progresso
	(_geracao["info"] as Label).text = "%d%% · %.1f s · %d caixinhas" % [int(sim.progresso * 100.0), (Time.get_ticks_msec() - int(_geracao["t0"])) / 1000.0, sim.n_caixinhas]
	if th.is_alive():
		return
	var r: Dictionary = th.wait_to_finish()
	var area: Rect2 = _geracao["area"]
	var prot: Array = _geracao["prot"]
	(_geracao["cobre"] as Node).queue_free()
	_geracao = {}
	if bool(r.get("cancelado", false)):
		recado.emit("Geração cancelada: o mundo ficou como estava.")
		return
	_aplicar_geracao(r, area, prot)


func _aplicar_geracao(r: Dictionary, area: Rect2, prot: Array) -> void:
	var ents := _entidades()
	if area.size == Vector2.ZERO:
		if limpar_antes:
			for i in range(ents.size() - 1, -1, -1):
				var pos: Variant = ents[i].get("props", {}).get("posicao")
				if pos is Vector3 and not CowGerador._protegido(prot, Vector2(pos.x, pos.z)) and not _camada_info(camada_de(ents[i])).get("travada", false):
					ents.remove_at(i)
	else:
		var apagar: Array = r["apagar"]
		apagar.reverse()
		for i: int in apagar:
			ents.remove_at(i)
	for e: Dictionary in r["entidades"]:
		ents.append(e)
	_terreno = CowTerreno.de_json(r["terreno"])
	vista.usar_terreno(_terreno)
	_escolhido = -1
	_terminar()
	# mundo com fim: o que nasceu depois da beira vira a borda de novo
	var wg: Dictionary = projeto.mundos[mundo_id]
	if CowMundoAberto.ligado(wg) and CowMundoAberto.limite_de(CowMundoAberto.config(wg)).has_area():
		wg["terreno"] = _terreno.para_json()
		CowMundoAberto.editor_aplicar_limite(projeto, mundo_id, wg["aberto"]["limite"])
		abrir_mundo(mundo_id)
	var av: Array = r["avisos"]
	recado.emit("Gerado em %d ms: %d coisas novas.%s" % [r["ms"], (r["entidades"] as Array).size(), "" if av.is_empty() else " Aviso: " + str(av[0]["texto"])])


## Uma regra de geração simples para começar: morros pelo ruído, água no baixo, pedra no alto, árvores ao acaso.
func _gerador_exemplo() -> void:
	var g := CowGrafo.new()
	g.id = CowProjeto.id_de("Gerar morros", projeto.regras)
	g.nome = "Gerar morros, lagos e árvores"
	g.descricao = "Um gerador para começar: mude o ruído, as alturas, os chãos e o que nasce."
	var ev := g.novo_no("ev.gerar", {}, Vector2(0, 0))
	var cada := g.novo_no("ter.cada_casa", {"passo": 1.0}, Vector2(220, 0))
	var ru := g.novo_no("ter.ruido", {"escala": 18.0}, Vector2(220, 200))
	var al := g.novo_no("mat.formula", {"fórmula": "a * 8 - 2.5"}, Vector2(460, 200))
	var mu := g.novo_no("ter.mudar_altura", {"raio": 0.8}, Vector2(700, 0))
	var se1 := g.novo_no("ctl.se", {}, Vector2(940, 0))
	var c1 := g.novo_no("log.comparar", {"comparação": "<", "b": 0.0}, Vector2(700, 200))
	var agua := g.novo_no("ter.pintar", {"chão": "Água"}, Vector2(1180, -60))
	var se2 := g.novo_no("ctl.se", {}, Vector2(1180, 120))
	var c2 := g.novo_no("log.comparar", {"comparação": ">", "b": 3.5}, Vector2(940, 260))
	var pedra := g.novo_no("ter.pintar", {"chão": "Pedra"}, Vector2(1420, 60))
	var sorte := g.novo_no("ctl.chance", {"porcento": 2.0}, Vector2(1420, 220))
	var modelo := _primeiro_modelo()
	var cria := g.novo_no("ent.criar", {"modelo": modelo}, Vector2(1660, 220))
	g.ligar(ev, "então", cada, ">")
	g.ligar(ev, "semente", ru, "semente")
	g.ligar(cada, "ponto", ru, "ponto")
	g.ligar(ru, "valor", al, "a")
	g.ligar(cada, "cada casa", mu, ">")
	g.ligar(cada, "ponto", mu, "ponto")
	g.ligar(al, "resultado", mu, "altura")
	g.ligar(mu, "então", se1, ">")
	g.ligar(al, "resultado", c1, "a")
	g.ligar(c1, "sim", se1, "condição")
	g.ligar(se1, "sim", agua, ">")
	g.ligar(cada, "ponto", agua, "ponto")
	g.ligar(se1, "não", se2, ">")
	g.ligar(al, "resultado", c2, "a")
	g.ligar(c2, "sim", se2, "condição")
	g.ligar(se2, "sim", pedra, ">")
	g.ligar(cada, "ponto", pedra, "ponto")
	g.ligar(se2, "não", sorte, ">")
	g.ligar(sorte, "sim", cria, ">")
	g.ligar(cada, "ponto", cria, "posição")
	projeto.regras[g.id] = g
	var m: Dictionary = projeto.modelos[CowProjeto.MUNDO]
	if not (m["regras"] as Array).has(g.id):
		m["regras"].append(g.id)
	mudou.emit()
	recado.emit("Regra \"%s\" criada no Mundo. Aperte Gerar; depois mude ela no espaço Lógica." % g.nome)


# --- câmeras ------------------------------------------------------------------------------

## A lista das câmeras do projeto (à esquerda) e o botão de criar uma a partir de uma pronta.
func _cameras_esq() -> void:
	_esq_extra.add_child(CowTema.titulo("Câmeras do jogo"))
	for id: String in projeto.cameras:
		var c: Dictionary = projeto.cameras[id]
		var marca := ("● " if id == camera_escolhida else "") + ("★ " if projeto.camera_inicial == id else "")
		var b := CowTema.botao(marca + str(c.get("nome", id)), "Escolher esta câmera" + (" (é a do começo do jogo)" if projeto.camera_inicial == id else ""))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			camera_escolhida = id
			if _ver_camera:
				_vista_pela_camera()
			escolher_ferramenta(F.CAMERA)
			_mostrar_dir())
		_esq_extra.add_child(b)
	_esq_extra.add_child(CowTema.rotulo("Nova, a partir de:", 12, CowTema.APAGADO))
	var g := GridContainer.new()
	g.columns = 2
	_esq_extra.add_child(g)
	for pr: Array in CowCamera.PRONTAS:
		var b2 := CowTema.botao(str(pr[0]), str(pr[1]))
		b2.pressed.connect(func() -> void:
			var id2 := CowProjeto.id_de("Camera", projeto.cameras)
			var nome := str(pr[0])
			var n := 2
			while projeto.cameras.values().any(func(x: Dictionary) -> bool: return str(x.get("nome", "")) == nome):
				nome = "%s %d" % [pr[0], n]
				n += 1
			projeto.cameras[id2] = CowCamera.nova(nome, str(pr[0]))
			camera_escolhida = id2
			mudou.emit()
			if _ver_camera:
				_vista_pela_camera()
			escolher_ferramenta(F.CAMERA)
			_mostrar_dir())
		g.add_child(b2)


## O painel da câmera escolhida: tudo o que ela tem, com a vista mostrando ao vivo.
func _painel_camera() -> void:
	_dir.add_child(CowTema.titulo("Câmera"))
	if not projeto.cameras.has(camera_escolhida):
		_dir.add_child(CowTema.explica("Uma câmera é um jeito de olhar o jogo: isométrica, de cima, terceira pessoa, primeira pessoa, lateral, estratégica, cinematográfica, fixa ou livre — ou a sua mistura. Crie uma à esquerda a partir de uma pronta e ajuste aqui. As regras trocam de câmera durante o jogo com \"Usar câmera\" (aos poucos, com a curva que você quiser) e mudam uma coisa dela com \"Mudar a câmera\"."))
		if projeto.camera_inicial != "":
			_botao_dir("Começar o jogo com o ângulo de Letras e zoom", "Tira a câmera do começo", func() -> void:
				projeto.camera_inicial = ""
				mudou.emit()
				escolher_ferramenta(F.CAMERA))
		return
	var c: Dictionary = projeto.cameras[camera_escolhida]
	var muda := func() -> void:
		mudou.emit()
		if _ver_camera:
			_vista_pela_camera()
	_dir.add_child(CowPainelModelo._campo_texto(str(c.get("nome", "")), func(t: String) -> void:
		if t.strip_edges() != "":
			c["nome"] = t.strip_edges()
			mudou.emit()
			escolher_ferramenta(F.CAMERA), 120, "Nome da câmera (\"Usar câmera\" usa este nome)"))
	var hv := GridContainer.new()
	hv.columns = 2
	_dir.add_child(hv)
	var bv := CowTema.botao("Ver por ela", "A vista do editor passa a olhar como esta câmera (aperte de novo para voltar)")
	bv.toggle_mode = true
	bv.button_pressed = _ver_camera
	bv.toggled.connect(func(on: bool) -> void:
		_ver_camera = on
		if on:
			_vista_pela_camera()
		else:
			_vista_camera_normal())
	hv.add_child(bv)
	var bt := CowTema.botao("Testar a troca", "A vista vai da câmera de agora até esta, aos poucos, com a curva escolhida")
	bt.pressed.connect(func() -> void: _testar_transicao(c))
	hv.add_child(bt)
	var bi := CowTema.botao("★ Usar no começo" if projeto.camera_inicial != camera_escolhida else "★ É a do começo (tirar)", "A câmera do começo do jogo")
	bi.pressed.connect(func() -> void:
		projeto.camera_inicial = "" if projeto.camera_inicial == camera_escolhida else camera_escolhida
		mudou.emit()
		escolher_ferramenta(F.CAMERA)
		_mostrar_dir())
	_dir.add_child(bi)
	# começar de uma pronta
	_dir.add_child(CowTema.secao("Como ela olha"))
	var cp := CheckBox.new()
	cp.text = "Perspectiva"
	cp.tooltip_text = "O que está perto fica maior (desligada: tudo do mesmo tamanho, como no isométrico)"
	cp.button_pressed = str(c.get("projecao", "orto")) == "perspectiva"
	cp.toggled.connect(func(on: bool) -> void:
		c["projecao"] = "perspectiva" if on else "orto"
		muda.call()
		_mostrar_dir())
	_dir.add_child(cp)
	var persp := str(c.get("projecao", "orto")) == "perspectiva"
	var pp1 := bool(c.get("primeira_pessoa", false))
	_caixa_cam(c, "primeira_pessoa", "Primeira pessoa", muda, true)
	_desl_cam("Inclinação", "Graus: 90 = de cima, 35 = isométrico, 5 = de lado" + (" (na primeira pessoa, negativo olha para cima)" if pp1 else ""), float(c.get("inclinacao", 35.264)), -85.0 if pp1 else 1.0, 89.9, 0.5, func(v: float) -> void:
		c["inclinacao"] = v
		muda.call())
	_desl_cam("Giro", "De que lado ela olha (graus)", float(c.get("giro", 45.0)), 0.0, 359.0, 1.0, func(v: float) -> void:
		c["giro"] = v
		muda.call())
	if not (persp and (float(c.get("distancia", 0.0)) > 0.0 or pp1)):
		_desl_cam("Zoom", "Quantos metros a tela mostra de altura", float(c.get("zoom", 16.0)), 2.0, 200.0, 0.5, func(v: float) -> void:
			c["zoom"] = v
			muda.call())
	if persp:
		if not pp1:
			_desl_cam("Distância", "Metros da câmera até quem ela segue (0 = o que o zoom pede)", float(c.get("distancia", 0.0)), 0.0, 60.0, 0.25, func(v: float) -> void:
				c["distancia"] = v
				muda.call()
				_mostrar_dir())
		_desl_cam("Campo de visão", "Graus: pouco = lente fechada, muito = grande-angular", float(c.get("fov", 45.0)), 15.0, 110.0, 1.0, func(v: float) -> void:
			c["fov"] = v
			muda.call())
	_desl_cam("Altura do olhar", "O ponto olhado fica tantos metros acima de quem segue (1,6 = a cabeça)", float(c.get("altura", 0.0)), 0.0, 10.0, 0.05, func(v: float) -> void:
		c["altura"] = v
		muda.call())
	_desl_cam("Para o lado", "Metros para o lado (câmera de ombro)", float(c.get("deslocamento_x", 0.0)), -5.0, 5.0, 0.05, func(v: float) -> void:
		c["deslocamento_x"] = v
		muda.call())
	_desl_cam("Para a frente", "Metros para a frente (ver mais do que vem)", float(c.get("deslocamento_z", 0.0)), -10.0, 10.0, 0.1, func(v: float) -> void:
		c["deslocamento_z"] = v
		muda.call())
	_dir.add_child(CowTema.secao("Como ela anda"))
	_desl_cam("Suavidade", "0 = gruda em quem segue; 1 = vem bem devagar", float(c.get("suavidade", 0.6)), 0.0, 1.0, 0.05, func(v: float) -> void:
		c["suavidade"] = v
		mudou.emit())
	_caixa_cam(c, "giro_segue", "Fica atrás de quem segue", muda, false)
	_caixa_cam(c, "fixa", "Fixa num ponto", muda, true)
	_caixa_cam(c, "livre", "Livre (setas)", muda, true)
	_dir.add_child(CowTema.secao("Controles"))
	_caixa_cam(c, "mouse_girar", "Botão direito gira", muda, false)
	_caixa_cam(c, "roda_zoom", "Roda dá zoom", muda, false)
	_caixa_cam(c, "prender_mouse", "Prende o mouse", muda, true)
	if bool(c.get("prender_mouse", false)) or bool(c.get("mouse_girar", false)):
		_desl_cam("Para os lados", "Sensibilidade do mouse para os lados", float(c.get("sens_h", 1.0)), 0.1, 4.0, 0.1, func(v: float) -> void:
			c["sens_h"] = v
			mudou.emit())
		_desl_cam("Cima e baixo", "Sensibilidade do mouse para cima e para baixo", float(c.get("sens_v", 1.0)), 0.1, 4.0, 0.1, func(v: float) -> void:
			c["sens_v"] = v
			mudou.emit())
		_caixa_cam(c, "inverter_x", "Inverter para os lados", muda, false)
		_caixa_cam(c, "inverter_y", "Inverter para cima e baixo", muda, false)
		_desl_cam("Suavizar", "0 = o giro acompanha o mouse na hora; mais = vem atrás, macio", float(c.get("suavizar_mouse", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
			c["suavizar_mouse"] = v
			mudou.emit())
		_desl_cam("Inclinação mín.", "O mais para baixo (ou para cima, na primeira pessoa) que o mouse leva; mín. e máx. em 0 = os de sempre", float(c.get("incl_min", 0.0)), -85.0, 89.0, 1.0, func(v: float) -> void:
			c["incl_min"] = v
			mudou.emit())
		_desl_cam("Inclinação máx.", "O mais para cima que o mouse leva", float(c.get("incl_max", 0.0)), -85.0, 89.9, 1.0, func(v: float) -> void:
			c["incl_max"] = v
			mudou.emit())
	if bool(c.get("prender_mouse", false)):
		_caixa_cam(c, "soltar_com_telas", "Telas soltam o mouse", muda, false)
		_dir.add_child(CowPainelModelo._campo_texto(str(c.get("tecla_mouse", "")), func(t: String) -> void:
			c["tecla_mouse"] = t.strip_edges()
			mudou.emit(), 120, "Tecla que prende e solta o mouse (ex.: Tab, M); vazio = só o clique e o Esc"))
	_desl_cam("Sensibilidade", "O quanto o mouse gira", float(c.get("sensibilidade", 1.0)), 0.1, 4.0, 0.1, func(v: float) -> void:
		c["sensibilidade"] = v
		mudou.emit())
	_desl_cam("Zoom mínimo", "O mais perto que a roda chega (na terceira pessoa, a distância); 0 = o de Letras e zoom", float(c.get("zoom_min", 0.0)), 0.0, 100.0, 0.5, func(v: float) -> void:
		c["zoom_min"] = v
		mudou.emit())
	_desl_cam("Zoom máximo", "O mais longe que a roda vai; 0 = o de Letras e zoom", float(c.get("zoom_max", 0.0)), 0.0, 300.0, 1.0, func(v: float) -> void:
		c["zoom_max"] = v
		mudou.emit())
	_dir.add_child(CowTema.secao("O que fica no meio"))
	_opcoes_cam(c, "obstaculos", "O que tapa a vista", [["nada", "Fica como está"], ["transparente", "Fica transparente"], ["contorno", "Vira só contorno"], ["esconder", "Some"]], muda)
	_dir.add_child(CowPainelModelo._campo_texto(str(c.get("obstaculos_modelos", "")), func(t: String) -> void:
		c["obstaculos_modelos"] = t
		mudou.emit(), 120, "Só estes modelos (separados por vírgula: Árvore, Telhado) ficam transparentes ou somem; vazio = tudo o que estiver no meio"))
	_opcoes_cam(c, "colisao", "Chão ou parede no meio", [["nada", "A câmera atravessa"], ["aproximar", "Chega mais perto"], ["subir", "Sobe (olha mais de cima)"], ["desviar", "Gira para o lado livre"], ["subir_aproximar", "Sobe; se não der, chega perto"]], muda)
	_desl_cam("Volta", "Quão depressa a câmera volta ao lugar quando o caminho fica livre", float(c.get("colisao_volta", 1.0)), 0.1, 4.0, 0.1, func(v: float) -> void:
		c["colisao_volta"] = v
		mudou.emit())
	_dir.add_child(CowTema.explica("Só a aparência muda: o que some continua lá (colide, faz sombra, ouve as regras). O telhado e os andares de cima somem sozinhos quando quem a câmera segue entra numa construção."))
	_dir.add_child(CowTema.secao("Limites"))
	var lim: Array = c.get("limites", [])
	_dir.add_child(CowTema.explica("Arraste no mapa para marcar o retângulo de onde a câmera não sai (a sala, a arena, a borda do mapa)." if lim.size() < 4 else "A câmera fica entre (%.0f, %.0f) e (%.0f, %.0f). Arraste de novo para mudar." % [lim[0], lim[1], lim[2], lim[3]]))
	if lim.size() >= 4:
		_botao_dir("Tirar os limites", "", func() -> void:
			c["limites"] = []
			mudou.emit()
			_mostrar_dir())
	_dir.add_child(CowTema.secao("Começar de uma pronta"))
	var gp := GridContainer.new()
	gp.columns = 2
	_dir.add_child(gp)
	for pr: Array in CowCamera.PRONTAS:
		var b3 := CowTema.botao(str(pr[0]), "Põe os valores da pronta \"%s\" nesta câmera (o nome fica)" % pr[0])
		b3.pressed.connect(func() -> void:
			var nome := str(c.get("nome", ""))
			c.clear()
			c.merge(CowCamera.nova(nome, str(pr[0])), true)
			muda.call()
			_mostrar_dir())
		gp.add_child(b3)
	_botao_dir("Apagar câmera", "", func() -> void:
		if projeto.camera_inicial == camera_escolhida:
			projeto.camera_inicial = ""
		projeto.cameras.erase(camera_escolhida)
		camera_escolhida = ""
		if _ver_camera:
			_ver_camera = false
			_vista_camera_normal()
		mudou.emit()
		escolher_ferramenta(F.CAMERA)
		_mostrar_dir())


const DICAS_CAM := {
	"primeira_pessoa": "A câmera fica nos olhos de quem segue (ele não é desenhado); o mouse olha em volta",
	"giro_segue": "O giro vai sozinho para trás de quem a câmera segue",
	"fixa": "Não segue ninguém: olha sempre para um ponto. Clique no mapa para pôr o ponto",
	"livre": "Não segue ninguém: as setas do teclado andam com ela",
	"mouse_girar": "Arrastar com o botão direito do mouse gira (e inclina) a câmera",
	"roda_zoom": "A roda do mouse aproxima e afasta (na terceira pessoa, muda a distância)",
	"no_chao": "Ligado: a altura dos pontos é contada do chão embaixo deles. Desligado: do zero do mundo",
	"suave": "A curva passa pelos pontos com alças automáticas (Bézier); desligado, retas entre eles",
	"fechado": "O fim volta ao começo (ronda, pista)",
	"prender_mouse": "No jogo, o primeiro clique prende o mouse e ele olha em volta sem botão; Esc solta (o segundo Esc para)",
	"inverter_x": "O mouse para a direita gira para a esquerda",
	"inverter_y": "O mouse para cima olha para baixo (como num avião)",
	"soltar_com_telas": "Menu, inventário (telas que seguram os cliques) e conversas soltam o mouse; fechou, ele volta a ficar preso",
}


func _caixa_cam(c: Dictionary, chave: String, texto: String, muda: Callable, redesenha: bool) -> void:
	var cb := CheckBox.new()
	cb.text = texto
	cb.tooltip_text = str(DICAS_CAM.get(chave, ""))
	cb.button_pressed = bool(c.get(chave, false)) if chave != "roda_zoom" else bool(c.get(chave, true))
	cb.toggled.connect(func(on: bool) -> void:
		c[chave] = on
		if on and chave == "fixa":
			c["livre"] = false
		elif on and chave == "livre":
			c["fixa"] = false
		muda.call()
		if redesenha:
			_mostrar_dir())
	_dir.add_child(cb)


func _opcoes_cam(c: Dictionary, chave: String, nome: String, opcoes: Array, muda: Callable) -> void:
	var h := VBoxContainer.new()
	h.add_child(CowTema.rotulo(nome, 13, CowTema.APAGADO))
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in opcoes.size():
		ob.add_item(str(opcoes[i][1]))
		if str(c.get(chave, "nada")) == str(opcoes[i][0]):
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void:
		c[chave] = str(opcoes[i][0])
		muda.call())
	h.add_child(ob)
	_dir.add_child(h)


## O que a vista do editor faz com uma câmera (a mesma conta do jogo, sem seguir ninguém).
func _vista_com(c: Dictionary) -> void:
	var persp := str(c.get("projecao", "orto")) == "perspectiva"
	var pp1 := persp and bool(c.get("primeira_pessoa", false))
	vista.perspectiva = persp
	vista.fov = float(c.get("fov", 45.0))
	vista.inclinacao = float(c.get("inclinacao", 35.264))
	vista.primeira_pessoa = pp1
	vista.distancia_cam = float(c.get("distancia", 0.0)) if persp and not pp1 else 0.0
	vista.giro = float(c.get("giro", 45.0))
	if bool(c.get("fixa", false)):
		var pv: Variant = c.get("ponto", [0.0, 0.0, 0.0])
		if pv is Array and (pv as Array).size() >= 3:
			vista.alvo = Vector3(float(pv[0]), _terreno.altura_em(float(pv[0]), float(pv[2])) + float(pv[1]), float(pv[2]))
	vista.pular_zoom(float(c.get("zoom", 16.0)))


func _vista_pela_camera() -> void:
	if projeto.cameras.has(camera_escolhida):
		_vista_com(CowCamera.completa(projeto.cameras[camera_escolhida]))


## A vista volta a ser a do editor (o ângulo de Letras e zoom).
func _vista_camera_normal() -> void:
	vista.perspectiva = bool(projeto.letras.get("camera_perspectiva", false))
	vista.fov = float(projeto.letras.get("camera_fov", 45.0))
	vista.inclinacao = float(projeto.letras.get("camera_inclinacao", 35.264))
	vista.primeira_pessoa = false
	vista.distancia_cam = 0.0


## Anda da câmera de agora até "c" em 1,5 segundo, para ver como fica a troca no jogo.
func _testar_transicao(c: Dictionary) -> void:
	var de := {"inclinacao": vista.inclinacao, "giro": vista.giro, "zoom": vista.zoom, "fov": vista.fov, "distancia": vista.distancia_cam if vista.perspectiva else 0.0,
		"projecao": "perspectiva" if vista.perspectiva else "orto", "primeira_pessoa": vista.primeira_pessoa}
	_cam_teste = {"t0": Time.get_ticks_msec() / 1000.0, "de": de, "para": CowCamera.completa(c), "dur": 1.5}


func _passo_teste_camera() -> void:
	var u := (Time.get_ticks_msec() / 1000.0 - float(_cam_teste["t0"])) / float(_cam_teste["dur"])
	var de: Dictionary = _cam_teste["de"]
	var para: Dictionary = _cam_teste["para"]
	if u >= 1.0:
		_vista_com(para)
		_cam_teste = {}
		_ver_camera = true
		_mostrar_dir()
		return
	var k := CowCamera.curva(u, "suave")
	var m := para.duplicate()
	for n: String in ["inclinacao", "zoom", "fov", "distancia"]:
		m[n] = lerpf(float(de[n]), float(para[n]), k)
	m["giro"] = rad_to_deg(lerp_angle(deg_to_rad(float(de["giro"])), deg_to_rad(float(para["giro"])), k))
	if u < 0.5:
		m["projecao"] = de["projecao"]
		m["primeira_pessoa"] = de["primeira_pessoa"]
	m["fixa"] = false
	_vista_com(m)


## Arrastou no mapa: o retângulo dos limites; um clique (sem arrastar) com a câmera fixa põe o ponto.
func _camera_arraste() -> void:
	var c: Dictionary = projeto.cameras.get(camera_escolhida, {})
	var a: Vector2 = _cam_a
	var b: Vector2 = _cam_b if _cam_b != null else a
	_cam_a = null
	_cam_b = null
	if c.is_empty():
		return
	if a.distance_to(b) < 0.6:
		if bool(c.get("fixa", false)):
			c["ponto"] = [snappedf(a.x, 0.1), float((c.get("ponto", [0, 0, 0]) as Array)[1]) if (c.get("ponto") is Array and (c["ponto"] as Array).size() >= 3) else 0.0, snappedf(a.y, 0.1)]
			if _ver_camera:
				_vista_pela_camera()
			recado.emit("A câmera fixa olha para (%.1f, %.1f)." % [a.x, a.y])
		return
	c["limites"] = [snappedf(minf(a.x, b.x), 0.5), snappedf(minf(a.y, b.y), 0.5), snappedf(maxf(a.x, b.x), 0.5), snappedf(maxf(a.y, b.y), 0.5)]
	recado.emit("Limites da câmera marcados.")


## Os limites e o ponto da câmera escolhida, desenhados no mapa.
func _desenhar_camera() -> void:
	var c: Dictionary = projeto.cameras.get(camera_escolhida, {})
	var rets := []
	if _cam_a != null and _cam_b != null:
		rets.append([_cam_a, _cam_b, Color(CowTema.AMBAR, 0.95)])
	var lim: Array = c.get("limites", [])
	if lim.size() >= 4:
		rets.append([Vector2(float(lim[0]), float(lim[1])), Vector2(float(lim[2]), float(lim[3])), Color(0.45, 0.75, 1.0, 0.9)])
	for r: Array in rets:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var cantos := [Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y)]
		var pts := PackedVector2Array()
		for i in 4:
			for t in 9:
				var q: Vector2 = (cantos[i] as Vector2).lerp(cantos[i + 1], t / 8.0)
				pts.append(vista.posicao_na_tela(Vector3(q.x, _terreno.altura_em(q.x, q.y) + 0.05, q.y)))
		_sobre.draw_polyline(pts, r[2], 2.0, true)
	if bool(c.get("fixa", false)) and c.get("ponto") is Array and (c["ponto"] as Array).size() >= 3:
		var pv: Array = c["ponto"]
		var sp := vista.posicao_na_tela(Vector3(float(pv[0]), _terreno.altura_em(float(pv[0]), float(pv[2])) + float(pv[1]), float(pv[2])))
		_sobre.draw_circle(sp, 6.0, Color(0.45, 0.75, 1.0, 0.95))
		_sobre.draw_arc(sp, 11.0, 0.0, TAU, 24, Color(0.45, 0.75, 1.0, 0.7), 1.5)


## Um deslizante com o número ao lado (o painel das câmeras).
func _desl_cam(nome: String, dica: String, valor: float, de: float, ate: float, passo: float, quando: Callable) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	var r := CowTema.rotulo(nome, 13, CowTema.APAGADO)
	r.custom_minimum_size.x = 84
	h.add_child(r)
	var sl := HSlider.new()
	sl.min_value = de
	sl.max_value = ate
	sl.step = passo
	sl.value = valor
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size.x = 60
	sl.tooltip_text = dica
	h.add_child(sl)
	var n := CowTema.rotulo(("%.0f" if passo >= 1.0 else ("%.1f" if passo >= 0.1 else "%.2f")) % valor, 12)
	n.custom_minimum_size.x = 38
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	sl.value_changed.connect(func(v: float) -> void:
		n.text = ("%.0f" if passo >= 1.0 else ("%.1f" if passo >= 0.1 else "%.2f")) % v
		quando.call(v))
	_dir.add_child(h)


# --- testar só uma parte --------------------------------------------------------------------------

## As condições do teste de uma parte, guardadas no mundo (só o Studio usa; o jogo não muda).
func _cond() -> Dictionary:
	var w: Dictionary = projeto.mundos[mundo_id]
	if not (w.get("teste") is Dictionary):
		w["teste"] = {"hora": -1.0, "clima": "", "props": "", "itens": "", "eventos": "", "manter": "", "margem": 0.0, "nascer": null}
	return w["teste"]


## "▶ Testar…" e "Condições do teste…" para uma parte.
func _botoes_teste(parte: Dictionary, texto: String, dica: String) -> void:
	_botao_dir(texto, dica, func() -> void:
		var cfg := _cond().duplicate(true)
		cfg.merge(parte, true)
		if float(_cond().get("margem", 0.0)) > 0.0:
			cfg["margem"] = float(_cond()["margem"])
		var nas: Variant = _cond().get("nascer")
		cfg["nascer"] = Vector3(float(nas[0]), float(nas[1]), float(nas[2])) if nas is Array and (nas as Array).size() >= 3 else null
		testar_regiao.emit(cfg))
	_botao_dir("Condições do teste…", "Onde o jogador nasce, a hora, o clima, propriedades, itens, acontecimentos e o que fica mesmo estando de fora", func() -> void:
		_cond_teste = true
		_mostrar_dir())


func _painel_condicoes() -> void:
	var c := _cond()
	_botao_dir("‹ Voltar", "", func() -> void:
		_cond_teste = false
		_marcando_nascer = false
		_mostrar_dir())
	_dir.add_child(CowTema.titulo("Condições do teste"))
	_dir.add_child(CowTema.explica("Valem quando você testa só uma parte (uma região, uma área, uma coisa, um grupo). O teste é uma partida à parte: o projeto não muda."))
	var nas: Variant = c.get("nascer")
	var tem := nas is Array and (nas as Array).size() >= 3
	_dir.add_child(CowTema.rotulo("Jogador nasce: " + ("em (%.1f, %.1f)" % [float(nas[0]), float(nas[2])] if tem else "no meio da parte (ou onde já está, se estiver dentro)"), 13))
	_botao_dir("Escolher no mapa onde nasce" if not _marcando_nascer else "Clique no mapa…", "O próximo clique no mundo marca o ponto", func() -> void:
		_marcando_nascer = true
		_mostrar_dir())
	if tem:
		_botao_dir("Tirar o ponto", "", func() -> void:
			c["nascer"] = null
			mudou.emit()
			_mostrar_dir())
	_desl_cond("Hora", "A hora em que o teste começa (−1 = a do jogo)", float(c.get("hora", -1.0)), -1.0, 23.5, 0.5, func(v: float) -> void: c["hora"] = v)
	var nomes_c: Array = ["O do mundo"]
	var ids_c: Array = [""]
	for k: String in projeto.climas:
		nomes_c.append(str(projeto.climas[k].get("nome", k)))
		ids_c.append(k)
	var oc := OptionButton.new()
	for i in nomes_c.size():
		oc.add_item("Clima: " + str(nomes_c[i]))
		if str(ids_c[i]) == str(c.get("clima", "")):
			oc.select(i)
	oc.item_selected.connect(func(i: int) -> void:
		c["clima"] = ids_c[i]
		mudou.emit())
	_dir.add_child(oc)
	_desl_cond("Margem (m)", "Metros a mais em volta da parte (o que está perto também entra)", float(c.get("margem", 0.0)), 0.0, 60.0, 1.0, func(v: float) -> void: c["margem"] = v)
	_texto_cond(c, "manter", "Ficam mesmo de fora", "Nomes ou modelos (com vírgula) que as regras da parte precisam: o rei que dá a missão, a porta da masmorra", false)
	_texto_cond(c, "props", "Propriedades do jogador", "Uma por linha: vida=50, nivel=10, tem_chave=sim", true)
	_texto_cond(c, "itens", "Itens no inventário", "Com vírgula: Espada, Poção x3, Chave", false)
	_texto_cond(c, "eventos", "Acontecimentos no começo", "Eventos avisados logo no começo (com vírgula), para as regras ouvirem com \"Ao receber evento\": onda_de_inimigos, porta_aberta", false)


func _desl_cond(nome: String, dica: String, valor: float, de: float, ate: float, passo: float, f: Callable) -> void:
	_desl_cam(nome, dica, valor, de, ate, passo, func(v: float) -> void:
		f.call(v)
		mudou.emit())


func _texto_cond(c: Dictionary, chave: String, nome: String, dica: String, varias: bool) -> void:
	_dir.add_child(CowTema.rotulo(nome, 13, CowTema.APAGADO))
	if varias:
		var te := TextEdit.new()
		te.text = str(c.get(chave, ""))
		te.tooltip_text = dica
		te.custom_minimum_size.y = 70
		te.text_changed.connect(func() -> void:
			c[chave] = te.text
			mudou.emit())
		_dir.add_child(te)
	else:
		var le := LineEdit.new()
		le.text = str(c.get(chave, ""))
		le.tooltip_text = dica
		le.placeholder_text = dica.get_slice(":", 1).strip_edges() if dica.contains(":") else ""
		le.text_changed.connect(func(t: String) -> void:
			c[chave] = t
			mudou.emit())
		_dir.add_child(le)


# --- caminhos -------------------------------------------------------------------------------------

func _caminhos() -> Array:
	var w: Dictionary = projeto.mundos[mundo_id]
	if not (w.get("caminhos") is Array):
		w["caminhos"] = []
	return w["caminhos"]


func _caminho_atual() -> Dictionary:
	for c: Dictionary in _caminhos():
		if str(c.get("id", "")) == caminho_escolhido:
			return c
	return {}


func _caminhos_esq() -> void:
	_esq_extra.add_child(CowTema.titulo("Caminhos"))
	for c: Dictionary in _caminhos():
		var id: String = c["id"]
		var b := CowTema.botao(("● " if id == caminho_escolhido else "") + str(c.get("nome", id)), "Escolher este caminho")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void:
			caminho_escolhido = id
			_cmh_ponto = -1
			escolher_ferramenta(F.CAMINHO)
			_mostrar_dir())
		_esq_extra.add_child(b)
	_esq_extra.add_child(CowTema.rotulo("Novo:", 12, CowTema.APAGADO))
	var g := GridContainer.new()
	g.columns = 2
	_esq_extra.add_child(g)
	for f: Array in [["pontos", "Curva por pontos"], ["reta", "Reta"], ["arco", "Arco"], ["espiral", "Espiral"], ["orbita", "Órbita"]]:
		var b2 := CowTema.botao(str(f[1]), "")
		b2.pressed.connect(func() -> void:
			_lembrar()
			var id2 := CowProjeto.id_de("caminho", {})
			var n := _caminhos().size() + 1
			var c2 := CowCaminho.novo("cmh_%d_%d" % [n, randi() % 10000], "%s %d" % [f[1], n], str(f[0]))
			c2["centro"] = [snappedf(vista.alvo.x, 0.5), 1.0, snappedf(vista.alvo.z, 0.5)]
			if str(f[0]) == "reta":
				c2["pontos"] = [[vista.alvo.x - 4.0, 0.5, vista.alvo.z], [vista.alvo.x + 4.0, 0.5, vista.alvo.z]]
			_caminhos().append(c2)
			caminho_escolhido = str(c2["id"])
			mudou.emit()
			escolher_ferramenta(F.CAMINHO)
			_mostrar_dir())
		g.add_child(b2)


func _painel_caminho() -> void:
	_dir.add_child(CowTema.titulo("Caminho"))
	var c := _caminho_atual()
	if c.is_empty():
		_dir.add_child(CowTema.explica("Um caminho é uma trajetória no mundo: por onde anda uma patrulha, uma plataforma, um elevador, um projétil, a câmera numa cena, as partículas de um efeito. Crie um à esquerda. As regras usam \"Seguir caminho\", \"Câmera pelo caminho\" e \"Ponto do caminho\"."))
		return
	var muda := func() -> void:
		mudou.emit()
		_sobre.queue_redraw()
	_dir.add_child(CowPainelModelo._campo_texto(str(c.get("nome", "")), func(t: String) -> void:
		if t.strip_edges() != "":
			c["nome"] = t.strip_edges()
			mudou.emit()
			escolher_ferramenta(F.CAMINHO), 120, "Nome do caminho (as regras usam este nome)"))
	var L := CowCaminho.comprimento(c)
	_dir.add_child(CowTema.rotulo("%.1f m · %d pontos" % [L, CowCaminho.controle(c).size()], 12, CowTema.APAGADO))
	_opcoes_cam(c, "forma", "Forma", CowCaminho.FORMAS, func() -> void:
		muda.call()
		_mostrar_dir())
	var forma := str(c.get("forma", "pontos"))
	if forma in ["pontos", "reta"]:
		_dir.add_child(CowTema.explica("Clique no mapa para pôr um ponto no fim; arraste um ponto para mover; Delete apaga o escolhido."))
		if forma == "pontos":
			_caixa_cam(c, "suave", "Curva suave (Bézier)", muda, false)
			_caixa_cam(c, "fechado", "Fechado", muda, false)
		_desl_cam("Altura nova", "Metros acima do chão dos pontos que você puser", _cmh_altura, 0.0, 30.0, 0.25, func(v: float) -> void: _cmh_altura = v)
		var pts: Array = c.get("pontos", [])
		if _cmh_ponto >= 0 and _cmh_ponto < pts.size():
			var pp: Array = pts[_cmh_ponto]
			_dir.add_child(CowTema.secao("Ponto %d" % (_cmh_ponto + 1)))
			_desl_cam("Altura", "Metros acima do chão deste ponto", float(pp[1]), -10.0, 60.0, 0.25, func(v: float) -> void:
				pp[1] = v
				muda.call())
	else:
		_dir.add_child(CowTema.explica("Clique no mapa para pôr o meio."))
		var ce: Array = c.get("centro", [0, 1, 0])
		_desl_cam("Altura", "Metros acima do chão", float(ce[1]), -10.0, 60.0, 0.25, func(v: float) -> void:
			ce[1] = v
			muda.call())
		_desl_cam("Raio", "Metros do meio até o caminho", float(c.get("raio", 6.0)), 0.5, 100.0, 0.5, func(v: float) -> void:
			c["raio"] = v
			muda.call())
		if forma == "arco":
			_desl_cam("Arco (°)", "Quanto da volta", float(c.get("arco", 180.0)), 10.0, 360.0, 5.0, func(v: float) -> void:
				c["arco"] = v
				muda.call())
		if forma == "espiral":
			_desl_cam("Voltas", "", float(c.get("voltas", 3.0)), 0.25, 20.0, 0.25, func(v: float) -> void:
				c["voltas"] = v
				muda.call())
			_desl_cam("Subida", "Metros que sobe a cada volta (negativo desce)", float(c.get("subida", 2.0)), -20.0, 20.0, 0.25, func(v: float) -> void:
				c["subida"] = v
				muda.call())
		_desl_cam("Começo (°)", "Onde o caminho começa na volta", float(c.get("inicio", 0.0)), 0.0, 359.0, 5.0, func(v: float) -> void:
			c["inicio"] = v
			muda.call())
		_opcoes_cam(c, "sentido", "Sentido", [[1.0, "Horário"], [-1.0, "Anti-horário"]], muda)
	_caixa_cam(c, "no_chao", "Altura a partir do chão", muda, false)
	_dir.add_child(CowTema.secao("Prévia"))
	_desl_cam("Velocidade", "A bolinha da prévia anda nesta velocidade", _cmh_vel, 0.2, 40.0, 0.2, func(v: float) -> void: _cmh_vel = v)
	_botao_dir("■ Parar a prévia" if _cmh_previa >= 0.0 else "▶ Ver passando", "Uma bolinha anda pelo caminho (%.1f s para o caminho inteiro nesta velocidade)" % (L / maxf(_cmh_vel, 0.01)), func() -> void:
		_cmh_previa = -1.0 if _cmh_previa >= 0.0 else 0.0
		_sobre.queue_redraw()
		_mostrar_dir())
	_botao_dir("Apagar caminho", "", func() -> void:
		_lembrar()
		_caminhos().erase(c)
		caminho_escolhido = ""
		_cmh_previa = -1.0
		mudou.emit()
		escolher_ferramenta(F.CAMINHO)
		_mostrar_dir())


## Onde um ponto do caminho fica no mundo (para desenhar e clicar).
func _cmh_mundo(c: Dictionary, p: Vector3) -> Vector3:
	return Vector3(p.x, (_terreno.altura_em(p.x, p.z) if bool(c.get("no_chao", true)) else 0.0) + p.y, p.z)


func _caminho_clique(pos: Vector2, no_chao: Variant) -> void:
	var c := _caminho_atual()
	if c.is_empty():
		return
	var forma := str(c.get("forma", "pontos"))
	# perto de um ponto: escolhe e começa a arrastar
	var pts: Array = c.get("pontos", [])
	for i in pts.size():
		if vista.posicao_na_tela(_cmh_mundo(c, CowCaminho._v(pts[i]))).distance_to(pos) < 12.0:
			_cmh_ponto = i
			_cmh_arrastando = i
			_mostrar_dir()
			_sobre.queue_redraw()
			return
	if no_chao == null:
		return
	var nc: Vector3 = no_chao
	if forma in ["pontos", "reta"]:
		if forma == "reta" and pts.size() >= 2:
			pts[1] = [snappedf(nc.x, 0.1), _cmh_altura, snappedf(nc.z, 0.1)]
			_cmh_ponto = 1
		else:
			pts.append([snappedf(nc.x, 0.1), _cmh_altura, snappedf(nc.z, 0.1)])
			_cmh_ponto = pts.size() - 1
		c["pontos"] = pts
		_cmh_arrastando = _cmh_ponto
	else:
		var ce: Array = c.get("centro", [0, 1, 0])
		c["centro"] = [snappedf(nc.x, 0.1), float(ce[1]), snappedf(nc.z, 0.1)]
	mudou.emit()
	_sobre.queue_redraw()
	_mostrar_dir()


func _caminho_arraste(p: Vector3) -> void:
	var c := _caminho_atual()
	if c.is_empty() or _cmh_arrastando < 0 or _cmh_arrastando >= (c.get("pontos", []) as Array).size():
		return
	var pp: Array = c["pontos"][_cmh_arrastando]
	c["pontos"][_cmh_arrastando] = [snappedf(p.x, 0.1), float(pp[1]), snappedf(p.z, 0.1)]
	_sobre.queue_redraw()


## Os caminhos do mundo no mapa: o escolhido forte, com os pontos, as setas do sentido e a prévia.
func _desenhar_caminhos() -> void:
	for c: Dictionary in _caminhos():
		var esc := str(c.get("id", "")) == caminho_escolhido
		var cor := Color(0.35, 0.9, 1.0, 0.95) if esc else Color(0.35, 0.9, 1.0, 0.35)
		var am := CowCaminho.amostras(c, 0.5)
		var tela := PackedVector2Array()
		for q: Vector3 in am:
			tela.append(vista.posicao_na_tela(_cmh_mundo(c, q)))
		if tela.size() >= 2:
			_sobre.draw_polyline(tela, cor, 2.5 if esc else 1.5, true)
			# a sombra no chão, para ver a altura
			if esc:
				var sombra := PackedVector2Array()
				for q2: Vector3 in am:
					sombra.append(vista.posicao_na_tela(Vector3(q2.x, _terreno.altura_em(q2.x, q2.z) + 0.05, q2.z)))
				_sobre.draw_polyline(sombra, Color(0, 0, 0, 0.35), 1.0, true)
			# setas do sentido
			var L := CowCaminho.comprimento(c)
			var n := clampi(int(L / 4.0), 1, 30)
			for k in n:
				var s := L * (float(k) + 0.5) / float(n)
				var a := vista.posicao_na_tela(_cmh_mundo(c, CowCaminho.ponto(c, s)))
				var b := vista.posicao_na_tela(_cmh_mundo(c, CowCaminho.ponto(c, minf(s + 0.4, L))))
				var d := (b - a).normalized()
				if d.length() > 0.5:
					_sobre.draw_line(a, a - d * 7.0 + Vector2(-d.y, d.x) * 4.0, cor, 1.5)
					_sobre.draw_line(a, a - d * 7.0 - Vector2(-d.y, d.x) * 4.0, cor, 1.5)
		if esc:
			var pts: Array = c.get("pontos", []) if str(c.get("forma", "pontos")) in ["pontos", "reta"] else []
			for i in pts.size():
				var sp := vista.posicao_na_tela(_cmh_mundo(c, CowCaminho._v(pts[i])))
				_sobre.draw_circle(sp, 6.0 if i == _cmh_ponto else 4.0, CowTema.AMBAR if i == _cmh_ponto else Color.WHITE)
			if not str(c.get("forma", "pontos")) in ["pontos", "reta"]:
				var ce := CowCaminho._v(c.get("centro", [0, 1, 0]))
				_sobre.draw_circle(vista.posicao_na_tela(_cmh_mundo(c, ce)), 5.0, CowTema.AMBAR)
			if _cmh_previa >= 0.0:
				var bp := vista.posicao_na_tela(_cmh_mundo(c, CowCaminho.ponto(c, _cmh_previa)))
				_sobre.draw_circle(bp, 7.0, Color(1.0, 0.85, 0.3))
				_sobre.draw_arc(bp, 11.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.3, 0.6), 1.5)


# --- ligações físicas -----------------------------------------------------------------------------

func _ligacoes_mundo() -> Array:
	var w: Dictionary = projeto.mundos[mundo_id]
	if not (w.get("ligacoes") is Array):
		w["ligacoes"] = []
	return w["ligacoes"]


## As ligações da coisa escolhida (o mundo já começa com elas) e o botão de fazer outra.
func _painel_ligacoes(idx: int) -> void:
	_dir.add_child(CowTema.secao("Ligações físicas"))
	var nomes: Array = CowLigacoes.TIPOS.map(func(t: Array) -> String: return str(t[1]))
	var ids: Array = CowLigacoes.TIPOS.map(func(t: Array) -> String: return str(t[0]))
	var ob := OptionButton.new()
	for n: String in nomes:
		ob.add_item(n)
	ob.select(4)
	_dir.add_child(ob)
	_botao_dir("+ Ligar (depois clique na outra coisa ou num ponto)" if _ligando.is_empty() else "Clique na outra coisa ou num ponto…", "A outra ponta: outra coisa do mundo (presa a ela) ou um ponto do chão (presa ao mundo)", func() -> void:
		_ligando = {"tipo": ids[ob.selected], "a": idx, "eixo": [0.0, 1.0, 0.0], "comprimento": -1.0}
		recado.emit("Clique na outra coisa ou num ponto do chão.")
		_mostrar_dir())
	var minhas := _ligacoes_mundo().filter(func(d: Dictionary) -> bool: return int(d.get("a", -1)) == idx or int(d.get("b", -1)) == idx)
	for d: Dictionary in minhas:
		var tipo := str(d.get("tipo", ""))
		var dob := CowTema.dobravel("%s %s" % [nomes[maxi(ids.find(tipo), 0)], ("com outra coisa" if int(d.get("b", -1)) >= 0 else "no mundo")], false)
		_dir.add_child(dob[0])
		var v: VBoxContainer = dob[1]
		var antes := _dir
		_dir = v
		var muda := func() -> void:
			mudou.emit()
			_sobre.queue_redraw()
		if tipo in ["dobradica", "eixo", "trilho", "pistao"]:
			var ex: Vector3 = CowCaminho._v(d.get("eixo", [0, 1, 0]))
			var atual := "vertical" if absf(ex.y) > 0.5 else ("x" if absf(ex.x) > 0.5 else "z")
			_opcoes_cam({"e": atual}, "e", "Eixo", [["vertical", "De pé (porta, moinho deitado)"], ["x", "Deitado em x"], ["z", "Deitado em z"]], func() -> void: pass)
			var ult: OptionButton = (v.get_child(v.get_child_count() - 1) as Control).get_child(1)
			ult.item_selected.connect(func(i: int) -> void:
				d["eixo"] = [[0.0, 1.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, 1.0]][i]
				muda.call())
		if tipo in ["corda", "corrente", "mola", "esferica"]:
			_desl_cam("Comprimento", "Metros (−1 = a distância de agora)", float(d.get("comprimento", -1.0)), -1.0, 50.0, 0.1, func(x: float) -> void:
				d["comprimento"] = x
				muda.call())
		if tipo == "mola":
			_desl_cam("Rigidez", "Quanto ela puxa de volta", float(d.get("rigidez", 20.0)), 0.5, 300.0, 0.5, func(x: float) -> void:
				d["rigidez"] = x
				muda.call())
		if tipo in ["mola", "dobradica", "eixo"]:
			_desl_cam("Amortecer", "Quanto o movimento perde (para parar de balançar)", float(d.get("amortecimento", 2.0)), 0.0, 20.0, 0.1, func(x: float) -> void:
				d["amortecimento"] = x
				muda.call())
		if tipo in ["dobradica", "eixo", "pistao"]:
			_desl_cam("Velocidade", "Motor: graus por segundo (dobradiça, eixo) ou metros por segundo (pistão)", float(d.get("velocidade", 0.0)), -720.0, 720.0, 1.0, func(x: float) -> void:
				d["velocidade"] = x
				muda.call())
		if tipo in ["dobradica", "eixo"]:
			_desl_cam("Força", "Força do motor (0 = solto)", float(d.get("forca", 0.0)), 0.0, 2000.0, 5.0, func(x: float) -> void:
				d["forca"] = x
				muda.call())
		if tipo in ["dobradica", "trilho", "pistao"]:
			_desl_cam("Mínimo", "Limite: graus (dobradiça) ou metros (trilho, pistão); mín. e máx. 0 = sem limite", float(d.get("min", 0.0)), -360.0, 360.0, 1.0, func(x: float) -> void:
				d["min"] = x
				muda.call())
			_desl_cam("Máximo", "", float(d.get("max", 0.0)), -360.0, 360.0, 1.0, func(x: float) -> void:
				d["max"] = x
				muda.call())
		if tipo == "dobradica":
			var cp := CheckBox.new()
			cp.text = "Cai com o peso (ponte levadiça)"
			cp.button_pressed = bool(d.get("peso", false))
			cp.toggled.connect(func(on: bool) -> void:
				d["peso"] = on
				muda.call())
			v.add_child(cp)
		if tipo == "corrente":
			_desl_cam("Elos", "Quantos elos aparecem", float(d.get("elos", 6)), 0.0, 40.0, 1.0, func(x: float) -> void:
				d["elos"] = int(x)
				muda.call())
			v.add_child(CowPainelModelo._campo_texto(str(d.get("modelo_elo", "")), func(t: String) -> void:
				d["modelo_elo"] = t
				muda.call(), 120, "O modelo de cada elo (uma peça pequena sua)"))
		_desl_cam("Resistência", "Força com que ela rompe (0 = nunca)", float(d.get("resistencia", 0.0)), 0.0, 2000.0, 5.0, func(x: float) -> void:
			d["resistencia"] = x
			muda.call())
		_dir = antes
		var bx := CowTema.botao_leve("Tirar esta ligação", "")
		bx.pressed.connect(func() -> void:
			_ligacoes_mundo().erase(d)
			muda.call()
			_mostrar_dir())
		v.add_child(bx)


## As ligações no mapa: uma linha da coisa até a âncora, com a cor do tipo.
func _desenhar_ligacoes() -> void:
	var ents := _entidades()
	for d: Dictionary in _ligacoes_mundo():
		var ia := int(d.get("a", -1))
		if ia < 0 or ia >= ents.size():
			continue
		var pa: Variant = ents[ia].get("props", {}).get("posicao")
		if not (pa is Vector3):
			continue
		var an := CowCaminho._v(d.get("ancora", [0, 0, 0]))
		var wa := Vector3(pa.x, _terreno.altura_em(pa.x, pa.z) + pa.y + 0.5, pa.z)
		var wb := Vector3(an.x, _terreno.altura_em(an.x, an.z) + an.y + 0.5, an.z)
		var cor: Color = {"rigida": Color(0.9, 0.9, 0.9), "corda": Color(0.85, 0.7, 0.4), "corrente": Color(0.7, 0.7, 0.75), "mola": Color(0.4, 1.0, 0.5),
			"dobradica": Color(1.0, 0.6, 0.3), "eixo": Color(1.0, 0.85, 0.3), "esferica": Color(0.6, 0.7, 1.0), "trilho": Color(0.4, 0.9, 1.0), "pistao": Color(1.0, 0.4, 0.6)}.get(str(d.get("tipo", "")), Color.WHITE)
		var sa := vista.posicao_na_tela(wa)
		var sb := vista.posicao_na_tela(wb)
		_sobre.draw_dashed_line(sa, sb, cor, 2.0, 6.0)
		_sobre.draw_circle(sb, 5.0, cor)
		_sobre.draw_string(get_theme_default_font(), sb + Vector2(7, -5), str(d.get("tipo", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cor)
