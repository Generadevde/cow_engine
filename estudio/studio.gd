class_name CowStudio
extends Control
## O Cow Studio. Cinco regiões: a barra da esquerda com os estúdios, o cabeçalho (menu do projeto,
## onde você está, a pesquisa, Testar e os botões dos painéis), e em cada estúdio o explorador, a área
## de trabalho, o inspetor e o painel de baixo (CowArea). Salva sozinho e guarda cópias de segurança.

## A barra da esquerda: [nome, ícone, o que faz, estúdios de dentro]. "Arte" junta Peças, Materiais,
## Efeitos e Animação (as abas aparecem em cima quando você está nela).
const BARRA := [
	["Mundo", "mundo", "Pintar o chão, levantar morros, construir e pôr as coisas no lugar.", ["Mundo"]],
	["Arte", "arte", "Peças de cubinhos, materiais e cores, efeitos e animação.", ["Peças", "Materiais", "Efeitos", "Animação"]],
	["Lógica", "logica", "As regras do jogo com caixinhas, e o laboratório para testar.", ["Lógica"]],
	["IA", "ia", "Mentes: necessidades, personalidade, emoções, percepção e como cada um decide o que fazer.", ["IA"]],
	["Telas", "telas", "HUD, menus, inventários e janelas, as conversas com os personagens, as cenas e as missões.", ["Telas"]],
	["Som", "som", "Sons feitos por síntese (sem arquivo) ou gravados, e músicas num sequenciador, com trilhas que mudam com o jogo.", ["Som"]],
]
const DICAS_ARTE := {
	"Peças": "Montar peças com cubinhos: personagens, árvores, casas, objetos.",
	"Materiais": "Criar materiais (quais letras e como reagem à luz) e cores.",
	"Efeitos": "Fogo, fumaça, magia, explosões: efeitos feitos de camadas de letras.",
	"Animação": "Separar uma peça em partes que se mexem e criar animações com linha do tempo.",
}
## Os estúdios, para os atalhos (Ctrl + 1 a 9).
const ESTUDIOS := [["", [["Peças"], ["Materiais"], ["Efeitos"], ["Animação"], ["Som"], ["Mundo"], ["Lógica"], ["IA"], ["Telas"]]]]

const PECAS := preload("res://principal.tscn")
const INTERVALO_SALVAR := 20.0
const INTERVALO_COPIA := 300.0
const MAX_COPIAS := 15

var materiais: CowMateriais
var efeitos: CowEfeitos
var animacao: CowEspacoAnimacao
var som: CowEspacoSom
var ia: CowEspacoIA
var telas: CowEspacoTelas
var projeto: CowProjeto
var logica: CowLogica
var mundo: CowEspacoMundo
var jogar: CowJogar
var pecas: Control
var _b_testar: Button
var _antes_de_jogar := "Lógica"
var _conteudo: Control
var _abas := {}  ## nome -> Button
var _espaco := ""
var _desf := CowDesfazer.new()  ## desfazer dos espaços sem desfazer próprio
var _nome_proj: Label
var _estado: Label
var _sujo := false
var _t_salvar := 0.0
var _t_copia := 0.0
var _recado_ate := 0.0
var _tutorial: CowTutorial
var _manual: CowManual
var _d_abrir: FileDialog
var _teste := ""
var _quadro := 0


static func pasta_base() -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs == "":
		return OS.get_user_data_dir()
	return docs.path_join("Cow Studio")


static func pasta_projetos() -> String:
	return pasta_base().path_join("projetos")


static func pasta_biblioteca() -> String:
	return pasta_base().path_join("biblioteca")


func _ready() -> void:
	# modo jogo: o jogo exportado (ou "--jogo=<pasta>") abre direto, sem o Studio
	if OS.has_feature("jogo") or Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--jogo=")):
		get_tree().change_scene_to_file.call_deferred("res://jogo.tscn")
		return
	get_tree().auto_accept_quit = false
	theme = CowTema.criar()
	var fundo := ColorRect.new()
	fundo.color = CowTema.FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_aplicar_escala()
	var raiz := HBoxContainer.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 0)
	add_child(raiz)
	raiz.add_child(_barra_lateral())
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	raiz.add_child(vb)
	vb.add_child(_barra())
	_abas_arte = HBoxContainer.new()
	_abas_arte.add_theme_constant_override("separation", 2)
	var mga := MarginContainer.new()
	mga.add_theme_constant_override("margin_left", 8)
	mga.add_theme_constant_override("margin_bottom", 6)
	mga.add_child(_abas_arte)
	vb.add_child(mga)
	_abas_arte.visibility_changed.connect(func() -> void: mga.visible = _abas_arte.visible)
	for nome_a: String in ["Peças", "Materiais", "Efeitos", "Animação"]:
		var ba := CowTema.botao(nome_a, DICAS_ARTE[nome_a] + "\n(%s)" % CowPreferencias.atalho(CowProjeto.id_de(nome_a, {})))
		ba.toggle_mode = true
		ba.icon = CowTema.icone({"Peças": "pecas", "Materiais": "materiais", "Efeitos": "efeitos", "Animação": "animacao"}[nome_a])
		ba.set_meta("estudio", nome_a)
		ba.pressed.connect(func() -> void: ir_para(nome_a))
		_abas_arte.add_child(ba)
	var mg := MarginContainer.new()
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "bottom"]:
		mg.add_theme_constant_override("margin_" + k, 8)
	mg.add_theme_constant_override("margin_top", 0)
	vb.add_child(mg)
	_conteudo = Control.new()
	_conteudo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mg.add_child(_conteudo)
	logica = CowLogica.new()
	logica.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logica.mudou.connect(func() -> void: _sujo = true)
	logica.recado.connect(avisar)
	_conteudo.add_child(logica)
	materiais = CowMateriais.new()
	materiais.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	materiais.visible = false
	materiais.mudou.connect(func() -> void:
		_sujo = true
		_desf.mudou(_chave_desfazer())
		_materiais_mudaram())
	materiais.recado.connect(avisar)
	materiais.quer_biblioteca.connect(abrir_biblioteca)
	_conteudo.add_child(materiais)
	efeitos = CowEfeitos.new()
	efeitos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	efeitos.visible = false
	efeitos.mudou.connect(func() -> void:
		_sujo = true
		_desf.mudou(_chave_desfazer()))
	efeitos.recado.connect(avisar)
	_conteudo.add_child(efeitos)
	animacao = CowEspacoAnimacao.new()
	animacao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	animacao.visible = false
	animacao.mudou.connect(func() -> void: _sujo = true)
	animacao.recado.connect(avisar)
	_conteudo.add_child(animacao)
	som = CowEspacoSom.new()
	som.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	som.visible = false
	som.mudou.connect(func() -> void:
		_sujo = true
		_desf.mudou(_chave_desfazer()))
	som.recado.connect(avisar)
	_conteudo.add_child(som)
	ia = CowEspacoIA.new()
	ia.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ia.visible = false
	ia.mudou.connect(func() -> void:
		_sujo = true
		_desf.mudou(_chave_desfazer()))
	_conteudo.add_child(ia)
	telas = CowEspacoTelas.new()
	telas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	telas.visible = false
	telas.mudou.connect(func() -> void:
		_sujo = true
		_desf.mudou(_chave_desfazer()))
	telas.recado.connect(avisar)
	telas.ver_cena.connect(func(id: String) -> void:
		testar()
		if jogar.sim:
			jogar.sim.tocar_cena(id))
	_conteudo.add_child(telas)
	mundo = CowEspacoMundo.new()
	mundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mundo.mudou.connect(func() -> void: _sujo = true)
	mundo.recado.connect(avisar)
	mundo.testar_regiao.connect(func(r: Dictionary) -> void: testar(r))
	_conteudo.add_child(mundo)
	jogar = CowJogar.new()
	jogar.com_painel_teste = true
	jogar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	jogar.parou.connect(parar_jogo)
	jogar.recomecar.connect(func() -> void: jogar.comecar(projeto, jogar.mundo_id))
	_conteudo.add_child(jogar)
	jogar.painel.abrir_regra.connect(func(gid: String, nid: String) -> void:
		parar_jogo()
		ir_para("Lógica")
		if projeto.regras.has(gid):
			logica.abrir_grafo("regra", gid)
		elif projeto.caixinhas.has(gid):
			logica.abrir_grafo("caixinha", gid))
	_d_abrir = FileDialog.new()
	_d_abrir.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	_d_abrir.access = FileDialog.ACCESS_FILESYSTEM
	_d_abrir.title = "Abrir projeto (escolha a pasta do projeto)"
	_d_abrir.dir_selected.connect(func(d: String) -> void: abrir(d))
	add_child(_d_abrir)
	# o explorador do projeto: um só, que vai para a esquerda do estúdio aberto
	recursos = CowRecursos.new()
	recursos.studio = self
	explorador = CowExplorador.new()
	for e: Node in [logica, mundo, materiais, efeitos, animacao, som, ia, telas]:
		e.mudou.connect(func() -> void: explorador.atualizar_depois())
	var ultimo := _ler_ultimo()
	if ultimo == "" or not FileAccess.file_exists(ultimo.path_join("projeto.cow.json")):
		ultimo = _instalar_exemplo()
	abrir(ultimo)
	ir_para("Lógica")
	_teste = OS.get_environment("COW_ESTUDIO_TESTE")
	_ver_se_fechou_mal()


## A barra da esquerda: os estúdios com ícone e nome, em dois grupos, e embaixo a ajuda e as preferências.
func _barra_lateral() -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.FUNDO, Color.TRANSPARENT, 0, 0))
	pc.custom_minimum_size.x = 76
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	var logo := TextureRect.new()
	logo.texture = CowTema.icone("vaca")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(76, 44)
	logo.modulate = CowTema.TEXTO
	logo.tooltip_text = "Cow Studio %s" % str(ProjectSettings.get_setting("application/config/version", ""))
	v.add_child(logo)
	var sep := Control.new()
	sep.custom_minimum_size.y = 6
	v.add_child(sep)
	for e: Array in BARRA:
		var nome: String = e[0]
		var dentro: Array = e[3]
		var b := _botao_lateral(nome, e[1], "%s — %s" % [nome, e[2]])
		b.pressed.connect(func() -> void:
			if _espaco == "Jogar":
				parar_jogo()
			ir_para(_ultimo_arte if nome == "Arte" else dentro[0]))
		v.add_child(b)
		_abas[nome] = b
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var ba := _botao_lateral("Ajuda", "ajuda", "O Manual, sem internet: por objetivo, por ferramenta e todas as caixinhas, e os Primeiros passos (%s)." % CowPreferencias.atalho("ajuda"))
	ba.toggle_mode = false
	ba.pressed.connect(func() -> void:
		if _manual:
			_manual.fechar()
		else:
			abrir_manual("inicio"))
	v.add_child(ba)
	var bc := _botao_lateral("Ajustes", "config", "Tamanho da interface e do texto, explicações, atalhos e voltar os painéis ao jeito que vêm.")
	bc.toggle_mode = false
	bc.pressed.connect(abrir_preferencias)
	v.add_child(bc)
	return pc


func _botao_lateral(nome: String, ic: String, dica: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.icon = CowTema.icone(ic)
	b.text = nome
	b.tooltip_text = dica
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.custom_minimum_size = Vector2(76, 54)
	b.add_theme_font_size_override("font_size", CowPreferencias.tam(11))
	b.add_theme_constant_override("icon_max_width", 22)
	b.add_theme_color_override("font_color", CowTema.APAGADO)
	b.add_theme_color_override("font_pressed_color", CowTema.TEXTO)
	b.add_theme_color_override("font_hover_pressed_color", CowTema.TEXTO)
	b.add_theme_color_override("icon_pressed_color", CowTema.DESTAQUE)
	b.add_theme_color_override("icon_hover_pressed_color", CowTema.DESTAQUE)
	var normal := CowTema.caixa(Color.TRANSPARENT, Color.TRANSPARENT, 8, 4)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", CowTema.caixa(CowTema.PAINEL_2, Color.TRANSPARENT, 8, 4))
	var esc := CowTema.caixa(Color(CowTema.DESTAQUE, 0.14), Color.TRANSPARENT, 8, 4)
	esc.border_color = CowTema.DESTAQUE
	esc.border_width_left = 3
	b.add_theme_stylebox_override("pressed", esc)
	b.add_theme_stylebox_override("hover_pressed", esc)
	return b


var _ultimo_arte := "Peças"
var recursos: CowRecursos
var explorador: CowExplorador
var _abas_arte: HBoxContainer
var _menu_proj: MenuButton
var _caminho: Label
var _pesquisa: LineEdit
var _b_paineis := {}  ## "esq" | "dir" | "baixo" -> Button
var _intencoes: CowIntencoes


## O cabeçalho: o menu do projeto, onde você está, a pesquisa, Testar e os botões dos painéis.
func _barra() -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.FUNDO, Color.TRANSPARENT, 0, 8))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	pc.add_child(hb)
	_menu_proj = MenuButton.new()
	_menu_proj.flat = false
	_menu_proj.focus_mode = Control.FOCUS_NONE
	_menu_proj.icon = CowTema.icone("menu")
	_menu_proj.text = "Projeto  ▾"
	_menu_proj.tooltip_text = "Novo, abrir, salvar, cópias de segurança, biblioteca, exportar e atualizar"
	_menu_proj.add_theme_font_override("font", CowTema.fonte_forte())
	_menu_proj.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, Color.TRANSPARENT, 7, 8))
	var pm := _menu_proj.get_popup()
	pm.add_item("Novo projeto…", 0)
	pm.add_item("Abrir projeto…", 1)
	pm.add_item("Salvar      %s" % CowPreferencias.atalho("salvar"), 2)
	pm.add_item("Cópias de segurança…", 3)
	pm.add_separator()
	pm.add_item("Biblioteca (levar e trazer de outros projetos)…", 4)
	pm.add_item("Exportar o jogo…", 5)
	pm.add_separator()
	pm.add_item("Atualizar o Cow Studio…", 6)
	pm.add_item("Ajustes da interface e atalhos…", 7)
	pm.id_pressed.connect(_menu_projeto)
	_menu_proj.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_menu_proj.custom_minimum_size.x = 150
	hb.add_child(_menu_proj)
	_nome_proj = Label.new()  # o nome fica no botão do projeto
	_nome_proj.visible = false
	hb.add_child(_nome_proj)
	_caminho = CowTema.rotulo("", 14, CowTema.APAGADO)
	_caminho.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_caminho.clip_text = true
	_caminho.custom_minimum_size.x = 60
	_caminho.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caminho.size_flags_stretch_ratio = 1.4
	_caminho.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(_caminho)
	_pesquisa = LineEdit.new()
	_pesquisa.placeholder_text = "O que você quer fazer?"
	_pesquisa.right_icon = CowTema.icone("busca")
	_pesquisa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pesquisa.custom_minimum_size.x = 180
	_pesquisa.tooltip_text = "Escreva com as suas palavras: \"criar um ataque\", \"fazer um NPC andar\", \"colocar uma condição\", \"criar uma porta\", \"mostrar uma barra de vida\"… (%s)" % CowPreferencias.atalho("pesquisar")
	hb.add_child(_pesquisa)
	_intencoes = CowIntencoes.new()
	_intencoes.studio = self
	add_child(_intencoes)
	_intencoes.ligar(_pesquisa)
	_estado = CowTema.rotulo("", 13, CowTema.SUAVE)
	_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estado.size_flags_stretch_ratio = 0.6
	_estado.clip_text = true
	_estado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_estado.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(_estado)
	var bd := CowTema.botao_icone("desfazer", "Desfazer (Ctrl + Z)")
	bd.pressed.connect(func() -> void: _apertar(KEY_Z, false))
	hb.add_child(bd)
	var br := CowTema.botao_icone("refazer", "Refazer (Ctrl + Y)")
	br.pressed.connect(func() -> void: _apertar(KEY_Y, false))
	hb.add_child(br)
	var bsv := CowTema.botao_icone("salvar", "Salvar (%s). O projeto também salva sozinho a cada %d segundos." % [CowPreferencias.atalho("salvar"), int(INTERVALO_SALVAR)])
	bsv.pressed.connect(salvar)
	hb.add_child(bsv)
	_b_testar = CowTema.botao("Testar", "Joga o mundo aberto de verdade, com as regras do projeto (%s). Esc para parar." % CowPreferencias.atalho("testar"), CowTema.VERDE)
	_b_testar.icon = CowTema.icone("testar")
	_b_testar.custom_minimum_size.x = 96
	_b_testar.pressed.connect(func() -> void:
		if _espaco == "Jogar":
			parar_jogo()
		else:
			testar())
	hb.add_child(_b_testar)
	var sep := VSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	hb.add_child(sep)
	for par: Array in [["esq", "painel_esq", "explorador", "Explorador do projeto"], ["baixo", "painel_baixo", "painel_baixo", "Painel de baixo (laboratório, linha do tempo…)"], ["dir", "painel_dir", "inspetor", "Inspetor (os detalhes do que está escolhido)"]]:
		var b := CowTema.botao_icone(par[1], "Mostrar ou esconder: %s (%s)" % [par[3], CowPreferencias.atalho(par[2])], true)
		var reg: String = par[0]
		b.toggled.connect(func(on: bool) -> void:
			var a := _area_atual()
			if a and a.aberta(reg) != on:
				a.abrir(reg, on))
		hb.add_child(b)
		_b_paineis[reg] = b
	return pc


func _menu_projeto(id: int) -> void:
	match id:
		0:
			_pedir_novo()
		1:
			_d_abrir.current_dir = pasta_projetos()
			_d_abrir.popup_centered_ratio(0.6)
		2:
			salvar()
		3:
			_mostrar_copias()
		4:
			abrir_biblioteca()
		5:
			exportar()
		6:
			abrir_atualizar()
		7:
			abrir_preferencias()


## Aperta uma tecla com Ctrl (os botões desfazer e refazer do alto usam o desfazer de cada estúdio).
func _apertar(tecla: Key, shift: bool) -> void:
	for apertado: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = tecla
		ev.physical_keycode = tecla
		ev.ctrl_pressed = true
		ev.shift_pressed = shift
		ev.pressed = apertado
		Input.parse_input_event(ev)


## Algo do projeto mudou pelo explorador (nome, pasta, cópia, apagado): o estúdio dele e o explorador
## mostram de novo.
func recurso_mudou(cat: String, apagou := false) -> void:
	_sujo = true
	if not is_node_ready():
		return
	match str(CowRecursos.ESTUDIO.get(cat, "")):
		"Lógica":
			logica.atualizar_tudo()
		"Materiais":
			materiais._montar_lista()
			materiais._montar_prevista()
		"Efeitos":
			if apagou and not projeto.efeitos.has(efeitos.escolhido):
				efeitos.usar_projeto(projeto)
			else:
				efeitos._montar()
		"Animação":
			if apagou and not projeto.animacoes.has(animacao.anim_id):
				animacao.usar_projeto(projeto)
			else:
				animacao._montar_lista()
		"Som":
			if apagou:
				som.usar_projeto(projeto)
			else:
				som._montar_lista()
				som._montar_direita()
		"IA":
			if apagou and not projeto.mentes.has(ia.mente_id):
				ia.usar_projeto(projeto)
			else:
				ia.montar()
		"Telas":
			if apagou:
				telas.usar_projeto(projeto)
			else:
				telas._montar()
		"Mundo":
			if apagou and not projeto.mundos.has(mundo.mundo_id):
				mundo.abrir_mundo(projeto.mundo_inicial)
			elif cat == "mundos":
				mundo._atualizar_seletor()
			else:
				mundo.escolher_ferramenta(mundo.ferramenta)
	if explorador:
		explorador.atualizar_depois()


## As regiões do estúdio aberto (null no Jogar).
func _area_atual() -> CowArea:
	var e := _no_espaco(_espaco)
	if e and "area" in e and e.get("area") is CowArea:
		return e.get("area")
	return null


func _no_espaco(nome: String) -> Node:
	return {"Lógica": logica, "Mundo": mundo, "Materiais": materiais, "Efeitos": efeitos, "Animação": animacao,
		"Som": som, "IA": ia, "Telas": telas, "Peças": pecas}.get(nome)


## Acende os botões dos painéis conforme o estúdio aberto (e some com os que ele não tem).
func _atualizar_botoes_paineis() -> void:
	var a := _area_atual()
	for reg: String in _b_paineis:
		var b: Button = _b_paineis[reg]
		b.visible = a != null and a.tem(reg)
		if a:
			b.set_pressed_no_signal(a.aberta(reg))


## O caminho do que você está mexendo: estúdio › elemento.
func _atualizar_caminho() -> void:
	if _caminho == null:
		return
	var t := "›  " + ("Jogando" if _espaco == "Jogar" else _espaco)
	var e := _no_espaco(_espaco)
	if e and e.has_method("elemento_atual"):
		var el := str(e.call("elemento_atual"))
		if el != "":
			t += "  ›  " + el
	if _caminho.text != t:
		_caminho.text = t
		_caminho.tooltip_text = t


func _aplicar_escala() -> void:
	get_window().content_scale_factor = CowPreferencias.escala()


var _biblioteca: CowJanelaBiblioteca


func abrir_biblioteca() -> void:
	if projeto == null:
		return
	if _biblioteca == null:
		_biblioteca = CowJanelaBiblioteca.new()
		_biblioteca.theme = theme
		_biblioteca.pasta_biblioteca = pasta_biblioteca()
		_biblioteca.pasta_projetos = pasta_projetos()
		_biblioteca.trouxe.connect(func(_r: Dictionary) -> void:
			# o projeto mudou por baixo: salva e abre de novo, para todos os espaços verem
			salvar()
			abrir(projeto.pasta))
		add_child(_biblioteca)
	_biblioteca.abrir(projeto)


## Exporta o jogo: uma pasta com o projeto e um atalho para abrir só o jogo. Se este Godot tiver os
## modelos de exportação instalados, também gera o programa do jogo (Linux ou Windows) nessa pasta.
func exportar() -> void:
	if projeto == null:
		return
	salvar()
	var id := CowProjeto.id_de(projeto.nome, {})
	var destino := pasta_base().path_join("exportados").path_join(id)
	DirAccess.make_dir_recursive_absolute(destino)
	_copiar_pasta(projeto.pasta, destino.path_join("jogo"))
	# as fontes vão junto (pasta jogo/fontes), com o lembrete das licenças
	var aviso_f := CowFontes.aviso_licenca(projeto)
	if aviso_f != "":
		var fa := FileAccess.open(destino.path_join("LEIA-ME_FONTES.txt"), FileAccess.WRITE)
		if fa:
			fa.store_string(aviso_f)
			fa.close()
	var exe := OS.get_executable_path()
	var fonte := ProjectSettings.globalize_path("res://")
	var editor := OS.has_feature("editor") or not OS.has_feature("template")
	# a pasta leva tudo o que precisa para jogar em outro computador do mesmo sistema, sem nada instalado:
	# o programa do Godot que está rodando, o motor (sem o Studio de criar, os testes e os documentos) e o jogo
	exportar_portatil(destino, exe, fonte, editor)
	# programa de verdade: precisa dos modelos de exportação do Godot (Editor › Gerenciar modelos de exportação)
	var modelos := OS.get_data_dir().path_join("Godot/export_templates/%s.%s" % [Engine.get_version_info()["string"].split(".stable")[0], "stable"])
	var feito := ""
	if editor and DirAccess.dir_exists_absolute(modelos):
		_copiar_pasta(projeto.pasta, fonte.path_join("jogo"))
		var preset := "Jogo Windows" if OS.get_name() == "Windows" else "Jogo Linux"
		var saida := destino.path_join(id + (".exe" if OS.get_name() == "Windows" else ".x86_64"))
		var r := OS.execute(exe, ["--headless", "--path", fonte, "--export-release", preset, saida])
		feito = " e o programa %s" % saida.get_file() if r == 0 else " (o programa não saiu: veja se o Godot tem os modelos de exportação)"
	avisar("Exportado em %s: a pasta do jogo e os atalhos jogar.sh / jogar.bat%s.%s" % [destino, feito, " Confira as licenças das fontes (LEIA-ME_FONTES.txt)." if aviso_f != "" else ""])
	OS.shell_open(destino)


## A pasta do jogo que abre em outro computador do mesmo sistema (Linux ou Windows) sem instalar nada:
## "motor/" (o Cow Engine, só o que o jogo usa), o programa do Godot ao lado e os atalhos jogar.sh e
## jogar.bat com caminhos relativos (a pasta pode ir para qualquer lugar: pendrive, outro computador).
static func exportar_portatil(destino: String, exe: String, fonte: String, editor: bool) -> void:
	var nome_exe := "jogo_godot.exe" if exe.to_lower().ends_with(".exe") else "jogo_godot.x86_64"
	if editor:
		var motor := destino.path_join("motor")
		_apagar_pasta(motor)
		DirAccess.make_dir_recursive_absolute(motor)
		var dir := DirAccess.open(fonte)
		if dir:
			for f in dir.get_files():
				if f == "project.godot" or f.ends_with(".tscn") or f == "icon.svg":
					DirAccess.copy_absolute(fonte.path_join(f), motor.path_join(f))
			for d in ["motor", "estudio", "scripts", "shaders", "arte"]:
				if DirAccess.dir_exists_absolute(fonte.path_join(d)):
					_copiar_pasta(fonte.path_join(d), motor.path_join(d))
			if DirAccess.dir_exists_absolute(fonte.path_join(".godot")):
				_copiar_pasta(fonte.path_join(".godot"), motor.path_join(".godot"), ["editor", "shader_cache"])
		DirAccess.copy_absolute(exe, destino.path_join(nome_exe))
		OS.execute("chmod", ["+x", destino.path_join(nome_exe)])
	var sh := FileAccess.open(destino.path_join("jogar.sh"), FileAccess.WRITE)
	if sh:
		if editor:
			sh.store_string("#!/bin/sh\ncd \"$(dirname \"$0\")\"\nexec ./%s --path ./motor -- --jogo=\"$(pwd)/jogo\"\n" % nome_exe)
		else:
			sh.store_string("#!/bin/sh\ncd \"$(dirname \"$0\")\"\nexec \"%s\" -- --jogo=\"$(pwd)/jogo\"\n" % exe)
		sh.close()
		OS.execute("chmod", ["+x", destino.path_join("jogar.sh")])
	var bat := FileAccess.open(destino.path_join("jogar.bat"), FileAccess.WRITE)
	if bat:
		if editor:
			bat.store_string("@echo off\r\ncd /d \"%%~dp0\"\r\n\"%%~dp0%s\" --path \"%%~dp0motor\" -- --jogo=\"%%~dp0jogo\"\r\n" % nome_exe)
		else:
			bat.store_string("@echo off\r\ncd /d \"%%~dp0\"\r\n\"%s\" -- --jogo=\"%%~dp0jogo\"\r\n" % exe.replace("/", "\\"))
		bat.close()


## "so_regiao": jogar só com o que está dentro desta região (Mundo › Regiões).
func testar(so_regiao := {}) -> void:
	if projeto == null:
		return
	logica._guardar_posicoes()
	projeto.atualizar_pecas()
	if _espaco != "Jogar":
		_antes_de_jogar = _espaco
	ir_para("Jogar")
	jogar.comecar(projeto, mundo.mundo_id, so_regiao)
	_b_testar.text = "Parar"
	_b_testar.icon = CowTema.icone("parar")
	if so_regiao.is_empty():
		avisar("Jogando \"%s\". W A S D andam, E interage, Esc para." % projeto.mundos[jogar.mundo_id].get("nome", jogar.mundo_id))
	else:
		var oq := str({"regiao": "a região \"%s\"" % (so_regiao.get("regiao", so_regiao) as Dictionary).get("nome", ""), "area": "a área marcada", "coisa": "a coisa escolhida", "modelos": "o grupo \"%s\"" % so_regiao.get("modelos", ""), "ponto": "o lugar escolhido"}.get(str(so_regiao.get("tipo", "regiao")), "uma parte"))
		avisar("Testando só %s (%d coisas; o projeto não muda). W A S D andam, Esc para." % [oq, jogar.sim.entidades.size()])


func parar_jogo() -> void:
	jogar.parar()
	_b_testar.text = "Testar"
	_b_testar.icon = CowTema.icone("testar")
	ir_para(_antes_de_jogar)


func ir_para(nome: String) -> void:
	# saindo do editor de peças: a peça se salva antes (a Animação, o Mundo e a Lógica já a encontram)
	if nome != "Peças" and pecas and pecas.has_method("salvar_se_mudou"):
		pecas.salvar_se_mudou()
	if nome != "Jogar" and _espaco == "Jogar":
		jogar.parar()
		_b_testar.text = "Testar"
		_b_testar.icon = CowTema.icone("testar")
	_espaco = nome
	if projeto:
		for ch: String in (["conversas", "cenas", "missoes"] if nome == "Telas" else [nome]):
			_desf.comecar(ch)
	if projeto and (nome == "Mundo" or nome == "Lógica"):
		projeto.atualizar_pecas()
		CowMalhas.esquecer()
	if nome == "Lógica" and mundo.mundo_id != "":
		logica.mundo_id = mundo.mundo_id
	CowPreferencias.espaco_atual = nome
	var grupo_atual := ""
	for e: Array in BARRA:
		if (e[3] as Array).has(nome):
			grupo_atual = e[0]
	if grupo_atual == "Arte":
		_ultimo_arte = nome
	for k in _abas:
		var b: Button = _abas[k]
		b.set_pressed_no_signal(k == grupo_atual)
	_abas_arte.visible = grupo_atual == "Arte"
	for c in _abas_arte.get_children():
		if c is Button:
			(c as Button).set_pressed_no_signal(c.get_meta("estudio", "") == nome)
	logica.visible = nome == "Lógica"
	mundo.visible = nome == "Mundo"
	materiais.visible = nome == "Materiais"
	efeitos.visible = nome == "Efeitos"
	animacao.visible = nome == "Animação"
	som.visible = nome == "Som"
	if nome != "Som" and som:
		som.parar()
	if nome == "Animação" and projeto:
		animacao.entrar()
	ia.visible = nome == "IA"
	if nome == "IA" and projeto:
		ia.usar_projeto(projeto)
	telas.visible = nome == "Telas"
	if nome == "Telas" and projeto:
		telas._novo_laboratorio()
	jogar.visible = nome == "Jogar"
	if nome == "Mundo":
		mundo.vista.sincronizar([])
		mundo.abrir_mundo(mundo.mundo_id)
	if nome == "Peças":
		if pecas == null:
			pecas = PECAS.instantiate()
			pecas.embutido = true
			pecas.pasta_pecas = projeto.pasta.path_join("pecas") if projeto else ""
			pecas.projeto = projeto
			pecas.salvou.connect(func(_c: String) -> void:
				if explorador:
					explorador.atualizar_depois())
			pecas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if pecas.get_parent() == null:
			_conteudo.add_child(pecas)
			if pecas.is_node_ready():
				pecas.atualizar_materiais()
	elif pecas and pecas.get_parent():
		_conteudo.remove_child(pecas)
	var a := _area_atual()
	if a and not a.mudou.is_connected(_atualizar_botoes_paineis):
		a.mudou.connect(_atualizar_botoes_paineis)
	if a and a.esq and explorador:
		a.receber_explorador(explorador)
		explorador.usar(recursos, nome)
	_atualizar_botoes_paineis()
	_atualizar_caminho()


func abrir(pasta: String) -> void:
	if projeto and _sujo:
		salvar()
	var p := CowProjeto.abrir(pasta)
	if p == null:
		avisar("Não consegui abrir \"%s\": não achei o arquivo projeto.cow.json dentro dela (ou ele está estragado; veja Cópias)." % pasta)
		return
	if p.formato_lido > CowProjeto.FORMATO:
		avisar("Este projeto foi salvo por um Cow Studio mais novo (formato %d; este entende até o %d). Abra com o Studio novo: abrir aqui e salvar perderia o que este não conhece." % [p.formato_lido, CowProjeto.FORMATO])
		return
	projeto = p
	_desf.esquecer(p)
	_nome_proj.text = p.nome
	_menu_proj.text = p.nome + "  ▾"
	_nome_proj.tooltip_text = p.nome + "\n" + p.pasta
	_gravar_ultimo(pasta)
	mundo.usar_projeto(p)
	materiais.usar_projeto(p)
	efeitos.usar_projeto(p)
	animacao.usar_projeto(p)
	som.usar_projeto(p)
	ia.usar_projeto(p)
	telas.usar_projeto(p)
	_materiais_mudaram()
	logica.mundo_id = mundo.mundo_id
	logica.usar_projeto(p)
	if explorador:
		explorador.atualizar_depois()
	if pecas:
		pecas.pasta_pecas = p.pasta.path_join("pecas")
		pecas.projeto = p
	CowIcones.esquecer()
	CowRocha.esquecer()
	_sujo = false
	avisar("Projeto aberto: " + p.pasta)


## Materiais ou cores mudaram: quem desenha relê o catálogo.
func _materiais_mudaram() -> void:
	mundo.vista.atualizar_materiais()
	if jogar.vista:
		jogar.vista.atualizar_materiais()
	if pecas and pecas.is_inside_tree():
		pecas.atualizar_materiais()


func salvar() -> void:
	if projeto == null:
		return
	# a peça aberta no editor de peças vai junto (sem nome, ganha um)
	if pecas and pecas.has_method("salvar_se_mudou"):
		pecas.salvar_se_mudou()
	logica._guardar_posicoes()
	if projeto.salvar():
		_sujo = false
		_t_salvar = 0.0
		avisar("Salvo.")
	else:
		avisar("Não consegui salvar em %s. A pasta existe e dá para escrever nela?" % projeto.pasta)


func avisar(t: String) -> void:
	_estado.text = t
	_estado.tooltip_text = t
	_estado.add_theme_color_override("font_color", CowTema.APAGADO)
	_recado_ate = Time.get_ticks_msec() / 1000.0 + 6.0


# --- atualizar o Studio ---------------------------------------------------------------------------

var _atu: CowAtualizar
var _atu_janela: AcceptDialog
var _atu_texto: Label
var _atu_botoes: HBoxContainer


## A pasta do Studio (a que a atualização troca) e onde fica a versão anterior.
static func pasta_app() -> String:
	return ProjectSettings.globalize_path("res://").trim_suffix("/")


static func pasta_versao_anterior() -> String:
	return OS.get_user_data_dir().path_join("versao_anterior")


## O botão Atualizar: procura, mostra o que mudou e atualiza se você quiser.
func abrir_atualizar() -> void:
	if _atu_janela:
		_atu_janela.popup_centered()
		return
	_atu = CowAtualizar.new()
	add_child(_atu)
	_atu_janela = AcceptDialog.new()
	_atu_janela.title = "Atualizar o Cow Studio"
	_atu_janela.ok_button_text = "Fechar"
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(560, 0)
	_atu_texto = Label.new()
	_atu_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_atu_texto.custom_minimum_size = Vector2(540, 0)
	vb.add_child(_atu_texto)
	_atu_botoes = HBoxContainer.new()
	_atu_botoes.add_theme_constant_override("separation", 8)
	vb.add_child(_atu_botoes)
	_atu_janela.add_child(vb)
	_atu_janela.confirmed.connect(_fechar_atualizar)
	_atu_janela.canceled.connect(_fechar_atualizar)
	add_child(_atu_janela)
	_atu_janela.popup_centered(Vector2i(600, 200))
	_atu_mostrar("Procurando versão nova… (você tem a %s)" % CowAtualizar.versao_local())
	var info: Dictionary = await _atu.procurar()
	if _atu_janela == null:
		return
	var anterior := CowAtualizar.versao_guardada(pasta_versao_anterior())
	var voltar := func() -> void:
		var bv := CowTema.botao("Voltar para a %s" % anterior, "Volta os arquivos do Studio para a versão de antes da última atualização")
		bv.pressed.connect(_voltar_versao)
		_atu_botoes.add_child(bv)
	if str(info.get("erro", "")) != "":
		_atu_mostrar("Não deu para procurar: %s.\nO Studio continua funcionando normal sem internet." % info["erro"])
		if anterior != "":
			voltar.call()
		return
	if not bool(info["nova"]):
		_atu_mostrar("Você já tem a versão mais nova (%s)." % CowAtualizar.versao_local())
		if anterior != "":
			voltar.call()
		return
	var lista := ""
	var todas: Array = (info["novidades"] as Array).duplicate()
	todas.reverse()  # a mais nova primeiro
	for t: String in todas.slice(0, 10):
		lista += "\n•  " + t
	if todas.size() > 10:
		lista += "\n•  e mais %d" % (todas.size() - 10)
	_atu_mostrar("Versão nova: %s (você tem a %s).%s\n\nAo atualizar: o projeto aberto é salvo, os arquivos do Studio são trocados (seus projetos não mudam), a versão de agora fica guardada para voltar, e o Studio abre de novo." % [info["versao"], CowAtualizar.versao_local(), ("\n\nO que mudou:" + lista) if lista != "" else ""])
	var ba := CowTema.botao("Atualizar agora", "Baixa e troca os arquivos do Studio", CowTema.VERDE)
	ba.pressed.connect(_atualizar_agora)
	_atu_botoes.add_child(ba)


func _atu_mostrar(t: String) -> void:
	if _atu_texto:
		_atu_texto.text = t
	if _atu_botoes:
		for c in _atu_botoes.get_children():
			c.queue_free()


func _fechar_atualizar() -> void:
	if _atu_janela:
		_atu_janela.queue_free()
	_atu_janela = null
	_atu_texto = null
	_atu_botoes = null


func _atualizar_agora() -> void:
	if projeto and _sujo:
		salvar()
	_atu_mostrar("Baixando…")
	var vigia := func() -> void:
		while _atu_texto and _atu.progresso < 1.0:
			_atu_texto.text = "Baixando… %d%%" % int(_atu.progresso * 100.0)
			await get_tree().create_timer(0.2).timeout
	vigia.call()
	var erro: String = await _atu.baixar_e_aplicar(pasta_app(), pasta_versao_anterior())
	_atu.progresso = 1.0
	if erro != "":
		_atu_mostrar("A atualização não deu certo: %s.\nNada foi trocado pela metade: se algo ficou estranho, \"Voltar\" desfaz." % erro)
		return
	await _reabrir("Atualizado. Refazendo o cache e abrindo de novo…")


func _voltar_versao() -> void:
	if projeto and _sujo:
		salvar()
	var erro := CowAtualizar.voltar(pasta_app(), pasta_versao_anterior())
	if erro != "":
		_atu_mostrar("Não deu para voltar: %s." % erro)
		return
	await _reabrir("Voltou para a versão anterior. Refazendo o cache e abrindo de novo…")


## Refaz o cache do Godot (scripts novos) e abre o Studio de novo.
func _reabrir(texto: String) -> void:
	_atu_mostrar(texto)
	for i in 3:
		await get_tree().process_frame
	var exe := OS.get_executable_path()
	OS.execute(exe, ["--headless", "--path", pasta_app(), "--import"])
	if _teste != "":
		print("CHECAGEM reabrir: pularia para ", exe, " --path ", pasta_app())
		return
	DirAccess.remove_absolute(MARCA_ABERTO)
	OS.create_process(exe, ["--path", pasta_app()])
	get_tree().quit()


## Abre o Manual do lado direito (na página dada, ou na do espaço aberto se não der nenhuma).
func abrir_manual(pagina := "") -> void:
	if pagina == "":
		pagina = CowManualPaginas.do_espaco(_espaco)
		if pagina == "":
			pagina = "inicio"
	if _manual == null:
		_manual = CowManual.new()
		_manual.studio = self
		_manual.fechou.connect(func() -> void: _manual = null)
		add_child(_manual)
		var r := _conteudo.get_global_rect()
		_manual.position = Vector2(r.end.x - 492, r.position.y + 8)
		_manual.size = Vector2(484, r.size.y - 16)
	_manual.abrir(pagina)


## Abre uma demonstração do Manual (um projeto à parte, feito do exemplo). O seu projeto fica salvo.
func abrir_demonstracao(id: String) -> void:
	if projeto and _sujo:
		salvar()
	var pasta := CowDemos.instalar(id, pasta_projetos())
	if pasta == "":
		avisar("Não consegui fazer a demonstração \"%s\"." % id)
		return
	abrir(pasta)
	avisar("Demonstração aberta (um projeto à parte: mexa à vontade). Para voltar ao seu, use Abrir. Aperte ▶ Testar para jogar.")


func abrir_tutorial() -> void:
	if _tutorial:
		return
	ir_para("Lógica")
	_tutorial = CowTutorial.new()
	_tutorial.logica = logica
	_tutorial.studio = self
	_tutorial.acabou.connect(func() -> void: _tutorial = null)
	add_child(_tutorial)
	var r := logica.vista.get_global_rect()
	_tutorial.position = Vector2(r.end.x - 412 - (492.0 if _manual else 0.0), r.position.y + 12)
	_tutorial.size = Vector2(400, 10)


func _mostrar_copias() -> void:
	if projeto == null:
		return
	if _sujo:
		salvar()
	_copia_de_seguranca()
	_t_copia = 0.0
	var base := projeto.pasta.path_join(".copias")
	var dir := DirAccess.open(base)
	var lista := Array(dir.get_directories()) if dir else []
	lista.sort()
	lista.reverse()
	var d := AcceptDialog.new()
	d.title = "Cópias do projeto"
	d.ok_button_text = "Fechar"
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(460, 0)
	vb.add_child(CowTema.explica("Escolha para quando voltar. Antes de voltar, o projeto como está agora também vira uma cópia, então nada se perde."))
	for nome in lista:
		var partes := str(nome).split("_")
		var quando := str(nome)
		if partes.size() == 2:
			var dt := partes[0].split("-")
			quando = "%s/%s às %s" % [dt[2], dt[1], partes[1].replace("-", ":")] if dt.size() == 3 else str(nome)
		var b := CowTema.botao("Voltar para " + quando, "Volta o projeto inteiro para como ele estava nesse momento")
		var caminho := base.path_join(nome)
		b.pressed.connect(func() -> void:
			for sub in ["modelos", "regras", "caixinhas", "mundos"]:
				_apagar_pasta(projeto.pasta.path_join(sub))
			_copiar_pasta(caminho, projeto.pasta, [".copias"])
			abrir(projeto.pasta)
			avisar("Projeto voltou para a cópia de " + str(nome))
			d.hide())
		vb.add_child(b)
	d.add_child(vb)
	add_child(d)
	d.confirmed.connect(d.queue_free)
	d.close_requested.connect(d.queue_free)
	d.popup_centered()


## Cria um projeto com esse nome (na pasta de projetos) e abre ele. Devolve a pasta. Com "basico", ele já
## nasce com o herói do exemplo andando com W A S D (a regra "Andar com o teclado", câmera seguindo) num
## chão com árvores e pedras: dá para testar no primeiro minuto e trocar tudo depois.
func criar_projeto(nome: String, basico := false) -> String:
	nome = nome.strip_edges() if nome.strip_edges() != "" else "Meu jogo"
	var existentes := {}
	var dir := DirAccess.open(pasta_projetos())
	if dir:
		for x in dir.get_directories():
			existentes[x] = true
	var id := CowProjeto.id_de(nome, existentes)
	var p := CowProjeto.new()
	p.nome = nome
	p.calendario["hora_inicial"] = 8.0  # o primeiro teste é de manhã, não de madrugada
	p.mundo_inicial = "inicio"
	p.mundos["inicio"] = {"id": "inicio", "nome": "Início", "entidades": []}
	if basico:
		_comecar_basico(p, pasta_projetos().path_join(id))
	p.salvar(pasta_projetos().path_join(id))
	abrir(p.pasta)
	return p.pasta


func _comecar_basico(p: CowProjeto, pasta: String) -> void:
	var ex := CowProjeto.abrir(ProjectSettings.globalize_path("res://projetos/exemplo"))
	if ex == null:
		return
	DirAccess.make_dir_recursive_absolute(pasta.path_join("pecas"))
	for pc: String in ["guerreiro", "carvalho", "pinheiro", "pedra"]:
		var de := str(ex.pecas.get(pc, ""))
		if de != "" and FileAccess.file_exists(de):
			var para := pasta.path_join("pecas/%s.cow.json" % pc)
			DirAccess.copy_absolute(de, para)
			p.pecas[pc] = para
	if ex.regras.has("andar"):
		p.regras["andar"] = CowGrafo.de_json((ex.regras["andar"] as CowGrafo).para_json())
	for mid: String in ["heroi", "arvore", "pinheiro", "pedra"]:
		if ex.modelos.has(mid):
			var m: Dictionary = CowTipos.de_json(CowTipos.para_json(ex.modelos[mid]))
			m["regras"] = ["andar"] if mid == "heroi" else []
			if mid == "arvore":
				m["propriedades"] = []
			p.modelos[mid] = m
	var ents: Array = p.mundos["inicio"]["entidades"]
	ents.append({"modelo": "heroi", "nome": "Herói", "props": {"posicao": Vector3.ZERO}})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(6.0, 16.0)
		ents.append({"modelo": "pinheiro" if i % 3 == 0 else "arvore", "nome": "", "props": {"posicao": Vector3(cos(a) * r, 0, sin(a) * r), "giro": rng.randf() * 360.0, "tamanho": snappedf(rng.randf_range(0.85, 1.15), 0.01)}})
	for i in 5:
		var a2 := rng.randf() * TAU
		ents.append({"modelo": "pedra", "nome": "", "props": {"posicao": Vector3(cos(a2), 0, sin(a2)) * rng.randf_range(3.0, 10.0), "giro": rng.randf() * 360.0}})


func _pedir_novo() -> void:
	var d := ConfirmationDialog.new()
	d.title = "Projeto novo"
	d.ok_button_text = "Criar"
	d.cancel_button_text = "Cancelar"
	var vb := VBoxContainer.new()
	vb.add_child(CowTema.rotulo("Nome do projeto:", 14))
	var le := LineEdit.new()
	le.text = "Meu jogo"
	le.select_all_on_focus = true
	vb.add_child(le)
	var cb := CheckBox.new()
	cb.text = "Começar com o básico"
	cb.tooltip_text = "Já vem com um herói que anda com W A S D (câmera seguindo) num chão com árvores e pedras: aperte Testar e jogue. Tudo pode ser trocado ou apagado."
	cb.button_pressed = true
	vb.add_child(cb)
	vb.add_child(CowTema.explica("Ele fica em " + pasta_projetos()))
	d.add_child(vb)
	add_child(d)
	d.confirmed.connect(func() -> void:
		criar_projeto(le.text, cb.button_pressed)
		d.queue_free())
	d.canceled.connect(d.queue_free)
	d.popup_centered(Vector2i(440, 220))
	le.grab_focus()


var _t_caminho := 0.0


func _process(delta: float) -> void:
	if Time.get_ticks_msec() / 1000.0 > _recado_ate:
		_estado.text = "não salvo ainda" if _sujo else "salvo"
		_estado.add_theme_color_override("font_color", CowTema.SUAVE)
	_t_caminho -= delta
	if _t_caminho <= 0.0:
		_t_caminho = 0.3
		_atualizar_caminho()
		if explorador and explorador.is_inside_tree():
			explorador.conferir_marca()
	_t_salvar += delta
	_t_copia += delta
	if _t_salvar >= INTERVALO_SALVAR:
		if _sujo:
			salvar()
		else:
			_t_salvar = 0.0
			if pecas and pecas.has_method("salvar_se_mudou"):
				pecas.salvar_se_mudou()
	if _t_copia >= INTERVALO_COPIA and projeto:
		_t_copia = 0.0
		_copia_de_seguranca()
	if _teste != "":
		_quadro += 1
		_rodar_teste()


## Os atalhos (Ajustes › Atalhos troca as teclas).
func fazer_acao(acao: String) -> bool:
	match acao:
		"salvar":
			salvar()
		"ajuda":
			abrir_manual()
		"testar":
			if _espaco == "Jogar":
				parar_jogo()
			elif projeto:
				testar()
		"pesquisar":
			_pesquisa.grab_focus()
			_pesquisa.select_all()
		"explorador", "inspetor", "painel_baixo":
			var a := _area_atual()
			if a == null:
				return false
			a.alternar({"explorador": "esq", "inspetor": "dir", "painel_baixo": "baixo"}[acao])
		_:
			for grupo: Array in ESTUDIOS:
				for e: Array in grupo[1]:
					if CowProjeto.id_de(e[0], {}) == acao:
						if _espaco == "Jogar":
							parar_jogo()
						ir_para(e[0])
						return true
			return false
	return true


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var acao := CowPreferencias.acao_da_tecla(e)
		# no jogo, só Testar/Parar e o Manual; as outras teclas são do jogo
		if acao != "" and (_espaco != "Jogar" or acao in ["testar", "ajuda"]) and fazer_acao(acao):
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and e.ctrl_pressed and (e.keycode == KEY_Z or e.keycode == KEY_Y):
		var foco := get_viewport().gui_get_focus_owner()
		if foco is LineEdit or foco is TextEdit or _chave_desfazer() == "":
			return
		if e.keycode == KEY_Y or e.shift_pressed:
			refazer_geral()
		else:
			desfazer_geral()
		get_viewport().set_input_as_handled()


## Qual pedaço do projeto o espaço aberto mexe (para o desfazer geral); "" se ele tem o próprio.
func _chave_desfazer() -> String:
	if _espaco == "Telas":
		return telas.modo if telas.modo in ["conversas", "cenas", "missoes"] else ""
	return _espaco if CowDesfazer.CAMPOS.has(_espaco) else ""


## Ctrl + Z nos espaços Materiais, Efeitos, Som, IA, Conversas, Cenas e Missões.
func desfazer_geral() -> void:
	var ch := _chave_desfazer()
	if _desf.desfazer(ch):
		_depois_de_desfazer(ch)
		avisar("Desfeito.")
	else:
		avisar("Nada para desfazer aqui.")


## Ctrl + Y (ou Ctrl + Shift + Z): refaz o que foi desfeito.
func refazer_geral() -> void:
	var ch := _chave_desfazer()
	if _desf.refazer(ch):
		_depois_de_desfazer(ch)
		avisar("Refeito.")
	else:
		avisar("Nada para refazer aqui.")


## O projeto voltou: o espaço se monta de novo, mantendo o que estava escolhido se ainda existe.
func _depois_de_desfazer(ch: String) -> void:
	_sujo = true
	match ch:
		"Materiais":
			projeto.aplicar_catalogo()
			materiais.usar_projeto(projeto)
			_materiais_mudaram()
		"Efeitos":
			if not projeto.efeitos.has(efeitos.escolhido):
				efeitos.escolhido = projeto.efeitos.keys()[0] if not projeto.efeitos.is_empty() else ""
			efeitos._montar()
		"Som":
			if not projeto.sons.has(som.som_id):
				som.som_id = projeto.sons.keys()[0] if not projeto.sons.is_empty() else ""
			if not projeto.musicas.has(som.musica_id):
				som.musica_id = projeto.musicas.keys()[0] if not projeto.musicas.is_empty() else ""
			som.mudar_modo(som.modo)
		"IA":
			ia.usar_projeto(projeto)
		"conversas":
			if not projeto.conversas.has(telas.conversa_id):
				telas.conversa_id = projeto.conversas.keys()[0] if not projeto.conversas.is_empty() else ""
			telas._montar()
		"cenas":
			if not projeto.cenas.has(telas._cenas.cena_id):
				telas._cenas.cena_id = projeto.cenas.keys()[0] if not projeto.cenas.is_empty() else ""
			telas._cenas.montar()
		"missoes":
			if not projeto.missoes.has(telas._missoes.missao_id):
				telas._missoes.missao_id = projeto.missoes.keys()[0] if not projeto.missoes.is_empty() else ""
			telas._missoes.montar()
			telas._montar_lista_missoes()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if pecas and pecas.has_method("salvar_se_mudou"):
			pecas.salvar_se_mudou()
		if _sujo:
			salvar()
		DirAccess.remove_absolute(MARCA_ABERTO)
		get_tree().quit()


const MARCA_ABERTO := "user://studio_aberto.marca"


## Se da última vez o Studio não fechou direito (travou, faltou luz), diz o que foi guardado. Depois
## marca que está aberto (a marca sai quando ele fecha pela janela).
func _ver_se_fechou_mal() -> void:
	if FileAccess.file_exists(MARCA_ABERTO) and _teste == "":
		avisar("Da última vez o Studio não fechou direito. O projeto se salva sozinho a cada %d segundos, então quase nada se perdeu. Se algo ficou estranho, \"Cópias\" volta para como estava (uma cópia a cada 5 minutos)." % int(INTERVALO_SALVAR))
	var f := FileAccess.open(MARCA_ABERTO, FileAccess.WRITE)
	if f:
		f.store_string(Time.get_datetime_string_from_system())
		f.close()


## Guarda uma cópia do projeto como estava, para dar para voltar atrás sem medo.
func _copia_de_seguranca() -> void:
	if projeto == null or projeto.pasta == "":
		return
	var base := projeto.pasta.path_join(".copias")
	var nome := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_copiar_pasta(projeto.pasta, base.path_join(nome), [".copias"])
	var dir := DirAccess.open(base)
	if dir:
		var todas := Array(dir.get_directories())
		todas.sort()
		while todas.size() > MAX_COPIAS:
			_apagar_pasta(base.path_join(todas.pop_front()))


static func _copiar_pasta(de: String, para: String, menos: Array = []) -> void:
	DirAccess.make_dir_recursive_absolute(para)
	var dir := DirAccess.open(de)
	if dir == null:
		return
	for f in dir.get_files():
		dir.copy(de.path_join(f), para.path_join(f))
	for d in dir.get_directories():
		if not menos.has(d):
			_copiar_pasta(de.path_join(d), para.path_join(d), menos)


static func _apagar_pasta(caminho: String) -> void:
	var dir := DirAccess.open(caminho)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)
	for d in dir.get_directories():
		_apagar_pasta(caminho.path_join(d))
	DirAccess.remove_absolute(caminho)


func _instalar_exemplo() -> String:
	var destino := pasta_projetos().path_join("exemplo")
	if not FileAccess.file_exists(destino.path_join("projeto.cow.json")):
		_copiar_pasta(ProjectSettings.globalize_path("res://projetos/exemplo"), destino)
	return destino


func _ler_ultimo() -> String:
	var f := FileAccess.open("user://ultimo_projeto.txt", FileAccess.READ)
	if f == null:
		return ""
	var t := f.get_as_text().strip_edges()
	f.close()
	return t


func _gravar_ultimo(pasta: String) -> void:
	var f := FileAccess.open("user://ultimo_projeto.txt", FileAccess.WRITE)
	if f:
		f.store_string(pasta)
		f.close()


# --- testes com tela (COW_ESTUDIO_TESTE) --------------------------------------------------

func _foto(nome: String) -> void:
	var saida := OS.get_environment("COW_FOTOS")
	if saida == "":
		saida = OS.get_temp_dir()
	get_viewport().get_texture().get_image().save_png(saida.path_join(nome + ".png"))


func _rodar_teste() -> void:
	match _teste:
		"quadro":
			match _quadro:
				10:
					logica.abrir_grafo("caixinha", "crise_climatica")
				20:
					_foto("logica_crise")
					logica.abrir_grafo("regra", "fome_e_sede")
				30:
					logica.vista.zoom = 0.85
				36:
					_foto("logica_fome")
					logica.lab.recomecar()
					logica.lab.velocidade = 5.0
					logica.lab.rodar()
				150:
					logica.lab.pausar()
					logica.lab._abas.current_tab = 0
					logica.lab._atualizar(true)
				156:
					_foto("logica_rodando")
					logica.lab.proximo()
				166:
					logica.lab._andar_passo(1)
					logica.lab._andar_passo(1)
				174:
					_foto("logica_passo")
					logica.abrir_grafo("regra", "fome_e_sede")
					logica._escolha_esq = {"tipo": "regra", "id": "fome_e_sede"}
					logica._no_escolhido = ""
					logica._mostrar_dir()
				182:
					_foto("logica_palavras")
					logica._puxando = ["n1", "então", "saida", "fluxo"]
					logica._abrir_busca(Vector2(700, 200))
				190:
					_foto("logica_busca_sugere")
					logica.busca.hide()
					logica._puxando = []
					logica._abrir_busca(Vector2(700, 200))
					logica.busca._busca.text = "machucar"
					logica.busca._preencher()
				198:
					_foto("logica_busca_machucar")
					logica.busca.hide()
					for k in ["n10", "n11", "n12", "n13", "n14"]:
						logica._nos[k].selected = true
					logica._pedir_nome_para_agrupar()
				204:
					var d: CowFabricaGuiada = null
					for c in logica.get_children():
						if c is CowFabricaGuiada:
							d = c
					d._nome = "Perder vida"
					d._avancar()
				210:
					_foto("fabrica_2")
					get_tree().quit()
		"mundo":
			match _quadro:
				10:
					ir_para("Mundo")
				24:
					mundo.vista.pular_zoom(26.0)
				40:
					_foto("mundo_editor")
					mundo.vista.letras = false
				50:
					_foto("mundo_formas")
					mundo.vista.letras = true
					testar()
				70:
					_foto("jogar_1")
					jogar._apertadas = {"S": true, "D": true}
				100:
					jogar._apertadas = {}
					var h: CowEntidade = jogar.sim.todas("heroi")[0]
					var alvo: CowEntidade = null
					var md := INF
					for a: CowEntidade in jogar.sim.todas("arvore"):
						var d: float = a.props["posicao"].distance_to(h.props["posicao"])
						if d < md:
							md = d
							alvo = a
					jogar.sim.mudar(h, "posicao", alvo.props["posicao"] + Vector3(1.4, 0, 1.4))
				110:
					_foto("jogar_perto")
					for i in 3:
						jogar.sim.tecla("E")
				124:
					_foto("jogar_toco")
					jogar.sim.tempo = jogar.sim.tempo + 25.0 * 11.0
				140:
					_foto("jogar_noite")
					get_tree().quit()
		"zoom":
			if _quadro == 10:
				_teste_zoom()
		"agua":
			if _quadro == 10:
				_teste_agua()
		"efeitos":
			if _quadro == 10:
				_teste_efeitos()
		"mundo2":
			if _quadro == 10:
				_teste_mundo2()
		"pincel":
			if _quadro == 10:
				_teste_pincel()
		"construir":
			if _quadro == 10:
				_teste_construir()
		"gerar":
			if _quadro == 10:
				_teste_gerar()
		"combate":
			if _quadro == 10:
				_teste_combate()
		"telas":
			if _quadro == 10:
				_teste_telas()
		"animacao":
			if _quadro == 10:
				_teste_animacao()
		"som":
			if _quadro == 10:
				_teste_som()
		"biblioteca":
			if _quadro == 10:
				_teste_biblioteca()
		"cenas":
			if _quadro == 10:
				_teste_cenas()
		"ia":
			if _quadro == 10:
				_teste_ia()
		"controles":
			if _quadro == 10:
				_teste_controles()
		"dados":
			if _quadro == 10:
				_teste_dados()
		"missoes":
			if _quadro == 10:
				_teste_missoes()
		"caixa":
			if _quadro == 10:
				_teste_caixa_conversa()
		"formas":
			if _quadro == 10:
				_teste_formas()
		"painel":
			if _quadro == 10:
				_teste_painel()
		"frases":
			if _quadro == 10:
				_teste_frases()
		"componentes":
			if _quadro == 10:
				_teste_componentes()
		"aberto":
			if _quadro == 10:
				_teste_aberto()
		"sons":
			if _quadro == 10:
				_teste_sons()
		"poder":
			if _quadro == 10:
				_teste_poder()
		"procedural":
			if _quadro == 10:
				_teste_procedural()
		"viagem":
			if _quadro == 10:
				_teste_viagem()
		"camadas":
			if _quadro == 10:
				_teste_camadas()
		"biomas":
			if _quadro == 10:
				_teste_biomas()
		"vista":
			if _quadro == 10:
				_teste_vista()
		"recortes":
			if _quadro == 10:
				_teste_recortes()
		"alinhar":
			if _quadro == 10:
				_teste_alinhar()
		"conexoes":
			if _quadro == 10:
				_teste_conexoes()
		"previa":
			if _quadro == 10:
				_teste_previa_construcao()
		"liquidos":
			if _quadro == 10:
				_teste_liquidos()
		"favoritos":
			if _quadro == 10:
				_teste_favoritos()
		"ilha":
			if _quadro == 10:
				_teste_ilha()
		"materiais64":
			if _quadro == 10:
				_teste_materiais64()
		"volumes":
			if _quadro == 10:
				_teste_volumes()
		"desfazer":
			if _quadro == 10:
				_teste_desfazer_tela()
		"manual":
			if _quadro == 10:
				_teste_manual_tela()
		"demos":
			if _quadro == 10:
				_teste_demos_tela()
		"independencia":
			if _quadro == 10:
				_teste_independencia()
		"atualizar":
			if _quadro == 10:
				_teste_atualizar_tela()
		"seis":
			if _quadro == 10:
				_teste_seis()
		"espacos":
			if _quadro == 10:
				_teste_espacos()
		"logica2":
			if _quadro == 10:
				_teste_logica2()
		"ajustes":
			if _quadro == 10:
				_teste_ajustes()
		"auditoria":
			if _quadro == 10:
				_teste_auditoria()
		"visual":
			if _quadro == 10:
				_teste_visual()
		"materiais2":
			if _quadro == 10:
				_teste_materiais2()
		"materiais3":
			if _quadro == 10:
				_teste_materiais3()
		"arvores":
			if _quadro == 10:
				_teste_arvores()
		"vento":
			if _quadro == 10:
				_teste_vento()
		"chao_regras":
			if _quadro == 10:
				_teste_chao_regras()
		"agua2":
			if _quadro == 10:
				_teste_agua2()
		"atmosfera":
			if _quadro == 10:
				_teste_atmosfera()
		"personagem":
			if _quadro == 10:
				_teste_personagem()
		"cameras":
			if _quadro == 10:
				_teste_cameras()
		"cameras_editor":
			if _quadro == 10:
				_teste_cameras_editor()
		"demo_cameras":
			if _quadro == 10:
				_teste_demo_cameras()
		"fontes":
			if _quadro == 10:
				_teste_fontes()
		"caminhos":
			if _quadro == 10:
				_teste_caminhos()
		"demo_mecanismos":
			if _quadro == 10:
				_teste_demo_mecanismos()
		"demo_turnos":
			if _quadro == 10:
				_teste_demo_turnos()
		"demo_criacao":
			if _quadro == 10:
				_teste_demo_criacao()
		"criacao_editor":
			if _quadro == 10:
				_teste_criacao_editor()
		"ia_editor":
			if _quadro == 10:
				_teste_ia_editor()
		"orbita":
			if _quadro == 10:
				_teste_orbita()
		"lisa":
			if _quadro == 10:
				_teste_lisa()
		"icones":
			if _quadro == 10:
				_teste_icones()
		"arrasto_anim":
			if _quadro == 10:
				_teste_arrasto_anim()
		"lista_mundo":
			if _quadro == 10:
				_teste_lista_mundo()
		"carimbo_ligado":
			if _quadro == 10:
				_teste_carimbo_ligado()
		"rocha":
			if _quadro == 10:
				_teste_rocha()
		"tutoriais":
			if _quadro == 10:
				_teste_tutoriais()
		"relogio":
			if _quadro == 10:
				_teste_relogio()
		"menus":
			if _quadro == 10:
				_teste_menus()
		"basico":
			if _quadro == 10:
				_teste_basico()
		"rocha_jogo":
			if _quadro == 10:
				_teste_rocha_jogo()
		"mundo_com_fim":
			if _quadro == 10:
				_teste_mundo_com_fim()
		"borda_organica":
			if _quadro == 10:
				_teste_borda_organica()
		"editor_pecas":
			if _quadro == 10:
				_teste_editor_pecas()
		"capim_tracos":
			if _quadro == 10:
				_teste_capim_tracos()
		"capim_vivo":
			if _quadro == 10:
				_teste_capim_vivo()
		"chuva_tracos":
			if _quadro == 10:
				_teste_chuva_tracos()
		"fios":
			if _quadro == 10:
				_teste_fios()
		"demo_ia":
			if _quadro == 10:
				_teste_demo_ia()
		"laboratorio_visual":
			if _quadro == 10:
				_teste_laboratorio_visual()
		"qualidade":
			if _quadro == 10:
				_teste_qualidade()
		"materiais":
			match _quadro:
				10:
					ir_para("Materiais")
				30:
					_foto("materiais_pedra")
					materiais.escolher(1)
				50:
					_foto("materiais_aco")
					materiais._novo_material()
					var id: int = materiais.escolhido
					projeto.materiais[id].merge({"nome": "Cristal mágico", "rampa": ".'*+o0@", "emissao": 2.5, "rugosidade": 0.1, "transparencia": 0.4}, true)
					materiais.escolher_cor(26)
					materiais.escolher(id)
					materiais._refletir()
				80:
					_foto("materiais_cristal")
					ir_para("Peças")
				100:
					_foto("materiais_pecas")
					get_tree().quit()
		"tutorial":
			match _quadro:
				10:
					abrir_tutorial()
				13:
					_foto("tutorial_menu")
					_tutorial._comecar(0)
				16:
					_foto("tutorial_1")
					logica._novo_modelo()
				24:
					var id := ""
					for k in projeto.modelos:
						if k != CowProjeto.MUNDO and not ["pessoa", "vila"].has(k):
							id = k
					projeto.modelos[id]["nome"] = "Galinha"
					projeto.modelos[id]["propriedades"].append({"nome": "fome", "tipo": "num", "inicial": 0.0})
					logica._escolha_esq = {"tipo": "modelo", "id": id}
					logica.atualizar_tudo()
				34:
					logica._nova_regra()
				44:
					logica._onde_por = Vector2(60, 220)
					logica._puxando = []
					logica._por_caixinha("ev.cada")
				50:
					var g := logica.grafo
					var cada := ""
					for k in g.nos:
						if g.nos[k]["op"] == "ev.cada":
							cada = k
					logica._puxando = [cada, "então", "saida", "fluxo"]
					logica._onde_por = Vector2(320, 220)
					logica._por_caixinha("dado.somar")
				56:
					var g := logica.grafo
					for k in g.nos:
						if g.nos[k]["op"] == "dado.somar":
							logica._valor_mudou(k, "propriedade", "fome")
							logica._redesenhar()
				64:
					_foto("tutorial_6")
					var w: Dictionary = projeto.mundos[projeto.mundo_inicial]
					w["entidades"].append({"modelo": "galinha", "nome": "Cocó", "quantidade": 1, "props": {}})
					logica._escolha_esq = {"tipo": "comeco", "id": ""}
					logica._mostrar_dir()
				72:
					_foto("tutorial_7")
					logica.lab.recomecar()
					logica.lab.velocidade = 5.0
					logica.lab.rodar()
				150:
					logica.lab._abas.current_tab = 0
					logica.lab._abertos.clear()
					logica.lab._atualizar(true)
				160:
					_foto("tutorial_fim")
					get_tree().quit()


## Fotos e tempo de quadro em vários zooms (COW_ESTUDIO_TESTE=zoom).
func _teste_zoom() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	ir_para("Mundo")
	var v := mundo.vista
	v.hora = 10.0
	for i in 5:
		await get_tree().process_frame
	var casos: Array = [[120.0, true, true], [70.0, true, true], [84.0, true, true], [30.0, true, true], [18.0, true, true], [11.0, true, true], [7.0, true, true],
		[70.0, false, true], [18.0, true, false]]
	for c: Array in casos:
		v.config["filtro"] = c[1]
		v.letras = c[2]
		v.pular_zoom(c[0])
		for i in 4:
			await get_tree().process_frame
		var nome := "zoom_%02d%s%s" % [int(c[0]), "" if c[1] else "_sem_filtro", "" if c[2] else "_formas"]
		_foto(nome)
		var t0 := Time.get_ticks_usec()
		for i in 20:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 20000.0
		var nv := CowVistaMundo.niveis(v.size.y / v.zoom, v.config)
		print("ZOOM %s: %.1f ms por quadro · letras %.1f px (outra grade %.1f px, mistura %.2f) · vista %dx%d" % [nome, ms, nv["a"], nv["b"], nv["w"], v.size.x, v.size.y])
	v.config["filtro"] = true
	v.letras = true
	# zoom andando, com o mouse parado num ponto
	v.pular_zoom(40.0)
	v.aproximar(0.25, v.size * Vector2(0.7, 0.6))
	for i in 10:
		await get_tree().process_frame
	_foto("zoom_andando")
	v.pular_zoom(30.0)
	mundo.painel_letras.visible = true
	mundo.vista.config["qualidade"] = "personalizada"
	mundo.painel_letras.atualizar()
	for b: Button in mundo.painel_letras.find_children("*", "Button", true, false):
		if b.text.contains("Mais"):
			b.button_pressed = true
			b.toggled.emit(true)
	for i in 4:
		await get_tree().process_frame
	_foto("zoom_painel")
	get_tree().quit()


## Fotos da água e dos contornos de perto (COW_ESTUDIO_TESTE=agua).
func _teste_agua() -> void:
	ir_para("Mundo")
	var v := mundo.vista
	var t := v.terreno
	var soma := Vector3.ZERO
	var n := 0
	for i in t.n:
		for j in t.n:
			var x := t.canto.x + (i + 0.5) * t.cel
			var z := t.canto.y + (j + 0.5) * t.cel
			if t.tipo_em(x, z) == CowTerreno.AGUA:
				soma += Vector3(x, 0, z)
				n += 1
	var lago := soma / maxf(n, 1)
	var casa := Vector3.ZERO
	for e: Dictionary in mundo._entidades():
		if e.get("modelo") == "casa":
			casa = e["props"]["posicao"]
	for c: Array in [["agua_dia", lago, 13.0, 10.0], ["agua_perto", lago, 8.0, 10.0], ["agua_noite", lago, 13.0, 20.5], ["contorno_casa", casa, 11.0, 15.0]]:
		v.alvo = c[1]
		v.pular_zoom(c[2])
		v.hora = c[3]
		for i in 6:
			await get_tree().process_frame
		_foto(c[0])
	get_tree().quit()


## Fotos do espaço Efeitos e do fogo no mundo (COW_ESTUDIO_TESTE=efeitos).
func _teste_efeitos() -> void:
	ir_para("Efeitos")
	for i in 40:
		await get_tree().process_frame
	_foto("efeitos_fogo")
	efeitos.novo_efeito("Magia")
	for i in 40:
		await get_tree().process_frame
	_foto("efeitos_magia")
	efeitos.novo_efeito("Explosão")
	for i in 8:
		await get_tree().process_frame
	_foto("efeitos_explosao")
	ir_para("Mundo")
	var v := mundo.vista
	for e: Dictionary in mundo._entidades():
		if e.get("modelo") == "fogueira":
			v.alvo = e["props"]["posicao"]
	v.pular_zoom(9.0)
	v.hora = 21.0
	for i in 40:
		await get_tree().process_frame
	_foto("efeitos_mundo_noite")
	get_tree().quit()


## Fotos das ferramentas novas do espaço Mundo (COW_ESTUDIO_TESTE=mundo2).
func _teste_mundo2() -> void:
	ir_para("Mundo")
	var v := mundo.vista
	v.pular_zoom(30.0)
	mundo.escolher_ferramenta(CowEspacoMundo.F.TERRENO)
	mundo.modo_esculpir = "ruido"
	mundo.pincel = 6.0
	mundo.escolher_ferramenta(CowEspacoMundo.F.TERRENO)
	mundo._lembrar()
	for i in 6:
		mundo._terreno.esculpir("ruido", Vector3(10, 0, -12), 6.0, 0.6, "redondo", 1.0, 0.0, 7)
	mundo._malha_suja = true
	mundo._mouse_chao = Vector3(10, mundo._terreno.altura_em(10, -12), -12)
	for i in 8:
		await get_tree().process_frame
	_foto("mundo2_esculpir")
	mundo.escolher_ferramenta(CowEspacoMundo.F.AREA)
	mundo._area_a = Vector2(-14, -14)
	mundo._area_b = Vector2(-2, -4)
	mundo._mostrar_dir()
	for i in 6:
		await get_tree().process_frame
	_foto("mundo2_area")
	mundo._copiar_area(true)
	mundo._colando = true
	mundo._mouse_chao = Vector3(12, 0, 12)
	mundo._mostrar_dir()
	mundo._colar_em(Vector2(12, 12))
	for i in 8:
		await get_tree().process_frame
	_foto("mundo2_colado")
	get_tree().quit()


## Fotos do pincel de coisas e do carimbo (COW_ESTUDIO_TESTE=pincel).
func _teste_pincel() -> void:
	ir_para("Mundo")
	var v := mundo.vista
	v.pular_zoom(34.0)
	mundo.escolher_ferramenta(CowEspacoMundo.F.PINCEL)
	var id := "floresta"
	var pc := CowPincel.novo(id, "Floresta mista")
	pc["elementos"] = [CowPincel.elemento("pinheiro"), CowPincel.elemento("arvore"), CowPincel.elemento("pedra")]
	pc["elementos"][2]["chance"] = 0.3
	pc["densidade"] = 0.12
	pc["espaco"] = 2.2
	pc["chao"] = 5
	projeto.pinceis[id] = pc
	mundo.pincel_id = id
	mundo.pincel = 7.0
	mundo.escolher_ferramenta(CowEspacoMundo.F.PINCEL)
	mundo._lembrar()
	mundo._botao = MOUSE_BUTTON_LEFT
	mundo._passar_pincel(Vector3(14, 0, -14))
	mundo._terminar()
	mundo._mouse_chao = Vector3(-14, 0, 14)
	mundo._previa_onde = Vector3(INF, 0, INF)
	for i in 8:
		await get_tree().process_frame
	_foto("pincel_floresta")
	mundo.escolher_ferramenta(CowEspacoMundo.F.AREA)
	mundo._area_a = Vector2(-10, -14)
	mundo._area_b = Vector2(-2, -4)
	mundo._copiar_area(true)
	var cid := "casa"
	projeto.carimbos[cid] = CowCarimbo.novo(cid, "Casa com quintal", mundo._area_copia["entidades"], mundo._area_copia["tam"], mundo._area_copia["terreno"])
	mundo.carimbo_id = cid
	mundo.carimbo_giro = 90.0
	mundo.escolher_ferramenta(CowEspacoMundo.F.CARIMBO)
	mundo._lembrar()
	mundo._por_carimbo(Vector3(12, 0, 12))
	mundo._mouse_chao = Vector3(-15, 0, 10)
	mundo._previa_onde = Vector3(INF, 0, INF)
	for i in 8:
		await get_tree().process_frame
	_foto("pincel_carimbo")
	get_tree().quit()


## Fotos da construção (COW_ESTUDIO_TESTE=construir).
func _teste_construir() -> void:
	ir_para("Mundo")
	var v := mundo.vista
	v.alvo = Vector3(11, 0, 9)
	v.pular_zoom(16.0)
	v.hora = 15.0
	# abre espaço: tira as coisas do lugar (menos o herói)
	mundo.escolher_ferramenta(CowEspacoMundo.F.AREA)
	mundo._area_a = Vector2(6, 4)
	mundo._area_b = Vector2(17, 14)
	var tirar := mundo._na_area().filter(func(i: int) -> bool: return mundo._entidades()[i].get("modelo") != "heroi")
	mundo._apagar_indices(tirar)
	mundo._terreno.pintar_pincel(Vector3(11.5, 0, 9), 6.0, 0, "quadrado")
	mundo.escolher_ferramenta(CowEspacoMundo.F.CONSTRUIR)
	mundo._lembrar()
	mundo.modo_construir = "sala"
	mundo._construir_clique(Vector3(8, 0, 6))
	mundo._con_b = Vector2(15, 11)
	mundo._terminar()
	mundo.modo_construir = "porta"
	mundo._construir_clique(Vector3(11.5, 0, 11))
	mundo.modo_construir = "janela"
	mundo._construir_clique(Vector3(15, 0, 8.5))
	mundo._construir_clique(Vector3(9.5, 0, 11))
	for i in 8:
		await get_tree().process_frame
	_foto("construir_sala")
	mundo.modo_construir = "telhado"
	mundo._construir_clique(Vector3(8, 0, 6))
	mundo._con_b = Vector2(15, 11)
	mundo._terminar()
	mundo.ver_um_andar = false
	mundo._sincronizar()
	for i in 8:
		await get_tree().process_frame
	_foto("construir_telhado")
	salvar()
	testar()
	for i in 20:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.todas("heroi")[0]
	jogar.sim.mudar(h, "posicao", Vector3(11.5, 0, 9))
	for i in 20:
		await get_tree().process_frame
	_foto("construir_dentro")
	get_tree().quit()


## Fotos da geração e das regiões (COW_ESTUDIO_TESTE=gerar).
func _teste_gerar() -> void:
	ir_para("Mundo")
	mundo._novo_mundo()
	var v := mundo.vista
	v.pular_zoom(52.0)
	v.hora = 11.0
	mundo.escolher_ferramenta(CowEspacoMundo.F.GERAR)
	mundo._gerador_exemplo()
	mundo.semente_gerar = 4
	mundo._gerar(Rect2())
	while not mundo._geracao.is_empty():
		await get_tree().process_frame
	mundo._mostrar_dir()
	for i in 8:
		await get_tree().process_frame
	_foto("gerar_mundo")
	mundo.escolher_ferramenta(CowEspacoMundo.F.REGIAO)
	mundo._reg_a = Vector2(-20, -20)
	mundo._reg_b = Vector2(-6, -8)
	mundo._regiao_arraste()
	var r: Dictionary = mundo._regioes()[0]
	r["nome"] = "Vila protegida"
	r["protegida"] = true
	r["props"] = {"perigo": 0.0, "dono": "Reino do Sul"}
	mundo.forma_regiao = "circulo"
	mundo._reg_a = Vector2(10, 8)
	mundo._reg_b = Vector2(18, 8)
	mundo._regiao_arraste()
	mundo._regioes()[1]["nome"] = "Floresta Temporal"
	mundo.regiao_escolhida = 1
	mundo.escolher_ferramenta(CowEspacoMundo.F.REGIAO)
	for i in 8:
		await get_tree().process_frame
	_foto("gerar_regioes")
	mundo._area_a = Vector2(-24, -24)
	mundo._area_b = Vector2(4, 4)
	mundo.semente_gerar = 77
	mundo.escolher_ferramenta(CowEspacoMundo.F.GERAR)
	mundo._gerar(mundo._area_rect())
	while not mundo._geracao.is_empty():
		await get_tree().process_frame
	for i in 8:
		await get_tree().process_frame
	_foto("gerar_area")
	# um mundo grande (256 x 256): a geração roda noutra linha, com andamento e Cancelar
	mundo._terreno = CowTerreno.novo(256, 1.0)
	mundo.vista.usar_terreno(mundo._terreno)
	mundo.vista.pular_zoom(120.0)
	mundo._gerar(Rect2())
	for i in 20:
		await get_tree().process_frame
	_foto("gerar_andamento")
	(mundo._geracao["sim"] as CowSim).cancelar = true
	while not mundo._geracao.is_empty():
		await get_tree().process_frame
	print("cancelado: o mundo grande ficou com %d coisas" % mundo._entidades().size())
	get_tree().quit()


## Fotos do combate com F3 ligado (COW_ESTUDIO_TESTE=combate). Os modelos são criados só aqui.
func _teste_combate() -> void:
	var bola := CowProjeto.novo_modelo_vazio("bola_teste", "Bola de fogo")
	bola["propriedades"] = [{"nome": "efeito", "tipo": "texto", "inicial": "fogo"}]
	projeto.modelos["bola_teste"] = bola
	var alvo := CowProjeto.novo_modelo_vazio("alvo_teste", "Alvo")
	alvo["aparencia"] = "pedra"
	alvo["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 100.0}]
	alvo["regras"] = ["alvo_teste"]
	projeto.modelos["alvo_teste"] = alvo
	var g := CowGrafo.new()
	g.id = "alvo_teste"
	g.nome = "Alvo leva dano"
	var at := g.novo_no("ev.ser_acertado")
	var da := g.novo_no("dado.somar", {"propriedade": "vida", "quanto": -25.0})
	var tr := g.novo_no("jog.tremer", {"força": 0.3, "segundos": 0.3})
	g.ligar(at, "então", da, ">")
	g.ligar(da, "então", tr, ">")
	projeto.regras["alvo_teste"] = g
	ir_para("Mundo")
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	s.depurar = true
	var h: CowEntidade = s.todas("heroi")[0]
	var hp: Vector3 = h.props["posicao"]
	for k in 3:
		s.criar("alvo_teste", {"posicao": hp + Vector3(6 + k * 0.6, 0, -3 + k * 3)})
	h.props["giro"] = 90.0
	var q := CowQuadro.new(CowGrafo.new(), h)
	var lanca := q.grafo.novo_no("cmb.lancar", {"modelo": "bola_teste", "velocidade": 7.0, "altura": 1.0})
	q.grafo.ligar(q.grafo.novo_no("ent.eu"), "entidade", lanca, "de")
	var area := q.grafo.novo_no("cmb.area", {"forma": "cone", "alcance": 9.0, "ângulo": 70.0, "modelo": "alvo_teste"})
	q.grafo.ligar(q.grafo.novo_no("ent.eu"), "entidade", area, "centro")
	s._correr(q, lanca)
	s._calcular(q, area, s.meta(q.grafo, area))
	for i in 12:
		await get_tree().process_frame
	_foto("combate_voo")
	for i in 30:
		s._calcular(q, area, s.meta(q.grafo, area))
		await get_tree().process_frame
	_foto("combate_acerto")
	get_tree().quit()


## Fotos do espaço Telas e das telas no jogo (COW_ESTUDIO_TESTE=telas). O que é criado aqui é só para o teste.
func _teste_telas() -> void:
	var h: Dictionary = projeto.modelos["heroi"]
	h["propriedades"].append({"nome": "vida", "tipo": "num", "inicial": 70.0})
	h["propriedades"].append({"nome": "mochila", "tipo": "lista", "inicial": []})
	ir_para("Telas")
	var hud := CowTela.nova("hud", "HUD")
	var b := CowTela.elemento("barra", "vida")
	b["pos"] = [40.0, 40.0]
	b["tam"] = [420.0, 30.0]
	b["texto"] = "{vida} / 100"
	b["liga"] = {"quem": "jogador", "nome": "", "propriedade": "vida", "maximo": "100"}
	var t := CowTela.elemento("texto", "madeira")
	t["pos"] = [40.0, 84.0]
	t["texto"] = "Madeira: {madeira}"
	var bt := CowTela.elemento("botao", "abrir_mochila")
	bt["ancora"] = "baixo_dir"
	bt["pos"] = [40.0, 40.0]
	bt["texto"] = "Mochila (I)"
	bt["clique"] = {"acao": "alternar", "alvo": "Mochila"}
	var arte := CowTela.elemento("letras", "logo")
	arte["ancora"] = "topo_dir"
	arte["pos"] = [40.0, 30.0]
	arte["tam"] = [200.0, 110.0]
	arte["fonte"] = 26.0
	arte["texto"] = " /\\_/\\\n( o.o )\n > ^ <"
	arte["mov"] = {"tipo": "balançar", "forca": 2.0, "vel": 0.7, "quando": {"modo": "sempre"}}
	bt["mov"] = {"tipo": "pulsar", "forca": 1.5, "vel": 1.0, "quando": {"modo": "sempre"}}
	hud["elementos"] = [b, t, bt, arte]
	projeto.telas["hud"] = hud
	var mo := CowTela.nova("mochila", "Mochila")
	mo["comeca_aberta"] = false
	mo["entrada"] = "crescer"
	var pn := CowTela.elemento("painel", "fundo")
	pn["ancora"] = "meio"
	pn["pos"] = [0.0, 0.0]
	pn["tam"] = [520.0, 300.0]
	pn["texto"] = "MOCHILA"
	var gr := CowTela.elemento("grade", "itens")
	gr["ancora"] = "meio"
	gr["pos"] = [0.0, 20.0]
	gr["tam"] = [470.0, 200.0]
	gr["colunas"] = 8.0
	gr["slot"] = 52.0
	gr["liga"] = {"quem": "jogador", "nome": "", "propriedade": "mochila", "maximo": "100"}
	gr["clique"] = {"acao": "evento", "alvo": "usar item"}
	mo["elementos"] = [pn, gr]
	projeto.telas["mochila"] = mo
	var c := CowConversa.nova("ana", "Conversa com a ferreira")
	var f1: Dictionary = c["falas"]["f1"]
	f1["texto"] = "Olá, viajante! Precisa de uma espada?|Bom dia! A forja está quente hoje."
	var r1 := CowConversa.resposta("Quero uma espada.", "f2")
	r1["muda"] = {"de": "jogador", "propriedade": "madeira", "soma": -2.0}
	f1["respostas"] = [r1, CowConversa.resposta("Só estou olhando.", ""), CowConversa.resposta("Conte uma história.", "f3")]
	c["falas"]["f2"] = CowConversa.fala("f2", "npc", "Custa 2 de madeira. Volte amanhã!")
	c["falas"]["f3"] = CowConversa.fala("f3", "npc", "Dizem que nesta floresta o tempo anda devagar...")
	projeto.conversas["ana"] = c
	# uma tela no mundo: o nome e uma barra em cima de cada árvore perto
	var tm := CowTela.nova("sobre_arvores", "Sobre as árvores")
	tm["no_mundo"] = {"ligado": true, "modelo": "Árvore", "altura": 4.2, "distancia": 14.0, "tam": [160.0, 44.0]}
	var tn := CowTela.elemento("texto", "nome")
	tn["ancora"] = "topo"
	tn["pos"] = [0.0, 0.0]
	tn["tam"] = [160.0, 22.0]
	tn["alinhar"] = "meio"
	tn["fonte"] = 16.0
	tn["texto"] = "{nome}"
	tn["liga"] = {"quem": "ela", "nome": "", "propriedade": "", "maximo": "100"}
	var tb := CowTela.elemento("barra", "seiva")
	tb["ancora"] = "baixo"
	tb["pos"] = [0.0, 0.0]
	tb["tam"] = [120.0, 12.0]
	tb["cor"] = "#86d39a"
	tb["liga"] = {"quem": "ela", "nome": "", "propriedade": "madeira", "maximo": "5"}
	tm["elementos"] = [tn, tb]
	projeto.telas["sobre_arvores"] = tm
	telas.usar_projeto(projeto)
	telas._modelo_teste = "heroi"
	telas._novo_laboratorio()
	telas.tela_id = "hud"
	telas._previa.telas_previa = ["hud", "mochila"]
	telas.escolhido = 0
	telas._montar()
	telas._sim.mudar(telas._jogador, "mochila", [{"nome": "Espada", "quantidade": 1.0, "icone": "/"}, {"nome": "Poção", "quantidade": 3.0, "icone": "!"}, {"nome": "Maçã", "quantidade": 12.0, "icone": "o"}])
	for i in 10:
		await get_tree().process_frame
	_foto("telas_editor")
	telas.modo = "conversas"
	telas.conversa_id = "ana"
	telas._montar()
	for i in 6:
		await get_tree().process_frame
	_foto("telas_conversa")
	ir_para("Mundo")
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	var heroi: CowEntidade = s.todas("heroi")[0]
	var ana := s.criar("pedra", {"posicao": heroi.props["posicao"] + Vector3(2, 0, 1)}, "Ana")
	s.avisos_tela.append({"texto": "Missão: falar com a ferreira", "ate": s.tempo + 30.0})
	s.baloes.append({"ent": ana, "texto": "Ei, você aí!", "ate": s.tempo + 30.0})
	s.numeros.append({"ponto": heroi.props["posicao"], "texto": "-12", "cor": "#ff5544", "desde": s.tempo, "ate": s.tempo + 30.0, "tam": 26.0, "lado": -0.3})
	s.numeros.append({"ponto": heroi.props["posicao"] + Vector3(0.6, 0, 0), "texto": "+5 ouro", "cor": "#f2c94c", "desde": s.tempo - 0.2, "ate": s.tempo + 30.0, "tam": 18.0, "lado": 0.4})
	CowConversa.comecar(s, c, ana, heroi)
	for i in 10:
		await get_tree().process_frame
	_foto("telas_jogo")
	get_tree().quit()


## Fotos do espaço Animação e do guerreiro andando no jogo (COW_ESTUDIO_TESTE=animacao).
## O esqueleto e as animações são criados só aqui, para testar a ferramenta; nada disso é salvo.
func _teste_animacao() -> void:
	var cubos: Dictionary = Modelo.abrir(projeto.pecas["guerreiro"]).cubos
	var esq := CowEsqueleto.novo(cubos)
	CowEsqueleto.adicionar(esq, "perna esquerda", "corpo", Vector3(-3.5, 8, -0.5))
	CowEsqueleto.adicionar(esq, "perna direita", "corpo", Vector3(2.5, 8, -0.5))
	CowEsqueleto.adicionar(esq, "braço esquerdo", "corpo", Vector3(-9.5, 33, 0))
	CowEsqueleto.adicionar(esq, "braço direito", "corpo", Vector3(7.5, 33, 0))
	CowEsqueleto.adicionar(esq, "cabeça", "corpo", Vector3(-0.5, 38, 0))
	var m := {}
	for c: Vector3i in cubos:
		if c.y <= 7:
			m[c] = "perna esquerda" if c.x <= -1 else "perna direita"
		elif c.x <= -9 and c.y >= 17:
			m[c] = "braço esquerdo"
		elif c.x >= 6 and c.y >= 17 and c.y <= 37:
			m[c] = "braço direito"
		elif c.y >= 38 and c.x >= -5 and c.x <= 4:
			m[c] = "cabeça"
	CowEsqueleto.gravar_mapa(esq, m)
	projeto.esqueletos["guerreiro"] = esq
	projeto.esqueleto_mudou("guerreiro")
	var andar := CowAnimacao.nova("andar_teste", "Andar")
	andar["duracao"] = 0.9
	andar["marcas"] = [{"t": 0.0, "nome": "pisa"}, {"t": 0.45, "nome": "pisa"}]
	for par: Array in [["perna esquerda", 28.0], ["perna direita", -28.0], ["braço esquerdo", -22.0], ["braço direito", 22.0]]:
		var f := CowAnimacao.faixa(andar, "parte", par[0], "giro", true)
		CowAnimacao.por_chave(f, 0.0, Vector3(par[1], 0, 0))
		CowAnimacao.por_chave(f, 0.45, Vector3(-par[1], 0, 0))
	var fc := CowAnimacao.faixa(andar, "parte", "corpo", "posicao", true)
	fc["tipo"] = "onda"
	fc["onda"] = {"base": [0, 0, 0], "amplitude": [0, 0.03, 0], "ciclos": 2.0, "fase": 0.25}
	projeto.animacoes["andar_teste"] = andar
	var golpe := CowAnimacao.nova("golpe_teste", "Golpe")
	golpe["repetir"] = false
	golpe["duracao"] = 0.6
	golpe["camada"] = 1
	golpe["marcas"] = [{"t": 0.3, "nome": "acerta"}]
	var fg := CowAnimacao.faixa(golpe, "parte", "braço direito", "giro", true)
	CowAnimacao.por_chave(fg, 0.0, Vector3(0, 0, 0))
	CowAnimacao.por_chave(fg, 0.18, Vector3(-110, 0, -20), "entrada")
	CowAnimacao.por_chave(fg, 0.32, Vector3(60, 0, 10), "elástico")
	CowAnimacao.por_chave(fg, 0.6, Vector3(0, 0, 0))
	projeto.animacoes["golpe_teste"] = golpe
	CowEsqueleto.adicionar_encaixe(esq, "mão direita", "braço direito", Vector3(7.5, 19, 1))
	ir_para("Animação")
	animacao.escolher_peca("guerreiro")
	animacao.mudar_modo("esqueleto")
	animacao.parte = "braço direito"
	animacao._montar_direita()
	for i in 20:
		await get_tree().process_frame
	_foto("animacao_esqueleto")
	# apontar com o mouse: o cubinho no ponto de giro da cabeça tem que ser da cabeça
	var jc: Node3D = animacao.vista.juntas_de("prev").get("cabeca")
	var tela_cab := animacao.vista.posicao_na_tela(jc.global_position + Vector3(0, 0.12, 0))
	var achou := animacao._pegar(tela_cab)
	print("apontar na cabeça: ", achou)
	# pintar uma parte nova (o escudo) e marcar o ponto de giro dela
	animacao.parte = "braço esquerdo"
	var antes := CowEsqueleto.mapa(esq).size()
	animacao.parte = CowEsqueleto.adicionar(esq, "escudo", "braço esquerdo", Vector3(-11, 25, 0))
	animacao.pincel = "ligados"
	var jb: Node3D = animacao.vista.juntas_de("prev").get("braco esquerdo")
	var hit := animacao._pegar(animacao.vista.posicao_na_tela(jb.global_position + Vector3(-0.08, -0.35, 0.1)))
	print("no braço esquerdo: ", hit)
	animacao._pintar(hit)
	var depois_ := CowEsqueleto.mapa(esq)
	var n_escudo := 0
	for c: Vector3i in depois_:
		if depois_[c] == "escudo":
			n_escudo += 1
	print("pintou %d cubinhos no escudo (mapa %d -> %d)" % [n_escudo, antes, depois_.size()])
	animacao._marcar_giro(hit)
	print("ponto de giro do escudo: ", CowEsqueleto.pivo(esq, "escudo"))
	animacao.desfazer()
	animacao.desfazer()
	print("desfeito: ", CowEsqueleto.nomes(projeto.esqueletos["guerreiro"]))
	esq = projeto.esqueletos["guerreiro"]
	animacao.anim_id = "andar_teste"
	animacao.parte = "perna esquerda"
	animacao.mudar_modo("movimento")
	animacao.ir_para(0.2)
	for i in 12:
		await get_tree().process_frame
	_foto("animacao_andar")
	animacao.anim_id = "golpe_teste"
	animacao.parte = "braço direito"
	animacao.junto = "andar_teste"
	animacao.mudar_modo("movimento")
	animacao._sel = {"f": 0, "k": 2}
	animacao._montar_direita()
	animacao.ir_para(0.18)
	for i in 12:
		await get_tree().process_frame
	_foto("animacao_golpe")
	# arrastar uma parte na prévia gira e marca um quadro-chave
	animacao.ir_para(0.5)
	var jcab: Node3D = animacao.vista.juntas_de("prev").get("cabeca")
	var pc := animacao.vista.posicao_na_tela(jcab.global_position + Vector3(0, 0.12, 0))
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = pc
	animacao._mouse_vista(clique)
	var mov := InputEventMouseMotion.new()
	mov.position = pc + Vector2(0, 40)
	animacao._mouse_vista(mov)
	clique.pressed = false
	animacao._mouse_vista(clique)
	var fcab := CowAnimacao.faixa(golpe, "parte", "cabeça", "giro")
	print("arrastar a cabeça: parte=", animacao.parte, " chaves=", fcab.get("chaves", []))
	# no jogo: o herói anda sozinho com "Andar" quando se move
	projeto.modelos["heroi"]["movimentos"] = [{"quando": "andando", "animacao": "Andar"}]
	ir_para("Mundo")
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	var h: CowEntidade = s.todas("heroi")[0]
	var hp: Vector3 = h.props["posicao"]
	# só para a foto: chegar mais perto que o limite do projeto
	jogar.vista.config = projeto.letras.duplicate()
	jogar.vista.config["perto"] = 2.5
	jogar.vista.config["maior"] = 22.0
	s.camera["zoom"] = 3.0
	for i in 18:
		s.mudar(h, "posicao", hp + Vector3(0, 0, 0.05 * i))
		await get_tree().process_frame
	var pe: Node3D = jogar.vista.juntas_de(h.id).get("perna esquerda")
	print("perna esquerda girando: ", pe.rotation_degrees if pe else "sem junta", " tocando: ", h.anim.get("tocando", []).map(func(o: Dictionary) -> String: return o["anim"]))
	_foto("animacao_jogo")
	s.tocar_animacao(h, "Golpe")
	for i in 6:
		await get_tree().process_frame
	_foto("animacao_jogo_golpe")
	get_tree().quit()


## Fotos do espaço Som (COW_ESTUDIO_TESTE=som). Os sons e a música são criados só aqui, para testar.
func _teste_som() -> void:
	ir_para("Som")
	som.novo_som("Magia")
	som.camada = 0
	som._montar_direita()
	for i in 10:
		await get_tree().process_frame
	_foto("som_magia")
	som.novo_som("Nota")
	som.novo_som("Impacto")
	som.nova_musica()
	var m: Dictionary = som._mus()
	var p0: Dictionary = m["pistas"][0]
	p0["som"] = "Nota"
	for x: Array in [[0, 0], [2, 4], [4, 7], [6, 12], [8, 7], [10, 4], [12, 0], [14, -5], [16, 0], [18, 3], [20, 7], [22, 10], [24, 12], [26, 7], [28, 3], [30, 0]]:
		CowMusica.alternar_nota(p0, x[0], x[1], 2)
	var p1 := CowMusica.pista("Tambor", "Impacto")
	p1["liga"] = {"quem": "jogador", "propriedade": "perigo", "de": 20.0, "ate": 80.0}
	for k in 8:
		CowMusica.alternar_nota(p1, k * 4, 0, 1)
	(m["pistas"] as Array).append(p1)
	som.pista = 0
	som._montar_direita()
	som._mexeu()
	for i in 10:
		await get_tree().process_frame
	_foto("som_musica")
	get_tree().quit()


## Fotos da janela da Biblioteca (COW_ESTUDIO_TESTE=biblioteca).
func _teste_biblioteca() -> void:
	abrir_biblioteca()
	var b := _biblioteca
	for i in b._lista.item_count:
		if b._lista.get_item_text(i) == "Árvore":
			b._lista.select(i, false)
	b._sugerir_nome()
	b._levar()
	for i in 6:
		await get_tree().process_frame
	_foto("biblioteca_levar")
	b._abas.current_tab = 1
	b._encher_trazer()
	if b._lista2.item_count > 0:
		b._lista2.select(0)
		b._ver_conflitos()
	for i in 6:
		await get_tree().process_frame
	_foto("biblioteca_trazer")
	get_tree().quit()


## Fotos do editor de cenas e de uma cena no jogo (COW_ESTUDIO_TESTE=cenas). A cena é criada só aqui.
func _teste_cenas() -> void:
	var c := CowCena.nova("fogo", "Perto do fogo")
	c["duracao"] = 6.0
	var cam := CowCena.acao("camera", 0.0)
	cam["seguir"] = "Herói"
	cam["zoom"] = 9.0
	cam["giro"] = 20.0
	cam["dur"] = 2.0
	var le := CowCena.acao("legenda", 0.3)
	le["texto"] = "Na clareira, ao anoitecer"
	var an := CowCena.acao("andar", 0.8)
	an["quem"] = "Herói"
	an["destino"] = [4.2, 0.0, 3.4]
	an["velocidade"] = 1.5
	var fa := CowCena.acao("falar", 2.4)
	fa["quem"] = "Herói"
	fa["texto"] = "Que frio... ainda bem que tem fogo."
	var ev := CowCena.acao("evento", 4.0)
	ev["evento"] = "descansou"
	var tr := CowCena.acao("transicao", 4.5)
	tr["segundos"] = 1.5
	c["acoes"] = [cam, le, an, fa, ev, tr]
	projeto.cenas["fogo"] = c
	ir_para("Telas")
	telas.modo = "cenas"
	telas._cenas.usar_projeto(projeto)
	telas._cenas.escolher("fogo")
	telas._montar()
	telas._cenas._sel = 2
	telas._cenas.montar()
	telas._cenas.ir_para(2.6)
	for i in 12:
		await get_tree().process_frame
	# marcar no mundo: clicar na prévia muda o destino de "andar"
	var ce := telas._cenas
	var antes: Variant = an["destino"]
	ce._pegar = "destino"
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	clique.position = ce.vista.size * Vector2(0.3, 0.6)
	ce._mouse_vista(clique)
	print("CHECAGEM marcar: ", antes, " -> ", an["destino"], " pegar=", ce._pegar)
	an["destino"] = antes
	# arrastar o bloco da fala 1 s para a direita
	var bl: Array = ce._blocos().filter(func(b: Array) -> bool: return b[0] == (c["acoes"] as Array).find(fa))[0]
	var r: Rect2 = bl[1]
	var desce := InputEventMouseButton.new()
	desce.button_index = MOUSE_BUTTON_LEFT
	desce.pressed = true
	desce.position = r.get_center()
	ce._mouse_tl(desce)
	var mexe := InputEventMouseMotion.new()
	mexe.position = r.get_center() + Vector2(ce._x(1.0) - ce._x(0.0), 0)
	ce._mouse_tl(mexe)
	var sobe := InputEventMouseButton.new()
	sobe.button_index = MOUSE_BUTTON_LEFT
	sobe.pressed = false
	sobe.position = mexe.position
	ce._mouse_tl(sobe)
	print("CHECAGEM arrastar: fala em ", fa["t"], " (era 2.4)")
	fa["t"] = 2.4
	CowCena.ordenar(c)
	ce._sel = (c["acoes"] as Array).find(an)
	ce.montar()
	for i in 4:
		await get_tree().process_frame
	_foto("cenas_editor")
	telas.ver_cena.emit("fogo")
	for i in 40:
		await get_tree().process_frame
	_foto("cenas_jogo")
	get_tree().quit()


## Fotos do espaço IA e do F3 no jogo (COW_ESTUDIO_TESTE=ia). A mente é criada só aqui, no teste.
func _teste_ia() -> void:
	var m := CowMente.nova("aldeao", "Aldeão")
	var fome := CowMente.necessidade("fome")
	fome["por_hora"] = 8.0
	m["necessidades"] = [fome, CowMente.necessidade("sono")]
	m["tracos"] = [CowMente.traco("coragem")]
	m["emocoes"] = [CowMente.emocao("medo")]
	var comer := CowMente.comportamento("comer")
	var c1 := CowMente.consideracao("propriedade")
	c1["prop"] = "fome"
	c1["de"] = 30.0
	c1["ate"] = 90.0
	comer["consideracoes"] = [c1]
	var fugir := CowMente.comportamento("fugir")
	fugir["peso"] = 2.0
	var c2 := CowMente.consideracao("propriedade")
	c2["prop"] = "medo"
	c2["de"] = 10.0
	c2["ate"] = 60.0
	var c3 := CowMente.consideracao("propriedade")
	c3["prop"] = "coragem"
	c3["curva"] = "desce"
	fugir["consideracoes"] = [c2, c3]
	var dormir := CowMente.comportamento("dormir")
	var c4 := CowMente.consideracao("hora")
	c4["de"] = 21.0
	c4["ate"] = 5.0
	var c5 := CowMente.consideracao("propriedade")
	c5["prop"] = "sono"
	c5["curva"] = "sobe rápido"
	dormir["consideracoes"] = [c4, c5]
	var conversar := CowMente.comportamento("conversar")
	conversar["peso"] = 0.6
	var c6 := CowMente.consideracao("percebidos")
	c6["modelo"] = "Pessoa"
	c6["ate"] = 3.0
	conversar["consideracoes"] = [c6]
	var atoa := CowMente.comportamento("à toa")
	atoa["peso"] = 0.25
	m["comportamentos"] = [comer, fugir, dormir, conversar, atoa]
	projeto.mentes["aldeao"] = m
	projeto.modelos["pessoa"]["mente"] = "aldeao"
	ir_para("IA")
	ia.escolher("aldeao")
	ia._valores["propriedade:fome"] = 72.0
	ia._valores["propriedade:medo"] = 15.0
	ia._valores["percebidos:Pessoa"] = 1.0
	ia._montar_lab()
	for i in 12:
		await get_tree().process_frame
	_foto("ia_editor")
	var rolagem := ia._centro.get_parent() as ScrollContainer
	rolagem.scroll_vertical = 100000
	for i in 6:
		await get_tree().process_frame
	_foto("ia_comportamentos")
	ir_para("Lógica")
	logica._escolha_esq = {"tipo": "modelo", "id": "pessoa"}
	logica._mostrar_dir()
	for i in 6:
		await get_tree().process_frame
	var anc: Node = logica._dir
	while anc and not (anc is ScrollContainer):
		anc = anc.get_parent()
	for no: Node in logica._dir.get_children():
		if no is Label and (no as Label).text.to_upper().begins_with("MENTE"):
			if anc:
				(anc as ScrollContainer).scroll_vertical = int((no as Control).position.y) - 40
	for i in 4:
		await get_tree().process_frame
	_foto("ia_modelo")
	testar()
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	var base: Vector3 = h.props["posicao"] if h else Vector3.ZERO
	var fomes := [80.0, 10.0, 40.0]
	for i in 3:
		jogar.sim.criar("pessoa", {"posicao": base + Vector3(-4.0 + i * 4.0, 0, -3.0), "fome": fomes[i], "giro": 180.0, "aparencia": "guerreiro"}, "Pessoa %d" % (i + 1))
	jogar.sim.depurar = true
	for i in 50:
		await get_tree().process_frame
	_foto("ia_jogo")
	get_tree().quit()


## Fotos do painel Controles e física e da física no modelo (COW_ESTUDIO_TESTE=controles). A ação é
## criada só aqui, no teste.
func _teste_controles() -> void:
	var a := CowControles.acao("pular")
	a["entradas"] = ["ESPAÇO", "CONTROLE A"]
	var b := CowControles.acao("atacar")
	b["entradas"] = ["MOUSE ESQUERDO", "CONTROLE RT", "F"]
	projeto.controles["acoes"] = [a, b]
	ir_para("Lógica")
	logica._escolha_esq = {"tipo": "controles", "id": ""}
	logica._mostrar_dir()
	for i in 8:
		await get_tree().process_frame
	_foto("controles_painel")
	logica._escolha_esq = {"tipo": "modelo", "id": "heroi"}
	logica._mostrar_dir()
	for i in 6:
		await get_tree().process_frame
	var anc: Node = logica._dir
	while anc and not (anc is ScrollContainer):
		anc = anc.get_parent()
	for no: Node in logica._dir.get_children():
		if no is Label and (no as Label).text.to_upper().begins_with("FÍSICA"):
			if anc:
				(anc as ScrollContainer).scroll_vertical = int((no as Control).position.y) - 40
	for i in 4:
		await get_tree().process_frame
	_foto("controles_modelo")
	for no: Node in logica._dir.get_children():
		if no is Button and (no as Button).text == "Dar corpo físico":
			(no as Button).pressed.emit()
	print("CHECAGEM corpo: ", projeto.propriedades_de("heroi").map(func(pr: Dictionary) -> String: return "%s=%s" % [pr["nome"], pr.get("inicial")]))
	get_tree().quit()


## Fotos dos bancos de dados e dos saves, e um salvar e carregar de verdade no jogo
## (COW_ESTUDIO_TESTE=dados). O banco e o save são criados só aqui, no teste.
func _teste_dados() -> void:
	var b := CowBanco.novo("itens", "Itens")
	CowBanco.colar(b, "nome\tpreço\tpeso\tchance\nespada\t50\t3,5\t10\nescudo\t35\t5\t20\narco\t40\t1,2\t15\npoção\t8\t0,3\t60\ncoroa\t900\t1\t1")
	projeto.bancos["itens"] = b
	ir_para("Lógica")
	logica._escolha_esq = {"tipo": "banco", "id": "itens"}
	logica.atualizar_tudo()
	for i in 6:
		await get_tree().process_frame
	_foto("dados_banco")
	CowPainelDados._janela = null
	for no: Node in logica._dir.get_children():
		if no is Button and (no as Button).text.begins_with("Abrir a tabela"):
			(no as Button).pressed.emit()
	for i in 6:
		await get_tree().process_frame
	_foto("dados_tabela")
	CowPainelDados._janela.hide()
	# no jogo: salva, anda, carrega e volta
	testar()
	for i in 10:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	var antes: Vector3 = h.props["posicao"]
	CowSalvar.salvar(jogar.sim, "1", "Clareira")
	jogar.sim.mudar(h, "posicao", antes + Vector3(6, 0, 0))
	for i in 10:
		await get_tree().process_frame
	jogar.sim.pedido_carregar = "1"
	for i in 10:
		await get_tree().process_frame
	var h2: CowEntidade = jogar.sim.camera.get("seguir")
	print("CHECAGEM carregar no jogo: ", antes, " -> ", h2.props["posicao"] if h2 else null, " entidades=", jogar.sim.entidades.size(), " avisos=", jogar.sim.avisos.size())
	_foto("dados_jogo")
	parar_jogo()
	ir_para("Lógica")
	logica._escolha_esq = {"tipo": "saves", "id": ""}
	logica._mostrar_dir()
	for i in 6:
		await get_tree().process_frame
	_foto("dados_saves")
	CowSalvar.apagar(projeto, "1")
	get_tree().quit()


## Fotos do editor de missões e da resposta de conversa que começa a missão (COW_ESTUDIO_TESTE=missoes).
## A missão é criada só aqui, no teste.
func _teste_missoes() -> void:
	var m := CowMissao.nova("madeira", "Madeira para a vila")
	m["descricao"] = "A ferreira precisa de lenha para a forja."
	var o1 := CowMissao.objetivo("conversa")
	o1["texto"] = "Falar com a ferreira"
	var o2 := CowMissao.objetivo("propriedade")
	o2["texto"] = "Juntar madeira"
	o2["propriedade"] = "madeira"
	o2["valor"] = 10.0
	var o3 := CowMissao.objetivo("contagem")
	o3["texto"] = "Derrotar lobos"
	o3["nome"] = "lobos"
	o3["quantos"] = 3.0
	o3["opcional"] = true
	var o4 := CowMissao.objetivo("perto")
	o4["texto"] = "Levar até a fogueira"
	o4["nome"] = "Fogueira"
	m["objetivos"] = [o1, o2, o3, o4]
	projeto.missoes["madeira"] = m
	ir_para("Telas")
	telas.modo = "missoes"
	telas._missoes.missao_id = "madeira"
	telas._montar()
	for i in 10:
		await get_tree().process_frame
	_foto("missoes_editor")
	var cv := CowConversa.nova("ferreira", "Ferreira")
	var r := CowConversa.resposta("Eu trago a lenha")
	r["missao"] = {"acao": "comecar", "nome": "Madeira para a vila"}
	r["se_missao"] = {"nome": "Madeira para a vila", "estado": "nenhum"}
	cv["falas"]["f1"]["respostas"] = [r]
	projeto.conversas["ferreira"] = cv
	telas.modo = "conversas"
	telas.conversa_id = "ferreira"
	telas._montar()
	for i in 6:
		await get_tree().process_frame
	for no: Node in telas.find_children("*", "Button", true, false):
		if (no as Button).text.contains("condição e consequência"):
			(no as Button).button_pressed = true
	for i in 6:
		await get_tree().process_frame
	_foto("missoes_conversa")
	get_tree().quit()


## Fotos de uma caixa de conversa feita com tela (COW_ESTUDIO_TESTE=caixa): no editor e no jogo,
## digitando e com as respostas. Tudo criado só aqui, no teste.
func _teste_caixa_conversa() -> void:
	var tl := CowTela.nova("caixa", "Caixa de conversa")
	tl["comeca_aberta"] = false
	var fundo := _el_teste("painel", "baixo", [0, 40], [1100, 330])
	fundo["fundo"] = "#1b1410ee"
	fundo["borda"] = "#c98a4b"
	var retrato := _el_teste("letras", "baixo", [-430, 100], [180, 220])
	retrato["texto"] = " /^^\\\n( o.o )\n > ^ <\n /| |\\\n"
	retrato["fonte"] = 34.0
	var nome := _el_teste("texto", "baixo", [30, 300], [700, 50])
	nome["texto"] = "{falante}"
	nome["fonte"] = 30.0
	nome["cor"] = "#f0b860"
	var fala := _el_teste("texto", "baixo", [80, 210], [800, 80])
	fala["texto"] = "{fala}"
	fala["fonte"] = 26.0
	fala["digitar"] = 22.0
	var resp := _el_teste("respostas", "baixo", [80, 60], [800, 150])
	resp["fonte"] = 24.0
	resp["texto"] = "▸ {resposta}"
	tl["elementos"] = [fundo, retrato, nome, fala, resp]
	projeto.telas["caixa"] = tl
	projeto.conversa_tela = "caixa"
	var cv := CowConversa.nova("ferreira", "Ferreira")
	cv["falas"]["f1"]["texto"] = "A forja está fria. Sem lenha não sai espada nenhuma."
	cv["falas"]["f1"]["respostas"] = [CowConversa.resposta("Eu trago a lenha."), CowConversa.resposta("Quanto custa uma espada?"), CowConversa.resposta("Até mais.")]
	projeto.conversas["ferreira"] = cv
	ir_para("Telas")
	telas.modo = "telas"
	telas.tela_id = "caixa"
	telas._previa.telas_previa = ["caixa"]
	telas._montar()
	for i in 8:
		await get_tree().process_frame
	_foto("caixa_editor")
	testar()
	for i in 6:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	var ana := jogar.sim.criar("pessoa", {"posicao": h.props["posicao"] + Vector3(2, 0, -1), "aparencia": "guerreiro"}, "Ferreira")
	CowConversa.comecar(jogar.sim, cv, ana, h)
	await get_tree().create_timer(0.8).timeout
	_foto("caixa_digitando")
	await get_tree().create_timer(3.0).timeout
	_foto("caixa_respostas")
	get_tree().quit()


## Fotos dos componentes de interface (COW_ESTUDIO_TESTE=componentes): uma casa de inventário e uma
## barra com nome feitas como componentes, usadas numa tela (barras e grade), o editor do componente,
## fazer um componente com elementos escolhidos e a tela no jogo. Não salva nada.
func _teste_componentes() -> void:
	var casa := CowTela.novo_componente("casa", "Casa do inventário", Vector2(64, 64))
	var cf := _el_teste("painel", "topo_esq", [0, 0], [64, 64])
	cf["fundo"] = "#2a2219dd"
	cf["borda"] = "#c98a4b"
	var ci := _el_teste("letras", "meio", [0, 0], [40, 40])
	ci["texto"] = "[icone]"
	ci["fonte"] = 30.0
	ci["alinhar"] = "meio"
	var cq := _el_teste("texto", "baixo_dir", [2, 0], [40, 22])
	cq["texto"] = "[qtd]"
	cq["fonte"] = 16.0
	cq["fundo"] = "#000000aa"
	cq["alinhar"] = "direita"
	cq["quando"] = {"modo": "tem_texto"}
	casa["elementos"] = [cf, ci, cq]
	projeto.componentes["casa"] = casa
	var bn := CowTela.novo_componente("barra_nome", "Barra com nome", Vector2(320, 56))
	var bt := _el_teste("texto", "topo_esq", [0, 0], [320, 26])
	bt["texto"] = "[título]"
	bt["fonte"] = 18.0
	bt["cor"] = "[cor]"
	var bb := _el_teste("barra", "baixo_esq", [0, 0], [320, 24])
	bb["cor"] = "[cor]"
	bb["liga"] = {"quem": "componente", "nome": "", "propriedade": "[atributo]", "maximo": "100"}
	bn["elementos"] = [bt, bb]
	bn["parametros"] = [{"nome": "título", "padrao": "Vida"}, {"nome": "atributo", "padrao": "vida"}, {"nome": "cor", "padrao": "#d9534f"}]
	projeto.componentes["barra_nome"] = bn
	var tl := CowTela.nova("hud_comp", "HUD de teste")
	var i1 := _el_teste("componente", "topo_esq", [40, 40], [320, 56])
	i1["id"] = "vida"
	i1["componente"] = "barra_nome"
	i1["valores"] = {}
	var i2 := _el_teste("componente", "topo_esq", [40, 110], [320, 56])
	i2["id"] = "mana"
	i2["componente"] = "barra_nome"
	i2["valores"] = {"título": "Mana", "atributo": "mana", "cor": "#4b7bd9"}
	var gr := _el_teste("grade", "baixo", [0, 40], [5 * 68 + 8, 2 * 68 + 8])
	gr["id"] = "mochila"
	gr["celula"] = "casa"
	gr["colunas"] = 5.0
	gr["slot"] = 64.0
	gr["fundo"] = "#00000000"
	gr["liga"] = {"quem": "jogador", "nome": "", "propriedade": "mochila", "maximo": "100"}
	tl["elementos"] = [i1, i2, gr]
	projeto.telas["hud_comp"] = tl
	ir_para("Telas")
	telas.modo = "telas"
	telas.tela_id = "hud_comp"
	telas._previa.telas_previa = ["hud_comp"]
	telas.escolhido = 1
	telas._montar()
	if telas._jogador:
		telas._jogador.props["vida"] = 70.0
		telas._jogador.props["mana"] = 35.0
	for i in 8:
		await get_tree().process_frame
	_foto("componentes_tela")
	telas.abrir_componente("casa")
	for i in 8:
		await get_tree().process_frame
	_foto("componentes_editor")
	# fazer um componente com elementos escolhidos
	var tn := CowTela.nova("janela", "Janela de teste")
	var jp := _el_teste("painel", "meio", [0, 0], [420, 220])
	var jt := _el_teste("texto", "meio", [0, -70], [380, 40])
	jt["texto"] = "Comprar espada?"
	jt["alinhar"] = "meio"
	var jb := _el_teste("botao", "meio", [0, 50], [180, 48])
	jb["texto"] = "Sim"
	tn["elementos"] = [jp, jt, jb]
	projeto.telas["janela"] = tn
	telas.comp_id = ""
	telas._previa.componente_previa = ""
	telas.tela_id = "janela"
	telas._previa.telas_previa = ["janela"]
	telas.escolhido = -1
	telas._marcados = [0, 1, 2]
	telas._montar()
	for i in 6:
		await get_tree().process_frame
	_foto("componentes_escolhidos")
	telas._fazer_componente()
	for i in 6:
		await get_tree().process_frame
	_foto("componentes_feito")
	print("CHECAGEM feito: ", projeto.telas["janela"]["elementos"].size(), " elemento(s); componente ", projeto.telas["janela"]["elementos"][0].get("componente"), " com ", projeto.componentes[projeto.telas["janela"]["elementos"][0]["componente"]]["elementos"].size(), " elementos")
	# no jogo
	testar()
	for i in 6:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	h.props["vida"] = 55.0
	h.props["mana"] = 80.0
	h.props["mochila"] = [{"nome": "Espada", "icone": "†"}, {"nome": "Maçã", "icone": "ó", "quantidade": 5.0}, {"nome": "Lenha", "icone": "≡", "quantidade": 12.0}]
	jogar.sim.telas_abertas["hud_comp"] = true
	var gp := CowGrafo.new()
	var np := gp.novo_no("ui.parametro", {"tela": "HUD de teste", "elemento": "mana", "parâmetro": "título", "valor": "Mana (as regras mudaram)"})
	jogar.sim._correr(CowQuadro.new(gp, jogar.sim.mundo), np)
	await get_tree().create_timer(0.6).timeout
	_foto("componentes_jogo")
	get_tree().quit()


## Fotos do mundo aberto (COW_ESTUDIO_TESTE=aberto): o painel do Mundo, gerar a janela, andar a janela
## no editor e o herói andando longe no jogo (as regiões vão dormindo e nascendo). Não salva nada.
func _teste_aberto() -> void:
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	mundo._gerador_exemplo()
	mundo._mostrar_dir()
	for i in 6:
		await get_tree().process_frame
	_foto("aberto_painel_ligar")
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	w["terreno"] = mundo._terreno.para_json()
	CowMundoAberto.ligar(projeto, mundo.mundo_id, 64, 2)
	mundo.abrir_mundo(mundo.mundo_id)
	mundo.semente_gerar = 7
	mundo.limpar_antes = false  # o herói e o resto do exemplo ficam
	mundo._gerar(Rect2())
	while not mundo._geracao.is_empty():
		await get_tree().process_frame
	mundo.vista.zoom = 120.0
	mundo.vista.zoom_alvo = 120.0
	for i in 20:
		await get_tree().process_frame
	_foto("aberto_editor")
	var t0 := Time.get_ticks_msec()
	mundo._mover_janela(Vector2i(1, 0))
	print("CHECAGEM andar a janela no editor: %d ms; guardadas %d" % [Time.get_ticks_msec() - t0, (w.get("guardadas", {}) as Dictionary).size()])
	mundo.vista.zoom = 120.0
	mundo.vista.zoom_alvo = 120.0
	for i in 20:
		await get_tree().process_frame
	_foto("aberto_editor_andou")
	mundo._mover_janela(Vector2i(0, 0))
	testar()
	for i in 10:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	jogar.painel.visible = true
	jogar.painel._abas.current_tab = 0
	var x0: float = h.props["posicao"].x
	var pior := 0.0
	for i in 600:  # 10 s a 16 m/s: duas regiões e meia para o leste
		var antes := Time.get_ticks_usec()
		h.props["posicao"] = Vector3(x0 + i * 16.0 / 60.0, h.props["posicao"].y, h.props["posicao"].z)
		jogar.sim.mudados[h.id] = true
		await get_tree().process_frame
		pior = maxf(pior, (Time.get_ticks_usec() - antes) / 1000.0)
	var a := jogar.sim.aberto
	print("CHECAGEM jogo: região %s, %d carregadas, acordaram %d, dormiram %d, nasceram %d, última troca %.0f ms (pior quadro %.0f ms), %d entidades" % [str(a.centro), a.carregadas.size(), a.n_carregadas, a.n_dormiram, a.n_geradas, a.ms_troca, pior, jogar.sim.entidades.size()])
	for i in 30:
		await get_tree().process_frame
	_foto("aberto_jogo")
	get_tree().quit()


## Fotos dos sons gravados (COW_ESTUDIO_TESTE=sons): trazer um OGG como som e como música, e no jogo o
## som atrás de uma parede saindo abafado. O projeto passa a usar uma pasta de teste (o exemplo não muda).
func _teste_sons() -> void:
	projeto.pasta = ProjectSettings.globalize_path("user://cena_sons")
	DirAccess.make_dir_recursive_absolute(projeto.pasta)
	CowSom.pasta = projeto.pasta
	ir_para("Som")
	for i in 6:
		await get_tree().process_frame
	som.mudar_modo("sons")
	som.trazer_arquivo(ProjectSettings.globalize_path("res://testes/dados/bip.ogg"))
	for i in 10:
		await get_tree().process_frame
	_foto("sons_gravado")
	som.mudar_modo("musicas")
	som.trazer_arquivo(ProjectSettings.globalize_path("res://testes/dados/bip.mp3"))
	for i in 10:
		await get_tree().process_frame
	_foto("sons_musica_gravada")
	CowConstrucao.preparar(projeto)
	testar()
	for i in 10:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	var p0: Vector3 = h.props["posicao"]
	jogar.sim.criar("parede", {"posicao": p0 + Vector3(0, 0, 3), "comprimento": 6.0})
	var atras := p0 + Vector3(0, 0, 6)
	var livre := p0 + Vector3(6, 0, 0)
	var sid := str(projeto.sons.keys().filter(func(k: String) -> bool: return CowSom.e_arquivo(projeto.sons[k]))[0])
	var cop: Dictionary = projeto.sons[sid]
	cop["repetir"] = true
	jogar.sim.pedir_som(sid, null, atras)
	jogar.sim.pedir_som(sid, null, livre)
	for i in 20:
		await get_tree().process_frame
	var buses: Array = []
	for v: AudioStreamPlayer2D in jogar.som._vozes:
		if v.playing:
			buses.append("%s:%s" % [str(v.get_meta("onde")), v.bus])
	print("CHECAGEM som atrás da parede e livre: ", buses)
	_foto("sons_parede")
	get_tree().quit()


## Fotos do poder rápido (COW_ESTUDIO_TESTE=poder): o formulário, a caixinha que ele monta e o poder
## usado no jogo com F3 (área e números). Não salva nada.
func _teste_poder() -> void:
	ir_para("Lógica")
	for i in 6:
		await get_tree().process_frame
	logica.abrir_poder()
	var j := logica._janela_poder
	var efs: Array = projeto.efeitos.keys()
	j.conf = CowPoder.novo("Onda de choque")
	j.conf["tipo"] = "circulo"
	j.conf["alcance"] = 4.0
	j.conf["dano_prop"] = "vida"
	j.conf["dano"] = 20.0
	j.conf["empurrar"] = 6.0
	j.conf["tremer"] = 0.3
	j.conf["efeito_acertar"] = str(projeto.efeitos[efs[0]].get("nome", "")) if not efs.is_empty() else ""
	j.conf["dono"] = "Herói"
	j.conf["tecla"] = "Q"
	j.montar()
	for i in 10:
		await get_tree().process_frame
	_foto("poder_formulario")
	j._criar()
	for i in 10:
		await get_tree().process_frame
	_foto("poder_criado")
	j.abrir_caixinha.emit(str(projeto.poderes[j.poder_id]["ids"]["caixinha"]))
	j.hide()
	for i in 10:
		await get_tree().process_frame
	logica.organizar()
	for i in 10:
		await get_tree().process_frame
	_foto("poder_caixinha")
	testar()
	for i in 10:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	var p0: Vector3 = h.props["posicao"]
	var alvos: Array = []
	for k in 4:
		alvos.append(jogar.sim.criar("pessoa", {"posicao": p0 + Vector3(cos(k * 1.6) * 2.5, 0, sin(k * 1.6) * 2.5), "aparencia": "guerreiro"}))
	jogar.sim.depurar = true
	for i in 10:
		await get_tree().process_frame
	jogar.sim.tecla("Q")
	for i in 12:
		await get_tree().process_frame
	print("CHECAGEM poder no jogo: ", alvos.map(func(e: CowEntidade) -> String: return "%s=%s" % [jogar.sim.projeto.poderes.values()[0]["dano_prop"], str(e.props.get(jogar.sim.projeto.poderes.values()[0]["dano_prop"]))]))
	_foto("poder_jogo")
	get_tree().quit()


## Foto da animação procedural (COW_ESTUDIO_TESTE=procedural): uma faixa de fórmula balançando o braço,
## escolhida no espaço Animação. Não salva nada.
func _teste_procedural() -> void:
	var cubos: Dictionary = Modelo.abrir(projeto.pecas["guerreiro"]).cubos
	var esq := CowEsqueleto.novo(cubos)
	CowEsqueleto.adicionar(esq, "braço direito", "corpo", Vector3(7.5, 33, 0))
	var m := {}
	for c: Vector3i in cubos:
		if c.x >= 6 and c.y >= 17 and c.y <= 37:
			m[c] = "braço direito"
	CowEsqueleto.gravar_mapa(esq, m)
	projeto.esqueletos["guerreiro"] = esq
	projeto.esqueleto_mudou("guerreiro")
	var a := CowAnimacao.nova("aceno_teste", "Aceno")
	a["duracao"] = 2.0
	var f := CowAnimacao.faixa(a, "parte", "braço direito", "giro", true)
	f["tipo"] = "formula"
	f["formula"] = {"texto": "sin(t * 6) * 40 - 60", "eixos": [0.0, 0.0, 1.0]}
	projeto.animacoes["aceno_teste"] = a
	ir_para("Animação")
	animacao.escolher_peca("guerreiro")
	animacao.anim_id = "aceno_teste"
	animacao.parte = "braço direito"
	animacao.mudar_modo("movimento")
	animacao._sel = {"f": 0}
	animacao.ir_para(0.3)
	animacao._montar_direita()
	for i in 20:
		await get_tree().process_frame
	_foto("procedural_formula")
	get_tree().quit()


## Fotos de viajar entre mundos (COW_ESTUDIO_TESTE=viagem): o herói vai da Clareira para o Início e volta.
## Não salva nada.
func _teste_viagem() -> void:
	testar()
	for i in 10:
		await get_tree().process_frame
	var h: CowEntidade = jogar.sim.camera.get("seguir")
	_foto("viagem_antes")
	var t0 := Time.get_ticks_msec()
	jogar.sim.pedido_mundo = {"mundo": "Início", "viajantes": [h], "chegada": "", "ponto": Vector3(0, 0, 2)}
	for i in 20:
		await get_tree().process_frame
	print("CHECAGEM no outro mundo: %s, %d entidades (%d ms)" % [jogar.sim.mundo_id, jogar.sim.entidades.size(), Time.get_ticks_msec() - t0])
	_foto("viagem_outro_mundo")
	jogar.sim.pedido_mundo = {"mundo": "Clareira", "viajantes": [h], "chegada": "Fogueira", "ponto": null}
	for i in 20:
		await get_tree().process_frame
	print("CHECAGEM de volta: %s, %d entidades" % [jogar.sim.mundo_id, jogar.sim.entidades.size()])
	_foto("viagem_volta")
	get_tree().quit()


## Fotos das camadas de interface e dos problemas de uma tela (COW_ESTUDIO_TESTE=camadas). Não salva nada.
func _teste_camadas() -> void:
	projeto.camadas_ui = [{"nome": "HUD", "comeca_visivel": true, "alfa": 1.0}, {"nome": "Menus", "comeca_visivel": true, "alfa": 0.9}, {"nome": "Cinemática", "comeca_visivel": false, "alfa": 1.0}]
	var hud := CowTela.nova("hud_c", "HUD de teste")
	hud["grupo"] = "HUD"
	var vb := _el_teste("barra", "topo_esq", [40, 40], [360, 30])
	vb["liga"]["propriedade"] = "vida"
	var ouro := _el_teste("texto", "topo_dir", [40, 40], [300, 40])
	ouro["texto"] = "Ouro: {ouro}"
	hud["elementos"] = [vb, ouro]
	projeto.telas["hud_c"] = hud
	var menu := CowTela.nova("menu_c", "Menu de teste")
	menu["grupo"] = "Menus"
	var mp := _el_teste("painel", "meio", [0, 0], [600, 400])
	var bt := _el_teste("botao", "meio", [0, 120], [240, 56])
	bt["texto"] = "Mapa"
	bt["clique"] = {"acao": "abrir", "alvo": "Mapa"}
	var fora := _el_teste("texto", "topo_esq", [2400, 40], [200, 40])
	fora["texto"] = "perdido"
	menu["elementos"] = [mp, bt, fora]
	projeto.telas["menu_c"] = menu
	ir_para("Telas")
	telas.modo = "telas"
	telas.tela_id = "menu_c"
	telas._ver_junto = true
	telas._previa.telas_previa = telas._telas_para_ver()
	telas.escolhido = -1
	telas._montar()
	for i in 12:
		await get_tree().process_frame
	_foto("camadas_editor")
	get_tree().quit()


## Fotos dos biomas (COW_ESTUDIO_TESTE=biomas): um mundo novo gerado com os 5 biomas de exemplo, com
## vegetação, e o painel de um bioma. Não salva nada.
func _teste_biomas() -> void:
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	mundo._novo_mundo()
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	w["terreno"] = CowTerreno.novo(240, 1.0).para_json()
	mundo.abrir_mundo(mundo.mundo_id)
	for b: Dictionary in CowBioma.exemplos():
		projeto.biomas[b["id"]] = b
	projeto.biomas["floresta"]["vegetacao"] = [{"modelo": "Pinheiro", "por_100m2": 5.0, "chao": -1}, {"modelo": "Árvore", "por_100m2": 2.0, "chao": -1}]
	projeto.biomas["campo"]["vegetacao"] = [{"modelo": "Árvore", "por_100m2": 0.4, "chao": -1}]
	projeto.biomas["deserto"]["vegetacao"] = [{"modelo": "Pedra", "por_100m2": 0.6, "chao": -1}]
	projeto.biomas["montanha"]["vegetacao"] = [{"modelo": "Pedra", "por_100m2": 2.0, "chao": -1}]
	projeto.biomas["neve"]["vegetacao"] = [{"modelo": "Pinheiro", "por_100m2": 0.8, "chao": -1}]
	mundo.bioma_id = "floresta"
	mundo.escolher_ferramenta(mundo.F.BIOMA)
	mundo.semente_gerar = 4
	mundo._regra_biomas()
	var t0 := Time.get_ticks_msec()
	mundo._gerar(Rect2())
	while not mundo._geracao.is_empty():
		await get_tree().process_frame
	print("CHECAGEM gerar 240 x 240 com biomas: %d ms, %d coisas, biomas no chão: %s" % [Time.get_ticks_msec() - t0, (w["entidades"] as Array).size(), str(mundo._terreno.biomas)])
	mundo.vista.zoom = 150.0
	mundo.vista.zoom_alvo = 150.0
	for i in 20:
		await get_tree().process_frame
	_foto("biomas_mundo")
	mundo.vista.zoom = 40.0
	mundo.vista.zoom_alvo = 40.0
	for i in 20:
		await get_tree().process_frame
	_foto("biomas_perto")
	# luz e ar: a prévia do deserto e da neve (com um efeito de teste no ar, só na memória)
	projeto.efeitos["ar_teste"] = CowEfeito.novo("ar_teste", "Ar de teste", "Chuva")
	projeto.biomas["neve"]["efeito_ar"] = "Ar de teste"
	for bid: String in ["deserto", "neve"]:
		var achou: Variant = null
		var t := mundo._terreno
		var z := t.canto.y + 2.0
		while achou == null and z < t.canto.y + t.lado():
			var x := t.canto.x + 2.0
			while x < t.canto.x + t.lado():
				if t.bioma_em(x, z) == bid and t.bioma_em(x + 6.0, z) == bid and t.bioma_em(x - 6.0, z) == bid and t.bioma_em(x, z + 6.0) == bid and t.bioma_em(x, z - 6.0) == bid:
					achou = Vector3(x, t.altura_em(x, z), z)
					break
				x += 4.0
			z += 4.0
		if achou == null:
			continue
		mundo.vista.alvo = achou
		mundo.bioma_id = bid
		mundo.ver_ar_bioma = true
		mundo._mostrar_dir()
		for i in 40:
			await get_tree().process_frame
		_foto("biomas_ar_" + bid)
	# climas: os de exemplo, chuva no campo, e a prévia da tempestade
	for c: Dictionary in CowClima.exemplos():
		projeto.climas[c["id"]] = c
	projeto.efeitos["chuva_teste"] = CowEfeito.novo("chuva_teste", "Chuva", "Chuva")
	projeto.biomas["campo"]["climas"] = [{"clima": "", "chance": 3.0}, {"clima": "Chuva", "chance": 1.0}]
	mundo.ver_ar_bioma = false
	mundo.bioma_id = "campo"
	mundo.clima_previa = "tempestade"
	mundo._ar_previa()
	mundo.vista.alvo = Vector3.ZERO
	mundo._mostrar_dir()
	for i in 40:
		await get_tree().process_frame
	_foto("biomas_clima")
	var rolar := mundo._dir.get_parent().get_parent() as ScrollContainer
	rolar.scroll_vertical = 1400
	for i in 6:
		await get_tree().process_frame
	_foto("biomas_climas_painel")
	get_tree().quit()


## Pontos de conexão (COW_ESTUDIO_TESTE=conexoes): uma peça de muro de teste (num arquivo temporário)
## com "conexão a" numa ponta e "conexão b" na outra; a peça nova gruda ponta com ponta. Não salva nada.
func _teste_conexoes() -> void:
	var m := Modelo.new()
	m.vox = 0.1
	for x in 30:
		for y in 12:
			for z in 3:
				m.cubos[Vector3i(x, y, z)] = 3
	var cam := OS.get_user_data_dir().path_join("teste_conexoes/muro.cubos")
	DirAccess.make_dir_recursive_absolute(cam.get_base_dir())
	m.salvar(cam)
	projeto.pecas["muro_teste"] = cam
	projeto.esqueletos["muro_teste"] = {"partes": [{"nome": CowEsqueleto.RAIZ, "pai": "", "pivo": [15.0, 0.0, 1.5]}], "cubos": {},
		"encaixes": [{"nome": "conexão a", "parte": CowEsqueleto.RAIZ, "pos": [0.0, 6.0, 1.5], "giro": [0, 0, 0]},
			{"nome": "conexão b", "parte": CowEsqueleto.RAIZ, "pos": [30.0, 6.0, 1.5], "giro": [0, 0, 0]}]}
	var md := CowProjeto.novo_modelo_vazio("muro_teste", "Muro de teste")
	md["aparencia"] = "muro_teste"
	projeto.modelos["muro_teste"] = md
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	mundo._novo_mundo()
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	w["terreno"] = CowTerreno.novo(32, 1.0).para_json()
	mundo.abrir_mundo(mundo.mundo_id)
	projeto.pecas["muro_teste"] = cam
	(w["entidades"] as Array).append({"modelo": "muro_teste", "nome": "", "props": {"posicao": Vector3(0, 0, 0), "giro": 0.0}})
	mundo.giro_pecas = 0.0
	print("CHECAGEM pontos: ", mundo._conexoes("muro_teste"), " aparencia=", mundo.vista._herdado("muro_teste", "aparencia"), " malha=", CowMalhas.da_peca(projeto, "muro_teste").size(), " partes=", CowMalhas.partes_da_peca(projeto, "muro_teste").keys())
	var a: Vector3 = mundo._posicao_encaixada("muro_teste", Vector3(3.4, 0, 0.5))
	(w["entidades"] as Array).append({"modelo": "muro_teste", "nome": "", "props": {"posicao": a, "giro": 0.0}})
	mundo.giro_pecas = 90.0
	var b: Vector3 = mundo._posicao_encaixada("muro_teste", Vector3(5.0, 0, -2.0))
	(w["entidades"] as Array).append({"modelo": "muro_teste", "nome": "", "props": {"posicao": b, "giro": 90.0}})
	print("CHECAGEM conexões: a segunda em %s (esperado (3, 0, 0)); a terceira, girada, em %s" % [str(a), str(b)])
	mundo._sincronizar()
	mundo.vista.alvo = Vector3(3, 0, 0)
	mundo.vista.zoom = 12.0
	mundo.vista.zoom_alvo = 12.0
	mundo.vista.letras = false
	for i in 20:
		await get_tree().process_frame
	_foto("conexoes")
	get_tree().quit()


## Qualidade personalizada (COW_ESTUDIO_TESTE=qualidade, de preferência com Forward+): alta e depois
## personalizada com a luz em metade da resolução e sem sombras. Só na memória.
func _teste_qualidade() -> void:
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	mundo.vista.config["qualidade"] = "alta"
	mundo.vista.zoom = 22.0
	mundo.vista.zoom_alvo = 22.0
	for i in 10:
		await get_tree().process_frame
	_foto("qualidade_alta")
	mundo.vista.config["qualidade"] = "personalizada"
	mundo.vista.config["q_resolucao"] = 0.5
	mundo.vista.config["q_sombras"] = false
	mundo.vista.config["q_sombras_luzes"] = false
	for i in 10:
		await get_tree().process_frame
	print("CHECAGEM luz em %s (tela %s)" % [str(mundo.vista._luz.size), str(mundo.vista._tela.size)])
	_foto("qualidade_personalizada")
	get_tree().quit()


## Materiais e cores além dos antigos limites (COW_ESTUDIO_TESTE=materiais64): o material 45 (letras
## @@@@###) e a cor 50 (magenta) numa peça e numa parede do mundo. Só na memória; não salva nada.
func _teste_materiais64() -> void:
	projeto.materiais[45] = {"nome": "Teste 45", "rampa": "..::@@#", "rugosidade": 0.5, "metal": 0.0, "emissao": 0.0, "transparencia": 0.0, "brilho": 1.4}
	projeto.cores[50] = {"nome": "Magenta de teste", "cor": Color(1.0, 0.1, 0.9)}
	projeto.aplicar_catalogo()
	ir_para("Peças")
	for i in 6:
		await get_tree().process_frame
	pecas._novo(0.1)
	var m: Modelo = pecas.vista.modelo
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(12, 12, 12), Modelo.valor(45, 50))
	pecas.vista._suja = true
	pecas.vista.atualizar_letras()
	pecas._atualizar()
	pecas.vista.enquadrar()
	for i in 12:
		await get_tree().process_frame
	_foto("mat64_peca")
	ir_para("Mundo")
	for i in 4:
		await get_tree().process_frame
	CowConstrucao.preparar(projeto)
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	(w["entidades"] as Array).append({"modelo": "parede", "nome": "", "props": {"posicao": Vector3(0, 0, 3), "comprimento": 6.0, "altura": 3.0, "material": 45.0, "tinta": 50.0}})
	mundo.vista.atualizar_materiais()
	mundo._sincronizar()
	mundo.vista.alvo = Vector3(0, 0, 3)
	mundo.vista.zoom = 14.0
	mundo.vista.zoom_alvo = 14.0
	for i in 14:
		await get_tree().process_frame
	_foto("mat64_mundo")
	get_tree().quit()


## Atualizar de verdade pela internet (COW_ESTUDIO_TESTE=atualizar). Rode numa CÓPIA da pasta do
## Studio com uma versão velha no project.godot: ela é trocada pela do GitHub. Não reabre no fim.
## Uma foto de cada espaço, do jeito que abre (COW_ESTUDIO_TESTE=espacos), para ver a organização.
func _teste_espacos() -> void:
	for nome in ["Lógica", "Mundo", "Peças", "Materiais", "Efeitos", "Animação", "Som", "IA", "Telas"]:
		ir_para(nome)
		for i in 30:
			await get_tree().process_frame
		_foto("espaco_" + CowProjeto.id_de(nome, {}))
	get_tree().quit()


## Fotos do laboratório de qualidade visual em alguns estilos (COW_ESTUDIO_TESTE=laboratorio_visual), e
## as medidas por qualidade. Não salva o projeto.
func _teste_laboratorio_visual() -> void:
	ir_para("Materiais")
	for i in 6:
		await get_tree().process_frame
	materiais.laboratorio(true)
	var v: CowVistaMundo = materiais.vista
	v.hora = 15.0
	var antes := projeto.letras.duplicate()
	var q0 := str(projeto.letras.get("qualidade", "alta"))
	var mats := projeto.materiais.duplicate(true)
	for est: String in ["ASCII cinematográfico", "Unicode artístico", "Sombrio", "Minimalista"]:
		CowEstilos.aplicar(projeto, est)
		v.config = projeto.letras
		v.atualizar_materiais()
		for i in 16:
			await get_tree().process_frame
		_foto("lab_" + CowProjeto.id_de(est, {}))
	projeto.letras = antes
	projeto.materiais = mats
	Catalogo.do_projeto = mats
	v.config = projeto.letras
	v.atualizar_materiais()
	for mo in [1, 2, 3]:
		materiais.modo_laboratorio(mo)
		for i in 14:
			await get_tree().process_frame
		_foto("lab_modo_%d" % mo)
	materiais.modo_laboratorio(0)
	for q: String in ["alta", "media", "simples"]:
		v.config["qualidade"] = q
		for i in 8:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		for i in 20:
			await get_tree().process_frame
		print("LABORATORIO %s: %.1f ms" % [q, (Time.get_ticks_usec() - t0) / 20000.0])
	v.config["qualidade"] = q0
	for i in 30:
		await get_tree().process_frame
	_foto("lab_medida")
	get_tree().quit()


## Fotos do herói com a grade presa a ele e o destaque do jogador, andando (COW_ESTUDIO_TESTE=personagem).
func _teste_personagem() -> void:
	ir_para("Mundo")
	mundo.area.abrir("esq", false)
	mundo.area.abrir("dir", false)
	var v := mundo.vista
	var heroi := Vector3.ZERO
	var idx := -1
	var ents := mundo._entidades()
	for i in ents.size():
		if ents[i].get("modelo") == "heroi":
			heroi = ents[i]["props"]["posicao"]
			idx = i
	v.alvo = heroi
	v.hora = 15.0
	v.pular_zoom(7.0)
	for i in 10:
		await get_tree().process_frame
	_foto("heroi_parado")
	# anda meio metro de lado: a grade dele vai junto (as letras não trocam)
	v.foco_pos = heroi
	for passo in 3:
		var p: Vector3 = heroi + Vector3(0.17 * (passo + 1), 0, 0)
		ents[idx]["props"]["posicao"] = p
		mundo._sincronizar()
		v.foco_pos = p
		for k: Variant in v._estado.keys():
			var onde: Variant = (v._estado[k] as Dictionary).get("onde")
			if onde is Vector3 and Vector2((onde as Vector3).x, (onde as Vector3).z).distance_to(Vector2(p.x, p.z)) < 0.3:
				v._pisou[k] = [onde, Time.get_ticks_msec() / 1000.0 + 30.0]
		for i in 6:
			await get_tree().process_frame
		_foto("heroi_andando_%d" % passo)
	ents[idx]["props"]["posicao"] = heroi
	mundo._sincronizar()
	v.foco_pos = null
	mundo.area.abrir("esq", true)
	mundo.area.abrir("dir", true)
	get_tree().quit()


## Fotos da câmera universal e dos interiores (COW_ESTUDIO_TESTE=cameras): as câmeras prontas, uma
## transição no meio, uma casinha com o telhado sumindo, a parede que tapa a vista ficando transparente e
## em contorno, uma árvore transparente e "olhar para". Não salva nada.
func _teste_cameras() -> void:
	testar()
	var s := jogar.sim
	var h: CowEntidade = s.camera.get("seguir")
	var espera := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	await espera.call(12)
	_foto("cam_isometrica")
	for nome: String in ["Terceira pessoa", "Primeira pessoa", "Vista superior", "Lateral", "Estratégica"]:
		CowCamera.usar(s, CowCamera.nova(nome, nome), 0.0)
		await espera.call(14)
		_foto("cam_" + Catalogo.simples(nome).replace(" ", "_"))
		CowCamera.voltar(s, 0.0)
	# transição no meio do caminho (da isométrica para a cinematográfica)
	CowCamera.usar(s, CowCamera.nova("c", "Cinematográfica"), 3.0, "suave")
	var t0 := s.tempo
	while s.tempo - t0 < 1.4:
		await get_tree().process_frame
	_foto("cam_transicao")
	CowCamera.voltar_tudo(s, 0.0)
	# uma casinha: quatro paredes (uma com porta), piso e telhado
	CowConstrucao.preparar(s.projeto)
	# um lugar livre perto do herói: longe das árvores e sem água
	var m := Vector3(6.0, 0.0, 6.0)
	var melhor := -1.0
	for r: float in [7.0, 9.0, 11.0, 13.0]:
		for k: int in 24:
			var cand := Vector3(1.2, 0, 3.6) + Vector3(cos(k * TAU / 24.0), 0, sin(k * TAU / 24.0)) * r
			if s.terreno and not s.terreno.dentro(cand.x, cand.z, 4.0):
				continue
			var seco := true
			for dx: float in [-3.0, 0.0, 3.0]:
				for dz: float in [-3.0, 0.0, 3.0]:
					if s.terreno and s.terreno.tipo_em(cand.x + dx, cand.z + dz) == CowTerreno.AGUA:
						seco = false
			if not seco:
				continue
			var perto := 99.0
			for e0: CowEntidade in s.entidades.values():
				if e0.props.get("posicao") is Vector3 and e0 != h:
					perto = minf(perto, Vector2((e0.props["posicao"] as Vector3).x - cand.x, (e0.props["posicao"] as Vector3).z - cand.z).length())
			if perto > melhor:
				melhor = perto
				m = cand
	m.y = s.terreno.altura_em(m.x, m.z) if s.terreno else 0.0
	var paredes := []
	for lado: Array in [[Vector3(-2, 0, -2), Vector3(2, 0, -2)], [Vector3(2, 0, -2), Vector3(2, 0, 2)], [Vector3(2, 0, 2), Vector3(-2, 0, 2)], [Vector3(-2, 0, 2), Vector3(-2, 0, -2)]]:
		var a: Vector3 = m + lado[0]
		var b: Vector3 = m + lado[1]
		var d := Vector2(b.x - a.x, b.z - a.z)
		paredes.append(s.criar("parede", {"posicao": (a + b) * 0.5, "giro": rad_to_deg(atan2(-d.y, d.x)), "comprimento": d.length(), "altura": 2.8, "espessura": 0.2, "material": float(Catalogo.id_de("Madeira")), "tinta": 19.0}))
	s.criar("piso", {"posicao": m, "largura": 4.0, "fundo": 4.0, "material": float(Catalogo.id_de("Madeira")), "tinta": 18.0})
	s.criar("telhado", {"posicao": m + Vector3(0, 2.8, 0), "largura": 4.4, "fundo": 4.4, "inclinacao": 0.7, "material": float(maxi(Catalogo.id_de("Telha"), 1)), "tinta": 16.0})
	s.mudar(h, "posicao", Vector3(m.x, 0.0, m.z + 4.5))
	await espera.call(20)
	_foto("cam_casa_fora")
	s.mudar(h, "posicao", Vector3(m.x, 0.0, m.z))
	await espera.call(40)
	_foto("cam_casa_dentro")
	# terceira pessoa com a parede entre a câmera e o herói
	s.mudar(h, "posicao", Vector3(m.x, 0.0, m.z + 0.9))
	var tp := CowCamera.nova("tp", "Terceira pessoa")
	tp["giro"] = 180.0
	tp["distancia"] = 6.0
	tp["colisao"] = "nada"
	s.camera["giro"] = 180.0
	for modo: String in ["nada", "transparente", "contorno"]:
		tp["obstaculos"] = modo
		CowCamera.usar(s, tp, 0.0)
		s.camera["giro"] = 180.0
		await espera.call(16)
		_foto("cam_parede_" + modo)
		CowCamera.voltar(s, 0.0)
	# a mesma, desviando da parede (a câmera entra na casa, atrás do herói)
	tp["obstaculos"] = "nada"
	tp["colisao"] = "aproximar"
	CowCamera.usar(s, tp, 0.0)
	s.camera["giro"] = 180.0
	await espera.call(30)
	print("CHECAGEM câmera desviando da parede: distância %.2f (pedida 6)" % jogar.vista.distancia_cam)
	_foto("cam_parede_aproximar")
	CowCamera.voltar(s, 0.0)
	for modo_c: String in ["subir", "desviar"]:
		tp["colisao"] = modo_c
		CowCamera.usar(s, tp, 0.0)
		s.camera["giro"] = 180.0
		await espera.call(60)
		print("CHECAGEM colisão %s: inclinação %.1f, giro %.1f, distância %.2f" % [modo_c, jogar.vista.inclinacao, jogar.vista.giro, jogar.vista.distancia_cam])
		_foto("cam_parede_" + modo_c)
		CowCamera.voltar(s, 0.0)
	# uma árvore transparente e outra só contorno, de longe
	s.mudar(h, "posicao", Vector3(1.2, 0.0, 3.6))
	var arvs := []
	for e: CowEntidade in s.entidades.values():
		if e.modelo == "pinheiro" or e.modelo == "arvore":
			arvs.append(e)
	arvs.sort_custom(func(x: CowEntidade, y: CowEntidade) -> bool: return (x.props["posicao"] as Vector3).distance_to(Vector3(1.2, 0, 3.6)) < (y.props["posicao"] as Vector3).distance_to(Vector3(1.2, 0, 3.6)))
	if arvs.size() >= 2:
		s.mudar(arvs[0], "visao", {"modo": "transparente", "forca": 0.75, "t0": s.tempo, "dur": 0.0, "de": 0.0})
		s.mudar(arvs[1], "visao", {"modo": "contorno", "forca": 0.0, "t0": s.tempo, "dur": 0.0, "de": 0.0})
	s.camera["zoom"] = 22.0
	await espera.call(20)
	_foto("cam_visao_arvores")
	# olhar para a fogueira
	var fog: CowEntidade = null
	for e2: CowEntidade in s.entidades.values():
		if e2.modelo == "fogueira":
			fog = e2
	if fog:
		s.mudar(h, "posicao", m + Vector3(0, 0, 1))
		s.camera["foco"] = {"entidade": fog, "t0": s.tempo, "ida": 0.0, "ate": INF}
		s.camera["zoom"] = 9.0
		await espera.call(16)
		_foto("cam_olhar_fogueira")
		s.camera.erase("foco")
	# uma "Visão de câmera" na tela: de cima, seguindo o herói (como uma câmera de segurança)
	var tl := CowTela.nova("cam_teste", "Câmera de teste")
	var el := CowTela.elemento("camera", "vc")
	el["pos"] = [1500.0, 40.0]
	el["tam"] = [380.0, 260.0]
	el["zoom"] = 14.0
	tl["elementos"].append(el)
	var el2 := CowTela.elemento("camera", "vc2")
	el2["pos"] = [1500.0, 320.0]
	el2["tam"] = [380.0, 260.0]
	el2["camera"] = "Terceira pessoa"
	tl["elementos"].append(el2)
	s.projeto.telas["cam_teste"] = tl
	s.telas_abertas["cam_teste"] = true
	s.mudar(h, "posicao", Vector3(1.2, 0.0, 3.6))
	await espera.call(30)
	_foto("cam_visao_na_tela")
	s.projeto.telas.erase("cam_teste")
	s.telas_abertas.erase("cam_teste")
	print("CHECAGEM câmeras: giro %.1f zoom %.1f" % [float(s.camera["giro"]), float(s.camera["zoom"])])
	get_tree().quit()


## A demonstração "Câmeras e interiores" (COW_ESTUDIO_TESTE=demo_cameras): faz numa pasta temporária, abre,
## joga e tira fotos das teclas, das regiões e da câmera da porta. Não mexe no seu projeto.
## Uma cópia do exemplo numa pasta temporária, aberta no Studio sem mudar qual projeto ele abre depois.
func _projeto_temporario(nome: String) -> String:
	var tmp := OS.get_temp_dir().path_join(nome)
	_apagar_pasta(tmp)
	_copiar_pasta(ProjectSettings.globalize_path("res://projetos/exemplo"), tmp)
	var antes := _ler_ultimo()
	abrir(tmp)
	_gravar_ultimo(antes)
	return tmp


## Fontes (COW_ESTUDIO_TESTE=fontes): traz duas fontes do sistema, um estilo com contorno e sombra no HUD,
## outro nos títulos, e as letras do mundo com a fonte serifada. Numa cópia temporária do exemplo.
func _teste_fontes() -> void:
	_projeto_temporario("cow_teste_fontes")
	var serif := "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
	var mono := "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
	print("CHECAGEM trazer: ", CowFontes.trazer(projeto, serif), " ", CowFontes.trazer(projeto, mono))
	projeto.estilos_letra["hud"] = CowFontes.novo_estilo("HUD")
	projeto.estilos_letra["hud"].merge({"arquivo": "DejaVuSansMono.ttf", "contorno": 2.0, "sombra": 3.0, "espaco": 2.0}, true)
	projeto.estilos_letra["tit"] = CowFontes.novo_estilo("Títulos")
	projeto.estilos_letra["tit"].merge({"arquivo": "DejaVuSerif-Bold.ttf", "contorno": 3.0, "cor_contorno": "#3a1a00ff", "sombra": 4.0}, true)
	projeto.fontes_uso["hud"] = "hud"
	projeto.fontes_uso["titulos"] = "tit"
	var t := CowTela.nova("fontes_teste", "Fontes")
	t["uso"] = "hud"
	var a := CowTela.elemento("texto", "titulo")
	a["pos"] = [60.0, 60.0]
	a["tam"] = [900.0, 80.0]
	a["fonte"] = 54.0
	a["letra"] = "titulo"
	a["texto"] = "A Lenda do Vale — Capítulo I"
	var b := CowTela.elemento("texto", "hud")
	b["pos"] = [60.0, 150.0]
	b["tam"] = [700.0, 40.0]
	b["fonte"] = 26.0
	b["texto"] = "Vida 87/100   Ouro 320   ✦ 3"
	t["elementos"] = [a, b]
	projeto.telas["fontes_teste"] = t
	testar()
	for i in 20:
		await get_tree().process_frame
	_foto("fontes_hud")
	var t0 := Time.get_ticks_msec()
	var r: String = await CowGlifosFonte.usar_no_projeto(self, projeto, "DejaVuSerif-Bold.ttf", get_theme_default_font())
	print("CHECAGEM letras: %s (%d ms)" % [r, Time.get_ticks_msec() - t0])
	for i in 20:
		await get_tree().process_frame
	_foto("fontes_letras_mundo")
	Catalogo.usar_folha(null)
	get_tree().quit()


## Caminhos (COW_ESTUDIO_TESTE=caminhos): uma curva por pontos, uma espiral e uma órbita no Mundo (foto da
## ferramenta), um bicho andando na curva e a câmera pelo caminho (fotos do jogo). Cópia temporária.
func _teste_caminhos() -> void:
	_projeto_temporario("cow_teste_caminhos")
	var w: Dictionary = projeto.mundos[projeto.mundo_inicial]
	var curva := CowCaminho.novo("cmh_curva", "Patrulha", "pontos")
	curva["pontos"] = [[-6.0, 0.3, -2.0], [-2.0, 0.3, 4.0], [3.0, 0.3, 2.0], [6.0, 0.3, 7.0]]
	var esp := CowCaminho.novo("cmh_esp", "Espiral", "espiral")
	esp["centro"] = [3.0, 0.5, 2.0]
	esp["raio"] = 3.0
	esp["voltas"] = 2.5
	esp["subida"] = 1.5
	var orb := CowCaminho.novo("cmh_orb", "Volta da câmera", "orbita")
	orb["centro"] = [1.0, 6.0, 3.0]
	orb["raio"] = 12.0
	w["caminhos"] = [curva, esp, orb]
	ir_para("Mundo")
	mundo.caminho_escolhido = "cmh_curva"
	mundo.escolher_ferramenta(CowEspacoMundo.F.CAMINHO)
	mundo._cmh_previa = 6.0
	mundo.vista.alvo = Vector3(0, 0, 2)
	mundo.vista.pular_zoom(26.0)
	for i in 20:
		await get_tree().process_frame
	_foto("caminhos_editor")
	mundo._cmh_previa = -1.0
	testar()
	var s := jogar.sim
	var h: CowEntidade = s.camera.get("seguir")
	var lobo := s.criar(str(h.modelo), {"posicao": Vector3(-6, 0, -2)})
	s.seguir_caminho(lobo, curva, {"vel": 2.5, "repetir": "vai e volta"})
	for i in 50:
		await get_tree().process_frame
	print("CHECAGEM andando: ", lobo.props["posicao"], " giro ", lobo.props.get("giro"))
	_foto("caminhos_jogo")
	s.camera["trilho"] = {"c": orb, "t0": s.tempo, "dur": 20.0, "olhar": null, "repetir": true}
	for i in 30:
		await get_tree().process_frame
	_foto("caminhos_camera")
	get_tree().quit()


## A demonstração "Mecanismos e ligações" (COW_ESTUDIO_TESTE=demo_mecanismos), numa pasta temporária.
func _teste_demo_mecanismos() -> void:
	var tmp := OS.get_temp_dir().path_join("cow_demo_mecanismos")
	var pasta := CowDemos.instalar("mecanismos", tmp, true)
	var antes := _ler_ultimo()
	abrir(pasta)
	_gravar_ultimo(antes)
	ir_para("Mundo")
	mundo.escolher_ferramenta(CowEspacoMundo.F.ESCOLHER)
	for i in 10:
		await get_tree().process_frame
	_foto("mec_editor")
	testar()
	var s := jogar.sim
	print("CHECAGEM ligações: %d, avisos %s" % [s.ligacoes.size(), str(s.avisos)])
	s.tecla("1")
	s.tecla("3")
	s.tecla("5")
	var t0 := s.tempo
	while s.tempo - t0 < 3.5:
		await get_tree().process_frame
	var l1 := s.ligacao(1)
	var l2 := s.ligacao(2)
	var l3 := s.ligacao(3)
	print("CHECAGEM porta %.0f°, ponte %.0f°, elevador %.1f m" % [float(l1.get("angulo", 0)), float(l2.get("angulo", 0)), float(l3.get("ext", 0))])
	var foco: CowEntidade = null
	for e: CowEntidade in s.entidades.values():
		if e.nome == "Pêndulo":
			foco = e
	if foco:
		s.camera["seguir"] = foco
		s.camera["zoom"] = 26.0
	for i in 20:
		await get_tree().process_frame
	_foto("mec_jogo")
	get_tree().quit()


## A demonstração "Combate por turnos" (COW_ESTUDIO_TESTE=demo_turnos): a vez de um herói (botões) e o fim.
func _teste_demo_turnos() -> void:
	var pasta := CowDemos.instalar("turnos", OS.get_temp_dir().path_join("cow_demo_turnos"), true)
	var antes := _ler_ultimo()
	abrir(pasta)
	_gravar_ultimo(antes)
	testar()
	var s := jogar.sim
	var t0 := Time.get_ticks_msec()
	while not s.telas_abertas.has("acoes_heroi") and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	s.camera["zoom"] = 14.0
	for i in 20:
		await get_tree().process_frame
	_foto("turnos_vez")
	while s.filas.has("Combate") and bool(s.filas["Combate"]["ativa"]) and Time.get_ticks_msec() - t0 < 90000:
		if s.telas_abertas.has("acoes_heroi"):
			s.emitir("atacar")
		await get_tree().process_frame
	for i in 20:
		await get_tree().process_frame
	print("CHECAGEM turnos: rodada %s, acabou %s" % [str(s.filas.get("Combate", {}).get("rodada")), str(not bool(s.filas.get("Combate", {}).get("ativa", true)))])
	_foto("turnos_fim")
	get_tree().quit()


## Cubinhos × superfície lisa × bem lisa, lado a lado: bola, cone, árvore e o guerreiro (COW_ESTUDIO_TESTE=lisa). Não salva.
## Itens de teste (numa cópia temporária): espada, maçã e escudo de cubinhos.
static func _itens_teste(p: CowProjeto) -> void:
	var esp := Modelo.new()
	for y in range(0, 7):
		for x in range(-1, 1):
			esp.cubos[Vector3i(x, y, 0)] = Modelo.valor(4, 19)
	for x in range(-4, 4):
		esp.cubos[Vector3i(x, 7, 0)] = Modelo.valor(11, 6)
		esp.cubos[Vector3i(x, 7, 1)] = Modelo.valor(11, 6)
	for y in range(8, 30):
		var w := 2 if y < 27 else 1
		for x in range(-w, w):
			esp.cubos[Vector3i(x, y, 0)] = Modelo.valor(0, 1 if x == -w else 5)
	esp.vox = 0.03
	CowDemos._peca(p, "espada_teste", esp)
	var maca := Modelo.new()
	for x in range(-6, 6):
		for y in range(0, 11):
			for z in range(-6, 6):
				if Vector3(x + 0.5, (y - 5.0) * 1.1, z + 0.5).length() < 6.0:
					maca.cubos[Vector3i(x, y, z)] = Modelo.valor(2, 14 if (x + y) % 5 != 0 else 15)
	for y in range(11, 14):
		maca.cubos[Vector3i(0, y, 0)] = Modelo.valor(4, 19)
	for x in range(1, 4):
		maca.cubos[Vector3i(x, 12, 0)] = Modelo.valor(10, 21)
	maca.vox = 0.02
	maca.lisa = 1
	CowDemos._peca(p, "maca_teste", maca)
	var esc := Modelo.new()
	for x in range(-8, 8):
		for y in range(0, 18):
			var dx := x + 0.5
			var meio := y - 9.0
			if absf(dx) / 8.0 + maxf(meio, 0.0) * 0.0 + (maxf(-meio, 0.0) / 9.0) * (maxf(-meio, 0.0) / 9.0) <= 1.0 and absf(dx) < 8.0:
				var borda := absf(dx) > 6.5 or y == 17 or (meio < 0 and absf(dx) / 8.0 + (meio / 9.0) * (meio / 9.0) > 0.8)
				esc.cubos[Vector3i(x, y, 0)] = Modelo.valor(1, 6) if borda else Modelo.valor(2, 27 if (x < 0) == (y < 9) else 7)
				esc.cubos[Vector3i(x, y, -1)] = Modelo.valor(4, 19)
	esc.vox = 0.03
	CowDemos._peca(p, "escudo_teste", esc)
	CowDemos._peca(p, "coroa_teste", CowDemos._chapeu("coroa"))


## Ícones (COW_ESTUDIO_TESTE=icones): as fotos automáticas de várias peças, lado a lado, numa folha.
func _teste_icones() -> void:
	_projeto_temporario("cow_teste_icones")
	_itens_teste(projeto)
	var ic := CowIcones.new()
	ic.projeto = projeto
	add_child(ic)
	var nomes := ["espada_teste", "maca_teste", "escudo_teste", "coroa_teste", "guerreiro", "carvalho", "pinheiro", "casa", "pedra", "fogueira", "toco"]
	var t0 := Time.get_ticks_msec()
	for n: String in nomes:
		ic.foto(n)
	for i in 400:
		await get_tree().process_frame
		if ic.esperando() == 0:
			break
	var ms := Time.get_ticks_msec() - t0
	var folha := Image.create(len(nomes) * 104 + 8, 120, false, Image.FORMAT_RGBA8)
	folha.fill(Color(0.16, 0.17, 0.2))
	var feitas := 0
	for i in nomes.size():
		var t := ic.foto(str(nomes[i]))
		if t:
			feitas += 1
			var im := t.get_image()
			im.convert(Image.FORMAT_RGBA8)
			folha.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(8 + i * 104, 12))
	var saida := OS.get_environment("COW_FOTOS")
	folha.save_png((saida if saida != "" else OS.get_temp_dir()).path_join("icones_folha.png"))
	print("CHECAGEM icones: %d de %d fotos em %d ms" % [feitas, nomes.size(), ms])
	ic.queue_free()
	# no jogo: uma mochila com itens de peça (campo "peca", "icone" com o nome da peça, "modelo"), uma
	# letra comum e um componente com "[icone]"
	var tela := CowTela.nova("mochila_teste", "Mochila")
	var gr := CowTela.elemento("grade", "grade")
	gr["pos"] = [480.0, 300.0]
	gr["tam"] = [640.0, 150.0]
	gr["slot"] = 64.0
	gr["colunas"] = 8.0
	gr["fundo"] = "#14161bcc"
	gr["borda"] = "#ffffff44"
	gr["liga"]["propriedade"] = "mochila"
	tela["elementos"].append(gr)
	projeto.telas["mochila_teste"] = tela
	testar()
	for i in 20:
		await get_tree().process_frame
	var s := jogar.sim
	var h: CowEntidade = s.camera.get("seguir")
	h.props["mochila"] = [{"nome": "Espada", "peca": "espada_teste"}, {"nome": "Maçã", "icone": "maca_teste", "quantidade": 5.0},
		{"nome": "Escudo", "peca": "escudo_teste"}, {"nome": "Coroa", "peca": "coroa_teste"}, {"nome": "Pedra", "peca": "pedra", "quantidade": 12.0},
		{"nome": "Lenha", "peca": "toco", "quantidade": 3.0}, {"nome": "Poção", "icone": "ó"}]
	for i in 120:
		await get_tree().process_frame
		if jogar.telas._icones and jogar.telas._icones.esperando() == 0 and i > 30:
			break
	await get_tree().process_frame
	_foto("icones_jogo")
	print("CHECAGEM icones no jogo: fotos prontas = %s" % str(jogar.telas._icones != null and jogar.telas._icones.esperando() == 0))
	parar_jogo()
	# a janela do editor de peças: o desenho começando da foto
	ir_para("Peças")
	for i in 10:
		await get_tree().process_frame
	pecas.call("_abrir", str(projeto.pecas["espada_teste"]))
	pecas.call("abrir_icone")
	var jan: JanelaIcone = pecas.get("_janela_icone")
	jan.size = Vector2i(520, 880)
	jan.position = Vector2i(560, 10)
	for i in 20:
		await get_tree().process_frame
	_foto("icones_janela_auto")
	jan._modo.select(2)
	jan._mudou()
	jan._da_foto()
	for i in 30:
		await get_tree().process_frame
	_foto("icones_janela_desenho")
	print("CHECAGEM icones desenho: %s" % ("tem pontinhos" if not jan._desenho.vazio() else "vazio"))
	get_tree().quit()


func _teste_lisa() -> void:
	_projeto_temporario("cow_teste_lisa")
	ir_para("Materiais")
	for i in 10:
		await get_tree().process_frame
	var v: CowVistaMundo = materiais.vista
	v.usar_terreno(CowTerreno.novo(30, 1.0))
	var bola := {}
	for x in range(-9, 10):
		for y in range(0, 19):
			for z in range(-9, 10):
				if Vector3(x, y - 9, z).length() <= 9.2:
					bola[Vector3i(x, y, z)] = Modelo.valor(3, 15)
	var cone := {}
	for y in 22:
		var r := 8.0 * (1.0 - y / 22.0)
		for x in range(-8, 9):
			for z in range(-8, 9):
				if Vector2(x, z).length() <= r:
					cone[Vector3i(x, y, z)] = Modelo.valor(2, 7)
	var arv := CowArvore.gerar({"forma": "redonda", "semente": 3})
	var g := Modelo.abrir(str(projeto.pecas.get("guerreiro", "")))
	var lista := []
	var t0 := Time.get_ticks_msec()
	var grupos: Array = [["bola", bola, 0.06], ["cone", cone, 0.06], ["arvore", arv, 0.07]]
	if g:
		grupos.append(["guerreiro", g.cubos, g.vox])
	for gi in grupos.size():
		for nivel in 3:
			lista.append({"chave": "%s%d" % [grupos[gi][0], nivel], "modelo": "", "malha": CowMalhas.de_cubos(grupos[gi][1], float(grupos[gi][2]), 0.75, null, nivel),
				"props": {"posicao": Vector3(-2.6 + nivel * 2.6, 0, -9.0 + gi * 6.0)}})
	print("CHECAGEM lisa: %d malhas em %d ms" % [lista.size(), Time.get_ticks_msec() - t0])
	v.sincronizar(lista)
	v.luz_de_estudio = false
	v.hora = 10.0
	v.giro = 0.0
	v.orbita_livre = true
	v.inclinacao = 22.0
	for gi2 in grupos.size():
		var nome: String = grupos[gi2][0]
		v.alvo = Vector3(0, 0.55 if nome != "arvore" else 1.3, -9.0 + gi2 * 6.0)
		v.pular_zoom(2.6 if nome != "arvore" else 4.2)
		v.letras = true
		for i in 14:
			await get_tree().process_frame
		_foto("lisa_" + nome)
		v.letras = false
		for i2 in 8:
			await get_tree().process_frame
		_foto("lisa_" + nome + "_formas")
	# no editor de cubinhos: Bem lisa no Palco
	ir_para("Peças")
	for i3 in 10:
		await get_tree().process_frame
	if pecas and g:
		pecas.call("_abrir", str(projeto.pecas["guerreiro"]))
		await get_tree().process_frame
		var o: OptionButton = pecas.get("_o_lisa")
		o.select(2)
		o.item_selected.emit(2)
		pecas.call("_ver_palco", true)
		for i4 in 30:
			await get_tree().process_frame
		_foto("lisa_editor_palco")
	get_tree().quit()


## A câmera livre das prévias: Animação vista de baixo e na diagonal, arrastada; Efeitos girado (COW_ESTUDIO_TESTE=orbita).
## Animação (COW_ESTUDIO_TESTE=arrasto_anim): o braço do guerreiro, arrastado para baixo com a câmera
## na frente e atrás; o cubinho agarrado tem de andar para o lado do mouse nos dois casos.
func _teste_arrasto_anim() -> void:
	_projeto_temporario("cow_teste_arrasto")
	var m := Modelo.abrir(str(projeto.pecas["guerreiro"]))
	var esq := CowEsqueleto.novo(m.cubos)
	var braco := CowEsqueleto.adicionar(esq, "braço", CowEsqueleto.RAIZ, Vector3(8.5, 35.0, 0.0))
	var mapa := {}
	for c: Vector3i in m.cubos:
		if c.x >= 8 and c.y >= 18 and c.y <= 37:
			mapa[c] = braco
	CowEsqueleto.gravar_mapa(esq, mapa)
	projeto.esqueletos["guerreiro"] = esq
	projeto.esqueleto_mudou("guerreiro")
	ir_para("Animação")
	for i in 10:
		await get_tree().process_frame
	animacao.escolher_peca("guerreiro")
	animacao.nova_animacao("teste do arrasto")
	for i in 10:
		await get_tree().process_frame
	var va: CowVistaMundo = animacao.vista
	var dados := CowMalhas.partes_da_peca(projeto, "guerreiro")
	var pt: Dictionary = {}
	for x: Dictionary in dados["partes"]:
		if str(x["nome"]) == braco:
			pt = x
	var casa := Vector3i.ZERO
	var no_mundo := func(c: Vector3i) -> Vector3:
		var j: Node3D = va.juntas_de("prev").get(pt["chave"])
		return j.global_transform * ((Vector3(c) + Vector3(0.5, 0.5, 0.5)) * float(dados["vox"]) - (pt["desloc"] as Vector3))
	for giro: float in [45.0, 135.0, 90.0]:
		va.giro = giro
		for i in 8:
			await get_tree().process_frame
		# um cubinho de baixo do braço que dá para ver daqui
		var hit := {}
		var antes := Vector2.ZERO
		var casas: Array = (pt["casas"] as Dictionary).keys()
		casas.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y)
		for c: Vector3i in casas:
			antes = va.posicao_na_tela(no_mundo.call(c))
			hit = animacao._pegar(antes)
			if str(hit.get("parte", "")) == braco and hit["casa"] == c:
				casa = c
				break
		animacao.eixo = 0
		var s0 := animacao._sentido_giro(braco, casa)
		# puxa mais ou menos para onde o braço pode ir (o arco dele na tela), meio torto, como uma pessoa
		var rumo := (s0.normalized() if s0.length() > 0.01 else Vector2.DOWN).rotated(0.35)
		if rumo.y < 0.0:
			rumo = -rumo
		var velho := (s0 * (rumo.y * 40.0 * 0.6)).dot(rumo) > 0.0
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = antes
		animacao._mouse_vista(ev)
		var p := antes
		for k in 8:
			p += rumo * 5.0
			var mv := InputEventMouseMotion.new()
			mv.position = p
			mv.button_mask = MOUSE_BUTTON_MASK_LEFT
			animacao._mouse_vista(mv)
			for i in 2:
				await get_tree().process_frame
		var solta := InputEventMouseButton.new()
		solta.button_index = MOUSE_BUTTON_LEFT
		solta.position = p
		animacao._mouse_vista(solta)
		for i in 6:
			await get_tree().process_frame
		var depois := va.posicao_na_tela(no_mundo.call(casa))
		var andou := depois - antes
		print("CHECAGEM arrasto giro %.0f: pegou %s; o mouse andou (%.0f, %.0f), o ponto andou (%.0f, %.0f) px; segue = %s; o jeito velho seguiria = %s" % [giro, str(hit.get("parte", "nada")), rumo.x * 40.0, rumo.y * 40.0, andou.x, andou.y, str(andou.dot(rumo) > 20.0), str(velho)])
		_foto("arrasto_giro_%d" % int(giro))
		animacao._por("giro", Vector3.ZERO)
	get_tree().quit()


## Mundo (COW_ESTUDIO_TESTE=lista_mundo): "O que tem no mundo" aberto, procurando e escolhendo uma coisa.
func _teste_lista_mundo() -> void:
	_projeto_temporario("cow_teste_lista")
	ir_para("Mundo")
	for i in 15:
		await get_tree().process_frame
	var caixa: VBoxContainer = mundo.get("_caixa_lista")
	caixa.visible = true
	mundo.call("_montar_lista")
	for i in 5:
		await get_tree().process_frame
	var rol := caixa.get_parent()
	while rol and not (rol is ScrollContainer):
		rol = rol.get_parent()
	if rol:
		(rol as ScrollContainer).ensure_control_visible(caixa)
	for i in 3:
		await get_tree().process_frame
	_foto("lista_mundo_aberta")
	var ents: Array = mundo.call("_entidades")
	var alvo := -1
	for i in ents.size():
		if str(projeto.resolver_modelo(str(ents[i].get("modelo", "")))).contains("pinheiro") or str(ents[i].get("modelo", "")).contains("pinheiro"):
			alvo = i
	if alvo < 0:
		alvo = ents.size() - 1
	mundo.set("_lista_busca", "pinh")
	mundo.call("ir_ate_entidade", alvo)
	for i in 30:
		await get_tree().process_frame
	_foto("lista_mundo_escolhida")
	var grupos := {}
	for e: Dictionary in ents:
		grupos[projeto.resolver_modelo(str(e.get("modelo", "")))] = true
	print("CHECAGEM lista do mundo: %d coisas em %d modelos; escolhida %d; a vista foi até ela = %s" % [ents.size(), grupos.size(), int(mundo.get("_escolhido")), str(Vector2(mundo.vista.alvo.x, mundo.vista.alvo.z).distance_to(Vector2((ents[alvo]["props"]["posicao"] as Vector3).x, (ents[alvo]["props"]["posicao"] as Vector3).z)) < 0.5)])
	get_tree().quit()


## Mundo (COW_ESTUDIO_TESTE=carimbo_ligado): duas cópias de um acampamento; mexe numa, aperta
## "Mandar esta cópia para o carimbo" e a outra (girada) muda junto.
func _teste_carimbo_ligado() -> void:
	_projeto_temporario("cow_teste_carimbo")
	ir_para("Mundo")
	for i in 15:
		await get_tree().process_frame
	var casa := projeto.resolver_modelo("Casa")
	var fog := projeto.resolver_modelo("Fogueira")
	var pedra := projeto.resolver_modelo("Pedra")
	var pinheiro := projeto.resolver_modelo("Pinheiro")
	var c := CowCarimbo.novo("acamp", "Acampamento", [
		{"modelo": casa, "nome": "", "props": {"posicao": Vector3(3, 0, 3), "giro": 0.0}},
		{"modelo": fog, "nome": "", "props": {"posicao": Vector3(7, 0, 4), "giro": 0.0}},
		{"modelo": pedra, "nome": "", "props": {"posicao": Vector3(6, 0, 7), "giro": 0.0}}], Vector2(9, 9))
	projeto.carimbos["acamp"] = c
	var t: CowTerreno = mundo.get("_terreno")
	var meio := t.centro()
	mundo.vista.alvo = Vector3(meio.x, 0, meio.y)
	mundo.vista.pular_zoom(34.0)
	# limpa em volta (cópia temporária) para as duas cópias aparecerem sozinhas
	var todas: Array = mundo.call("_entidades")
	for k in range(todas.size() - 1, -1, -1):
		var pk: Variant = todas[k]["props"].get("posicao")
		if pk is Vector3 and Vector2(pk.x, pk.z).distance_to(meio) < 20.0:
			todas.remove_at(k)
	mundo.escolher_ferramenta(7)
	mundo.carimbo_id = "acamp"
	mundo.carimbo_giro = 0.0
	mundo.call("_por_carimbo", Vector3(meio.x - 8, 0, meio.y))
	mundo.carimbo_giro = 90.0
	mundo.call("_por_carimbo", Vector3(meio.x + 8, 0, meio.y))
	for i in 20:
		await get_tree().process_frame
	_foto("carimbo_antes")
	# mexe na primeira cópia: a fogueira anda e entra um pinheiro dentro do contorno
	var ents: Array = mundo.call("_entidades")
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	var primeira := ""
	var fogueira := -1
	for i in ents.size():
		var cid := CowCarimbo.copia_de(ents[i])
		if cid != "" and primeira == "":
			primeira = cid
		if cid == primeira and str(ents[i]["modelo"]) == fog:
			fogueira = i
	var pf: Vector3 = ents[fogueira]["props"]["posicao"]
	ents[fogueira]["props"]["posicao"] = pf + Vector3(-2.5, 0, 2.5)
	var pin := {"modelo": pinheiro, "nome": "", "props": {"posicao": Vector3(meio.x - 10, 0, meio.y + 3), "giro": 0.0}}
	CowCarimbo.juntar(w, pin, primeira)  # como "Pôr uma coisa" faz dentro do contorno
	ents.append(pin)
	mundo.escolher_ferramenta(0)
	mundo.call("ir_ate_entidade", fogueira)
	mundo.vista.alvo = Vector3(meio.x, 0, meio.y)
	mundo.vista.pular_zoom(34.0)
	await get_tree().process_frame
	var botao: Button = null
	for b in mundo.get("_dir").find_children("*", "Button", true, false):
		if (b as Button).text == "Mandar esta cópia para o carimbo":
			botao = b
	var achou := botao != null
	if botao:
		botao.pressed.emit()
	for i in 20:
		await get_tree().process_frame
	_foto("carimbo_depois")
	var outra := 0
	for e: Dictionary in mundo.call("_entidades"):
		if CowCarimbo.copia_de(e) != "" and CowCarimbo.copia_de(e) != primeira:
			outra += 1
	print("CHECAGEM carimbo ligado: botão %s; o carimbo tem %d coisas; a outra cópia tem %d; cópias = %d" % ["achado" if achou else "NÃO ACHADO", (c["entidades"] as Array).size(), outra, CowCarimbo.quantas_copias(w, "acamp")])
	get_tree().quit()


## Rocha escavável (COW_ESTUDIO_TESTE=rocha): um morro vira rocha, ganha um túnel de lado a lado e um
## arco; fotos no editor (formas e letras) e no jogo, com o herói dentro do túnel.
func _teste_rocha() -> void:
	_projeto_temporario("cow_teste_rocha")
	ir_para("Mundo")
	for i in 15:
		await get_tree().process_frame
	var t: CowTerreno = mundo.get("_terreno")
	var spot := t.centro() + Vector2(10, -10)
	var todas: Array = mundo.call("_entidades")
	for k in range(todas.size() - 1, -1, -1):
		var pk: Variant = todas[k]["props"].get("posicao")
		if pk is Vector3 and Vector2(pk.x, pk.z).distance_to(spot) < 24.0 and str(projeto.resolver_modelo(str(todas[k]["modelo"]))) != str(projeto.resolver_modelo("Herói")):
			todas.remove_at(k)
	var h_fora := t.altura_em(spot.x - 12, spot.y)
	for i in 14:
		t.esculpir("subir", Vector3(spot.x, 0, spot.y), 8.5, 0.6, "redondo", 1.0)
	mundo.vista.usar_terreno(t)
	mundo.call("virar_rocha", spot - Vector2(9, 9), spot + Vector2(9, 9))
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	# um túnel de lado a lado (em x) e um arco perto da ponta
	var x := spot.x - 11.0
	while x < spot.x + 11.0:
		CowRocha.mexer(projeto, w, mundo.mundo_id, t, Vector3(x, h_fora + 1.25, spot.y), 1.4, "cavar", 0, 1)
		x += 0.5
	for k in 9:
		CowRocha.mexer(projeto, w, mundo.mundo_id, t, Vector3(spot.x + 4.0, h_fora + 1.0, spot.y + 2.0 + k * 0.8), 1.3, "cavar", 0, 1)
	CowRocha.salvar(projeto)
	mundo.vista.alvo = Vector3(spot.x, h_fora, spot.y)
	mundo.vista.pular_zoom(30.0)
	mundo.vista.giro = 20.0
	mundo.call("_sincronizar")
	for i in 30:
		await get_tree().process_frame
	_foto("rocha_editor_letras")
	mundo.vista.letras = false
	for i in 20:
		await get_tree().process_frame
	_foto("rocha_editor_formas")
	mundo.vista.letras = true
	# a boca do túnel de perto, olhando de fora
	mundo.vista.giro = 290.0
	mundo.vista.inclinacao = 22.0
	mundo.vista.alvo = Vector3(spot.x - 8.0, h_fora + 1.0, spot.y)
	mundo.vista.pular_zoom(16.0)
	for i in 25:
		await get_tree().process_frame
	_foto("rocha_boca_tunel")
	mundo.vista.letras = false
	for i in 15:
		await get_tree().process_frame
	_foto("rocha_boca_tunel_formas")
	mundo.vista.letras = true
	# o pincel de verdade: cava arrastando no topo do morro e desfaz com Ctrl + Z
	mundo.vista.giro = 20.0
	mundo.vista.inclinacao = 35.26
	mundo.vista.alvo = Vector3(spot.x, h_fora, spot.y)
	mundo.vista.pular_zoom(30.0)
	for i in 10:
		await get_tree().process_frame
	mundo.escolher_ferramenta(14)
	var antes_n := 0
	for pc: String in CowRocha.pedacos(w):
		antes_n += CowRocha.modelo(projeto, pc).cubos.size()
	var topo_t := mundo.vista.posicao_na_tela(Vector3(spot.x - 2.0, h_fora + 5.0, spot.y - 2.0))
	mundo.set("_botao", MOUSE_BUTTON_LEFT)
	mundo.set("_arrastando", true)
	mundo.call("_comecar", topo_t)
	for k in 12:
		mundo.call("_continuar", topo_t + Vector2(k * 6.0, k * 2.0))
		await get_tree().process_frame
	mundo.set("_arrastando", false)
	mundo.call("_terminar")
	var depois_n := 0
	for pc: String in CowRocha.pedacos(w):
		depois_n += CowRocha.modelo(projeto, pc).cubos.size()
	for i in 10:
		await get_tree().process_frame
	_foto("rocha_pincel")
	mundo.desfazer()
	var desfeito_n := 0
	for pc: String in CowRocha.pedacos(w):
		desfeito_n += CowRocha.modelo(projeto, pc).cubos.size()
	print("CHECAGEM rocha pincel: %d cubinhos → cavou %d → desfazer volta para %d" % [antes_n, antes_n - depois_n, desfeito_n])
	print("CHECAGEM rocha no editor: %d pedaços" % CowRocha.pedacos(w).size())
	# no jogo: o herói no meio do túnel
	testar()
	for i in 20:
		await get_tree().process_frame
	var s := jogar.sim
	var heroi: CowEntidade = s.camera.get("seguir")
	var ter_j: CowTerreno = s.terreno
	heroi.props["posicao"] = Vector3(spot.x + 1.0, h_fora + 0.3 - ter_j.altura_em(spot.x + 1.0, spot.y), spot.y)
	for i in 90:
		await get_tree().process_frame
	var pj: Vector3 = heroi.props["posicao"]
	var y_mundo := ter_j.altura_em(pj.x, pj.z) + pj.y
	_foto("rocha_jogo_tunel")
	print("CHECAGEM rocha no jogo: o herói está em y %.2f (o chão do túnel fica perto de %.2f); dentro = %s" % [y_mundo, h_fora, str(absf(y_mundo - h_fora) < 0.9)])
	parar_jogo()
	get_tree().quit()


## Cavar durante o jogo (COW_ESTUDIO_TESTE=rocha_jogo), numa cópia temporária do exemplo: um morro de
## rocha com um veio de ouro dentro; o herói ganha uma regra de teste (X cava embaixo, C cava na frente),
## desce pelo poço que ele mesmo abre e anda pelo túnel. O projeto não muda; o save guarda o buraco.
func _teste_rocha_jogo() -> void:
	_projeto_temporario("cow_teste_rocha_jogo")
	ir_para("Mundo")
	for i in 15:
		await get_tree().process_frame
	var t: CowTerreno = mundo.get("_terreno")
	var spot := t.centro() + Vector2(10, -10)
	var todas: Array = mundo.call("_entidades")
	var heroi_def: Dictionary = {}
	for k in range(todas.size() - 1, -1, -1):
		var pk: Variant = todas[k]["props"].get("posicao")
		var e_heroi := str(projeto.resolver_modelo(str(todas[k]["modelo"]))) == str(projeto.resolver_modelo("Herói"))
		if e_heroi:
			heroi_def = todas[k]
		elif pk is Vector3 and Vector2(pk.x, pk.z).distance_to(spot) < 24.0:
			todas.remove_at(k)
	for i in 14:
		t.esculpir("subir", Vector3(spot.x, 0, spot.y), 8.5, 0.6, "redondo", 1.0)
	mundo.vista.usar_terreno(t)
	var h_topo := t.altura_em(spot.x, spot.y)
	mundo.call("virar_rocha", spot - Vector2(9, 9), spot + Vector2(9, 9))
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	# o veio de ouro: uma faixa dentro do morro, 2 m abaixo do topo
	for k in 8:
		CowRocha.mexer(projeto, w, mundo.mundo_id, t, Vector3(spot.x - 1.0 + k * 0.6, h_topo - 2.2, spot.y + 0.3), 0.6, "pintar", Modelo.valor(9, 6), 1)
	CowRocha.salvar(projeto)
	var arquivo_antes := CowRocha.modelo(projeto, CowRocha.nome_pedaco(mundo.mundo_id, CowRocha.pedaco_de(spot.x, spot.y))).cubos.size()
	# a regra de teste no herói
	var g := CowGrafo.new()
	g.id = "teste_cavar"
	g.nome = "Cavar (teste)"
	var tx := g.novo_no("ev.tecla", {"tecla": "X"})
	var tc := g.novo_no("ev.tecla", {"tecla": "C"})
	var pos := g.novo_no("esp.posicao")
	var olha := g.novo_no("cmb.olhando")
	var cima := g.novo_no("esp.ponto", {"x": 0.0, "y": 1.0, "z": 0.0})
	var baixo := g.novo_no("esp.somar", {"distância": -0.35})
	var frente := g.novo_no("esp.somar", {"distância": 0.9})
	var peito := g.novo_no("esp.somar", {"distância": 0.95})
	var cava_b := g.novo_no("ter.cavar_rocha", {"raio": 0.9})
	var cava_f := g.novo_no("ter.cavar_rocha", {"raio": 1.05})
	var nota_b := g.novo_no("dado.mudar", {"propriedade": "achou"})
	var nota_f := g.novo_no("dado.mudar", {"propriedade": "achou"})
	var aviso_b := g.novo_no("ui.aviso")
	var aviso_f := g.novo_no("ui.aviso")
	g.ligar(pos, "ponto", baixo, "ponto")
	g.ligar(cima, "ponto", baixo, "direção")
	g.ligar(pos, "ponto", frente, "ponto")
	g.ligar(olha, "direção", frente, "direção")
	g.ligar(frente, "ponto", peito, "ponto")
	g.ligar(cima, "ponto", peito, "direção")
	g.ligar(tx, "então", cava_b, ">")
	g.ligar(baixo, "ponto", cava_b, "ponto")
	g.ligar(cava_b, "então", nota_b, ">")
	g.ligar(cava_b, "material", nota_b, "valor")
	g.ligar(nota_b, "então", aviso_b, ">")
	g.ligar(cava_b, "material", aviso_b, "texto")
	g.ligar(tc, "então", cava_f, ">")
	g.ligar(peito, "ponto", cava_f, "ponto")
	g.ligar(cava_f, "então", nota_f, ">")
	g.ligar(cava_f, "material", nota_f, "valor")
	g.ligar(nota_f, "então", aviso_f, ">")
	g.ligar(cava_f, "material", aviso_f, "texto")
	projeto.regras["teste_cavar"] = g
	var mh: Dictionary = projeto.modelos[str(projeto.resolver_modelo("Herói"))]
	mh["regras"] = (mh.get("regras", []) as Array) + ["teste_cavar"]
	print("CHECAGEM rocha_jogo: herói achado = %s" % str(not heroi_def.is_empty()))
	testar()
	for i in 20:
		await get_tree().process_frame
	var s := jogar.sim
	var heroi: CowEntidade = s.camera.get("seguir")
	var ter_j: CowTerreno = s.terreno
	# em pé no alto da rocha, meio-dia, câmera perto
	s.mudar(heroi, "posicao", Vector3(spot.x, s.apoio(spot.x, spot.y, 50.0, heroi), spot.y))
	s.adiantar_relogio(fposmod(12.0 - s.hora_exata(), float(projeto.calendario["horas_por_dia"])))
	s.camera["zoom"] = 12.0
	for i in 40:
		await get_tree().process_frame
	_foto("rocha_jogo_antes")
	var y0 := ter_j.altura_em(spot.x, spot.y) + float((heroi.props["posicao"] as Vector3).y)
	var achados := []
	# X: cava embaixo, quatro vezes; o herói desce pelo poço
	for k in 4:
		await _apertar_tecla(KEY_X)
		for i in 25:
			await get_tree().process_frame
		achados.append(str(heroi.props.get("achou", "")))
		if k == 1:
			_foto("rocha_jogo_ouro")
			jogar.vista.letras = false
			for i in 12:
				await get_tree().process_frame
			_foto("rocha_jogo_ouro_formas")
			jogar.vista.letras = true
	var p1: Vector3 = heroi.props["posicao"]
	var y1 := ter_j.altura_em(p1.x, p1.z) + p1.y
	_foto("rocha_jogo_poco")
	# C: cava na frente e anda (D), abrindo um túnel
	var lado := CowControles.para_o_mundo(Vector2(1, 0), float(s.camera.get("giro", 45.0)))
	s.mudar(heroi, "giro", rad_to_deg(atan2(lado.x, lado.z)))
	for k in 5:
		await _apertar_tecla(KEY_C)
		achados.append(str(heroi.props.get("achou", "")))
		var ev := InputEventKey.new()
		ev.keycode = KEY_D
		ev.physical_keycode = KEY_D
		ev.pressed = true
		Input.parse_input_event(ev)
		for i in 18:
			await get_tree().process_frame
		var solta := InputEventKey.new()
		solta.keycode = KEY_D
		solta.physical_keycode = KEY_D
		Input.parse_input_event(solta)
		for i in 4:
			await get_tree().process_frame
	var p2: Vector3 = heroi.props["posicao"]
	var y2 := ter_j.altura_em(p2.x, p2.z) + p2.y
	for i in 20:
		await get_tree().process_frame
	_foto("rocha_jogo_tunel")
	s.camera["zoom"] = 26.0
	for i in 25:
		await get_tree().process_frame
	_foto("rocha_jogo_de_longe")
	var sv := CowSalvar.foto(s)
	var arquivo_depois := CowRocha.modelo(projeto, CowRocha.nome_pedaco(mundo.mundo_id, CowRocha.pedaco_de(spot.x, spot.y))).cubos.size()
	print("CHECAGEM rocha_jogo: topo %.2f → depois do poço %.2f (desceu %.2f); túnel: andou %.2f m em x (y %.2f)" % [y0, y1, y0 - y1, p2.x - p1.x, y2])
	print("CHECAGEM rocha_jogo: o que saiu: %s" % ", ".join(achados))
	print("CHECAGEM rocha_jogo: projeto igual = %s; o save tem %d pedaços mexidos" % [str(arquivo_antes == arquivo_depois), (sv.get("rocha", {}) as Dictionary).size()])
	parar_jogo()
	get_tree().quit()


func _apertar_tecla(tecla: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla
	ev.physical_keycode = tecla
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 3:
		await get_tree().process_frame
	var solta := InputEventKey.new()
	solta.keycode = tecla
	solta.physical_keycode = tecla
	Input.parse_input_event(solta)
	for i in 2:
		await get_tree().process_frame


## Mundo aberto com fim (COW_ESTUDIO_TESTE=mundo_com_fim), numa cópia temporária do exemplo: 3 × 3
## regiões de 32 m com mar depois da beira; o herói anda até a beira e para; depois, montanhas.
func _teste_mundo_com_fim() -> void:
	_projeto_temporario("cow_teste_mundo_com_fim")
	ir_para("Mundo")
	for i in 15:
		await get_tree().process_frame
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	w["terreno"] = (mundo.get("_terreno") as CowTerreno).para_json()
	CowMundoAberto.ligar(projeto, mundo.mundo_id, 32, 2)
	mundo.abrir_mundo(mundo.mundo_id)
	for i in 5:
		await get_tree().process_frame
	mundo.call("_aplicar_limite", CowMundoAberto.limite_em_volta(Vector2i.ZERO, 3, 3), "mar")
	mundo.call("_mostrar_dir")
	mundo.vista.alvo = Vector3(0, 0, 0)
	mundo.vista.giro = 45.0
	mundo.vista.pular_zoom(120.0)
	for i in 30:
		await get_tree().process_frame
	_foto("limite_editor")
	testar()
	for i in 25:
		await get_tree().process_frame
	var s := jogar.sim
	var heroi: CowEntidade = s.camera.get("seguir")
	s.mudar(heroi, "posicao", Vector3(30, 0, -30))
	var lado := CowControles.para_o_mundo(Vector2(1, 0), float(s.camera.get("giro", 45.0)))
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 120:
		await get_tree().process_frame
	var solta := InputEventKey.new()
	solta.keycode = KEY_D
	solta.physical_keycode = KEY_D
	Input.parse_input_event(solta)
	s.camera["zoom"] = 30.0
	for i in 30:
		await get_tree().process_frame
	_foto("limite_jogo_mar")
	var p1: Vector3 = heroi.props["posicao"]
	print("CHECAGEM mundo_com_fim: andando para %s o herói parou em x %.1f, z %.1f (beira em ±48); dentro = %s; mar do outro lado = %s" % [str(lado.snapped(Vector3.ONE * 0.01)), p1.x, p1.z, str(absf(p1.x) <= 48.0 and absf(p1.z) <= 48.0), str(s.terreno.tipo_em(60.0, p1.z) == CowTerreno.AGUA)])
	parar_jogo()
	for i in 10:
		await get_tree().process_frame
	mundo.call("_aplicar_limite", (w["aberto"]["limite"] as Array).duplicate(), "montanha")
	testar()
	for i in 25:
		await get_tree().process_frame
	s = jogar.sim
	heroi = s.camera.get("seguir")
	s.mudar(heroi, "posicao", Vector3(44, 0, -20))
	s.camera["zoom"] = 40.0
	for i in 40:
		await get_tree().process_frame
	_foto("limite_jogo_montanha")
	print("CHECAGEM mundo_com_fim: montanha a 20 m da beira tem %.1f m" % s.terreno.altura_em(68.0, -20.0))
	# de lado, olhando para a serra
	s.mudar(heroi, "posicao", Vector3(36, 0, 0))
	s.camera["giro"] = 270.0
	s.camera["inclinacao"] = 18.0
	s.camera["zoom"] = 34.0
	for i in 40:
		await get_tree().process_frame
	_foto("limite_jogo_montanha_lado")
	parar_jogo()
	get_tree().quit()


## Beira ondulada entre chãos (COW_ESTUDIO_TESTE=borda_organica): um lago e uma trilha de areia pintados
## com pincel quadrado, com a beira ondulada e com a escadinha, em letras e em formas.
func _teste_borda_organica() -> void:
	_projeto_temporario("cow_teste_borda_organica")
	ir_para("Mundo")
	for i in 15:
		await get_tree().process_frame
	var t: CowTerreno = mundo.get("_terreno")
	var c := t.centro() + Vector2(-12, 10)
	var todas: Array = mundo.call("_entidades")
	for k in range(todas.size() - 1, -1, -1):
		var pk: Variant = todas[k]["props"].get("posicao")
		if pk is Vector3 and Vector2(pk.x, pk.z).distance_to(c) < 14.0:
			todas.remove_at(k)
	t.pintar_pincel(Vector3(c.x, 0, c.y), 4.0, CowTerreno.AGUA, "quadrado")
	t.pintar_pincel(Vector3(c.x + 3, 0, c.y + 3), 3.0, CowTerreno.AGUA, "redondo")
	for k in 12:
		t.pintar_pincel(Vector3(c.x - 8 + k, 0, c.y - 6 + k * 0.5), 0.8, 2, "quadrado")
	mundo.call("_sincronizar")
	mundo.vista.usar_terreno(t)
	mundo.vista.alvo = Vector3(c.x, 0, c.y)
	mundo.vista.giro = 45.0
	mundo.vista.pular_zoom(22.0)
	for fase: Array in [[true, true, "ondulada_letras"], [true, false, "ondulada_formas"], [false, false, "quadrada_formas"], [false, true, "quadrada_letras"]]:
		mundo.vista.bordas_organicas = fase[0]
		mundo.vista.letras = fase[1]
		mundo.vista.usar_terreno(t)
		for i in 20:
			await get_tree().process_frame
		_foto("borda_" + str(fase[2]))
	mundo.vista.bordas_organicas = true
	mundo.vista.letras = true
	mundo.escolher_ferramenta(mundo.F.PINTAR)
	for i in 15:
		await get_tree().process_frame
	_foto("inspetor_mundo_pintar")
	get_tree().quit()


## O editor de peças novo (COW_ESTUDIO_TESTE=editor_pecas), num projeto temporário: barra de ícones, a
## pessoa de 1,8 m do lado, o chão limpo, o tamanho em metros; a peça sem nome ganha um e se salva
## com o Studio; trocar o nome troca o arquivo; o balde avisa quando não faz nada.
func _teste_editor_pecas() -> void:
	_projeto_temporario("cow_teste_editor_pecas")
	ir_para("Peças")
	for i in 8:
		await get_tree().process_frame
	pecas._novo(0.1)
	pecas._nome.text = ""
	var vp: Vista = pecas.vista
	vp.olhar(0.7, 0.35)
	# a árvore: um tronco e uma copa, com o lápis de verdade (o primeiro cubinho) e o resto por forma
	pecas._escolher_ferramenta(0)
	pecas._escolher_material(5)
	pecas._escolher_tinta(19)
	for i in 4:
		await get_tree().process_frame
	vp.comecar_traco(vp.size * 0.5 + Vector2(0, 40))
	vp.soltar_traco()
	var m: Modelo = vp.modelo
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(3, 18, 3), Modelo.valor(4, 19))
	m.forma("bola", Vector3i(0, 14, 0), Vector3i(15, 13, 15), Modelo.valor(10, 22))
	m.mudou = true
	vp._suja = true
	pecas._atualizar()
	vp.enquadrar()
	vp.alterou.emit()
	var nome_auto: String = pecas._nome.text
	for i in 15:
		await get_tree().process_frame
	_foto("pecas_letras")
	pecas._ver_letras(false)
	for i in 10:
		await get_tree().process_frame
	_foto("pecas_formas")
	# o balde no vazio avisa
	var avisos: Array = []
	vp.aviso.connect(func(t: String) -> void: avisos.append(t))
	pecas._escolher_ferramenta(4)
	vp.comecar_traco(Vector2(8, vp.size.y - 8))
	# o Studio salva a peça junto
	salvar()
	var arq := projeto.pasta.path_join("pecas").path_join(nome_auto + ".cow.json")
	var salvou_auto := FileAccess.file_exists(arq)
	# trocar o nome troca o arquivo
	pecas._nome.text = "arvore"
	pecas._salvar()
	var trocou := FileAccess.file_exists(projeto.pasta.path_join("pecas/arvore.cow.json")) and not FileAccess.file_exists(arq)
	for i in 8:
		await get_tree().process_frame
	_foto("pecas_salva")
	# uma peça nova, sem salvar, e ir direto para a Animação: ela aparece lá para escolher
	pecas._novo(0.1)
	pecas._nome.text = ""
	pecas.vista.modelo.forma("caixa", Vector3i(0, 0, 0), Vector3i(4, 8, 4), Modelo.valor(4, 19))
	pecas.vista.modelo.mudou = true
	pecas.vista.alterou.emit()
	var nome2: String = pecas._nome.text
	ir_para("Animação")
	for i in 6:
		await get_tree().process_frame
	var na_lista := false
	for i in animacao._o_pecas.item_count:
		na_lista = na_lista or animacao._o_pecas.get_item_text(i) == nome2
	print("CHECAGEM editor_pecas: nome automático = %s; salvou com o Studio = %s; trocar o nome troca o arquivo = %s; o balde no vazio avisou = %s; peça nova aparece na Animação = %s; tamanho: %s" % [nome_auto, str(salvou_auto), str(trocou), str(not avisos.is_empty()), str(na_lista), pecas._conta.text])
	get_tree().quit()


## Capim de traços (COW_ESTUDIO_TESTE=capim_tracos), numa cópia temporária do exemplo: liga no Chão de
## grama, joga e fotografa de perto (letras e formas), com o herói andando no meio.
func _teste_capim_tracos() -> void:
	_projeto_temporario("cow_teste_capim_tracos")
	var mg: Dictionary = projeto.materiais.get(62, {})
	for par: Array in Catalogo.JEITOS_PRONTOS:
		if str(par[0]) == "Capim de traços":
			for k: String in par[2]:
				mg[k] = par[2][k]
	projeto.materiais[62] = mg
	projeto.aplicar_catalogo()
	testar()
	for i in 30:
		await get_tree().process_frame
	var s := jogar.sim
	s.adiantar_relogio(fposmod(15.0 - s.hora_exata(), float(projeto.calendario["horas_por_dia"])))
	s.camera["zoom"] = 11.0
	for i in 60:
		await get_tree().process_frame
	_foto("capim_letras")
	var cap: CowCapimTracos = jogar.vista.get("_capim")
	print("CHECAGEM capim_tracos: folhas na vista = %d" % cap.folhas)
	jogar.vista.letras = false
	for i in 10:
		await get_tree().process_frame
	_foto("capim_formas")
	jogar.vista.letras = true
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 25:
		await get_tree().process_frame
	_foto("capim_andando")
	var solta := InputEventKey.new()
	solta.keycode = KEY_D
	solta.physical_keycode = KEY_D
	Input.parse_input_event(solta)
	s.camera["zoom"] = 24.0
	for i in 40:
		await get_tree().process_frame
	_foto("capim_longe")
	print("CHECAGEM capim_tracos: de longe, folhas = %d" % cap.folhas)
	parar_jogo()
	get_tree().quit()


## Capim vivo (COW_ESTUDIO_TESTE=capim_vivo), numa cópia temporária do exemplo: a ferramenta Capim liga o
## capim de traços, o pincel corta um caminho e faz uma moita alta; no jogo, uma regra corta em volta do
## herói com a tecla C (a foice).
func _teste_capim_vivo() -> void:
	_projeto_temporario("cow_teste_capim_vivo")
	ir_para("Mundo")
	for i in 12:
		await get_tree().process_frame
	mundo.escolher_ferramenta(mundo.F.CAPIM)
	for i in 3:
		await get_tree().process_frame
	# o botão "Ligar o capim de traços" do inspetor
	var ligou := false
	for c in mundo.get("_esq_extra").get_children():
		if c is Button and (c as Button).text == "Ligar o capim de traços":
			(c as Button).pressed.emit()
			ligou = true
	for i in 3:
		await get_tree().process_frame
	var t: CowTerreno = mundo.get("_terreno")
	var c0 := t.centro() + Vector2(-6, 6)
	var todas: Array = mundo.call("_entidades")
	for k in range(todas.size() - 1, -1, -1):
		var pk: Variant = todas[k]["props"].get("posicao")
		if pk is Vector3 and Vector2(pk.x, pk.z).distance_to(c0) < 9.0 and str(projeto.resolver_modelo(str(todas[k]["modelo"]))) != str(projeto.resolver_modelo("Herói")):
			todas.remove_at(k)
	mundo.call("_sincronizar")
	t.pintar_pincel(Vector3(c0.x, 0, c0.y), 8.0, 0, "redondo")
	mundo.vista.usar_terreno(t)
	mundo.vista.alvo = Vector3(c0.x, 0, c0.y)
	mundo.vista.giro = 45.0
	mundo.vista.pular_zoom(16.0)
	for i in 10:
		await get_tree().process_frame
	# o pincel: corta um caminho em diagonal e faz uma moita alta
	mundo.pincel = 0.8
	mundo.capim_modo = "cortar"
	var a := mundo.vista.posicao_na_tela(Vector3(c0.x - 6, 0, c0.y - 1))
	var b := mundo.vista.posicao_na_tela(Vector3(c0.x + 6, 0, c0.y + 1))
	mundo.set("_botao", MOUSE_BUTTON_LEFT)
	mundo.set("_arrastando", true)
	mundo.call("_comecar", a)
	for k in 30:
		mundo.call("_continuar", a.lerp(b, k / 29.0))
	mundo.set("_arrastando", false)
	mundo.call("_terminar")
	mundo.pincel = 1.6
	mundo.capim_modo = "altura"
	mundo.capim_altura = 2.2
	var mt := mundo.vista.posicao_na_tela(Vector3(c0.x + 2, 0, c0.y - 4))
	mundo.set("_arrastando", true)
	mundo.call("_comecar", mt)
	mundo.call("_continuar", mt + Vector2(3, 1))
	mundo.set("_arrastando", false)
	mundo.call("_terminar")
	for i in 30:
		await get_tree().process_frame
	_foto("capim_vivo_editor")
	mundo.vista.letras = false
	for i in 12:
		await get_tree().process_frame
	_foto("capim_vivo_editor_formas")
	mundo.vista.letras = true
	var corte := t.capim_em(c0.x, c0.y)
	var moita := t.capim_em(c0.x + 2, c0.y - 4)
	print("CHECAGEM capim_vivo: ligou = %s; caminho cortado = %.2f; moita = %.2f; no mundo salvo = %s" % [str(ligou), corte, moita, str(str((projeto.mundos[mundo.mundo_id]["terreno"] as Dictionary).get("capim", "")) != "")])
	get_tree().quit()


## Chuva em traços (COW_ESTUDIO_TESTE=chuva_tracos): o efeito pronto "Chuva em traços" em volta do herói,
## com o capim de traços ligado, em letras e em formas.
func _teste_chuva_tracos() -> void:
	_projeto_temporario("cow_teste_chuva_tracos")
	var mg: Dictionary = projeto.materiais.get(62, {})
	for par: Array in Catalogo.JEITOS_PRONTOS:
		if str(par[0]) == "Capim de traços":
			for k: String in par[2]:
				mg[k] = par[2][k]
	projeto.materiais[62] = mg
	projeto.aplicar_catalogo()
	testar()
	for i in 30:
		await get_tree().process_frame
	var s := jogar.sim
	s.adiantar_relogio(fposmod(17.0 - s.hora_exata(), float(projeto.calendario["horas_por_dia"])))
	s.camera["zoom"] = 13.0
	var heroi: CowEntidade = s.camera.get("seguir")
	var ef := CowEfeito.novo("chuva_t", "Chuva em traços", "Chuva em traços")
	jogar.vista.soltar_efeito(ef, heroi.props["posicao"] + Vector3(0, ter_altura(s, heroi), 0), 60.0)
	for i in 70:
		await get_tree().process_frame
	_foto("chuva_letras")
	jogar.vista.letras = false
	for i in 8:
		await get_tree().process_frame
	_foto("chuva_formas")
	jogar.vista.letras = true
	parar_jogo()
	for i in 10:
		await get_tree().process_frame
	ir_para("Efeitos")
	efeitos.novo_efeito("Chuva em traços")
	for i in 40:
		await get_tree().process_frame
	_foto("chuva_editor")
	get_tree().quit()


## Fios (COW_ESTUDIO_TESTE=fios): numa cópia do exemplo, o capuz do guerreiro vira Pelo com o jeito
## "Cabelo de traços"; fotos de perto, parado e andando, em letras e em formas.
func _teste_fios() -> void:
	var tmp := _projeto_temporario("cow_teste_fios")
	var caminho := tmp.path_join("pecas/guerreiro.cow.json")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	var cb: Array = d["cubos"]
	for i in range(0, cb.size(), 5):
		if int(cb[i + 3]) == 2 and int(cb[i + 4]) == 16:
			cb[i + 3] = 6
	var fa := FileAccess.open(caminho, FileAccess.WRITE)
	fa.store_string(JSON.stringify(d))
	fa.close()
	CowMalhas.esquecer()
	var mp: Dictionary = projeto.materiais.get(6, {})
	for par: Array in Catalogo.JEITOS_PRONTOS:
		if str(par[0]) == "Cabelo de traços":
			for k: String in par[2]:
				mp[k] = par[2][k]
	projeto.materiais[6] = mp
	projeto.aplicar_catalogo()
	testar()
	for i in 30:
		await get_tree().process_frame
	var s := jogar.sim
	s.adiantar_relogio(fposmod(10.0 - s.hora_exata(), float(projeto.calendario["horas_por_dia"])))
	s.camera["zoom"] = 4.0
	for i in 60:
		await get_tree().process_frame
	_foto("fios_parado")
	# sem os fios (a vista refaz a peça sozinha) e de volta
	var guardado: Dictionary = mp.duplicate()
	mp["fios"] = 0.0
	for i in 20:
		await get_tree().process_frame
	_foto("fios_desligados")
	projeto.materiais[6] = guardado
	mp = guardado
	projeto.aplicar_catalogo()
	for i in 20:
		await get_tree().process_frame
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 25:
		await get_tree().process_frame
	_foto("fios_andando")
	var solta := InputEventKey.new()
	solta.keycode = KEY_D
	solta.physical_keycode = KEY_D
	Input.parse_input_event(solta)
	jogar.vista.letras = false
	for i in 30:
		await get_tree().process_frame
	_foto("fios_formas")
	jogar.vista.letras = true
	parar_jogo()
	get_tree().quit()


func ter_altura(s: CowSim, e: CowEntidade) -> float:
	var p: Vector3 = e.props["posicao"]
	return s.terreno.altura_em(p.x, p.z) if s.terreno else 0.0


## Tutoriais (COW_ESTUDIO_TESTE=tutoriais): roda a conferência de cada passo de cada desafio uma vez
## (num projeto temporário), para nenhuma quebrar; e mostra o menu.
func _teste_tutoriais() -> void:
	_projeto_temporario("cow_teste_tutoriais")
	abrir_tutorial()
	for i in 5:
		await get_tree().process_frame
	_foto("tutoriais_menu")
	var n := 0
	var feitos := 0
	for d: Dictionary in _tutorial._desafios:
		for p: Array in d["passos"]:
			n += 1
			if (p[2] as Callable).call():
				feitos += 1
	print("CHECAGEM tutoriais: %d desafios, %d passos conferidos sem quebrar (%d já feitos no exemplo)" % [_tutorial._desafios.size(), n, feitos])
	get_tree().quit()


## Relógio (COW_ESTUDIO_TESTE=relogio): o "Tempo do jogo" no Mundo (o jogo todo), e o jogo às 20 h.
func _teste_relogio() -> void:
	_projeto_temporario("cow_teste_relogio")
	ir_para("Lógica")
	for i in 10:
		await get_tree().process_frame
	logica.escolher_recurso("modelo", CowProjeto.MUNDO)
	for i in 10:
		await get_tree().process_frame
	_foto("relogio_painel")
	projeto.calendario["hora_inicial"] = 20.0
	testar()
	for i in 40:
		await get_tree().process_frame
	_foto("relogio_noite")
	var s := jogar.sim
	var antes := s.hora()
	s.adiantar_relogio(fposmod(6.0 - s.hora_exata(), 24.0))
	for i in 20:
		await get_tree().process_frame
	_foto("relogio_manha")
	print("CHECAGEM relógio: começou às %d h, dormiu até as %d h do dia %d" % [antes, s.hora(), s.dia()])
	parar_jogo()
	get_tree().quit()


## Menus prontos (COW_ESTUDIO_TESTE=menus): põe o menu inicial e o de pausa; no jogo, o inicial abre e o
## tempo espera; fechando, anda; P abre a pausa e o tempo para de novo.
func _teste_menus() -> void:
	_projeto_temporario("cow_teste_menus")
	ir_para("Telas")
	for i in 10:
		await get_tree().process_frame
	telas.menu_pronto("inicio")
	telas.menu_pronto("pausa")
	testar()
	for i in 30:
		await get_tree().process_frame
	var s := jogar.sim
	var t0 := s.tempo
	for i in 20:
		await get_tree().process_frame
	_foto("menu_inicial")
	var parado := is_equal_approx(s.tempo, t0)
	s.telas_abertas.clear()
	for i in 20:
		await get_tree().process_frame
	var andou := s.tempo > t0 + 0.1
	var ev := InputEventKey.new()
	ev.keycode = KEY_P
	ev.physical_keycode = KEY_P
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 3:
		await get_tree().process_frame
	var solta := InputEventKey.new()
	solta.keycode = KEY_P
	solta.physical_keycode = KEY_P
	Input.parse_input_event(solta)
	for i in 20:
		await get_tree().process_frame
	_foto("menu_pausa")
	var t1 := s.tempo
	for i in 15:
		await get_tree().process_frame
	print("CHECAGEM menus: inicial segura o tempo = %s; fechou e andou = %s; pausa aberta = %s; pausa segura o tempo = %s" % [str(parado), str(andou), str(not s.telas_abertas.is_empty()), str(is_equal_approx(s.tempo, t1))])
	parar_jogo()
	get_tree().quit()


## Projeto novo com o básico (COW_ESTUDIO_TESTE=basico), numa pasta temporária: testa na hora e o herói
## anda com D.
func _teste_basico() -> void:
	var tmp := OS.get_temp_dir().path_join("cow_teste_basico")
	_apagar_pasta(tmp)
	var p := CowProjeto.new()
	p.nome = "Teste básico"
	p.calendario["hora_inicial"] = 8.0
	p.mundo_inicial = "inicio"
	p.mundos["inicio"] = {"id": "inicio", "nome": "Início", "entidades": []}
	_comecar_basico(p, tmp)
	p.salvar(tmp)
	var antes := _ler_ultimo()
	abrir(tmp)
	_gravar_ultimo(antes)
	testar()
	for i in 30:
		await get_tree().process_frame
	var s := jogar.sim
	var h: CowEntidade = s.camera.get("seguir")
	var p0: Vector3 = h.props.get("posicao", Vector3.ZERO) if h else Vector3.ZERO
	Input.action_press("ui_right")
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 40:
		await get_tree().process_frame
	var solta := InputEventKey.new()
	solta.keycode = KEY_D
	solta.physical_keycode = KEY_D
	Input.parse_input_event(solta)
	Input.action_release("ui_right")
	_foto("basico_jogo")
	var p1: Vector3 = h.props.get("posicao", Vector3.ZERO) if h else Vector3.ZERO
	print("CHECAGEM básico: %d coisas no mundo; herói = %s; andou %.1f m" % [s.entidades.size(), str(h != null), p0.distance_to(p1)])
	parar_jogo()
	get_tree().quit()


func _teste_orbita() -> void:
	_projeto_temporario("cow_teste_orbita")
	var espera := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	var arrastar := func(v: CowVistaMundo, dx: float, dy: float, mascara: int, shift := false) -> void:
		for i in 10:
			var ev := InputEventMouseMotion.new()
			ev.button_mask = mascara
			ev.relative = Vector2(dx, dy) / 10.0
			ev.shift_pressed = shift
			ev.position = v.size * 0.5
			v.gui_input.emit(ev)
	ir_para("Animação")
	await espera.call(15)
	var va: CowVistaMundo = animacao.vista
	_foto("orbita_anim_comeco")
	arrastar.call(va, 120.0, -260.0, MOUSE_BUTTON_MASK_RIGHT)
	await espera.call(10)
	print("CHECAGEM órbita: giro %.0f, inclinação %.0f (negativa = por baixo)" % [va.giro, va.inclinacao])
	_foto("orbita_anim_baixo")
	arrastar.call(va, -60.0, 330.0, MOUSE_BUTTON_MASK_RIGHT)
	var antes := va.alvo
	arrastar.call(va, 80.0, 0.0, MOUSE_BUTTON_MASK_RIGHT, true)
	await espera.call(10)
	print("CHECAGEM arrastar: o alvo andou %.2f m; inclinação %.0f" % [va.alvo.distance_to(antes), va.inclinacao])
	_foto("orbita_anim_diagonal")
	animacao._enquadrar()
	await espera.call(5)
	print("CHECAGEM voltar: giro %.0f, inclinação %.1f" % [va.giro, va.inclinacao])
	ir_para("Efeitos")
	await espera.call(15)
	arrastar.call(efeitos.vista, 200.0, -150.0, MOUSE_BUTTON_MASK_RIGHT)
	await espera.call(20)
	_foto("orbita_efeitos")
	get_tree().quit()


## O espaço IA com as mentes de exemplo: a árvore do lobo, os estados do guarda (com a árvore da ronda
## dentro) e o plano do fazendeiro, com o laboratório (COW_ESTUDIO_TESTE=ia_editor).
func _teste_ia_editor() -> void:
	var pasta := CowDemos.instalar("ia", OS.get_temp_dir().path_join("cow_demo_ia_ed"), true)
	var antes := _ler_ultimo()
	abrir(pasta)
	_gravar_ultimo(antes)
	ir_para("IA")
	var espera := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	await espera.call(10)
	ia.escolher("lobo")
	await espera.call(10)
	_foto("ia_arvore")
	# no laboratório: vê o coelho (percebe 1) e a recarga deixa caçar
	for k: String in ia._valores:
		if k.begins_with("percebidos"):
			ia._valores[k] = 1.0
	ia._montar_lab()
	await espera.call(8)
	_foto("ia_arvore_lab")
	ia.escolher("guarda")
	await espera.call(10)
	_foto("ia_estados")
	ia._estado_esc = "Patrulhar"
	ia._montar_centro()
	ia._atualizar_lab()
	await espera.call(10)
	_foto("ia_estados_patrulhar")
	ia.escolher("fazendeiro")
	await espera.call(10)
	_foto("ia_plano")
	get_tree().quit()


## As mentes de exemplo jogando, com F3 (o que cada uma faz) e F4 (o porquê do guarda) (COW_ESTUDIO_TESTE=demo_ia).
func _teste_demo_ia() -> void:
	var pasta := CowDemos.instalar("ia", OS.get_temp_dir().path_join("cow_demo_ia_jogo"), true)
	var antes := _ler_ultimo()
	abrir(pasta)
	_gravar_ultimo(antes)
	testar()
	var s := jogar.sim
	var espera := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	await espera.call(10)
	s.depurar = true
	s.camera["zoom"] = 26.0
	var t0 := s.tempo
	while s.tempo - t0 < 25.0:
		await get_tree().process_frame
	_foto("demo_ia_f3")
	var guarda: CowEntidade = null
	for e: CowEntidade in s._mentes.values():
		if e.modelo == "guarda":
			guarda = e
	if jogar.painel and guarda:
		jogar.painel.visible = true
		jogar.painel.escolher(guarda)
		await espera.call(30)
		_foto("demo_ia_f4")
	print("CHECAGEM demo ia: %s" % str(guarda.ia.get("hist", []).slice(-3) if guarda else []))
	get_tree().quit()


## O botão "Tela pronta: criação de personagem" num projeto temporário (COW_ESTUDIO_TESTE=criacao_editor).
func _teste_criacao_editor() -> void:
	_projeto_temporario("cow_teste_criacao")
	ir_para("Telas")
	for i in 10:
		await get_tree().process_frame
	telas.criacao_pronta()
	for i in 10:
		await get_tree().process_frame
	var t: Dictionary = telas._tela()
	print("CHECAGEM pronta: %s, %d elementos, tipos %s" % [str(t.get("nome")), (t.get("elementos", []) as Array).size(), str((t.get("elementos", []) as Array).map(func(e: Dictionary) -> String: return str(e["tipo"])))])
	_foto("criacao_editor")
	for i in (t["elementos"] as Array).size():
		if str(t["elementos"][i]["tipo"]) == "seletor":
			telas.escolhido = i
			telas._painel_tela()
			break
	for i in 10:
		await get_tree().process_frame
	_foto("criacao_editor_seletor")
	get_tree().quit()


## A demonstração da criação de personagem, com cliques de verdade (COW_ESTUDIO_TESTE=demo_criacao).
func _teste_demo_criacao() -> void:
	var pasta := CowDemos.instalar("criacao", OS.get_temp_dir().path_join("cow_demo_criacao"), true)
	var antes := _ler_ultimo()
	abrir(pasta)
	_gravar_ultimo(antes)
	testar()
	var s := jogar.sim
	var tj := jogar.telas
	var espera := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	var clicar := func(el_id: String, n: int) -> void:
		var achados := []
		for a: Array in tj._alvos:
			if str((a[2] as Dictionary).get("id", "")) == el_id:
				achados.append(a)
		if n >= achados.size():
			print("CHECAGEM sem alvo: %s %d" % [el_id, n])
			return
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = (achados[n][0] as Rect2).get_center()
		tj._gui_input(ev)
		await get_tree().process_frame
	await espera.call(40)
	var h: CowEntidade = s.camera.get("seguir")
	var p0: Vector3 = h.props.get("posicao", Vector3.ZERO)
	_foto("criacao_comeco")
	await clicar.call("corpo", 1)
	await clicar.call("cor_16", 3)
	await clicar.call("cor_15", 1)
	await clicar.call("na_cabeca", 1)
	await clicar.call("na_cabeca", 1)
	await clicar.call("classe", 1)
	await clicar.call("origem", 1)
	await clicar.call("poder", 1)
	for i in 3:
		await clicar.call("attr_forca", 1)
	await clicar.call("attr_vigor", 1)
	await clicar.call("attr_agilidade", 0)
	await clicar.call("nome", 0)
	for ch in "\b\b\b\b\bBorin":
		var k := InputEventKey.new()
		k.pressed = true
		k.unicode = ch.unicode_at(0) if ch != "\b" else 0
		k.keycode = OS.find_keycode_from_string(ch) if ch != "\b" else KEY_BACKSPACE
		tj.tecla(k)
	await espera.call(40)
	print("CHECAGEM criação: aparência %s, nome %s, classe %s, origem %s, poderes %s, força %s, vigor %s, agilidade %s, pontos %s, tinta %s, equipar %s, parado %s" % [
		str(h.props.get("aparencia")), h.nome, str(s.ler(h, "classe")), str(s.ler(h, "origem")), str(s.ler(h, "poderes")), str(s.ler(h, "forca")), str(s.ler(h, "vigor")),
		str(s.ler(h, "agilidade")), str(s.ler(h, "pontos_livres")), str(h.props.get("troca_tinta")), str(h.props.get("equipar")), str(s.pausados.has(h.id))])
	_foto("criacao_escolhas")
	await clicar.call("corpo", 1)
	await clicar.call("na_cabeca", 1)
	await clicar.call("cor_11", 3)
	await espera.call(30)
	_foto("criacao_gigante")
	await clicar.call("comecar", 0)
	await espera.call(30)
	print("CHECAGEM começar: tela aberta %s, parado %s, andou %s" % [str(s.telas_abertas.has("criacao")), str(s.pausados.has(h.id)), str((h.props.get("posicao", Vector3.ZERO) as Vector3).distance_to(p0))])
	_foto("criacao_jogo")
	get_tree().quit()


func _teste_demo_cameras() -> void:
	var tmp := OS.get_temp_dir().path_join("cow_demo_cameras")
	var pasta := CowDemos.instalar("cameras", tmp, true)
	print("CHECAGEM demo: ", pasta)
	var antes := _ler_ultimo()
	abrir(pasta)
	_gravar_ultimo(antes)  # o Studio continua abrindo o projeto de antes
	testar()
	var s := jogar.sim
	var h: CowEntidade = s.camera.get("seguir")
	var espera := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	await espera.call(20)
	_foto("demo_cam_comeco")
	s.tecla("2")
	await espera.call(40)
	_foto("demo_cam_tecla2")
	s.tecla("1")
	await espera.call(30)
	var casa := Vector3.ZERO
	var arena := Vector3.ZERO
	for r: Dictionary in s.regioes:
		var c := CowRegiao.centro(r)
		if str(r["nome"]) == "Dentro da casa":
			casa = Vector3(c.x, 0, c.y)
		elif str(r["nome"]) == "Arena":
			arena = Vector3(c.x, 0, c.y)
	s.mudar(h, "posicao", casa)
	await espera.call(50)
	print("CHECAGEM casa: regiões %s, câmeras na pilha %d" % [str(s.regioes_de(h)), (s.camera.get("pilha", []) as Array).size()])
	_foto("demo_cam_casa")
	s.mudar(h, "posicao", arena)
	await espera.call(60)
	print("CHECAGEM arena: regiões %s, câmeras na pilha %d, quantos na arena %d" % [str(s.regioes_de(h)), (s.camera.get("pilha", []) as Array).size(), s.na_regiao("Arena").size()])
	_foto("demo_cam_arena")
	get_tree().quit()


## Fotos da ferramenta Mundo › Câmeras (COW_ESTUDIO_TESTE=cameras_editor): o painel, os limites e a vista
## olhando pela câmera. Não salva nada.
func _teste_cameras_editor() -> void:
	ir_para("Mundo")
	mundo.escolher_ferramenta(CowEspacoMundo.F.CAMERA)
	var id := CowProjeto.id_de("Camera", projeto.cameras)
	projeto.cameras[id] = CowCamera.nova("Ombro", "Terceira pessoa")
	projeto.cameras[id]["limites"] = [-10.0, -8.0, 12.0, 10.0]
	mundo.camera_escolhida = id
	mundo.escolher_ferramenta(CowEspacoMundo.F.CAMERA)
	mundo._mostrar_dir()
	mundo.vista.alvo = Vector3(1.2, 0, 3.6)
	mundo.vista.pular_zoom(34.0)
	for i in 14:
		await get_tree().process_frame
	_foto("cam_editor_painel")
	mundo._ver_camera = true
	mundo._vista_pela_camera()
	mundo._mostrar_dir()
	for i in 14:
		await get_tree().process_frame
	_foto("cam_editor_vendo")
	projeto.cameras.erase(id)
	get_tree().quit()


## Fotos da luz e da cor da cena: amanhecer, meio-dia, pôr do sol, tempestade e névoa baixa
## (COW_ESTUDIO_TESTE=atmosfera). Não salva.
func _teste_atmosfera() -> void:
	ir_para("Mundo")
	mundo.area.abrir("esq", false)
	mundo.area.abrir("dir", false)
	var v := mundo.vista
	v.alvo = Vector3.ZERO
	v.pular_zoom(26.0)
	for c: Array in [["atm_amanhecer", 6.8, {}], ["atm_dia", 11.0, {}], ["atm_por", 17.8, {}],
			["atm_tempestade", 13.0, CowClima.juntar({}, CowClima.exemplos()[3])], ["atm_nevoa", 8.0, CowClima.juntar({}, CowClima.exemplos()[2])]]:
		v.hora = c[1]
		v.ar = CowBioma.ar_normal(c[2]) if not (c[2] as Dictionary).is_empty() else {}
		for i in 10:
			await get_tree().process_frame
		_foto(c[0])
	v.ar = {}
	mundo.area.abrir("esq", true)
	mundo.area.abrir("dir", true)
	get_tree().quit()


## Fotos da água com fundo, chuva e uma cachoeira (COW_ESTUDIO_TESTE=agua2). Não salva.
func _teste_agua2() -> void:
	ir_para("Mundo")
	mundo.area.abrir("esq", false)
	mundo.area.abrir("dir", false)
	var v := mundo.vista
	var lago := Vector3.ZERO
	var n := 0
	for j in mundo._terreno.n:
		for i in mundo._terreno.n:
			if mundo._terreno.chao[j * mundo._terreno.n + i] == CowTerreno.AGUA:
				lago += Vector3(mundo._terreno.ponto_de(i + 0.5, j + 0.5).x, 0, mundo._terreno.ponto_de(i + 0.5, j + 0.5).y)
				n += 1
	lago /= maxf(n, 1)
	v.alvo = lago
	v.hora = 10.0
	v.pular_zoom(11.0)
	for i in 12:
		await get_tree().process_frame
	_foto("agua_fundo")
	v.ar = CowBioma.ar_normal({"chuva": 0.9, "luz": "#8fa0b8", "luz_forca": 0.35, "nevoa": 0.2})
	for i in 12:
		await get_tree().process_frame
	_foto("agua_chuva")
	v.ar = {}
	v.soltar_efeito(CowEfeito.novo("cachoeira", "Cachoeira", "Cachoeira"), lago + Vector3(2.0, 0.0, -2.0), 0.0)
	await get_tree().create_timer(1.5).timeout
	_foto("agua_cachoeira")
	mundo.area.abrir("esq", true)
	mundo.area.abrir("dir", true)
	get_tree().quit()


## Fotos do chão pintado pelas regras prontas "Natural" (COW_ESTUDIO_TESTE=chao_regras). Não salva.
func _teste_chao_regras() -> void:
	ir_para("Mundo")
	mundo.area.abrir("esq", false)
	mundo.area.abrir("dir", false)
	var v := mundo.vista
	v.hora = 10.0
	v.alvo = Vector3.ZERO
	v.pular_zoom(30.0)
	for i in 10:
		await get_tree().process_frame
	_foto("regras_antes")
	CowMascaras.aplicar(mundo._terreno, CowMascaras.prontas()[0][2])
	v.usar_terreno(mundo._terreno)
	for i in 10:
		await get_tree().process_frame
	_foto("regras_depois")
	mundo.area.abrir("esq", true)
	mundo.area.abrir("dir", true)
	get_tree().quit()


## Fotos do capim com vento forte, flores e alguém pisando (COW_ESTUDIO_TESTE=vento). Não salva.
func _teste_vento() -> void:
	ir_para("Mundo")
	mundo.area.abrir("esq", false)
	mundo.area.abrir("dir", false)
	var v := mundo.vista
	var heroi := Vector3.ZERO
	for e: Dictionary in mundo._entidades():
		if e.get("modelo") == "heroi":
			heroi = e["props"]["posicao"]
	projeto.materiais[62] = {"flores": 0.35, "cor2": "#e8d27a", "cor2_jeito": "manchas", "cor2_quanto": 0.25}
	Catalogo.do_projeto = projeto.materiais
	v.atualizar_materiais()
	v.alvo = heroi
	v.pular_zoom(12.0)
	v.hora = 10.0
	v.ar = CowBioma.ar_normal({"vento": 1.2, "vento_dir": 0.0})
	for i in 10:
		await get_tree().process_frame
	# quem está perto do herói "andou" agora
	for k: Variant in v._estado.keys():
		var onde: Variant = (v._estado[k] as Dictionary).get("onde")
		if onde is Vector3 and (onde as Vector3).distance_to(Vector3(heroi.x, (onde as Vector3).y, heroi.z)) < 0.5:
			v._pisou[k] = [onde, Time.get_ticks_msec() / 1000.0 + 30.0]
	for i in 6:
		await get_tree().process_frame
	_foto("vento_a")
	await get_tree().create_timer(0.7).timeout
	_foto("vento_b")
	projeto.materiais.erase(62)
	mundo.area.abrir("esq", true)
	mundo.area.abrir("dir", true)
	get_tree().quit()


## Fotos do gerador de árvores (COW_ESTUDIO_TESTE=arvores), na peça aberta das Peças. Não salva.
func _teste_arvores() -> void:
	ir_para("Materiais")
	for i in 10:
		await get_tree().process_frame
	var v: CowVistaMundo = materiais.vista
	v.usar_terreno(CowTerreno.novo(30, 1.0))
	var lista := []
	var k := 0
	for f: String in CowArvore.FORMAS:
		var c := CowArvore.gerar({"forma": f, "semente": 3, "frutos": 0.6 if f == "redonda" else 0.0, "flores": 0.6 if f == "arbusto" else 0.0})
		lista.append({"chave": "arv%d" % k, "modelo": "", "malha": CowMalhas.de_cubos(c, 0.07), "props": {"posicao": Vector3(-12.0 + k * 3.0, 0, 0)}})
		k += 1
	v.sincronizar(lista)
	v.alvo = Vector3(0, 1.2, 0)
	v.luz_de_estudio = false
	for par: Array in [["arvores_dia", 16.0, 10.0], ["arvores_perto", 8.0, 10.0]]:
		v.hora = par[2]
		v.pular_zoom(par[1])
		if par[0] == "arvores_perto":
			v.alvo = Vector3(-7.0, 1.4, 0)
		for i in 14:
			await get_tree().process_frame
		_foto(par[0])
	get_tree().quit()


## Fotos dos jeitos prontos aplicados na pedra (COW_ESTUDIO_TESTE=materiais3). Não salva o projeto.
func _teste_materiais3() -> void:
	ir_para("Materiais")
	for nome: String in ["Lava", "Energia mágica", "Pedra com musgo", "Folhagem estilizada", "Blocos", "Desenho a traço"]:
		projeto.materiais.erase(10)
		var j: Array = Catalogo.JEITOS_PRONTOS.filter(func(x: Array) -> bool: return x[0] == nome)[0]
		Catalogo.aplicar_jeito(projeto.materiais, 10, j[2])
		materiais._refletir()
		materiais.escolher(10)
		for i in 14:
			await get_tree().process_frame
		_foto("jeito_" + CowProjeto.id_de(nome, {}))
	projeto.materiais.erase(10)
	get_tree().quit()


## Fotos do Estúdio de Materiais novo e das Peças com a folha nova (COW_ESTUDIO_TESTE=materiais2).
func _teste_materiais2() -> void:
	ir_para("Materiais")
	materiais.escolher(11)
	for i in 20:
		await get_tree().process_frame
	_foto("materiais_folha")
	materiais.escolher(62)
	for i in 12:
		await get_tree().process_frame
	_foto("materiais_chao")
	ir_para("Peças")
	for i in 10:
		await get_tree().process_frame
	recursos.abrir("pecas", "guerreiro")
	for i in 20:
		await get_tree().process_frame
	_foto("pecas_guerreiro")
	get_tree().quit()


## Fotos do mundo para comparar o visual (COW_ESTUDIO_TESTE=visual): o Mundo em tela cheia (sem os
## painéis), três zooms de dia, o herói de perto e a noite com a fogueira. Só fotografa.
func _teste_visual() -> void:
	ir_para("Mundo")
	mundo.area.abrir("esq", false)
	mundo.area.abrir("dir", false)
	var v := mundo.vista
	var heroi := Vector3.ZERO
	for e: Dictionary in mundo._entidades():
		if e.get("modelo") == "heroi":
			heroi = e["props"]["posicao"]
	for c: Array in [["visual_longe", 70.0, 10.0, Vector3.ZERO], ["visual_meio", 30.0, 10.0, Vector3.ZERO], ["visual_perto", 12.0, 10.0, heroi], ["visual_heroi", 7.0, 10.0, heroi], ["visual_noite", 14.0, 21.0, heroi]]:
		v.hora = c[2]
		if c[3] != Vector3.ZERO:
			v.alvo = c[3]
		v.pular_zoom(c[1])
		for i in 8:
			await get_tree().process_frame
		_foto(c[0])
	mundo.area.abrir("esq", true)
	mundo.area.abrir("dir", true)
	get_tree().quit()


## Medidas do renderizador (COW_ESTUDIO_TESTE=auditoria): tempo por quadro, chamadas de desenho,
## objetos, memória de vídeo, em vários zooms e qualidades, com fotos. Só mede; não muda nada.
func _teste_auditoria() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	ir_para("Mundo")
	var v := mundo.vista
	v.hora = 10.0
	for i in 10:
		await get_tree().process_frame
	print("AUDITORIA render: %s · vista %dx%d · lotes %d · objetos %d" % [RenderingServer.get_current_rendering_method(), v.size.x, v.size.y, v._lotes.size(), v._objs.size()])
	for q: String in ["simples", "media", "alta"]:
		for z: float in [70.0, 30.0, 12.0]:
			for let: bool in [true, false]:
				v.config["qualidade"] = q
				v.letras = let
				v.pular_zoom(z)
				for i in 6:
					await get_tree().process_frame
				var t0 := Time.get_ticks_usec()
				var n := 20
				for i in n:
					await get_tree().process_frame
				var ms := (Time.get_ticks_usec() - t0) / (1000.0 * n)
				var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
				var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
				var vram := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
				var tex := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0
				var nv := CowVistaMundo.niveis(v.size.y / v.zoom, v.config)
				print("AUDITORIA %s zoom %d %s: %.1f ms · chamadas %d · objetos %d · triângulos %d · vídeo %.0f MB (texturas %.0f) · RAM %.0f MB · letra %.1f px" % [q, int(z), "letras" if let else "formas", ms, dc, ob, pr, vram, tex, OS.get_static_memory_usage() / 1048576.0, nv["a"]])
				if q == "alta" and let:
					_foto("auditoria_zoom_%02d" % int(z))
	v.config["qualidade"] = "alta"
	v.letras = true
	get_tree().quit()


## Fotos dos Ajustes e do menu do explorador (COW_ESTUDIO_TESTE=ajustes).
func _teste_ajustes() -> void:
	ir_para("Som")
	for i in 10:
		await get_tree().process_frame
	var it := explorador._arvore.get_root()
	var alvo: TreeItem = null
	while it:
		var md: Variant = it.get_metadata(0)
		if md is Dictionary and md.get("t") == "item" and md.get("cat") == "modelos":
			alvo = it
			break
		it = it.get_next_in_tree()
	if alvo:
		var p := alvo.get_parent()
		while p:
			p.collapsed = false
			p = p.get_parent()
		await get_tree().process_frame
		explorador._abrir_menu(alvo, explorador._arvore.get_global_rect().position + Vector2(140, 300))
	for i in 6:
		await get_tree().process_frame
	_foto("explorador_menu")
	explorador._menu.hide()
	abrir_preferencias()
	for i in 8:
		await get_tree().process_frame
	_foto("ajustes")
	get_tree().quit()


## Fotos do Estúdio de Lógica novo (COW_ESTUDIO_TESTE=logica2): caixinha escolhida (fios acesos,
## próximo passo), grupo, comentário, palavras ao lado, grupo recolhido e laboratório aberto.
## O que muda aqui fica só na memória.
func _teste_logica2() -> void:
	ir_para("Lógica")
	for i in 20:
		await get_tree().process_frame
	var lg := logica
	var se := ""
	var dados: Array = []
	for k: String in lg.grafo.nos:
		var op := str(lg.grafo.nos[k]["op"])
		if op == "ctl.se":
			se = k
		elif lg._nos.has(k) and (lg._nos[k] as CowNoVisual).papel == "DADOS":
			dados.append(k)
	if se != "":
		lg._nos[se].selected = true
		lg._escolha_mudou()
	for i in 10:
		await get_tree().process_frame
	_foto("logica_escolhida")
	lg._nos[se].selected = false
	lg.grafo.grupos.append({"id": "g1", "nome": "Velocidade do herói", "nos": dados.slice(0, 2), "recolhido": false})
	lg.grafo.notas.append({"texto": "W A S D andam; a câmera segue o herói.", "pos": [-40, -200], "tam": [280.0, 110.0]})
	lg._redesenhar()
	lg.mudar_palavras("lado")
	for i in 6:
		await get_tree().process_frame
	lg.enquadrar()
	for i in 8:
		await get_tree().process_frame
	_foto("logica_grupo")
	lg._recolher_grupo("g1", true)
	lg.mudar_palavras("fechado")
	lg.area.abrir("baixo", true)
	lg.lab.rodar()
	for i in 40:
		await get_tree().process_frame
	lg.enquadrar()
	for i in 6:
		await get_tree().process_frame
	_foto("logica_lab")
	lg.lab.pausar()
	_intencoes._campo.text = "criar uma porta"
	_intencoes._procurar("criar uma porta")
	for i in 6:
		await get_tree().process_frame
	_foto("pesquisa")
	_intencoes.visible = false
	get_tree().quit()


## Fotos das seis coisas da 1.1 (COW_ESTUDIO_TESTE=seis): mapa e tabela nas telas, chuva que bate no
## chão, onda de choque, pedras empilhadas que caem. Tudo é criado só aqui, na memória (não é salvo).
func _teste_seis() -> void:
	ir_para("Telas")
	var hud := CowTela.nova("hud_seis", "HUD")
	var mp := CowTela.elemento("mapa", "mapa")
	mp["ancora"] = "topo_dir"
	mp["pos"] = [20.0, 20.0]
	mp["tam"] = [240.0, 240.0]
	mp["borda"] = "#f2b24c"
	mp["metros"] = 80.0
	mp["explorar"] = true
	mp["visao"] = 22.0
	mp["marcas"] = "Árvore=A:#86d39a, Pedra=o:#c8c8c8, Casa=C:#ffd060"
	mp["liga"] = {"quem": "jogador", "nome": "", "propriedade": "", "maximo": "100"}
	var tb := CowTela.elemento("tabela", "arvores")
	tb["ancora"] = "baixo_esq"
	tb["pos"] = [20.0, 20.0]
	tb["tam"] = [420.0, 210.0]
	tb["fonte_tabela"] = "modelo"
	tb["modelo_tabela"] = "Árvore"
	tb["colunas_tabela"] = "Nome=nome, Modelo=modelo, Vida=vida:direita"
	tb["borda"] = "#f2b24c"
	hud["elementos"] = [mp, tb]
	projeto.telas["hud_seis"] = hud
	projeto.efeitos["chuva_seis"] = CowEfeito.novo("chuva_seis", "Chuva teste", "Chuva")
	telas.usar_projeto(projeto)
	telas._modelo_teste = "heroi"
	telas._novo_laboratorio()
	telas.tela_id = "hud_seis"
	telas._previa.telas_previa = ["hud_seis"]
	telas.escolhido = 1
	telas._montar()
	for i in 10:
		await get_tree().process_frame
	_foto("seis_editor")
	ir_para("Mundo")
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	var heroi: CowEntidade = s.todas("heroi")[0]
	var hp: Vector3 = heroi.props["posicao"]
	var pilha: Array = []
	for k in 3:
		pilha.append(s.criar("pedra", {"posicao": hp + Vector3(3.0, 2.5 * k, -1.0), "forma_solida": true, "massa": 1.0, "gravidade": 20.0, "atrito": 4.0, "velocidade": Vector3(0, -0.01, 0)}))
	s.criar("pedra", {"posicao": hp + Vector3(-3.0, 4.0, 1.0), "efeito": "Chuva teste"})
	for i in 120:
		await get_tree().process_frame
	jogar.vista.distorcer("onda de choque", hp + Vector3(-1.5, 0, 3.0), 5.0, 1.2, 6.0)
	for i in 14:
		await get_tree().process_frame
	_foto("seis_jogo")
	s.destruir(pilha[0])
	for i in 90:
		await get_tree().process_frame
	_foto("seis_desmorona")
	print("pilha: ", pilha.map(func(e: CowEntidade) -> String: return "%.2f" % float(e.props["posicao"].y)))
	jogar.vista.distorcer("lente", hp, 8.0, 2.0, 10.0)
	for i in 8:
		await get_tree().process_frame
	_foto("seis_lente")
	get_tree().quit()


func _teste_atualizar_tela() -> void:
	abrir_atualizar()
	var espera := 0
	while _atu_botoes and _atu_botoes.get_child_count() == 0 and espera < 600:
		await get_tree().process_frame
		espera += 1
	print("CHECAGEM procurou: ", _atu_texto.text.replace("\n", " | ") if _atu_texto else "?")
	_foto("atualizar_achou")
	var tem := false
	for b in _atu_botoes.get_children():
		if b is Button and (b as Button).text == "Atualizar agora":
			tem = true
	if tem:
		await _atualizar_agora()
		print("CHECAGEM depois: ", _atu_texto.text.replace("\n", " | ") if _atu_texto else "?")
	get_tree().quit()


## Teste de independência (COW_ESTUDIO_TESTE=independencia): um projeto vazio feito só pelo que os
## botões do Studio fazem, até exportar. Peça, modelo com propriedades e aparência, regras (câmera e
## andar), mundo com o personagem, uma tela com barra, um som, um efeito; joga com a tecla D de verdade,
## salva, reabre do disco e exporta. Tudo na pasta de usuário (apagada a cada rodada).
func _teste_independencia() -> void:
	var pasta := criar_projeto("Teste de independência")
	print("CHECAGEM projeto novo: ", pasta, " mundos ", projeto.mundos.keys())
	# 1. a peça (Peças: Novo, formas, nome, Salvar)
	ir_para("Peças")
	for i in 4:
		await get_tree().process_frame
	pecas._novo(0.1)
	var m: Modelo = pecas.vista.modelo
	m.forma("cilindro", Vector3i(0, 0, 0), Vector3i(5, 11, 5), Modelo.valor(2, 25))
	m.forma("bola", Vector3i(0, 11, 0), Vector3i(5, 5, 5), Modelo.valor(3, 10))
	pecas.vista._suja = true
	pecas._atualizar()
	pecas._nome.text = "andarilho"
	pecas._salvar()
	projeto.atualizar_pecas()
	print("CHECAGEM peça salva: ", projeto.pecas.get("andarilho", "NÃO"))
	_foto("indep_1_peca")
	# 2. o modelo (Lógica: + Modelo, nome, aparência, + Propriedade)
	ir_para("Lógica")
	for i in 3:
		await get_tree().process_frame
	logica._novo_modelo()
	var mid: String = logica._escolha_esq["id"]
	var mod: Dictionary = projeto.modelos[mid]
	mod["nome"] = "Andarilho"
	mod["aparencia"] = "andarilho"
	mod["propriedades"].append({"nome": "vida", "tipo": "num", "inicial": 100.0})
	mod["propriedades"].append({"nome": "velocidade", "tipo": "num", "inicial": 4.0})
	# 3. as regras (+ Regra; Espaço › caixinha; puxar os fios)
	logica._nova_regra()
	var g1: CowGrafo = logica.grafo
	var nascer: String = g1.nos.keys()[0]
	logica.por_caixinha_do_manual("jog.camera")
	var cam: String = g1.nos.keys()[-1]
	g1.ligar(nascer, "então", cam, ">")
	logica._nova_regra()
	var g2: CowGrafo = logica.grafo
	g2.nos.erase(g2.nos.keys()[0])
	for op: String in ["ev.quadro", "jog.direcao", "esp.mover"]:
		logica.por_caixinha_do_manual(op)
	var ks: Array = g2.nos.keys()
	g2.ligar(ks[0], "então", ks[2], ">")
	g2.ligar(ks[1], "direção", ks[2], "direção")
	g2.nos[ks[2]]["v"]["distância"] = 0.08
	g2.indexar()
	logica.abrir_grafo("regra", g2.id)
	for i in 4:
		await get_tree().process_frame
	print("CHECAGEM regras: ", projeto.regras.keys())
	_foto("indep_2_regra")
	# 4. o mundo (Mundo: Pôr uma coisa no meio do chão)
	ir_para("Mundo")
	for i in 4:
		await get_tree().process_frame
	mundo.modelo_carimbo = mid
	mundo.ferramenta = CowEspacoMundo.F.CARIMBAR
	mundo.vista.alvo = Vector3.ZERO
	for i in 3:
		await get_tree().process_frame
	mundo._comecar(mundo.vista.posicao_na_tela(Vector3.ZERO))
	print("CHECAGEM no mundo: ", (projeto.mundos["inicio"]["entidades"] as Array).size(), " coisa(s)")
	# 5. uma tela com a vida (Telas: + Tela nova, Barra, O que ele mostra)
	ir_para("Telas")
	for i in 3:
		await get_tree().process_frame
	var tid := CowProjeto.id_de("Tela", projeto.telas)
	projeto.telas[tid] = CowTela.nova(tid, "HUD")
	telas.tela_id = tid
	telas._novo_elemento("barra")
	var bar: Dictionary = projeto.telas[tid]["elementos"][0]
	bar["liga"] = {"quem": "jogador", "nome": "", "propriedade": "vida", "maximo": "100"}
	# 6. um som e um efeito (Som: + Som novo; Efeitos: + Efeito novo)
	ir_para("Som")
	for i in 2:
		await get_tree().process_frame
	som.novo_som("Moeda")
	ir_para("Efeitos")
	for i in 2:
		await get_tree().process_frame
	efeitos.novo_efeito("Faíscas")
	print("CHECAGEM som e efeito: ", projeto.sons.keys(), " ", projeto.efeitos.keys())
	# 7. testar (▶ Testar; a tecla D de verdade)
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	var quem: CowEntidade = s.todas(mid)[0] if not s.todas(mid).is_empty() else null
	var antes: Vector3 = quem.props["posicao"] if quem else Vector3.ZERO
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_D
	tecla.physical_keycode = KEY_D
	tecla.pressed = true
	Input.parse_input_event(tecla)
	for i in 30:
		await get_tree().process_frame
	tecla.pressed = false
	Input.parse_input_event(tecla.duplicate())
	var depois: Vector3 = quem.props["posicao"] if quem else Vector3.ZERO
	print("CHECAGEM andou com D: ", antes.distance_to(depois), " avisos: ", s.avisos)
	_foto("indep_3_jogando")
	parar_jogo()
	# 8. salvar, reabrir do disco
	salvar()
	var p2 := CowProjeto.abrir(pasta)
	print("CHECAGEM reaberto: modelo %s, regras %d, tela %s, som %d, efeito %d" % [p2.modelos.has(mid), p2.regras.size(), p2.telas.has(tid), p2.sons.size(), p2.efeitos.size()])
	# 9. exportar
	exportar()
	var destino := pasta_base().path_join("exportados").path_join(CowProjeto.id_de(projeto.nome, {}))
	print("CHECAGEM exportado: ", destino, " jogo ", FileAccess.file_exists(destino.path_join("jogo/projeto.cow.json")), " sh ", FileAccess.file_exists(destino.path_join("jogar.sh")), " bat ", FileAccess.file_exists(destino.path_join("jogar.bat")))
	print("CHECAGEM jogar.sh: ", FileAccess.get_file_as_string(destino.path_join("jogar.sh")).strip_edges())
	get_tree().quit()


## As demonstrações (COW_ESTUDIO_TESTE=demos): abre cada uma (na pasta de usuário, apagada a cada
## rodada), joga e tira uma foto: o golpe nos bonecos, a Ana falando, o explorador na plataforma.
func _teste_demos_tela() -> void:
	for id: String in ["combate", "conversa", "caverna"]:
		abrir_demonstracao(id)
		for i in 4:
			await get_tree().process_frame
		testar()
		for i in 8:
			await get_tree().process_frame
		var s: CowSim = jogar.sim
		var heroi: CowEntidade = s.todas("heroi")[0]
		jogar.vista.hora = 15.0
		match id:
			"combate":
				var alvo: CowEntidade = s.todas("boneco")[0]
				var ap: Vector3 = alvo.props["posicao"]
				var hp: Vector3 = heroi.props["posicao"]
				s.mudar(heroi, "giro", rad_to_deg(atan2(ap.x - hp.x, ap.z - hp.z)))
				s.mudar(heroi, "posicao", ap - Vector3(ap.x - hp.x, 0, ap.z - hp.z).normalized() * 1.2)
				for i in 3:
					s.tecla("F")
					for k in 14:
						await get_tree().process_frame
				print("CHECAGEM vida do boneco: ", alvo.props.get("vida"))
			"conversa":
				s.interagir(heroi, s.todas("ana")[0])
				for i in 12:
					await get_tree().process_frame
				print("CHECAGEM conversa: ", s.conversa.get("id", ""))
			"caverna":
				var ex: CowEntidade = s.todas("explorador")[0]
				s.mudar(ex, "posicao", heroi.props["posicao"] + Vector3(4, 3, -2.5))
				for i in 10:
					await get_tree().process_frame
		_foto("demo_" + id)
		parar_jogo()
		for i in 3:
			await get_tree().process_frame
	get_tree().quit()


## O Manual (COW_ESTUDIO_TESTE=manual): o começo, uma página por objetivo, a ficha de uma caixinha, a
## busca, e o F1 no espaço Efeitos. Só olha; não salva nada.
func _teste_manual_tela() -> void:
	ir_para("Mundo")
	abrir_manual("inicio")
	for i in 6:
		await get_tree().process_frame
	_foto("manual_inicio")
	_manual.abrir("dialogos")
	for i in 4:
		await get_tree().process_frame
	_foto("manual_pagina")
	_manual.abrir("caixinha:esp.caminhar")
	for i in 4:
		await get_tree().process_frame
	_foto("manual_caixinha")
	_manual._busca.text = "quero pular"
	_manual._mostrar_busca("quero pular")
	for i in 4:
		await get_tree().process_frame
	_foto("manual_busca")
	_manual.fechar()
	await get_tree().process_frame
	ir_para("Efeitos")
	var ev := InputEventKey.new()
	ev.keycode = KEY_F1
	ev.pressed = true
	_unhandled_key_input(ev)
	for i in 6:
		await get_tree().process_frame
	print("CHECAGEM F1 em Efeitos abriu: ", _manual.pagina_atual() if _manual else "nada")
	_foto("manual_f1")
	get_tree().quit()


## Desfazer geral (COW_ESTUDIO_TESTE=desfazer): muda algo em cada espaço sem desfazer próprio, desfaz,
## refaz e confere que o espaço se monta de novo sem erro. Só na memória.
func _teste_desfazer_tela() -> void:
	var casos := [["Materiais", "", func() -> void: projeto.cores[40] = {"nome": "Teste", "cor": Color(1, 0, 1)}, func() -> bool: return not projeto.cores.has(40)],
		["Efeitos", "", func() -> void: projeto.efeitos["ef_teste"] = CowEfeito.novo("ef_teste", "Efeito de teste", "Fogo"), func() -> bool: return not projeto.efeitos.has("ef_teste")],
		["Som", "", func() -> void: projeto.sons["som_teste"] = CowSom.novo("som_teste", "Som de teste"), func() -> bool: return not projeto.sons.has("som_teste")],
		["IA", "", func() -> void: projeto.mentes["mente_teste"] = CowMente.nova("mente_teste", "Mente de teste"), func() -> bool: return not projeto.mentes.has("mente_teste")],
		["Telas", "cenas", func() -> void: projeto.cenas["cena_teste"] = CowCena.nova("cena_teste", "Cena de teste"), func() -> bool: return not projeto.cenas.has("cena_teste")],
		["Telas", "missoes", func() -> void: projeto.missoes["missao_teste"] = CowMissao.nova("missao_teste", "Missão de teste"), func() -> bool: return not projeto.missoes.has("missao_teste")],
		["Telas", "conversas", func() -> void: projeto.conversas["conv_teste"] = CowConversa.nova("conv_teste", "Conversa de teste"), func() -> bool: return not projeto.conversas.has("conv_teste")]]
	for c: Array in casos:
		ir_para(c[0])
		if c[1] != "":
			telas.modo = c[1]
			_desf.comecar(c[1])
		for i in 3:
			await get_tree().process_frame
		(c[2] as Callable).call()
		_desf.mudou(_chave_desfazer())
		desfazer_geral()
		for i in 3:
			await get_tree().process_frame
		var voltou: bool = (c[3] as Callable).call()
		refazer_geral()
		for i in 3:
			await get_tree().process_frame
		var refez: bool = not (c[3] as Callable).call()
		print("CHECAGEM desfazer %s %s: voltou %s, refez %s" % [c[0], c[1], voltou, refez])
	# Telas (modo telas) e Animação têm o desfazer deles: agora também refazem
	ir_para("Telas")
	telas.modo = "telas"
	telas._montar()
	var tid := CowProjeto.id_de("Tela", projeto.telas)
	projeto.telas[tid] = CowTela.nova(tid, "Tela do teste")
	telas.tela_id = tid
	telas._novo_elemento("texto")
	for i in 2:
		await get_tree().process_frame
	var tecla := func(k: Key, shift := false) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = k
		e.ctrl_pressed = true
		e.shift_pressed = shift
		e.pressed = true
		return e
	telas._unhandled_key_input(tecla.call(KEY_Z))
	var sem := (projeto.telas[tid]["elementos"] as Array).size()
	telas._unhandled_key_input(tecla.call(KEY_Y))
	var com := (projeto.telas[tid]["elementos"] as Array).size()
	print("CHECAGEM telas desfaz e refaz: %d -> %d" % [sem, com])
	ir_para("Animação")
	for i in 3:
		await get_tree().process_frame
	animacao._guardar()
	var nid := "anim_teste"
	projeto.animacoes[nid] = CowAnimacao.nova(nid, "Animação de teste")
	animacao.anim_id = nid
	animacao._guardar()
	projeto.animacoes[nid]["nome"] = "Mudada"
	animacao.desfazer()
	var voltou: String = str(projeto.animacoes[nid].get("nome", ""))
	animacao.refazer()
	print("CHECAGEM animação desfaz e refaz: %s -> %s" % [voltou, str(projeto.animacoes[nid].get("nome", ""))])
	telas.modo = "telas"
	get_tree().quit()


## Andar em cima e dentro (COW_ESTUDIO_TESTE=volumes; COW_LUZ_ALTA=1 com Forward+): uma ponte com
## rampas, uma caverna oca, uma ilha no alto e uma plataforma com escada, todas com "forma sólida". O
## herói anda em cima da ponte e entra na caverna (teto cortado em volta dele). Peças de teste na pasta
## da cópia do exemplo (a de usuário, apagada a cada rodada); nada vai para projetos/exemplo.
func _teste_volumes() -> void:
	ir_para("Mundo")
	for i in 4:
		await get_tree().process_frame
	if OS.get_environment("COW_LUZ_ALTA") != "":
		mundo.vista.config["qualidade"] = "alta"
	CowConstrucao.preparar(projeto)
	CowDemos.pecas_volumes(projeto)
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	var ents: Array = w["entidades"]
	var heroi_ent: Dictionary = {}
	for e: Dictionary in ents:
		if str(e.get("modelo", "")) == "heroi":
			heroi_ent = e
	var base: Vector3 = heroi_ent.get("props", {}).get("posicao", Vector3.ZERO)
	base.y = 0.0
	# tira (só na memória) o que estiver onde as peças de teste vão ficar
	for e2: Dictionary in ents.duplicate():
		var pe: Variant = e2.get("props", {}).get("posicao")
		if pe is Vector3 and e2 != heroi_ent:
			for onde_t: Vector3 in [base + Vector3(-6, 0, 7), base + Vector3(6, 0, 0), base + Vector3(-7, 0, -7), base + Vector3(4, 0, -4)]:
				if Vector2(pe.x - onde_t.x, pe.z - onde_t.z).length() < 6.0:
					ents.erase(e2)
					break
	ents.append({"modelo": "ponte", "nome": "", "props": {"posicao": base + Vector3(6, 0, 0), "giro": 0.0}})
	ents.append({"modelo": "caverna", "nome": "", "props": {"posicao": base + Vector3(-6, 0, 7), "giro": 0.0}})
	ents.append({"modelo": "ilha", "nome": "", "props": {"posicao": base + Vector3(-7, 6.0, -7), "giro": 0.0}})
	ents.append({"modelo": "escada", "nome": "", "props": {"posicao": base + Vector3(4, 0, -6), "giro": 0.0, "largura": 1.2, "comprimento": 4.0, "altura": 3.0}})
	ents.append({"modelo": "piso", "nome": "", "props": {"posicao": base + Vector3(4, 3, -2.5), "giro": 0.0, "largura": 3.0, "fundo": 3.0}})
	mundo.vista.esquecer_modelos()
	mundo._sincronizar()
	mundo.vista.alvo = base
	mundo.vista.zoom = 26.0
	mundo.vista.zoom_alvo = 26.0
	mundo.vista.hora = 15.0
	for i in 14:
		await get_tree().process_frame
	# carimbar com o mouse em cima da ponte: a coisa fica lá em cima
	var meio_ponte := mundo.vista.posicao_na_tela(base + Vector3(6, 2.5, 0))
	var toque: Variant = mundo.vista.pisavel_em(meio_ponte, ents)
	print("CHECAGEM toque na ponte: ", toque)
	_foto("volumes_editor")
	# a caverna cortada a 2 m (como "ver um andar por vez"): o chão de dentro fica escuro
	mundo.vista.cortar_pecas = 2.0
	mundo.vista.alvo = base + Vector3(-6, 0, 7)
	mundo.vista.zoom = 11.0
	mundo.vista.zoom_alvo = 11.0
	mundo.vista.hora = 12.0
	for i in 12:
		await get_tree().process_frame
	_foto("volumes_caverna_por_dentro")
	mundo.vista.cortar_pecas = INF
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	var heroi: CowEntidade = s.todas("heroi")[0]
	print("CHECAGEM volumes no jogo: ", s._volumes.size())
	jogar.vista.hora = 15.0
	# andando em cima da ponte
	s.mudar(heroi, "posicao", base + Vector3(0.0, 0, 0.2))
	for i in 60:
		s.mudar(heroi, "posicao", s.mover_sem_atravessar(heroi, heroi.props["posicao"], heroi.props["posicao"] + Vector3(0.1, 0, 0)))
	print("CHECAGEM herói na ponte: ", heroi.props["posicao"] - base)
	for i in 12:
		await get_tree().process_frame
	_foto("volumes_ponte")
	# dentro da caverna: o teto some em volta dele
	s.mudar(heroi, "posicao", base + Vector3(-6, 0.25, 7))
	for i in 12:
		await get_tree().process_frame
	print("CHECAGEM teto na caverna: ", s.teto(base.x - 6, base.z + 7, 0.25), " corte: ", jogar.vista.corte_agora())
	_foto("volumes_caverna")
	# em cima da plataforma
	s.mudar(heroi, "posicao", base + Vector3(4, 3, -2.5))
	for i in 10:
		await get_tree().process_frame
	_foto("volumes_plataforma")
	get_tree().quit()


## Formas para cavernas e ilhas (COW_ESTUDIO_TESTE=ilha): uma ilha flutuante com grama em cima e um
## túnel de pedra. Não salva nada.
func _teste_ilha() -> void:
	ir_para("Peças")
	for i in 6:
		await get_tree().process_frame
	pecas._novo(0.1)
	var m: Modelo = pecas.vista.modelo
	m.forma("ilha", Vector3i(0, 0, 0), Vector3i(36, 26, 36), Modelo.valor(9, 2))  # pedra, cinza
	# a grama por cima: a casa mais alta de cada coluna
	var topo := {}
	for c: Vector3i in m.cubos:
		var k := Vector2i(c.x, c.z)
		if not topo.has(k) or c.y > topo[k]:
			topo[k] = c.y
	for k2: Vector2i in topo:
		m.cubos[Vector3i(k2.x, topo[k2], k2.y)] = Modelo.valor(10, 22)  # folha, verde
	m.forma("tunel", Vector3i(30, 0, 0), Vector3i(16, 14, 18), Modelo.valor(9, 3))
	pecas.vista._suja = true
	pecas._atualizar()
	pecas.vista.enquadrar()
	for i in 10:
		await get_tree().process_frame
	_foto("ilha_e_tunel")
	get_tree().quit()


## Favoritos, usados há pouco e busca na lista de carimbar (COW_ESTUDIO_TESTE=favoritos). Não salva nada.
func _teste_favoritos() -> void:
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	var ids: Array = projeto.modelos.keys().filter(func(k: String) -> bool: return k != CowProjeto.MUNDO)
	projeto.favoritos = [ids[-1]]
	mundo._recentes_carimbar = [ids[0]]
	mundo.escolher_ferramenta(mundo.F.CARIMBAR)
	for i in 8:
		await get_tree().process_frame
	_foto("favoritos")
	mundo._busca_carimbar = "pin"
	mundo._mostrar_dir()
	for i in 8:
		await get_tree().process_frame
	_foto("favoritos_busca")
	get_tree().quit()


## Líquidos (COW_ESTUDIO_TESTE=liquidos): um mundo novo com água comum, um rio, um pântano e lava,
## e o painel de líquidos. Só na memória.
func _teste_liquidos() -> void:
	for l: Dictionary in CowLiquido.exemplos():
		projeto.liquidos[l["id"]] = l
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	mundo._novo_mundo()
	var w: Dictionary = projeto.mundos[mundo.mundo_id]
	w["terreno"] = CowTerreno.novo(48, 1.0).para_json()
	mundo.abrir_mundo(mundo.mundo_id)
	var t := mundo._terreno
	t.pintar(Vector3(-12, 0, -8), 6.0, CowTerreno.AGUA)
	for x in range(-20, 21):
		t.pintar(Vector3(x, 0, 6 + sin(x * 0.3) * 2.0), 2.2, CowTerreno.AGUA, "rio")
	t.pintar(Vector3(12, 0, -10), 5.0, CowTerreno.AGUA, "pantano")
	t.pintar(Vector3(0, 0, -14), 4.0, CowTerreno.AGUA, "lava")
	mundo._malha_suja = true
	mundo.tipo_chao = CowTerreno.AGUA
	mundo.liquido_id = "lava"
	mundo.escolher_ferramenta(mundo.F.PINTAR)
	mundo.vista.zoom = 40.0
	mundo.vista.zoom_alvo = 40.0
	mundo.vista.hora = 20.0
	for i in 40:
		await get_tree().process_frame
	_foto("liquidos")
	if OS.get_environment("COW_SO_NOITE") == "1":
		get_tree().quit()
		return
	if OS.get_environment("COW_SO_ANEIS") == "1":
		mundo.vista.hora = 12.0
	mundo.vista.zoom = 60.0
	mundo.vista.zoom_alvo = 60.0
	mundo.vista.hora = 12.0
	for i in 20:
		await get_tree().process_frame
	_foto("liquidos_dia")
	# alguém andando no lago faz anéis na água
	var heroi_id := ""
	for k: String in projeto.modelos:
		if str(projeto.modelos[k].get("nome", "")) == "Herói":
			heroi_id = k
	var nadador := {"modelo": heroi_id, "nome": "", "props": {"posicao": Vector3(-14, 0, -8)}}
	(w["entidades"] as Array).append(nadador)
	mundo.vista.alvo = Vector3(-12, 0, -8)
	mundo.vista.zoom = 18.0
	mundo.vista.zoom_alvo = 18.0
	for i in 24:
		nadador["props"]["posicao"] = Vector3(-14 + i * 0.18, 0, -8 + sin(i * 0.3) * 0.5)
		mundo._sincronizar()
		await get_tree().create_timer(0.06).timeout
	print("CHECAGEM nadador na tela: ", mundo.vista.posicao_na_tela(Vector3(-9.9, 0, -7.7)), " anéis: ", mundo.vista._ondulacoes.size())
	_foto("liquidos_aneis")
	get_tree().quit()


## A prévia de construção no jogo (COW_ESTUDIO_TESTE=previa): a casa como fantasma realçado, com o
## círculo verde (pode) e depois vermelho (não pode). Não salva nada.
func _teste_previa_construcao() -> void:
	ir_para("Mundo")
	testar()
	for i in 10:
		await get_tree().process_frame
	var s: CowSim = jogar.sim
	var heroi: CowEntidade = s.todas("heroi")[0]
	var casa := ""
	for k: String in projeto.modelos:
		if str(projeto.modelos[k].get("nome", "")) == "Fogueira":
			casa = k
	s.previa_construcao = {"modelo": casa, "ponto": heroi.props["posicao"] + Vector3(3, 0, 0), "giro": 0.0, "pode": true}
	for i in 10:
		await get_tree().process_frame
	_foto("previa_pode")
	s.previa_construcao = {"modelo": casa, "ponto": heroi.props["posicao"] + Vector3(3, 0, 0), "giro": 0.0, "pode": false}
	for i in 6:
		await get_tree().process_frame
	_foto("previa_nao_pode")
	get_tree().quit()


## Alinhar e distribuir (COW_ESTUDIO_TESTE=alinhar): três botões soltos, com âncoras diferentes,
## alinhados por cima e com o mesmo espaço entre eles. Só na memória.
func _teste_alinhar() -> void:
	var t := CowTela.nova("alinhar_teste", "Alinhar de teste")
	var a := _el_teste("botao", "topo_esq", [200, 300], [200, 60])
	a["texto"] = "Um"
	var b := _el_teste("botao", "meio", [-100, 80], [160, 60])
	b["texto"] = "Dois"
	var c := _el_teste("botao", "baixo_dir", [300, 250], [240, 60])
	c["texto"] = "Três"
	t["elementos"] = [a, b, c]
	projeto.telas["alinhar_teste"] = t
	ir_para("Telas")
	telas.modo = "telas"
	telas.tela_id = "alinhar_teste"
	telas._previa.telas_previa = ["alinhar_teste"]
	telas.escolhido = -1
	telas._marcados = [0, 1, 2]
	telas._montar()
	for i in 6:
		await get_tree().process_frame
	telas._arrumar([0, 1, 2], "topo")
	telas._arrumar([0, 1, 2], "dist_x")
	var base := telas._base()
	var ps: Array = []
	for el: Dictionary in t["elementos"]:
		ps.append(CowTela.posicao(el, base))
	print("CHECAGEM alinhar: ", ps)
	for i in 12:
		await get_tree().process_frame
	_foto("alinhar")
	get_tree().quit()


## Fotos de recortes e efeitos nas telas (COW_ESTUDIO_TESTE=recortes): uma lista mais comprida que a
## janela (cortada na borda) e um fogo dentro de um retrato. Tudo só na memória; não salva nada.
func _teste_recortes() -> void:
	projeto.efeitos["fogo_tela_teste"] = CowEfeito.novo("fogo_tela_teste", "Fogo de teste", "Fogo")
	var t := CowTela.nova("rec_teste", "Recortes de teste")
	var jan := _el_teste("painel", "meio", [-250, 0], [420, 300])
	jan["id"] = "janela"
	jan["fundo"] = "#1b2430"
	jan["borda"] = "#e0a040"
	var lista := _el_teste("texto", "meio", [-250, 60], [400, 700])
	lista["id"] = "lista"
	var linhas: Array = []
	for i in 22:
		linhas.append("Item %d — espada, maçã, corda" % (i + 1))
	lista["texto"] = "\n".join(linhas)
	lista["dentro"] = "janela"
	var ret := _el_teste("painel", "meio", [300, 0], [260, 300])
	ret["id"] = "retrato"
	ret["fundo"] = "#120c08"
	ret["borda"] = "#e0a040"
	var fogo := _el_teste("efeito", "meio", [300, 20], [260, 260])
	fogo["id"] = "fogo"
	fogo["efeito"] = "Fogo de teste"
	fogo["px_por_metro"] = 140.0
	fogo["dentro"] = "retrato"
	t["elementos"] = [jan, lista, ret, fogo]
	projeto.telas["rec_teste"] = t
	ir_para("Telas")
	telas.modo = "telas"
	telas.tela_id = "rec_teste"
	telas._previa.telas_previa = ["rec_teste"]
	telas.escolhido = 1
	telas._montar()
	for i in 40:
		await get_tree().process_frame
	_foto("recortes_editor")
	get_tree().quit()


## Fotos das vistas do editor de mundo (COW_ESTUDIO_TESTE=vista): de cima e mais de lado, com o que bloqueia.
func _teste_vista() -> void:
	ir_para("Mundo")
	for i in 6:
		await get_tree().process_frame
	mundo.ver_bloqueios = true
	mundo.vista.inclinacao = 89.0
	mundo.vista.zoom = 40.0
	mundo.vista.zoom_alvo = 40.0
	for i in 15:
		await get_tree().process_frame
	_foto("vista_de_cima")
	mundo.vista.inclinacao = 20.0
	for i in 15:
		await get_tree().process_frame
	_foto("vista_de_lado")
	mundo.ver_bloqueios = false
	mundo.vista.inclinacao = 35.0
	mundo.vista.perspectiva = true
	mundo.vista.zoom = 30.0
	mundo.vista.zoom_alvo = 30.0
	for i in 15:
		await get_tree().process_frame
	_foto("vista_perspectiva")
	var meio: Variant = mundo.vista.chao_em(mundo.vista.size * 0.5)
	print("CHECAGEM perspectiva: o meio da tela toca o chão em %s (alvo %s)" % [str(meio), str(mundo.vista.alvo)])
	get_tree().quit()


func _el_teste(tipo: String, ancora: String, pos: Array, tam: Array) -> Dictionary:
	var e := CowTela.elemento(tipo, tipo)
	e["ancora"] = ancora
	e["pos"] = [float(pos[0]), float(pos[1])]
	e["tam"] = [float(tam[0]), float(tam[1])]
	return e


## Fotos do editor de cubinhos com formas e deformações (COW_ESTUDIO_TESTE=formas): uma árvore feita
## só com formas (tronco curvado e irregular, copa de bolas) e a janela de formas. Não salva nada.
func _teste_formas() -> void:
	ir_para("Peças")
	for i in 6:
		await get_tree().process_frame
	pecas._novo(0.05)
	var m: Modelo = pecas.vista.modelo
	var tronco := Modelo.valor(5, 19)  # madeira, marrom
	m.forma("cilindro", Vector3i(0, 0, 0), Vector3i(6, 22, 6), tronco)
	m.curvar(5.0)
	m.irregular(0.3, 4)
	for par: Array in [[Vector3i(5, 18, 0), 16], [Vector3i(-2, 22, 3), 13], [Vector3i(1, 25, -3), 12]]:
		m.forma("bola", par[0], Vector3i(par[1], par[1] - 2, par[1]), Modelo.valor(11, 22))  # folha, verde
	m.irregular(0.4, 9, 22)
	pecas.vista._suja = true
	pecas._atualizar()
	pecas.vista.enquadrar()
	for i in 10:
		await get_tree().process_frame
	_foto("formas_arvore")
	pecas._janela_peca = JanelaPeca.new()
	pecas._janela_peca.editor = pecas
	pecas.add_child(pecas._janela_peca)
	pecas._janela_peca.abrir()
	for i in 8:
		await get_tree().process_frame
	_foto("formas_janela")
	get_tree().quit()


## Fotos do painel de teste no jogo (COW_ESTUDIO_TESTE=painel): desempenho com teste de estresse,
## inspecionar (escolhida clicando no mundo), eventos. Nada é salvo.
func _teste_painel() -> void:
	testar()
	for i in 10:
		await get_tree().process_frame
	var pn := jogar.painel
	pn.visible = true
	for i in pn._o_mod.item_count:
		if pn._o_mod.get_item_metadata(i) == "pinheiro":
			pn._o_mod.select(i)
	pn._criar(500, 40.0)
	jogar.sim.acompanhar = true
	for i in 90:
		await get_tree().process_frame
	_foto("painel_desempenho")
	# escolhe a fogueira clicando nela
	var fog: CowEntidade = jogar.sim.todas("fogueira")[0]
	var y := jogar.vista.terreno.altura_em(fog.props["posicao"].x, fog.props["posicao"].z)
	var na_tela := jogar.vista.posicao_na_tela((fog.props["posicao"] as Vector3) + Vector3(0, y + 0.3, 0))
	pn.escolhendo = true
	print("CHECAGEM clique escolhe: ", pn.clicou(na_tela), " -> ", pn.escolhida.modelo if pn.escolhida else null)
	jogar.pausado = true
	for i in 20:
		await get_tree().process_frame
	_foto("painel_inspecionar")
	jogar.pausado = false
	jogar.sim.tecla("E")
	jogar.sim.emitir("teste do painel")
	pn._abas.current_tab = 3
	for i in 30:
		await get_tree().process_frame
	_foto("painel_eventos")
	get_tree().quit()


## Mudar a regra pelas frases (COW_ESTUDIO_TESTE=frases): valor, "+ Depois disso…" e "Apagar este
## passo" na regra "Fome e sede" do exemplo, conferindo o quadro. Não salva.
func _teste_frases() -> void:
	ir_para("Lógica")
	logica.abrir_grafo("regra", "fome_e_sede")
	CowPainelGrafo._frase_aberta = "n2"
	logica._mostrar_dir()
	for i in 6:
		await get_tree().process_frame
	var g := logica.grafo
	logica._valor_mudou("n2", "quanto", 3.0)
	print("CHECAGEM valor pela frase: ", g.nos["n2"]["v"]["quanto"])
	logica.inserir_depois("n2", "então", Vector2(800, 300))
	logica.busca.escolheu.emit("com.registrar")
	var novo := ""
	for k: String in g.nos:
		if g.nos[k]["op"] == "com.registrar" and k != "n13":
			novo = k
	print("CHECAGEM depois disso: n2 -> ", g.alvos("n2", "então"), " ; novo ", novo, " -> ", g.alvos(novo, "então"))
	logica.busca.hide()
	CowPainelGrafo._frase_aberta = novo
	logica._mostrar_dir()
	for i in 8:
		await get_tree().process_frame
	_foto("frases_editor")
	print("CHECAGEM lugar: n2 ", g.nos["n2"]["pos"], " novo ", g.nos[novo]["pos"])
	logica.apagar_passo(novo)
	print("CHECAGEM apagar o passo: n2 -> ", g.alvos("n2", "então"), " ; existe ", g.nos.has(novo))
	get_tree().quit()


var _ajustes: CowJanelaAjustes


## Ajustes da interface: tamanho, texto, explicações, atalhos, voltar os painéis ao padrão.
func abrir_preferencias() -> void:
	if _ajustes == null:
		_ajustes = CowJanelaAjustes.new()
		_ajustes.theme = theme
		_ajustes.mudou_escala.connect(func() -> void:
			_aplicar_escala()
			theme.default_font_size = CowPreferencias.tam(15))
		_ajustes.restaurou.connect(func() -> void:
			for nome: String in ["Lógica", "Mundo", "Materiais", "Efeitos", "Animação", "Som", "IA", "Telas", "Peças"]:
				var e := _no_espaco(nome)
				if e and "area" in e and e.get("area") is CowArea:
					(e.get("area") as CowArea).restaurar()
			avisar("Os painéis voltaram ao jeito que vêm."))
		add_child(_ajustes)
	_ajustes.popup_centered()
