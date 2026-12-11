class_name CowPainelLetras
extends PanelContainer
## "Letras e zoom": quanto as letras crescem e diminuem com a câmera. Tudo muda na hora, na
## vista que está atrás, e vale igual no jogo.

signal mudou
signal recado(texto: String)

var vista: CowVistaMundo
var _agora: Label
var _sliders := {}  ## chave -> [HSlider, Label do valor, formato]
var _caixas := {}  ## chave -> CheckBox
var _mexendo := false
var _qualidade: OptionButton
var _personalizada: VBoxContainer
var _cor_sombra: ColorPickerButton
const QUALIDADES := ["simples", "media", "alta", "personalizada"]


func _ready() -> void:
	add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, CowTema.AMBAR.darkened(0.45), 10, 14))
	custom_minimum_size.x = 330
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := CowTema.titulo("Letras e zoom")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	var fechar := CowTema.botao("✕", "Fechar")
	fechar.pressed.connect(func() -> void: visible = false)
	topo.add_child(fechar)
	v.add_child(CowTema.explica("Longe, as letras ficam miúdas e o mundo parece um desenho. Perto, elas crescem e mostram que tudo é feito de letras."))
	_agora = CowTema.rotulo("", 13, CowTema.AMBAR)
	v.add_child(_agora)
	var hv := HBoxContainer.new()
	v.add_child(hv)
	for par: Array in [["De longe", "longe"], ["No meio", ""], ["De perto", "perto"]]:
		var b := CowTema.botao(par[0], "Leva a câmera até lá, para ver como fica")
		var chave: String = par[1]
		b.pressed.connect(func() -> void:
			if vista == null:
				return
			if chave == "":
				vista.aproximar(sqrt(float(vista.config["perto"]) * float(vista.config["longe"])) / vista.zoom_alvo)
			else:
				vista.zoom_alvo = vista.limitar(float(vista.config[chave]))
				vista.ancora_zoom = null)
		hv.add_child(b)
	_slider(v, "densidade", "Letras por metro", 1.5, 8.0, 0.1, "%.1f", "Quantas letras cabem num metro do mundo. Mais letras = mais detalhe.")
	_slider(v, "menor", "Menor letra", 1.5, 10.0, 0.5, "%.1f px", "Quando a letra fica menor que isto, 4 letras viram 1.")
	_slider(v, "maior", "Maior letra", 10.0, 64.0, 1.0, "%d px", "Quando a letra fica maior que isto, ela se divide em 4.")
	_slider(v, "perto", "Mais perto", 2.0, 30.0, 0.5, "%.1f m", "O máximo que dá para aproximar: a tela mostra esta altura do mundo.")
	_slider(v, "longe", "Mais longe", 20.0, 250.0, 5.0, "%d m", "O máximo que dá para afastar.")
	var dob := CowTema.dobravel("Mais")
	v.add_child(dob[0])
	var mais: VBoxContainer = dob[1]
	_slider(mais, "suave", "Suavidade", 0.0, 1.0, 0.05, "%.2f", "0 = o zoom pula na hora. 1 = desliza bem devagar.")
	_slider(mais, "separacao", "Chão em volta", 0.0, 1.0, 0.05, "%.2f", "Escurece o chão em volta das coisas em pé (árvores, pessoas, pedras): os planos se separam e o que está em cima aparece.")
	_slider(mais, "halo", "Contorno da letra", 0.0, 1.0, 0.05, "%.2f", "Escurece o fundo bem em volta de cada letra, para ela se destacar do fundo.")
	_caixa(mais, "grade_tela", "Letras do mesmo tamanho na tela", "Ligado: o zoom não muda o tamanho das letras, só quanto do mundo cabe em cada uma (a câmera separada da grade). Desligado: as letras crescem e diminuem com o mundo.")
	_slider(mais, "tamanho_tela", "Tamanho na tela", 4.0, 30.0, 0.5, "%.1f px", "A altura de cada letra quando \"Letras do mesmo tamanho na tela\" está ligado")
	_slider(mais, "destaque_jogador", "Destaque do jogador", 0.6, 2.0, 0.05, "%.2f", "No jogo, quem a câmera segue fica mais forte que o resto (e o lado dele na sombra não some)")
	_slider(mais, "transicao", "Passagem entre chãos", 0.0, 2.0, 0.05, "%.2f m", "Quebra a beira entre dois chãos (terra e grama, duas tintas de grama), em metros: a passagem fica natural, não uma linha reta.")
	_caixa(mais, "rodinha", "No jogo, a roda do mouse aproxima", "Desligue se o seu jogo usa a roda para outra coisa. As caixinhas \"Zoom da câmera\" continuam valendo.")
	_caixa(mais, "filtro", "Filtro contra cintilação", "Letras pequenas viram a média delas mesmas, sem piscar nem serrilhar.")
	var hq := HBoxContainer.new()
	mais.add_child(hq)
	var rq := CowTema.rotulo("Qualidade", 13)
	rq.custom_minimum_size.x = 110
	hq.add_child(rq)
	_qualidade = OptionButton.new()
	_qualidade.tooltip_text = "Baixa: leve, a luz é calculada de um jeito rápido. Média: luz de verdade com sombras, num passo de luz menor (3/4 da tela). Alta: também sombras suaves, oclusão nos cantos, reflexos e o passo de luz inteiro. Personalizada: você liga e desliga cada coisa."
	for q: String in QUALIDADES:
		_qualidade.add_item({"simples": "Baixa (luz simples)", "media": "Média", "alta": "Alta", "personalizada": "Personalizada"}[q])
	_qualidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_qualidade.item_selected.connect(func(i: int) -> void:
		if _mexendo or vista == null:
			return
		vista.config["qualidade"] = QUALIDADES[i]
		_personalizada.visible = QUALIDADES[i] == "personalizada"
		mudou.emit())
	hq.add_child(_qualidade)
	var bm := CowTema.botao("Escolher para esta máquina", "Mede a cena aberta em cada qualidade (alguns segundos) e fica com a melhor que segura 60 quadros por segundo")
	bm.pressed.connect(func() -> void: _escolher_qualidade(bm))
	mais.add_child(bm)
	_personalizada = VBoxContainer.new()
	mais.add_child(_personalizada)
	_caixa(_personalizada, "q_sombras", "Sombras do sol e da lua", "As coisas fazem sombra no chão")
	_caixa(_personalizada, "q_suaves", "Sombras suaves", "A beira da sombra fica macia (custa mais)")
	_caixa(_personalizada, "q_sombras_luzes", "Sombras das fogueiras e luzes", "As duas luzes mais perto também fazem sombra")
	_caixa(_personalizada, "q_oclusao", "Oclusão nos cantos", "Os cantos e as frestas ficam mais escuros")
	_caixa(_personalizada, "q_reflexos", "Reflexos de verdade", "Reflexos na água e no que brilha (custa mais)")
	_caixa(_personalizada, "q_brilho", "Brilho em volta das luzes", "O que emite luz espalha um brilho")
	_slider(_personalizada, "q_resolucao", "Resolução da luz", 0.35, 1.0, 0.05, "%.2f", "O passo de luz pode ser feito menor que a tela (mais leve); as letras continuam do tamanho certo")
	var de := CowTema.dobravel("Estilo da cena")
	v.add_child(de[0])
	var ce: VBoxContainer = de[1]
	ce.add_child(CowTema.explica("Um clique muda as letras, a luz e a cor da cena inteira (e, em alguns, o jeito dos materiais prontos; os seus não mudam). Ctrl + Z desfaz."))
	var fe := HFlowContainer.new()
	ce.add_child(fe)
	for est: Array in CowEstilos.ESTILOS:
		var be := CowTema.botao_leve(str(est[0]), str(est[1]))
		be.pressed.connect(func() -> void:
			if vista == null or vista.projeto == null:
				return
			var frase := CowEstilos.aplicar(vista.projeto, str(est[0]))
			vista.config = vista.projeto.letras
			vista.atualizar_materiais()
			atualizar()
			mudou.emit()
			recado.emit(frase))
		fe.add_child(be)
	var dl := CowTema.dobravel("Luz e cor da cena")
	v.add_child(dl[0])
	var lc: VBoxContainer = dl[1]
	lc.add_child(CowTema.explica("Valem no mundo todo. Biomas, climas e a caixinha \"Cor da cena\" mudam por cima disto."))
	_slider(lc, "exposicao", "Exposição", 0.5, 2.0, 0.05, "%.2f", "Mais claro ou mais escuro no geral")
	_slider(lc, "saturacao", "Saturação", 0.0, 2.0, 0.05, "%.2f", "Cores mais vivas ou mais acinzentadas")
	_slider(lc, "contraste", "Contraste", 0.5, 1.6, 0.05, "%.2f", "A diferença entre o claro e o escuro")
	_slider(lc, "vinheta", "Vinheta", 0.0, 3.0, 0.05, "%.2f", "Escurece os cantos da tela (multiplica a do lugar; 0 = sem vinheta)")
	_slider(lc, "cor_hora", "Cor da hora", 0.0, 1.0, 0.05, "%.2f", "Quente no nascer e no pôr do sol, fria de noite (0 = sempre neutra)")
	_slider(lc, "preenchimento", "Luz de preenchimento", 0.0, 1.0, 0.05, "%.2f", "Uma luz fraca e azulada do lado oposto ao sol: o lado na sombra não some (personagens continuam legíveis)")
	_slider(lc, "sombra_forca", "Sombras coloridas", 0.0, 1.0, 0.05, "%.2f", "O escuro puxa para a cor das sombras (como nos filmes)")
	var hs := HBoxContainer.new()
	lc.add_child(hs)
	var rs := CowTema.rotulo("Cor das sombras", 13)
	rs.custom_minimum_size.x = 110
	hs.add_child(rs)
	_cor_sombra = ColorPickerButton.new()
	_cor_sombra.edit_alpha = false
	_cor_sombra.custom_minimum_size = Vector2(60, 26)
	_cor_sombra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cor_sombra.color_changed.connect(func(c: Color) -> void:
		if _mexendo or vista == null:
			return
		vista.config["sombra_cor"] = "#" + c.to_html(false)
		mudou.emit())
	hs.add_child(_cor_sombra)
	var pad := CowTema.botao("Voltar ao padrão", "Põe todos os valores como vieram")
	pad.pressed.connect(func() -> void:
		if vista:
			vista.config.merge(CowProjeto.LETRAS_PADRAO, true)
			atualizar()
			mudou.emit())
	v.add_child(pad)


## Mede a cena em Alta, Média e Baixa e fica com a melhor que segura 60 quadros por segundo.
func _escolher_qualidade(b: Button) -> void:
	if vista == null:
		return
	b.disabled = true
	var antes := str(vista.config.get("qualidade", "alta"))
	var achou := ""
	var medidas := []
	for q: String in ["alta", "media", "simples"]:
		vista.config["qualidade"] = q
		for i in 8:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 30000.0
		medidas.append("%s %.1f ms" % [{"alta": "Alta", "media": "Média", "simples": "Baixa"}[q], ms])
		if ms <= 17.5:
			achou = q
			break
	if achou == "":
		achou = "simples"
	vista.config["qualidade"] = achou
	b.disabled = false
	atualizar()
	if achou != antes:
		mudou.emit()
	recado.emit("Qualidade escolhida: %s (%s)." % [{"alta": "Alta", "media": "Média", "simples": "Baixa"}[achou], ", ".join(medidas)])


func _slider(pai: Control, chave: String, nome: String, de: float, ate: float, passo: float, formato: String, dica: String) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	pai.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 110
	r.tooltip_text = dica
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = dica
	h.add_child(s)
	var val := CowTema.rotulo("", 13, CowTema.APAGADO)
	val.custom_minimum_size.x = 56
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(val)
	_sliders[chave] = [s, val, formato]
	s.value_changed.connect(func(x: float) -> void:
		val.text = formato % x
		if _mexendo or vista == null:
			return
		vista.config[chave] = x
		_acertar(chave)
		mudou.emit())


func _caixa(pai: Control, chave: String, nome: String, dica: String) -> void:
	var c := CheckBox.new()
	c.text = nome
	c.tooltip_text = dica
	pai.add_child(c)
	_caixas[chave] = c
	c.toggled.connect(func(on: bool) -> void:
		if _mexendo or vista == null:
			return
		vista.config[chave] = on
		mudou.emit())


## Mantém os valores coerentes: a maior letra pelo menos 2,5 vezes a menor; perto antes de longe.
func _acertar(mexido: String) -> void:
	var c := vista.config
	if float(c["maior"]) < float(c["menor"]) * 2.5:
		if mexido == "menor":
			c["maior"] = ceilf(float(c["menor"]) * 2.5)
		else:
			c["menor"] = float(c["maior"]) / 2.5
	if float(c["longe"]) < float(c["perto"]) * 2.0:
		if mexido == "perto":
			c["longe"] = float(c["perto"]) * 2.0
		else:
			c["perto"] = float(c["longe"]) / 2.0
	atualizar()


## Lê os valores do projeto para os controles.
func atualizar() -> void:
	if vista == null:
		return
	_mexendo = true
	for k: String in _sliders:
		var s: HSlider = _sliders[k][0]
		s.value = float(vista.config.get(k, CowProjeto.LETRAS_PADRAO[k]))
		_sliders[k][1].text = _sliders[k][2] % s.value
	for k: String in _caixas:
		_caixas[k].button_pressed = bool(vista.config.get(k, CowProjeto.LETRAS_PADRAO.get(k, true)))
	_qualidade.select(maxi(QUALIDADES.find(str(vista.config.get("qualidade", "alta"))), 0))
	_personalizada.visible = str(vista.config.get("qualidade", "alta")) == "personalizada"
	_cor_sombra.color = Color.from_string(str(vista.config.get("sombra_cor", "#5266b3")), Color(0.32, 0.4, 0.7))
	_mexendo = false


func _process(_d: float) -> void:
	if visible and vista:
		_agora.text = "Agora: letras de %.1f px · a tela mostra %.0f m" % [vista.celula_px, vista.zoom]
