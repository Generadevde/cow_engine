class_name CowArea
extends VBoxContainer
## As regiões de um estúdio, iguais em todos: o explorador (esquerda), a área de trabalho (meio, o maior
## espaço possível), o inspetor (direita) e, embaixo de tudo, o painel de ferramentas de apoio (como o
## laboratório). Dá para esconder, mostrar e arrastar a borda de cada uma; o tamanho e o que fica aberto
## são lembrados por estúdio (CowPreferencias). O painel de baixo começa recolhido: só a barrinha.

signal mudou  ## abriu, fechou ou mudou de tamanho (o cabeçalho acende os botões)

const MIN_TRABALHO := 360.0
const ALTURA_BARRA := 38.0

var espaco := ""
var padroes := {"esq": 250.0, "dir": 340.0, "baixo": 250.0, "esq_on": true, "dir_on": true, "baixo_on": false}
var esq: PanelContainer
var dir: PanelContainer
var trabalho: Control  ## o que o estúdio pôs no meio
var baixo: PanelContainer
var baixo_conteudo: Control
var baixo_info: Label  ## um resumo ao lado do nome (ex.: "parado · 2 problemas")
var baixo_extra: HBoxContainer  ## botões do estúdio na barrinha
var titulo_inspetor: Label
var esq_antigo: Control  ## o que o estúdio tinha à esquerda antes do explorador (guardado, escondido)
var _caixa_esq: Control  ## o que está à esquerda agora (o explorador, normalmente)
var _caixa_dir: Control
var _b_baixo: Button
var _b_seta: Button
var _b_max: Button
var _div_esq: CowDivisor
var _div_dir: CowDivisor
var _div_baixo: CowDivisor
var _linha: HBoxContainer
var _max := false
var _w_esq := 250.0
var _w_dir := 320.0
var _h_baixo := 250.0
var _aplicando := false


## Põe as regiões no lugar das partes que o estúdio montou (elas saem de "dono" e entram aqui).
static func montar(dono: Control, nome_espaco: String, esquerda: Control, meio: Control, direita: Control, embaixo: Control = null, nome_baixo := "", p := {}) -> CowArea:
	var a := CowArea.new()
	a.espaco = nome_espaco
	a.padroes.merge(p, true)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for c: Control in [esquerda, meio, direita, embaixo]:
		if c and c.get_parent():
			c.get_parent().remove_child(c)
	a._montar(esquerda, meio, direita, embaixo, nome_baixo)
	dono.add_child(a)
	if not (dono is Container):
		a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return a


func _montar(esquerda: Control, meio: Control, direita: Control, embaixo: Control, nome_baixo: String) -> void:
	add_theme_constant_override("separation", 0)
	_w_esq = float(CowPreferencias.painel(espaco, "esq", float(padroes["esq"])))
	_w_dir = float(CowPreferencias.painel(espaco, "dir", float(padroes["dir"])))
	_h_baixo = float(CowPreferencias.painel(espaco, "baixo", float(padroes["baixo"])))
	_linha = HBoxContainer.new()
	_linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_linha.add_theme_constant_override("separation", 0)
	add_child(_linha)
	if esquerda:
		esq = _moldura()
		_caixa_esq = esquerda
		_por_conteudo(esq, esquerda)
		_linha.add_child(esq)
		_div_esq = CowDivisor.novo(true)
		_div_esq.arrastou.connect(func(d: float) -> void:
			_w_esq = clampf(_w_esq + d, 170.0, 560.0)
			_medidas())
		_div_esq.soltou.connect(func() -> void: CowPreferencias.mudar_painel(espaco, "esq", _w_esq))
		_linha.add_child(_div_esq)
	trabalho = meio
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var livre := CowLivre.new()
	livre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	livre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	livre.add_child(meio)
	_linha.add_child(livre)
	if direita:
		_div_dir = CowDivisor.novo(true)
		_div_dir.arrastou.connect(func(d: float) -> void:
			_w_dir = clampf(_w_dir - d, 210.0, 620.0)
			_medidas())
		_div_dir.soltou.connect(func() -> void: CowPreferencias.mudar_painel(espaco, "dir", _w_dir))
		_linha.add_child(_div_dir)
		dir = _moldura()
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		dir.add_child(v)
		# o cabeçalho do inspetor: o nome e o botão que esconde
		var cab := HBoxContainer.new()
		v.add_child(cab)
		var ic := TextureRect.new()
		ic.texture = CowTema.icone("painel_dir")
		ic.modulate = CowTema.APAGADO
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(18, 18)
		cab.add_child(ic)
		titulo_inspetor = CowTema.rotulo(str(padroes.get("titulo_dir", "Inspetor")), 14)
		titulo_inspetor.add_theme_font_override("font", CowTema.fonte_forte())
		titulo_inspetor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cab.add_child(titulo_inspetor)
		var bf := CowTema.botao_icone("fechar", "Esconder o inspetor (%s). O botão no alto, à direita, mostra de novo." % CowPreferencias.atalho("inspetor"))
		bf.custom_minimum_size = Vector2(26, 26)
		bf.pressed.connect(func() -> void: abrir("dir", false))
		cab.add_child(bf)
		_caixa_dir = direita
		direita.size_flags_vertical = Control.SIZE_EXPAND_FILL
		direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if direita is ScrollContainer or direita is PanelContainer:
			direita.custom_minimum_size.x = 0
		if direita is ScrollContainer:
			# se algo lá dentro não couber, rola de lado em vez de cortar
			(direita as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		if direita is PanelContainer:
			direita.add_theme_stylebox_override("panel", CowTema.caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2))
		v.add_child(direita)
		_seguir_visibilidade(direita)
		_linha.add_child(dir)
	if embaixo:
		_div_baixo = CowDivisor.novo(false)
		_div_baixo.arrastou.connect(func(d: float) -> void:
			_h_baixo = clampf(_h_baixo - d, 120.0, maxf(size.y - 140.0, 160.0))
			_medidas())
		_div_baixo.soltou.connect(func() -> void: CowPreferencias.mudar_painel(espaco, "baixo", _h_baixo))
		add_child(_div_baixo)
		baixo = PanelContainer.new()
		baixo.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, Color.TRANSPARENT, 10, 6))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		baixo.add_child(vb)
		var barra := HBoxContainer.new()
		barra.custom_minimum_size.y = ALTURA_BARRA - 12
		vb.add_child(barra)
		_b_baixo = Button.new()
		_b_baixo.flat = true
		_b_baixo.focus_mode = Control.FOCUS_NONE
		_b_baixo.icon = CowTema.icone("lab") if nome_baixo.to_lower().contains("labor") else CowTema.icone("painel_baixo")
		_b_baixo.text = nome_baixo
		_b_baixo.tooltip_text = "Abre ou recolhe este painel (%s)" % CowPreferencias.atalho("painel_baixo")
		_b_baixo.add_theme_font_override("font", CowTema.fonte_forte())
		_b_baixo.add_theme_color_override("font_color", CowTema.TEXTO)
		_b_baixo.add_theme_color_override("icon_normal_color", CowTema.APAGADO)
		_b_baixo.pressed.connect(func() -> void: alternar("baixo"))
		barra.add_child(_b_baixo)
		baixo_extra = HBoxContainer.new()
		barra.add_child(baixo_extra)
		baixo_info = CowTema.rotulo("", 13, CowTema.SUAVE)
		baixo_info.clip_text = true
		baixo_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		baixo_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		barra.add_child(baixo_info)
		_b_max = CowTema.botao_icone("expandir", "Deixar este painel grande (de novo: volta ao tamanho de antes)", true)
		_b_max.toggled.connect(func(on: bool) -> void:
			_max = on
			if on and not aberta("baixo"):
				abrir("baixo", true)
			_medidas())
		barra.add_child(_b_max)
		_b_seta = CowTema.botao_icone("mais", "Abrir ou recolher (%s)" % CowPreferencias.atalho("painel_baixo"))
		_b_seta.icon = null
		_b_seta.pressed.connect(func() -> void: alternar("baixo"))
		barra.add_child(_b_seta)
		baixo_conteudo = embaixo
		embaixo.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(embaixo)
		add_child(baixo)
	_aplicar_abertos()
	resized.connect(_medidas)


func _moldura() -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, Color.TRANSPARENT, 10, 8))
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.clip_contents = true
	return pc


func _por_conteudo(moldura: PanelContainer, c: Control) -> void:
	if c is ScrollContainer or c is PanelContainer:
		c.custom_minimum_size.x = 0
	# o painel do estúdio vira o conteúdo: sem moldura própria (a moldura é esta)
	if c is PanelContainer:
		c.add_theme_stylebox_override("panel", CowTema.caixa(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2))
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	moldura.add_child(c)
	_seguir_visibilidade(c)


## O estúdio pode esconder o conteúdo (ex.: Telas no modo Cenas): a moldura some junto.
func _seguir_visibilidade(c: Control) -> void:
	c.visibility_changed.connect(func() -> void:
		if not _aplicando:
			_aplicar_abertos.call_deferred())


func tem(regiao: String) -> bool:
	return {"esq": esq, "dir": dir, "baixo": baixo}.get(regiao) != null


## Se a região está aberta (o que você escolheu; o estúdio ainda pode esconder o conteúdo por um tempo).
func aberta(regiao: String) -> bool:
	if not tem(regiao):
		return false
	return bool(CowPreferencias.painel(espaco, regiao + "_on", bool(padroes[regiao + "_on"])))


## Mostra ou esconde uma região (e lembra).
func alternar(regiao: String) -> void:
	abrir(regiao, not aberta(regiao))


func abrir(regiao: String, on: bool) -> void:
	if not tem(regiao):
		return
	CowPreferencias.mudar_painel(espaco, regiao + "_on", on)
	if regiao == "baixo" and not on:
		_max = false
		_b_max.set_pressed_no_signal(false)
	_aplicar_abertos()


func _aplicar_abertos() -> void:
	_aplicando = true
	if esq:
		esq.visible = aberta("esq") and _caixa_esq.visible
		_div_esq.visible = esq.visible
	if dir:
		dir.visible = aberta("dir") and _caixa_dir.visible
		_div_dir.visible = dir.visible
	if baixo:
		var on := aberta("baixo")
		baixo_conteudo.visible = on
		_div_baixo.visible = on
		_b_seta.text = "⌄" if on else "⌃"
		_b_max.visible = on
	_aplicando = false
	_medidas()
	mudou.emit()


## Os tamanhos: os painéis dos lados encolhem quando a janela é pequena, para o trabalho caber.
func _medidas() -> void:
	var total := size.x
	var we := _w_esq if esq and esq.visible else 0.0
	var wd := _w_dir if dir and dir.visible else 0.0
	var sobra := total - MIN_TRABALHO - 16.0
	if total > 0.0 and we + wd > sobra and we + wd > 0.0:
		var k := maxf(sobra, 0.0) / (we + wd)
		we = maxf(we * k, 180.0) if we > 0.0 else 0.0
		wd = maxf(wd * k, 220.0) if wd > 0.0 else 0.0
	if esq:
		esq.custom_minimum_size.x = we
	if dir:
		dir.custom_minimum_size.x = wd
	if baixo:
		if not baixo_conteudo.visible:
			baixo.custom_minimum_size.y = ALTURA_BARRA
		elif _max:
			baixo.custom_minimum_size.y = maxf(size.y - 90.0, 200.0)
		else:
			baixo.custom_minimum_size.y = minf(_h_baixo, maxf(size.y - 200.0, 150.0))


## Põe outra coisa no lugar do conteúdo da esquerda (o explorador do projeto). O de antes sai e é
## devolvido (o estúdio ainda usa as listas dele por dentro).
func trocar_esquerda(novo: Control) -> Control:
	var velho := _caixa_esq
	if velho.get_parent() == esq:
		esq.remove_child(velho)
	receber_explorador(novo)
	return velho


## Põe o explorador (que é um só para todos os estúdios) aqui.
func receber_explorador(ex: Control) -> void:
	if ex.get_parent() == esq:
		return
	if _caixa_esq and _caixa_esq != ex and _caixa_esq.get_parent() == esq:
		esq.remove_child(_caixa_esq)
		if esq_antigo == null:
			esq_antigo = _caixa_esq
			esq_antigo.visible = false
			add_child(esq_antigo)
	if ex.get_parent():
		ex.get_parent().remove_child(ex)
	esq.add_child(ex)
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caixa_esq = ex
	var marca := "segue_area_" + str(get_instance_id())
	if not ex.has_meta(marca):
		ex.set_meta(marca, true)
		_seguir_visibilidade(ex)
	_aplicar_abertos()


## Volta ao jeito que vem (os tamanhos e o que fica aberto).
func restaurar() -> void:
	_w_esq = float(padroes["esq"])
	_w_dir = float(padroes["dir"])
	_h_baixo = float(padroes["baixo"])
	_max = false
	if _b_max:
		_b_max.set_pressed_no_signal(false)
	_aplicar_abertos()
