class_name CowEspacoAnimacao
extends HBoxContainer
## O espaço Animação. Duas partes:
##  - Esqueleto: separar a peça em partes que se mexem (pintando os cubinhos), dizer o pai de cada
##    uma e onde ela gira. Vale para gente, bicho, máquina ou qualquer coisa.
##  - Movimento: animações com linha do tempo, quadros-chave, curvas, ondas, marcas (que viram o
##    evento "Ao chegar na marca"), camadas, transições, velocidade e os movimentos que tocam sozinhos.
## A prévia usa o mesmo desenho em letras do jogo.

signal mudou
signal recado(texto: String)

const CORES_PARTES := [2, 14, 24, 7, 22, 27, 17, 13, 25, 21, 6, 15, 0, 18, 26, 10]
const ESQ := 156.0  ## largura dos nomes na linha do tempo
const TOPO := 22.0  ## altura da régua
const LIN := 19.0  ## altura de cada faixa
const QUANDO := ["sempre", "andando", "parado", "no ar", "no chão", "propriedade"]

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var projeto: CowProjeto
var vista: CowVistaMundo
var peca := ""
var anim_id := ""
var modo := "movimento"  ## "esqueleto" ou "movimento"
var parte := CowEsqueleto.RAIZ
var t := 0.0
var tocando := false
var ferramenta := "pintar"  ## no esqueleto: "pintar" ou "giro" (marcar o ponto de giro)
var pincel := "bola"  ## "bola" ou "ligados"
var raio := 1.5
var eixo := 0  ## arrastando uma parte na prévia, gira neste eixo: 0 = x, 1 = y, 2 = z
var junto := ""  ## outra animação tocando junto na prévia (para ver as camadas juntas)
var vel_previa := 1.0
var modelo_auto := ""  ## o modelo de entidade cujos movimentos automáticos estão abertos
var encaixe_sel := ""  ## o encaixe escolhido no esqueleto

var _cubos := {}
var _vox := 0.04
var _sel := {}  ## {"f": faixa, "k": chave} ou {"m": marca}
var _arrasto := {}
var _desfazer: Array = []
var _refazer: Array = []  ## o que Ctrl + Z tirou (Ctrl + Y volta)
var _pose_copiada := {}
var _mouse := Vector2(-1, -1)
var _refazer_em := -1.0  ## pintando: refaz as malhas das partes no máximo umas vezes por segundo
var _rolar := 0  ## faixas roladas na linha do tempo

var _o_pecas: OptionButton
var _l_anims: VBoxContainer
var _b_modos := {}
var _ferr: HBoxContainer
var _sobre: Control
var _tl: Control
var _b_tocar: Button
var _l_tempo: Label
var _o_junto: OptionButton
var _dir: VBoxContainer
var _campos := {}  ## "giro0" -> [HSlider, SpinBox]; "material" -> OptionButton...
var _travar := false
var _ultima_guarda := 0


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	# --- esquerda: peça e animações -------------------------------------------------------
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 230
	add_child(esq)
	var ev := VBoxContainer.new()
	esq.add_child(ev)
	ev.add_child(CowTema.titulo("Animação"))
	ev.add_child(CowTema.explica("Escolha a peça, separe as partes que se mexem (Esqueleto) e crie os movimentos (Movimento)."))
	_o_pecas = OptionButton.new()
	_o_pecas.tooltip_text = "A peça de cubinhos que você vai animar (as animações valem para qualquer peça com partes do mesmo nome)"
	_o_pecas.item_selected.connect(func(i: int) -> void: escolher_peca(_o_pecas.get_item_text(i)))
	ev.add_child(_o_pecas)
	ev.add_child(HSeparator.new())
	ev.add_child(CowTema.titulo("Animações"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ev.add_child(sc)
	_l_anims = VBoxContainer.new()
	_l_anims.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_l_anims)
	var bn := CowTema.botao("+ Animação nova", "Uma animação vazia: depois mexa nas partes e marque quadros-chave")
	bn.pressed.connect(func() -> void: nova_animacao("Animação"))
	ev.add_child(bn)
	var hb := HBoxContainer.new()
	ev.add_child(hb)
	var bd := CowTema.botao("Duplicar", "Uma cópia desta animação, para fazer uma variação")
	bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bd.pressed.connect(_duplicar)
	hb.add_child(bd)
	var ba := CowTema.botao("Apagar", "Apaga esta animação")
	ba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ba.pressed.connect(_apagar_anim)
	hb.add_child(ba)
	ev.add_child(CowTema.explica("No jogo: caixinhas \"Tocar animação\", \"Mexer parte\", \"Ao chegar na marca\", ou \"Tocar sozinho\" (à direita)."))

	# --- meio: prévia, linha do tempo ------------------------------------------------------
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	var topo := HFlowContainer.new()
	meio.add_child(topo)
	var lp := CowTema.rotulo("Peça", 13, CowTema.APAGADO)
	_o_pecas.get_parent().remove_child(_o_pecas)
	topo.add_child(lp)
	topo.add_child(_o_pecas)
	var vs := VSeparator.new()
	topo.add_child(vs)
	for m: String in ["esqueleto", "movimento"]:
		var b := Button.new()
		b.text = "Esqueleto" if m == "esqueleto" else "Movimento"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(110, 34)
		b.tooltip_text = "Separar a peça em partes, o pai de cada uma e onde gira" if m == "esqueleto" else "Linha do tempo: mexer as partes e marcar quadros-chave"
		b.pressed.connect(func() -> void: mudar_modo(m))
		topo.add_child(b)
		_b_modos[m] = b
	topo.add_child(VSeparator.new())
	_ferr = HBoxContainer.new()
	_ferr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_ferr)
	var cl := CheckBox.new()
	cl.text = "Letras"
	cl.button_pressed = true
	cl.focus_mode = Control.FOCUS_NONE
	cl.tooltip_text = "Desligado: mostra as cores sem letras (mais fácil para pintar as partes)"
	cl.toggled.connect(func(on: bool) -> void: vista.letras = on)
	topo.add_child(cl)
	var bq := CowTema.botao("⟲ Câmera", "Volta a ver a peça inteira, de frente (F)")
	bq.focus_mode = Control.FOCUS_NONE
	bq.pressed.connect(func() -> void: _enquadrar())
	topo.add_child(bq)
	vista = CowVistaMundo.new()
	vista.orbita_livre = true
	vista.tooltip_text = "Botão direito: gira em volta (para os lados e por cima ou por baixo) · Botão do meio ou Shift + direito: arrasta · Roda: aproxima · F: volta"
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.gui_input.connect(_mouse_vista)
	vista.mouse_exited.connect(func() -> void: _mouse = Vector2(-1, -1))
	meio.add_child(vista)
	_sobre = Control.new()
	_sobre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sobre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobre.draw.connect(_desenhar_sobre)
	vista.add_child(_sobre)
	_tl = Control.new()
	_tl.custom_minimum_size.y = 190
	_tl.clip_contents = true
	_tl.mouse_filter = Control.MOUSE_FILTER_STOP
	_tl.draw.connect(_desenhar_tl)
	_tl.gui_input.connect(_mouse_tl)
	meio.add_child(_tl)
	var tr := HBoxContainer.new()
	meio.add_child(tr)
	_b_tocar = CowTema.botao("▶ Tocar", "Toca a animação na prévia (Espaço)")
	_b_tocar.custom_minimum_size.x = 96
	_b_tocar.pressed.connect(alternar_tocar)
	tr.add_child(_b_tocar)
	var b0 := CowTema.botao("⏮", "Volta para o começo")
	b0.pressed.connect(func() -> void: ir_para(0.0))
	tr.add_child(b0)
	_l_tempo = CowTema.rotulo("", 13, CowTema.APAGADO)
	_l_tempo.custom_minimum_size.x = 120
	tr.add_child(_l_tempo)
	tr.add_child(CowTema.rotulo("Junto com", 13, CowTema.APAGADO))
	_o_junto = OptionButton.new()
	_o_junto.tooltip_text = "Toca outra animação ao mesmo tempo na prévia, para ver as camadas juntas (ex.: acenar por cima de andar)"
	_o_junto.item_selected.connect(func(i: int) -> void: junto = str(_o_junto.get_item_metadata(i)))
	tr.add_child(_o_junto)
	tr.add_child(CowTema.rotulo("Velocidade da prévia", 13, CowTema.APAGADO))
	var sv := HSlider.new()
	sv.min_value = 0.1
	sv.max_value = 2.0
	sv.step = 0.05
	sv.value = 1.0
	sv.custom_minimum_size.x = 120
	sv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sv.value_changed.connect(func(x: float) -> void: vel_previa = x)
	tr.add_child(sv)

	# --- direita: o que está escolhido -----------------------------------------------------
	var sd := ScrollContainer.new()
	sd.custom_minimum_size.x = 360
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pd := PanelContainer.new()
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.add_child(pd)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.add_child(_dir)
	add_child(sd)
	area = CowArea.montar(self, "Animação", esq, meio, sd)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	vista.projeto = p
	# a prévia chega bem perto e usa letras menores que o jogo, para ver as partes
	vista.config = p.letras.duplicate()
	vista.config["perto"] = 0.8
	vista.config["maior"] = 22.0
	var chao := CowTerreno.novo(16, 1.0)
	chao.chao.fill(1)  # terra: um chão calmo, para as partes aparecerem
	vista.usar_terreno(chao)
	vista.hora = 11.0
	anim_id = ""
	for k: String in p.animacoes:
		anim_id = k
		break
	peca = ""
	_desfazer.clear()
	entrar()


## Ao abrir o espaço: relê as peças (podem ter mudado no espaço Peças).
func entrar() -> void:
	if projeto == null:
		return
	projeto.atualizar_pecas()
	var ids: Array = projeto.pecas.keys().filter(func(k: String) -> bool: return not CowRocha.e_rocha(k))
	ids.sort()
	_o_pecas.clear()
	for k: String in ids:
		_o_pecas.add_item(k)
	if peca == "" or not projeto.pecas.has(peca):
		var achada := ""
		for k: String in ids:
			if projeto.esqueletos.has(k):
				achada = k
				break
		if achada == "" and not ids.is_empty():
			achada = ids[0]
		peca = achada
	escolher_peca(peca)


## Volta a câmera da prévia para o jeito de começo: a peça inteira, de frente e um pouco de cima.
func _enquadrar(m: Modelo = null) -> void:
	if m == null:
		var caminho: String = projeto.pecas.get(peca, "") if projeto else ""
		m = Modelo.abrir(caminho) if caminho != "" else null
	vista.giro = 45.0
	vista.inclinacao = -CowVistaMundo.INCLINACAO
	if m:
		var cx := m.caixa()
		vista.alvo = Vector3(0, cx.size.y * 0.5, 0)
		vista.pular_zoom(maxf(cx.size.y * 1.7, 1.2))


func escolher_peca(id: String) -> void:
	peca = id
	for i in _o_pecas.item_count:
		if _o_pecas.get_item_text(i) == id:
			_o_pecas.select(i)
	_cubos = {}
	var caminho: String = projeto.pecas.get(id, "")
	var m := Modelo.abrir(caminho) if caminho != "" else null
	if m:
		_cubos = m.cubos
		_vox = m.vox
		_enquadrar(m)
	if CowEsqueleto.parte(_esq(), parte).is_empty():
		parte = CowEsqueleto.RAIZ
	CowMalhas.esquecer()
	CowVolume.esquecer()
	mudar_modo(modo)


func _esq() -> Dictionary:
	return projeto.esqueletos.get(peca, {}) if projeto else {}


func _anim() -> Dictionary:
	return projeto.animacoes.get(anim_id, {}) if projeto else {}


func mudar_modo(m: String) -> void:
	modo = m
	tocando = false if m == "esqueleto" else tocando
	for k: String in _b_modos:
		var b: Button = _b_modos[k]
		b.button_pressed = k == m
		b.add_theme_color_override("font_color", Color("1a1405") if k == m else CowTema.TEXTO)
		b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.AMBAR if k == m else CowTema.PAINEL_2, Color.TRANSPARENT, 8, 8))
	_tl.visible = m == "movimento"
	_b_tocar.get_parent().visible = m == "movimento"
	_montar_lista()
	_montar_ferramentas()
	_montar_direita()


# --- lista de animações ----------------------------------------------------------------------

func _montar_lista() -> void:
	for c in _l_anims.get_children():
		c.queue_free()
	var ids: Array = projeto.animacoes.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return str(projeto.animacoes[a]["nome"]).naturalnocasecmp_to(str(projeto.animacoes[b]["nome"])) < 0)
	if ids.is_empty():
		_l_anims.add_child(CowTema.explica("Nenhuma animação ainda."))
	for k: String in ids:
		var a: Dictionary = projeto.animacoes[k]
		var b := Button.new()
		b.text = "%s   %s s%s" % [a.get("nome", k), str(snappedf(float(a.get("duracao", 1.0)), 0.01)), "  ⟲" if bool(a.get("repetir", false)) else ""]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Camada %d · %s" % [int(a.get("camada", 0)), a.get("modo", "substituir")]
		if k == anim_id:
			b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, CowTema.AMBAR, 8, 6))
		b.pressed.connect(func() -> void:
			anim_id = k
			_sel = {}
			ir_para(0.0)
			if modo != "movimento":
				mudar_modo("movimento")
			else:
				_montar_lista()
				_montar_direita())
		_l_anims.add_child(b)
	_o_junto.clear()
	_o_junto.add_item("nenhuma")
	_o_junto.set_item_metadata(0, "")
	for k: String in ids:
		if k == anim_id:
			continue
		_o_junto.add_item(str(projeto.animacoes[k]["nome"]))
		_o_junto.set_item_metadata(_o_junto.item_count - 1, k)
		if k == junto:
			_o_junto.select(_o_junto.item_count - 1)
	if not projeto.animacoes.has(junto) or junto == anim_id:
		junto = ""
		_o_junto.select(0)


func escolher_animacao(id: String) -> void:
	if not projeto.animacoes.has(id):
		return
	anim_id = id
	_sel = {}
	ir_para(0.0)
	if modo != "movimento":
		mudar_modo("movimento")
	else:
		_montar_lista()
		_montar_direita()


func elemento_atual() -> String:
	var t := peca
	if modo == "movimento" and projeto and projeto.animacoes.has(anim_id):
		return "%s  ›  %s" % [t, projeto.animacoes[anim_id].get("nome", anim_id)] if t != "" else str(projeto.animacoes[anim_id].get("nome", anim_id))
	return t


func nova_animacao(base: String) -> void:
	var nome := base
	var n := 2
	while projeto.animacoes.values().any(func(a: Dictionary) -> bool: return a.get("nome") == nome):
		nome = "%s %d" % [base, n]
		n += 1
	var id := CowProjeto.id_de(nome, projeto.animacoes)
	projeto.animacoes[id] = CowAnimacao.nova(id, nome)
	anim_id = id
	_sel = {}
	ir_para(0.0)
	mudar_modo("movimento")
	_mexeu()


func _duplicar() -> void:
	var a := _anim()
	if a.is_empty():
		return
	var nome := "%s (cópia)" % a["nome"]
	var id := CowProjeto.id_de(nome, projeto.animacoes)
	var c: Dictionary = a.duplicate(true)
	c["id"] = id
	c["nome"] = nome
	projeto.animacoes[id] = c
	anim_id = id
	_montar_lista()
	_montar_direita()
	_mexeu()


func _apagar_anim() -> void:
	if _anim().is_empty():
		return
	_guardar()
	projeto.animacoes.erase(anim_id)
	anim_id = ""
	for k: String in projeto.animacoes:
		anim_id = k
		break
	_sel = {}
	_montar_lista()
	_montar_direita()
	_mexeu()


# --- ferramentas (em cima da prévia) -----------------------------------------------------------

func _montar_ferramentas() -> void:
	for c in _ferr.get_children():
		c.queue_free()
	if modo == "esqueleto":
		for f: Array in [["pintar", "🖌 Pintar", "Pinte os cubinhos que são da parte escolhida (à direita). Botão direito arrasta a câmera."], ["giro", "◎ Giro", "Clique na peça onde a parte escolhida gira (ombro, joelho, dobradiça). O ponto vai para o meio da parte ali."], ["encaixe", "◇ Encaixe", "Clique na peça para pôr um encaixe na parte escolhida: um lugar onde outra peça pode ser presa (espada na mão, elmo na cabeça)."]]:
			var b := CowTema.botao(f[1], f[2], CowTema.AMBAR if ferramenta == f[0] else Color.TRANSPARENT)
			var qual: String = f[0]
			b.pressed.connect(func() -> void:
				ferramenta = qual
				_montar_ferramentas())
			_ferr.add_child(b)
		if ferramenta == "pintar":
			var op := OptionButton.new()
			op.fit_to_longest_item = false
			op.clip_text = true
			op.custom_minimum_size.x = 120
			op.add_item("Bola")
			op.add_item("Ligados (mesma cor)")
			op.select(0 if pincel == "bola" else 1)
			op.tooltip_text = "Bola: pinta em volta do mouse. Ligados: pinta de uma vez todos os cubinhos encostados com o mesmo material e cor (ex.: uma bota inteira)."
			op.item_selected.connect(func(i: int) -> void: pincel = "bola" if i == 0 else "ligados")
			_ferr.add_child(op)
			_ferr.add_child(CowTema.rotulo("Tamanho", 13, CowTema.APAGADO))
			var s := HSlider.new()
			s.min_value = 0.5
			s.max_value = 8.0
			s.step = 0.5
			s.value = raio
			s.custom_minimum_size.x = 80
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			s.tooltip_text = "O raio do pincel, em cubinhos"
			s.value_changed.connect(func(x: float) -> void: raio = x)
			_ferr.add_child(s)
	else:
		_ferr.add_child(CowTema.rotulo("Arrastar uma parte gira em", 13, CowTema.APAGADO))
		for i in 3:
			var b := CowTema.botao(["X (frente e trás)", "Y (virar)", "Z (para os lados)"][i], "Arrastando uma parte na prévia, ela gira neste eixo seguindo o mouse (de qualquer lado que a câmera olhe) e marca um quadro-chave no tempo atual", CowTema.AMBAR if eixo == i else Color.TRANSPARENT)
			var qual := i
			b.pressed.connect(func() -> void:
				eixo = qual
				_montar_ferramentas())
			_ferr.add_child(b)


# --- painel da direita --------------------------------------------------------------------------

func _montar_direita() -> void:
	for c in _dir.get_children():
		c.queue_free()
	_campos.clear()
	if peca == "":
		_dir.add_child(CowTema.explica("Faça uma peça no espaço Peças primeiro."))
		return
	if modo == "esqueleto":
		_dir_esqueleto()
	else:
		_dir_movimento()


func _dir_esqueleto() -> void:
	var esq := _esq()
	_dir.add_child(CowTema.titulo("Esqueleto de %s" % peca))
	if esq.is_empty():
		_dir.add_child(CowTema.explica("Esta peça ainda não tem partes que se mexem. O esqueleto separa a peça em partes (braço, perna, cabeça, cauda, roda, tampa...), cada uma girando num ponto e presa a uma parte pai."))
		var b := CowTema.botao("Criar esqueleto", "Começa com uma parte só, o corpo", CowTema.VERDE)
		b.pressed.connect(func() -> void:
			projeto.esqueletos[peca] = CowEsqueleto.novo(_cubos)
			projeto.esqueleto_mudou(peca)
			parte = CowEsqueleto.RAIZ
			_montar_direita()
			_mexeu())
		_dir.add_child(b)
		return
	_dir.add_child(CowTema.explica("Escolha uma parte e pinte os cubinhos dela na prévia. Os que não forem de nenhuma ficam no corpo. Cada parte gira no ponto de giro dela e leva junto as partes filhas."))
	var nomes := CowEsqueleto.ordem(esq)
	for i in nomes.size():
		var n: String = nomes[i]
		var nivel := 0
		var x := str(CowEsqueleto.parte(esq, n).get("pai", ""))
		while x != "" and nivel < 12:
			nivel += 1
			x = str(CowEsqueleto.parte(esq, x).get("pai", ""))
		var h := HBoxContainer.new()
		_dir.add_child(h)
		var sp := Control.new()
		sp.custom_minimum_size.x = 14 * nivel
		h.add_child(sp)
		var cor := ColorRect.new()
		cor.color = Catalogo.tinta(_cor_da_parte(n)).get("cor", Color.WHITE)
		cor.custom_minimum_size = Vector2(12, 12)
		cor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(cor)
		var b := Button.new()
		b.text = n
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if n == parte:
			b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, CowTema.AMBAR, 8, 4))
		b.pressed.connect(func() -> void:
			parte = n
			_montar_direita())
		h.add_child(b)
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	var bn := CowTema.botao("+ Parte nova", "Uma parte presa à parte escolhida")
	bn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bn.pressed.connect(func() -> void:
		_guardar()
		var pv := CowEsqueleto.pivo(esq, parte)
		parte = CowEsqueleto.adicionar(esq, "parte", parte, pv)
		ferramenta = "pintar"
		projeto.esqueleto_mudou(peca)
		_montar_ferramentas()
		_montar_direita()
		_mexeu())
	hn.add_child(bn)
	_dir.add_child(HSeparator.new())
	# a parte escolhida
	var p := CowEsqueleto.parte(esq, parte)
	if p.is_empty():
		return
	_dir.add_child(CowTema.titulo("Parte escolhida"))
	var hnome := HBoxContainer.new()
	_dir.add_child(hnome)
	hnome.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = parte
	ln.editable = parte != CowEsqueleto.RAIZ
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.tooltip_text = "As animações acham as partes pelo nome: dê o mesmo nome em peças diferentes para usar a mesma animação"
	ln.text_submitted.connect(func(x: String) -> void: _renomear_parte(x))
	ln.focus_exited.connect(func() -> void: _renomear_parte(ln.text))
	hnome.add_child(ln)
	if parte != CowEsqueleto.RAIZ:
		var hp := HBoxContainer.new()
		_dir.add_child(hp)
		hp.add_child(CowTema.rotulo("Presa a", 13))
		var op := OptionButton.new()
		op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		op.tooltip_text = "Quando o pai mexe, esta parte vai junto (a mão vai com o braço)"
		for n: String in nomes:
			if n != parte:
				op.add_item(n)
				if n == str(p.get("pai", "")):
					op.select(op.item_count - 1)
		op.item_selected.connect(func(i: int) -> void:
			_guardar()
			if not CowEsqueleto.mudar_pai(esq, parte, op.get_item_text(i)):
				recado.emit("Não dá: \"%s\" é filha de \"%s\"." % [op.get_item_text(i), parte])
			projeto.esqueleto_mudou(peca)
			_montar_direita()
			_mexeu())
		hp.add_child(op)
	_dir.add_child(CowTema.rotulo("Ponto de giro (em cubinhos)", 13, CowTema.APAGADO))
	var pv2 := CowEsqueleto.pivo(esq, parte)
	for i in 3:
		_linha(_dir, ["x", "y", "z"][i], "Onde a parte gira. Mais fácil: ferramenta \"Ponto de giro\" e clique na peça.", pv2[i], -64.0, 128.0, 0.5, func(v: float) -> void:
			var atual := CowEsqueleto.pivo(esq, parte)
			atual[i] = v
			CowEsqueleto.mudar_pivo(esq, parte, atual)
			projeto.esqueleto_mudou(peca)
			_mexeu())
	if parte != CowEsqueleto.RAIZ:
		var he := HBoxContainer.new()
		_dir.add_child(he)
		var bes := CowTema.botao("Espelhar para o outro lado", "Cria a mesma parte do outro lado (braço direito -> esquerdo), com os cubinhos e o ponto de giro espelhados")
		bes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bes.pressed.connect(func() -> void:
			_guardar()
			var nn := CowEsqueleto.espelhar(esq, _cubos, parte, _nome_espelhado(parte))
			if nn != "":
				parte = nn
			projeto.esqueleto_mudou(peca)
			_montar_direita()
			_mexeu())
		he.add_child(bes)
		var bap := CowTema.botao("Apagar parte", "Os cubinhos e as partes filhas voltam para o pai")
		bap.pressed.connect(func() -> void:
			_guardar()
			var pai := str(p.get("pai", CowEsqueleto.RAIZ))
			CowEsqueleto.apagar(esq, parte)
			parte = pai
			projeto.esqueleto_mudou(peca)
			_montar_direita()
			_mexeu())
		he.add_child(bap)
	_dir_encaixes(esq)
	var cont := 0
	var mp := CowEsqueleto.mapa(esq)
	for c: Vector3i in mp:
		if mp[c] == parte:
			cont += 1
	if parte == CowEsqueleto.RAIZ:
		cont = _cubos.size() - mp.size()
	_dir.add_child(CowTema.explica("%d cubinhos nesta parte. Ctrl+Z desfaz." % cont))


## Os encaixes da parte escolhida: onde outras peças podem ser presas.
func _dir_encaixes(esq: Dictionary) -> void:
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.titulo("Encaixes nesta parte"))
	var meus: Array = CowEsqueleto.encaixes(esq).filter(func(e: Dictionary) -> bool: return str(e.get("parte", "")) == parte)
	if meus.is_empty():
		_dir.add_child(CowTema.explica("Nenhum. Ferramenta \"◇ Encaixe\" e clique na peça: ali dá para prender outra peça (na lógica, caixinha \"Equipar\")."))
	for e: Dictionary in meus:
		var b := Button.new()
		b.text = "◇ " + str(e["nome"]) + ("   (" + str(e.get("previa", "")) + ")" if str(e.get("previa", "")) != "" else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		var nm := str(e["nome"])
		if nm == encaixe_sel:
			b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, CowTema.AZUL, 8, 4))
		b.pressed.connect(func() -> void:
			encaixe_sel = nm
			_montar_direita())
		_dir.add_child(b)
	var en := CowEsqueleto.encaixe(esq, encaixe_sel)
	if en.is_empty() or str(en.get("parte", "")) != parte:
		return
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = str(en["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.tooltip_text = "A caixinha \"Equipar\" acha o encaixe por este nome (ex.: mão direita, cabeça, costas)"
	var renomear := func(x: String) -> void:
		x = x.strip_edges()
		if x == "" or x == str(en["nome"]) or not CowEsqueleto.encaixe(esq, x).is_empty():
			return
		en["nome"] = x
		encaixe_sel = x
		projeto.esqueleto_mudou(peca)
		mudou.emit()
	ln.text_submitted.connect(renomear)
	ln.focus_exited.connect(func() -> void: renomear.call(ln.text))
	hn.add_child(ln)
	var pos: Array = en.get("pos", [0, 0, 0])
	for i in 3:
		_linha(_dir, "Lugar " + ["x", "y", "z"][i], "Em cubinhos, como o ponto de giro", float(pos[i]), -64.0, 128.0, 0.5, func(v: float) -> void:
			var a: Array = (en.get("pos", [0, 0, 0]) as Array).duplicate()
			a[i] = v
			en["pos"] = a
			projeto.esqueleto_mudou(peca)
			mudou.emit())
	var gi: Array = en.get("giro", [0, 0, 0])
	for i in 3:
		_linha(_dir, "Giro " + ["x", "y", "z"][i], "Como a peça presa fica virada (graus)", float(gi[i]), -180.0, 180.0, 1.0, func(v: float) -> void:
			var a2: Array = (en.get("giro", [0, 0, 0]) as Array).duplicate()
			a2[i] = v
			en["giro"] = a2
			projeto.esqueleto_mudou(peca)
			mudou.emit())
	var hp := HBoxContainer.new()
	_dir.add_child(hp)
	hp.add_child(CowTema.rotulo("Ver com", 13))
	var op := OptionButton.new()
	op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op.tooltip_text = "Só para ver aqui: a peça aparece presa neste encaixe. No jogo, quem prende é a caixinha \"Equipar\"."
	op.add_item("(nada)")
	op.set_item_metadata(0, "")
	var ids: Array = projeto.pecas.keys()
	ids.sort()
	for k: String in ids:
		if k == peca or CowRocha.e_rocha(k):
			continue
		op.add_item(k)
		op.set_item_metadata(op.item_count - 1, k)
		if k == str(en.get("previa", "")):
			op.select(op.item_count - 1)
	op.item_selected.connect(func(i: int) -> void:
		en["previa"] = str(op.get_item_metadata(i))
		mudou.emit())
	hp.add_child(op)
	var bx := CowTema.botao("Apagar encaixe", "")
	bx.pressed.connect(func() -> void:
		_guardar()
		CowEsqueleto.apagar_encaixe(esq, str(en["nome"]))
		encaixe_sel = ""
		projeto.esqueleto_mudou(peca)
		_montar_direita()
		mudou.emit())
	_dir.add_child(bx)


func _nome_espelhado(n: String) -> String:
	for par: Array in [["direit", "esquerd"], ["esquerd", "direit"], ["_d", "_e"], ["_e", "_d"]]:
		if n.contains(par[0]):
			return n.replace(par[0], par[1])
	return n + " (outro lado)"


func _renomear_parte(novo: String) -> void:
	novo = novo.strip_edges()
	if novo == parte or novo == "":
		return
	var esq := _esq()
	_guardar()
	var velho := parte
	if not CowEsqueleto.renomear(esq, velho, novo):
		recado.emit("Já existe uma parte chamada \"%s\"." % novo)
		_montar_direita()
		return
	# as animações que mexiam na parte passam a usar o nome novo
	for a: Dictionary in projeto.animacoes.values():
		for f: Dictionary in a.get("faixas", []):
			if str(f["alvo"]) == "parte" and str(f["nome"]) == velho:
				f["nome"] = novo
	parte = novo
	projeto.esqueleto_mudou(peca)
	_montar_direita()
	_mexeu()


func _cor_da_parte(n: String) -> int:
	var i := CowEsqueleto.ordem(_esq()).find(n)
	return CORES_PARTES[maxi(i, 0) % CORES_PARTES.size()]


func _dir_movimento() -> void:
	var a := _anim()
	var esq := _esq()
	if esq.is_empty():
		_dir.add_child(CowTema.titulo("Movimento"))
		_dir.add_child(CowTema.explica("A peça \"%s\" ainda não tem esqueleto. Vá em Esqueleto e separe as partes que se mexem." % peca))
		var be := CowTema.botao("Ir para Esqueleto", "", CowTema.AMBAR)
		be.pressed.connect(func() -> void: mudar_modo("esqueleto"))
		_dir.add_child(be)
		_dir_auto()
		return
	if a.is_empty():
		_dir.add_child(CowTema.titulo("Movimento"))
		_dir.add_child(CowTema.explica("Crie uma animação (à esquerda). Depois escolha uma parte, mexa nela e um quadro-chave é marcado no tempo atual."))
		_dir_auto()
		return
	_dir.add_child(CowTema.titulo("Animação"))
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = str(a["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			a["nome"] = x.strip_edges()
			_mexeu())
	ln.focus_exited.connect(_montar_lista)
	hn.add_child(ln)
	_linha(_dir, "Duração (s)", "Quanto tempo a animação dura", float(a["duracao"]), 0.1, 10.0, 0.05, func(v: float) -> void:
		a["duracao"] = maxf(v, 0.05)
		_mexeu())
	var hr := HBoxContainer.new()
	_dir.add_child(hr)
	var cr := CheckBox.new()
	cr.text = "Repetir"
	cr.button_pressed = bool(a.get("repetir", false))
	cr.tooltip_text = "Volta para o começo quando acaba (andar, respirar). Sem repetir: golpes, pulos, morrer."
	cr.toggled.connect(func(on: bool) -> void:
		a["repetir"] = on
		_mexeu()
		_montar_direita())
	hr.add_child(cr)
	if not bool(a.get("repetir", false)):
		var cs := CheckBox.new()
		cs.text = "Ficar no fim"
		cs.button_pressed = bool(a.get("segurar", false))
		cs.tooltip_text = "Quando acaba, fica parada no último quadro (cair, morrer, abrir). Sem isso, volta aos poucos para o que estava antes."
		cs.toggled.connect(func(on: bool) -> void:
			a["segurar"] = on
			_mexeu())
		hr.add_child(cs)
	var avanc: Array = CowTema.dobravel("Velocidade, camada e transição")
	_dir.add_child(avanc[0])
	var dv: VBoxContainer = avanc[1]
	_linha(dv, "Velocidade", "1 = normal. A caixinha \"Velocidade da animação\" muda durante o jogo.", float(a.get("velocidade", 1.0)), 0.1, 4.0, 0.05, func(v: float) -> void:
		a["velocidade"] = maxf(v, 0.01)
		_mexeu())
	_linha(dv, "Camada", "Animações em camadas diferentes tocam juntas (andar na 0 e acenar na 1). Na mesma camada, a nova toma o lugar da anterior.", float(a.get("camada", 0)), 0.0, 9.0, 1.0, func(v: float) -> void:
		a["camada"] = int(v)
		_mexeu())
	_linha(dv, "Transição (s)", "Quanto tempo leva para misturar com a animação anterior, sem pulo", float(a.get("transicao", 0.2)), 0.0, 2.0, 0.05, func(v: float) -> void:
		a["transicao"] = maxf(v, 0.0)
		_mexeu())
	var hm := HBoxContainer.new()
	dv.add_child(hm)
	hm.add_child(CowTema.rotulo("Modo", 13))
	var om := OptionButton.new()
	om.add_item("substituir")
	om.add_item("somar")
	om.select(1 if str(a.get("modo", "substituir")) == "somar" else 0)
	om.tooltip_text = "Substituir: as partes ficam como a animação diz. Somar: o movimento é somado por cima do que as outras camadas fazem (respirar, tremer)."
	om.item_selected.connect(func(i: int) -> void:
		a["modo"] = om.get_item_text(i)
		_mexeu())
	hm.add_child(om)
	_dir.add_child(HSeparator.new())
	# a parte escolhida, no tempo atual
	_dir.add_child(CowTema.titulo("Parte no tempo atual"))
	var hp := HBoxContainer.new()
	_dir.add_child(hp)
	var op := OptionButton.new()
	op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op.tooltip_text = "A parte que você está mexendo (ou clique nela na prévia)"
	for n: String in CowEsqueleto.ordem(esq):
		op.add_item(n)
		if n == parte:
			op.select(op.item_count - 1)
	op.item_selected.connect(func(i: int) -> void:
		parte = op.get_item_text(i)
		_montar_direita())
	hp.add_child(op)
	_dir.add_child(CowTema.explica("Mexer aqui marca um quadro-chave neste tempo (◆ na linha do tempo)."))
	var nomes_eixo := ["x", "y", "z"]
	for i in 3:
		_campo_vetor("giro", i, "Giro " + nomes_eixo[i], "Graus. X = frente e trás, Y = virar, Z = para os lados.", -180.0, 180.0, 1.0)
	var av2: Array = CowTema.dobravel("Posição, tamanho, material e cor")
	_dir.add_child(av2[0])
	var d2: VBoxContainer = av2[1]
	for i in 3:
		_campo_vetor("posicao", i, "Posição " + nomes_eixo[i], "Metros, a partir de onde a parte fica parada", -2.0, 2.0, 0.01, d2)
	var tam: Vector3 = _valor("tamanho")
	_linha(d2, "Tamanho", "1 = normal (o mesmo nos três lados)", tam.x, 0.05, 4.0, 0.05, func(v: float) -> void: _por("tamanho", Vector3.ONE * v), "tamanho0")
	var hmat := HBoxContainer.new()
	d2.add_child(hmat)
	hmat.add_child(CowTema.rotulo("Material", 13))
	var omat := OptionButton.new()
	omat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	omat.add_item("o dela")
	omat.set_item_metadata(0, 0)
	for id: int in Catalogo.ids():
		omat.add_item(str(Catalogo.material(id)["nome"]))
		omat.set_item_metadata(omat.item_count - 1, id)
	omat.tooltip_text = "A parte inteira passa a ser deste material (olhos que acendem, espada em brasa)"
	omat.item_selected.connect(func(i: int) -> void: _por("material", int(omat.get_item_metadata(i))))
	hmat.add_child(omat)
	_campos["material"] = omat
	var hcor := HBoxContainer.new()
	d2.add_child(hcor)
	hcor.add_child(CowTema.rotulo("Cor", 13))
	var ocor := OptionButton.new()
	ocor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ocor.add_item("a dela")
	ocor.set_item_metadata(0, -1)
	for ti: int in Catalogo.indices_tintas():
		ocor.add_item(str(Catalogo.tinta(ti)["nome"]))
		ocor.set_item_metadata(ocor.item_count - 1, ti)
	ocor.tooltip_text = "A parte inteira passa a ser desta cor"
	ocor.item_selected.connect(func(i: int) -> void: _por("cor", int(ocor.get_item_metadata(i))))
	hcor.add_child(ocor)
	_campos["cor"] = ocor
	var cvis := CheckBox.new()
	cvis.text = "Visível"
	cvis.tooltip_text = "Esconder a parte (uma arma que aparece, um olho que pisca)"
	cvis.toggled.connect(func(on: bool) -> void:
		if not _travar:
			_por("visivel", on))
	d2.add_child(cvis)
	_campos["visivel"] = cvis
	var hcp := HBoxContainer.new()
	_dir.add_child(hcp)
	var bcp := CowTema.botao("Copiar pose", "Guarda como todas as partes estão neste tempo")
	bcp.pressed.connect(_copiar_pose)
	hcp.add_child(bcp)
	var bcl := CowTema.botao("Colar pose", "Marca quadros-chave com a pose copiada neste tempo (bom para o fim de um laço ficar igual ao começo)")
	bcl.pressed.connect(_colar_pose)
	hcp.add_child(bcl)
	_dir_faixa()
	_dir_marcas()
	_dir_props()
	_dir_auto()
	_atualizar_campos()


## A faixa e a chave escolhidas: curva, tempo, apagar, ou onda.
func _dir_faixa() -> void:
	var a := _anim()
	if not _sel.has("f") or int(_sel["f"]) >= (a["faixas"] as Array).size():
		return
	var f: Dictionary = a["faixas"][int(_sel["f"])]
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.titulo("Faixa: %s · %s" % [f["nome"], CowAnimacao.NOME_CANAL.get(f["canal"], f["canal"])]))
	var canal := str(f["canal"])
	var ht := HBoxContainer.new()
	_dir.add_child(ht)
	ht.add_child(CowTema.rotulo("Tipo", 13))
	var ot := OptionButton.new()
	var tipos: Array = ["chaves"]
	ot.add_item("quadros-chave")
	if not CowAnimacao.discreto(canal) and str(f["alvo"]) == "parte":
		tipos.append("onda")
		ot.add_item("onda (vai e volta sozinha)")
	tipos.append("formula")
	ot.add_item("fórmula (uma conta com o tempo)")
	tipos.append("caixinha")
	ot.add_item("caixinha sua (de cálculo)")
	ot.select(maxi(tipos.find(str(f.get("tipo", "chaves"))), 0))
	ot.tooltip_text = "Onda: um movimento repetitivo sem quadros-chave (cauda balançando, respiração, hélice). Fórmula e caixinha: o movimento é calculado a cada quadro (animação procedural)."
	ot.item_selected.connect(func(i: int) -> void:
		_guardar()
		f["tipo"] = tipos[i]
		if tipos[i] == "onda" and not f.has("onda"):
			f["onda"] = {"base": CowAnimacao.gravar_v(CowAnimacao.padrao(canal)), "amplitude": [20.0, 0.0, 0.0] if canal == "giro" else [0.0, 0.1, 0.0], "ciclos": 1.0, "fase": 0.0}
		if tipos[i] == "formula" and not f.has("formula"):
			f["formula"] = {"texto": "sin(t * 6) * 20" if canal == "giro" else ("sin(t * 6) * 0.1" if CowAnimacao.VETORES.has(canal) else "sin(t * 6)"), "eixos": [1.0, 0.0, 0.0] if canal != "tamanho" else [1.0, 1.0, 1.0]}
		if tipos[i] == "caixinha" and not f.has("caixinha"):
			f["caixinha"] = {"id": "", "eixos": [1.0, 0.0, 0.0] if canal != "tamanho" else [1.0, 1.0, 1.0]}
		_mexeu()
		_montar_direita())
	ht.add_child(ot)
	if str(f.get("tipo", "chaves")) == "onda":
		var o: Dictionary = f["onda"]
		for i in 3:
			var amp: Array = o.get("amplitude", [0.0, 0.0, 0.0])
			_linha(_dir, "Amplitude " + ["x", "y", "z"][i], "O quanto vai para cada lado", float(amp[i]), -180.0 if canal == "giro" else -2.0, 180.0 if canal == "giro" else 2.0, 0.5 if canal == "giro" else 0.01, func(v: float) -> void:
				var a2: Array = (o.get("amplitude", [0.0, 0.0, 0.0]) as Array).duplicate()
				a2[i] = v
				o["amplitude"] = a2
				_mexeu())
		_linha(_dir, "Vezes por volta", "Quantas idas e voltas cabem na duração da animação (inteiro = laço sem emenda)", float(o.get("ciclos", 1.0)), 0.5, 12.0, 0.5, func(v: float) -> void:
			o["ciclos"] = v
			_mexeu())
		_linha(_dir, "Atraso", "0 a 1: começa mais tarde (partes de uma cauda com atrasos diferentes fazem uma onda)", float(o.get("fase", 0.0)), 0.0, 1.0, 0.05, func(v: float) -> void:
			o["fase"] = v
			_mexeu())
	if str(f.get("tipo", "chaves")) == "formula":
		var fo: Dictionary = f["formula"]
		_dir.add_child(CowTema.explica("Uma conta com t (segundos), u (0 a 1 na animação) e p (as propriedades de quem anima: p.velocidade). Ex.: sin(t * 6) * 20, u * 360, min(p.velocidade, 5) * 4."))
		var le := LineEdit.new()
		le.text = str(fo.get("texto", ""))
		var erro := CowTema.rotulo("", 12, CowTema.VERMELHO)
		erro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		erro.custom_minimum_size.x = 10
		erro.text = CowAnimacao.erro_formula(le.text)
		le.text_changed.connect(func(x: String) -> void:
			fo["texto"] = x
			erro.text = CowAnimacao.erro_formula(x)
			_mexeu())
		_dir.add_child(le)
		_dir.add_child(erro)
	if str(f.get("tipo", "chaves")) == "caixinha":
		var cx: Dictionary = f["caixinha"]
		var ids: Array = projeto.caixinhas.keys().filter(func(k: String) -> bool: return not (projeto.caixinhas[k] as CowGrafo).fluxo)
		var oc := OptionButton.new()
		oc.add_item("(escolha uma caixinha de cálculo)")
		for k: String in ids:
			oc.add_item((projeto.caixinhas[k] as CowGrafo).nome)
		oc.select(ids.find(str(cx.get("id", ""))) + 1)
		oc.item_selected.connect(func(i: int) -> void:
			cx["id"] = ids[i - 1] if i > 0 else ""
			_mexeu())
		_dir.add_child(oc)
		_dir.add_child(CowTema.explica("Uma caixinha de cálculo sua (Lógica) com as entradas \"tempo\", \"progresso\" e \"entidade\" (as que ela tiver) e uma saída: um número (vezes os eixos) ou um ponto. Pode ler propriedades, perto de quem está, qualquer coisa."))
		var bn := CowTema.botao("+ Caixinha de animação nova", "Cria na Lógica uma caixinha com tempo, progresso e entidade, que devolve sin(tempo × 6) × 20, para você mudar")
		bn.pressed.connect(func() -> void:
			var nid := CowProjeto.id_de("Anim %s" % f["nome"], projeto.caixinhas)
			var g := CowGrafo.new()
			g.id = nid
			g.tipo = "caixinha"
			g.nome = "Animação: %s" % f["nome"]
			g.categoria = "Animação"
			g.fluxo = false
			g.fluxo_saidas = []
			g.entradas = [{"nome": "tempo", "tipo": "num", "padrao": 0.0}, {"nome": "progresso", "tipo": "num", "padrao": 0.0}, {"nome": "entidade", "tipo": "entidade", "padrao": null}]
			g.saidas = [{"nome": "valor", "tipo": "num"}]
			var en := g.novo_no("cx.entrada", {}, Vector2(0, 0))
			var fm := g.novo_no("mat.formula", {"fórmula": "sin(a * 6) * 20"}, Vector2(280, 0))
			var sa := g.novo_no("cx.saida", {}, Vector2(560, 0))
			g.ligar(en, "tempo", fm, "a")
			g.ligar(fm, "resultado", sa, "valor")
			projeto.caixinhas[nid] = g
			cx["id"] = nid
			_mexeu()
			_montar_direita())
		_dir.add_child(bn)
	if str(f.get("tipo", "chaves")) in ["formula", "caixinha"] and CowAnimacao.VETORES.has(canal):
		var dd: Dictionary = f[str(f["tipo"])]
		for i in 3:
			var ex: Array = dd.get("eixos", [1.0, 0.0, 0.0])
			_linha(_dir, "Quanto vai em " + ["x", "y", "z"][i], "O resultado (um número) vezes isto em cada eixo. Um ponto (x, y, z) ignora os eixos.", float(ex[i]), -4.0, 4.0, 0.1, func(v: float) -> void:
				var e2: Array = (dd.get("eixos", [1.0, 0.0, 0.0]) as Array).duplicate()
				e2[i] = v
				dd["eixos"] = e2
				_mexeu())
	if _sel.has("k") and int(_sel["k"]) < (f["chaves"] as Array).size():
		var k: Dictionary = f["chaves"][int(_sel["k"])]
		_linha(_dir, "Tempo da chave", "Em que segundo este quadro-chave fica", float(k["t"]), 0.0, float(a["duracao"]), 0.01, func(v: float) -> void:
			k["t"] = clampf(v, 0.0, float(a["duracao"]))
			CowAnimacao.ordenar(f)
			_sel["k"] = (f["chaves"] as Array).find(k)
			_mexeu())
		var hc := HBoxContainer.new()
		_dir.add_child(hc)
		hc.add_child(CowTema.rotulo("Curva até a próxima", 13))
		var oc := OptionButton.new()
		for c: String in CowAnimacao.CURVAS:
			oc.add_item(c)
			if c == str(k.get("curva", "suave")):
				oc.select(oc.item_count - 1)
		oc.tooltip_text = "Como o movimento anda até a próxima chave: suave (começa e para devagar), linear, entrada (acelera), saída (freia), salto (muda de uma vez), elástico (passa e volta), quique (bate e quica)"
		oc.item_selected.connect(func(i: int) -> void:
			k["curva"] = oc.get_item_text(i)
			_mexeu())
		hc.add_child(oc)
		var bx := CowTema.botao("Apagar chave", "Também: botão direito na chave, ou Delete")
		bx.pressed.connect(_apagar_escolhido)
		_dir.add_child(bx)


func _dir_marcas() -> void:
	var a := _anim()
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.titulo("Marcas (viram eventos)"))
	_dir.add_child(CowTema.explica("Na lógica, \"Ao chegar na marca\" acontece quando a animação passa por aqui: o pé que pisa, a espada que acerta (dano), o feitiço que sai. Uma marca também pode tocar um som sozinha."))
	var marcas: Array = a.get("marcas", [])
	for i in marcas.size():
		var m: Dictionary = marcas[i]
		var h := HBoxContainer.new()
		_dir.add_child(h)
		var ln := LineEdit.new()
		ln.text = str(m["nome"])
		ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ln.text_changed.connect(func(x: String) -> void:
			m["nome"] = x.strip_edges()
			_tl.queue_redraw()
			_mexeu())
		h.add_child(ln)
		var sp := SpinBox.new()
		sp.min_value = 0.0
		sp.max_value = float(a["duracao"])
		sp.step = 0.01
		sp.value = float(m["t"])
		sp.suffix = "s"
		sp.custom_minimum_size.x = 86
		sp.value_changed.connect(func(v: float) -> void:
			m["t"] = v
			_tl.queue_redraw()
			_mexeu())
		h.add_child(sp)
		var os := OptionButton.new()
		os.tooltip_text = "Um som do espaço Som que toca sozinho nesta marca (passo, golpe), saindo da entidade"
		os.add_item("sem som")
		os.set_item_metadata(0, "")
		for ks: String in projeto.sons:
			os.add_item(str(projeto.sons[ks]["nome"]))
			os.set_item_metadata(os.item_count - 1, str(projeto.sons[ks]["nome"]))
			if str(projeto.sons[ks]["nome"]) == str(m.get("som", "")):
				os.select(os.item_count - 1)
		os.custom_minimum_size.x = 96
		os.item_selected.connect(func(j: int) -> void:
			m["som"] = str(os.get_item_metadata(j))
			_mexeu())
		h.add_child(os)
		var bx := Button.new()
		bx.text = "×"
		bx.focus_mode = Control.FOCUS_NONE
		bx.tooltip_text = "Apagar a marca"
		bx.pressed.connect(func() -> void:
			_guardar()
			marcas.erase(m)
			_sel = {}
			_montar_direita()
			_mexeu())
		h.add_child(bx)
	var bm := CowTema.botao("+ Marca aqui", "Uma marca no tempo atual")
	bm.pressed.connect(func() -> void:
		_guardar()
		marcas.append({"t": snappedf(t, 0.01), "nome": "marca"})
		a["marcas"] = marcas
		_montar_direita()
		_mexeu())
	_dir.add_child(bm)


func _dir_props() -> void:
	var a := _anim()
	var av: Array = CowTema.dobravel("Propriedades da entidade")
	_dir.add_child(av[0])
	var d: VBoxContainer = av[1]
	d.add_child(CowTema.explica("Uma faixa também pode mudar uma propriedade da entidade durante a animação (luz, tamanho, uma propriedade sua). Números passam suave; o resto muda de uma vez."))
	for f: Dictionary in a.get("faixas", []):
		if str(f["alvo"]) != "prop":
			continue
		var nome := str(f["nome"])
		var v: Variant = CowAnimacao.valor_faixa(f, t, float(a["duracao"]), bool(a.get("repetir", false)))
		_linha(d, nome, "O valor de %s neste tempo (marca um quadro-chave)" % nome, float(v) if (v is float or v is int) else 0.0, -100.0, 100.0, 0.1, func(x: float) -> void:
			_guardar_leve()
			CowAnimacao.por_chave(f, t, x)
			_tl.queue_redraw()
			_mexeu())
	var h := HBoxContainer.new()
	d.add_child(h)
	var ln := LineEdit.new()
	ln.placeholder_text = "nome da propriedade"
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ln)
	var b := CowTema.botao("+ Faixa", "Cria a faixa com um quadro-chave neste tempo")
	b.pressed.connect(func() -> void:
		var n := ln.text.strip_edges()
		if n == "":
			return
		_guardar()
		CowAnimacao.por_chave(CowAnimacao.faixa(a, "prop", n, "valor", true), t, 0.0)
		_montar_direita()
		_mexeu())
	h.add_child(b)


## Os movimentos que tocam sozinhos num modelo de entidade (andando, parado, no ar...).
func _dir_auto() -> void:
	var av: Array = CowTema.dobravel("Tocar sozinho no jogo", true)
	_dir.add_child(HSeparator.new())
	_dir.add_child(av[0])
	var d: VBoxContainer = av[1]
	d.add_child(CowTema.explica("Escolha um modelo de entidade e diga quando cada animação toca. Vale a primeira regra que der certo, de cima para baixo. Uma animação pedida pela lógica (um golpe) na mesma camada tem a vez até acabar."))
	var mods: Array = projeto.modelos.keys().filter(func(k: String) -> bool: return k != CowProjeto.MUNDO)
	mods.sort()
	if mods.is_empty():
		d.add_child(CowTema.explica("Ainda não há modelos de entidade (espaço Lógica)."))
		return
	if not projeto.modelos.has(modelo_auto) or modelo_auto == CowProjeto.MUNDO:
		modelo_auto = ""
		for k: String in mods:
			if str(projeto.modelos[k].get("aparencia", "")) == peca:
				modelo_auto = k
				break
		if modelo_auto == "":
			modelo_auto = mods[0]
	var hm := HBoxContainer.new()
	d.add_child(hm)
	hm.add_child(CowTema.rotulo("Modelo", 13))
	var om := OptionButton.new()
	om.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k: String in mods:
		om.add_item(str(projeto.modelos[k]["nome"]))
		om.set_item_metadata(om.item_count - 1, k)
		if k == modelo_auto:
			om.select(om.item_count - 1)
	om.item_selected.connect(func(i: int) -> void:
		modelo_auto = str(om.get_item_metadata(i))
		_montar_direita())
	hm.add_child(om)
	var m: Dictionary = projeto.modelos[modelo_auto]
	if not m.has("movimentos"):
		m["movimentos"] = []
	var regras: Array = m["movimentos"]
	var ids: Array = projeto.animacoes.keys()
	for i in regras.size():
		var r: Dictionary = regras[i]
		var caixa := VBoxContainer.new()
		d.add_child(caixa)
		var h := HBoxContainer.new()
		caixa.add_child(h)
		var oq := OptionButton.new()
		for q: String in QUANDO:
			oq.add_item(q)
			if q == str(r.get("quando", "sempre")):
				oq.select(oq.item_count - 1)
		oq.tooltip_text = "Andando/parado: pela rapidez com que a entidade anda. No ar: posição acima do chão. Propriedade: compara uma propriedade sua."
		oq.item_selected.connect(func(j: int) -> void:
			r["quando"] = QUANDO[j]
			_mexeu()
			_montar_direita())
		h.add_child(oq)
		h.add_child(CowTema.rotulo("toca", 13, CowTema.APAGADO))
		var oa := OptionButton.new()
		oa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oa.add_item("(nada)")
		oa.set_item_metadata(0, "")
		for k: String in ids:
			oa.add_item(str(projeto.animacoes[k]["nome"]))
			oa.set_item_metadata(oa.item_count - 1, str(projeto.animacoes[k]["nome"]))
			if str(projeto.animacoes[k]["nome"]) == str(r.get("animacao", "")):
				oa.select(oa.item_count - 1)
		oa.item_selected.connect(func(j: int) -> void:
			r["animacao"] = str(oa.get_item_metadata(j))
			_mexeu())
		h.add_child(oa)
		var bs := Button.new()
		bs.text = "↑"
		bs.focus_mode = Control.FOCUS_NONE
		bs.tooltip_text = "Subir (as de cima valem primeiro)"
		bs.disabled = i == 0
		bs.pressed.connect(func() -> void:
			regras.remove_at(i)
			regras.insert(i - 1, r)
			_mexeu()
			_montar_direita())
		h.add_child(bs)
		var bx := Button.new()
		bx.text = "×"
		bx.focus_mode = Control.FOCUS_NONE
		bx.pressed.connect(func() -> void:
			regras.erase(r)
			_mexeu()
			_montar_direita())
		h.add_child(bx)
		if str(r.get("quando", "")) == "propriedade":
			var h2 := HBoxContainer.new()
			caixa.add_child(h2)
			var lp := LineEdit.new()
			lp.placeholder_text = "propriedade"
			lp.text = str(r.get("prop", ""))
			lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lp.text_changed.connect(func(x: String) -> void:
				r["prop"] = x.strip_edges()
				_mexeu())
			h2.add_child(lp)
			var oc := OptionButton.new()
			for c: String in CowOps.COMPARA:
				oc.add_item(c)
				if c == str(r.get("comparacao", ">")):
					oc.select(oc.item_count - 1)
			oc.item_selected.connect(func(j: int) -> void:
				r["comparacao"] = CowOps.COMPARA[j]
				_mexeu())
			h2.add_child(oc)
			var sv := SpinBox.new()
			sv.min_value = -100000
			sv.max_value = 100000
			sv.step = 0.1
			sv.value = float(r.get("valor", 0.0)) if (r.get("valor") is float or r.get("valor") is int) else 0.0
			sv.value_changed.connect(func(x: float) -> void:
				r["valor"] = x
				_mexeu())
			h2.add_child(sv)
		elif str(r.get("quando", "")) == "andando" or str(r.get("quando", "")) == "parado":
			_linha(caixa, "rapidez (m/s)", "Acima disto conta como andando", float(r.get("rapidez", 0.3)), 0.05, 20.0, 0.05, func(x: float) -> void:
				r["rapidez"] = x
				_mexeu())
	var bn := CowTema.botao("+ Regra", "Ex.: andando → Andar; parado → Parado")
	bn.pressed.connect(func() -> void:
		var q := "parado" if regras.is_empty() else ("andando" if regras.size() == 1 else "sempre")
		regras.append({"quando": q, "animacao": str(_anim().get("nome", ""))})
		_mexeu()
		_montar_direita())
	d.add_child(bn)


# --- campos que marcam quadros-chave --------------------------------------------------------

func _campo_vetor(canal: String, i: int, nome: String, dica: String, de: float, ate: float, passo: float, pai: Control = null) -> void:
	var v: Vector3 = _valor(canal)
	_linha(pai if pai else _dir, nome, dica, v[i], de, ate, passo, func(x: float) -> void:
		var atual: Vector3 = _valor(canal)
		atual[i] = x
		_por(canal, atual), canal + str(i))


func _linha(pai: Control, nome: String, dica: String, valor: float, de: float, ate: float, passo: float, quando: Callable, chave := "") -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	pai.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 104
	r.tooltip_text = dica
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.allow_greater = true
	s.allow_lesser = true
	s.value = valor
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = dica
	h.add_child(s)
	var e := SpinBox.new()
	e.min_value = de
	e.max_value = ate
	e.step = passo
	e.allow_greater = true
	e.allow_lesser = true
	e.value = valor
	e.custom_minimum_size.x = 74
	h.add_child(e)
	var trava := [false]
	s.value_changed.connect(func(x: float) -> void:
		if trava[0] or _travar:
			return
		trava[0] = true
		e.value = x
		trava[0] = false
		quando.call(x))
	e.value_changed.connect(func(x: float) -> void:
		if trava[0] or _travar:
			return
		trava[0] = true
		s.value = x
		trava[0] = false
		quando.call(x))
	if chave != "":
		_campos[chave] = [s, e]


## O valor de um canal da parte escolhida no tempo atual (só desta animação).
func _valor(canal: String) -> Variant:
	var a := _anim()
	if a.is_empty():
		return CowAnimacao.padrao(canal)
	var f := CowAnimacao.faixa(a, "parte", parte, canal)
	if f.is_empty():
		return CowAnimacao.padrao(canal)
	return CowAnimacao.valor_faixa(f, t, float(a["duracao"]), bool(a.get("repetir", false)))


## Marca (ou troca) o quadro-chave do canal da parte escolhida no tempo atual.
func _por(canal: String, v: Variant) -> void:
	var a := _anim()
	if a.is_empty() or _travar:
		return
	_guardar_leve()
	var f := CowAnimacao.faixa(a, "parte", parte, canal, true)
	if str(f.get("tipo", "chaves")) == "onda" and not CowAnimacao.discreto(canal):
		f["onda"]["base"] = CowAnimacao.gravar_v(v)
	else:
		var k := CowAnimacao.por_chave(f, t, v)
		_sel = {"f": (a["faixas"] as Array).find(f), "k": (f["chaves"] as Array).find(k)}
	tocando = false
	_tl.queue_redraw()
	_mexeu()


## Põe nos campos os valores do tempo atual (sem marcar chaves).
func _atualizar_campos() -> void:
	_travar = true
	for canal: String in ["giro", "posicao"]:
		var v: Vector3 = _valor(canal)
		for i in 3:
			var c: Array = _campos.get(canal + str(i), [])
			if not c.is_empty():
				c[0].value = v[i]
				c[1].value = v[i]
	var tm: Array = _campos.get("tamanho0", [])
	if not tm.is_empty():
		var vt: Vector3 = _valor("tamanho")
		tm[0].value = vt.x
		tm[1].value = vt.x
	var om: OptionButton = _campos.get("material")
	if om:
		var mv := int(_valor("material"))
		for i in om.item_count:
			if int(om.get_item_metadata(i)) == mv:
				om.select(i)
	var oc: OptionButton = _campos.get("cor")
	if oc:
		var cv := int(_valor("cor"))
		for i in oc.item_count:
			if int(oc.get_item_metadata(i)) == cv:
				oc.select(i)
	var cvis: CheckBox = _campos.get("visivel")
	if cvis:
		cvis.button_pressed = bool(_valor("visivel"))
	_travar = false


func _copiar_pose() -> void:
	var a := _anim()
	if a.is_empty():
		return
	_pose_copiada = {}
	for f: Dictionary in a.get("faixas", []):
		if str(f["alvo"]) == "parte" and str(f.get("tipo", "chaves")) == "chaves":
			_pose_copiada["%s|%s" % [f["nome"], f["canal"]]] = CowAnimacao.valor_faixa(f, t, float(a["duracao"]), bool(a.get("repetir", false)))
	recado.emit("Pose copiada (%d valores)." % _pose_copiada.size())


func _colar_pose() -> void:
	var a := _anim()
	if a.is_empty() or _pose_copiada.is_empty():
		return
	_guardar()
	for k: String in _pose_copiada:
		var pc := k.split("|")
		CowAnimacao.por_chave(CowAnimacao.faixa(a, "parte", pc[0], pc[1], true), t, _pose_copiada[k])
	_tl.queue_redraw()
	_atualizar_campos()
	_mexeu()


# --- tocar, tempo -------------------------------------------------------------------------------

func alternar_tocar() -> void:
	tocando = not tocando and not _anim().is_empty()
	_b_tocar.text = "⏸ Pausar" if tocando else "▶ Tocar"


func ir_para(x: float) -> void:
	var a := _anim()
	t = clampf(x, 0.0, float(a.get("duracao", 1.0))) if not a.is_empty() else 0.0
	_atualizar_campos()
	_tl.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or projeto == null:
		return
	var a := _anim()
	if tocando and not a.is_empty():
		var dur := maxf(float(a["duracao"]), 0.01)
		t += delta * vel_previa * float(a.get("velocidade", 1.0))
		if t > dur:
			t = fposmod(t, dur)
		_tl.queue_redraw()
	_b_tocar.text = "⏸ Pausar" if tocando else "▶ Tocar"
	_l_tempo.text = "%.2f s de %.2f" % [t, float(a.get("duracao", 0.0))] if not a.is_empty() else ""
	if _refazer_em > 0.0 and Time.get_ticks_msec() / 1000.0 >= _refazer_em:
		_refazer_em = -1.0
		projeto.esqueleto_mudou(peca)
	vista.sincronizar([_entrada_vista()] if peca != "" else [])
	_sobre.queue_redraw()


## O que a prévia mostra: a peça na origem, com a pose do tempo atual (ou as cores das partes).
func _entrada_vista() -> Dictionary:
	var d := {"chave": "prev", "modelo": "", "props": {"posicao": Vector3.ZERO, "aparencia": peca}}
	var esq := _esq()
	if esq.is_empty():
		return d
	var equip := {}
	for en: Dictionary in CowEsqueleto.encaixes(esq):
		if str(en.get("previa", "")) != "":
			equip[str(en["nome"])] = str(en["previa"])
	if not equip.is_empty():
		d["props"]["equipar"] = equip
	if modo == "esqueleto":
		var cores := {}
		for n: String in CowEsqueleto.ordem(esq):
			cores[Catalogo.simples(n)] = _cor_da_parte(n)
		d["pintar_partes"] = cores
		d["realce_parte"] = Catalogo.simples(parte)
		return d
	d["pose"] = pose_agora()
	d["realce_parte"] = Catalogo.simples(parte) if not tocando else ""
	return d


## Um jogo de mentira para as faixas de caixinha calcularem na prévia (sem entidade: "entidade" vem vazia).
var _sim_previa: CowSim


func pose_agora() -> Dictionary:
	if _sim_previa == null or _sim_previa.projeto != projeto:
		_sim_previa = CowSim.new(projeto, 1)
	CowAnimacao.contexto = {"sim": _sim_previa, "e": null}
	var r := _pose_agora()
	CowAnimacao.contexto = {}
	return r


func _pose_agora() -> Dictionary:
	var a := _anim()
	if a.is_empty():
		return {}
	if junto != "" and projeto.animacoes.has(junto):
		var b: Dictionary = projeto.animacoes[junto]
		var est := {"tocando": [
			{"n": 1, "anim": junto, "inicio": 0.0, "vel": 1.0, "repetir": true, "camada": int(b.get("camada", 0)), "modo": str(b.get("modo", "substituir")), "trans": 0.0, "sai_em": -1.0, "auto": false},
			{"n": 2, "anim": anim_id, "inicio": 0.0, "vel": 1.0, "repetir": true, "camada": int(a.get("camada", 0)), "modo": str(a.get("modo", "substituir")), "trans": 0.0, "sai_em": -1.0, "auto": false}]}
		return CowAnimacao.pose(projeto.animacoes, est, t)
	var am := CowAnimacao.amostrar(a, t)
	var partes := {}
	for n: String in am["partes"]:
		partes[Catalogo.simples(n)] = am["partes"][n]
	return {"partes": partes, "props": am["props"]}


# --- mouse na prévia ---------------------------------------------------------------------------

func _mouse_vista(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		if vista.mouse_orbita(ev):
			return
		if _arrasto.get("tipo", "") == "pintar":
			_pintar(_pegar(ev.position))
		elif _arrasto.get("tipo", "") == "girar":
			# o ponto agarrado segue o mouse: quanto um grau leva ele na tela, de onde a câmera olha agora
			var d: Vector2 = ev.position - (_arrasto["ultimo"] as Vector2)
			_arrasto["ultimo"] = ev.position
			var s := _sentido_giro(str(_arrasto["parte"]), _arrasto["casa"])
			var graus := d.dot(s) / s.length_squared() if s.length() > 0.35 else d.y * 0.6
			var v: Vector3 = _valor("giro")
			v[eixo] = float(v[eixo]) + clampf(graus, -25.0, 25.0)
			_por("giro", v)
			_atualizar_campos()
		return
	if not (ev is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = ev
	if vista.mouse_orbita(mb):
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if not mb.pressed:
		if _arrasto.get("tipo", "") == "pintar":
			_refazer_em = -1.0
			projeto.esqueleto_mudou(peca)
			_montar_direita()
		_arrasto = {}
		return
	var hit := _pegar(mb.position)
	if modo == "esqueleto":
		if _esq().is_empty():
			return
		if ferramenta == "giro":
			if not hit.is_empty():
				_guardar()
				_marcar_giro(hit)
			return
		if ferramenta == "encaixe":
			if not hit.is_empty():
				_guardar()
				var c: Vector3i = hit["casa"]
				var onde := Vector3(c) + Vector3(0.5, 0.5, 0.5) + Vector3(hit["normal"]) * 0.5
				parte = str(hit["parte"])
				encaixe_sel = CowEsqueleto.adicionar_encaixe(_esq(), "encaixe", parte, onde)
				projeto.esqueleto_mudou(peca)
				_montar_direita()
				mudou.emit()
			return
		_guardar()
		_arrasto = {"tipo": "pintar"}
		_pintar(hit)
		return
	# movimento: clicar numa parte escolhe; arrastar gira
	if hit.is_empty():
		return
	parte = str(hit["parte"])
	tocando = false
	_montar_direita()
	if not _anim().is_empty():
		_guardar()
		_arrasto = {"tipo": "girar", "ultimo": mb.position, "parte": parte, "casa": hit["casa"]}


## Para onde um grau a mais no eixo escolhido leva, na tela, o cubinho agarrado da parte (pixels por
## grau). Zero quando não dá para saber (o ponto em cima do eixo, a parte não montada).
func _sentido_giro(nome_parte: String, casa: Vector3i) -> Vector2:
	var dados := CowMalhas.partes_da_peca(projeto, peca)
	if dados.is_empty():
		return Vector2.ZERO
	var juntas := vista.juntas_de("prev")
	for pt: Dictionary in dados["partes"]:
		if str(pt["nome"]) != nome_parte:
			continue
		var j: Node3D = juntas.get(pt["chave"])
		if j == null or not j.is_inside_tree():
			return Vector2.ZERO
		var vox: float = dados["vox"]
		var p := j.global_transform * ((Vector3(casa) + Vector3(0.5, 0.5, 0.5)) * vox - (pt["desloc"] as Vector3))
		var o := j.global_position
		var pai := j.get_parent_node_3d()
		var base := pai.global_transform.basis if pai else Basis()
		var ex := (base * ([Vector3.RIGHT, Vector3.UP, Vector3.BACK][eixo] as Vector3)).normalized()
		var p2 := o + (p - o).rotated(ex, deg_to_rad(1.0))
		return vista.posicao_na_tela(p2) - vista.posicao_na_tela(p)
	return Vector2.ZERO


func _pintar(hit: Dictionary) -> void:
	if hit.is_empty():
		return
	var esq := _esq()
	var c: Vector3i = hit["casa"]
	var m := CowEsqueleto.mapa(esq)
	var casas: Array = CowEsqueleto.ligados(_cubos, m, c) if pincel == "ligados" else CowEsqueleto.bola(_cubos, c, raio)
	var mudou_ := false
	for x: Vector3i in casas:
		if m.get(x, CowEsqueleto.RAIZ) != parte:
			mudou_ = true
			if parte == CowEsqueleto.RAIZ:
				m.erase(x)
			else:
				m[x] = parte
	if not mudou_:
		return
	CowEsqueleto.gravar_mapa(esq, m)
	if _refazer_em < 0.0:
		_refazer_em = Time.get_ticks_msec() / 1000.0 + 0.3
	mudou.emit()


## O ponto de giro vai para o meio da parte no lugar clicado (entrando na peça a partir da face).
func _marcar_giro(hit: Dictionary) -> void:
	var c: Vector3i = hit["casa"]
	var n: Vector3i = hit["normal"]
	var k := 1
	if n != Vector3i.ZERO:
		while k < 64 and _cubos.has(c - n * k):
			k += 1
	var p := Vector3(c) + Vector3(0.5, 0.5, 0.5) - Vector3(n) * (k - 1) * 0.5
	CowEsqueleto.mudar_pivo(_esq(), parte, p)
	projeto.esqueleto_mudou(peca)
	_montar_direita()
	mudou.emit()


## O cubinho embaixo do mouse, já com as partes na pose de agora: {"parte", "casa", "normal"} ou {}.
func _pegar(p: Vector2) -> Dictionary:
	var dados := CowMalhas.partes_da_peca(projeto, peca)
	if dados.is_empty():
		return {}
	var raio_ := vista.raio_em(p)
	var juntas := vista.juntas_de("prev")
	var vox: float = dados["vox"]
	var melhor := {}
	var md := INF
	for pt: Dictionary in dados["partes"]:
		var j: Node3D = juntas.get(pt["chave"])
		var casas: Dictionary = pt["casas"]
		if j == null or casas.is_empty() or not j.is_inside_tree():
			continue
		if not pt.has("mn"):
			var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
			var mx := -mn
			for c: Vector3i in casas:
				mn = mn.min(c)
				mx = mx.max(c)
			pt["mn"] = mn
			pt["mx"] = mx
		var inv := j.global_transform.affine_inverse()
		var o: Vector3 = (inv * (raio_[0] as Vector3) + (pt["desloc"] as Vector3)) / vox
		var d: Vector3 = (inv.basis * (raio_[1] as Vector3)) / vox
		var h := _raio_cubos(casas, o, d, pt["mn"], pt["mx"])
		if not h.is_empty() and float(h["s"]) < md:
			md = h["s"]
			melhor = {"parte": pt["nome"], "casa": h["casa"], "normal": h["normal"]}
	return melhor


## Anda pelo raio casa por casa e devolve o primeiro cubinho que ele toca.
static func _raio_cubos(casas: Dictionary, o: Vector3, d: Vector3, mn: Vector3i, mx: Vector3i) -> Dictionary:
	var t0 := 0.0
	var t1 := INF
	for i in 3:
		if absf(d[i]) < 1e-9:
			if o[i] < mn[i] or o[i] > mx[i] + 1:
				return {}
		else:
			var a := (mn[i] - o[i]) / d[i]
			var b := (mx[i] + 1 - o[i]) / d[i]
			t0 = maxf(t0, minf(a, b))
			t1 = minf(t1, maxf(a, b))
	if t0 > t1:
		return {}
	var p := o + d * (t0 + 1e-4)
	var c := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var passo := Vector3i(int(signf(d.x)), int(signf(d.y)), int(signf(d.z)))
	var tmax := Vector3(INF, INF, INF)
	var tdelta := Vector3(INF, INF, INF)
	for i in 3:
		if d[i] > 0.0:
			tmax[i] = t0 + (c[i] + 1 - p[i]) / d[i]
			tdelta[i] = 1.0 / d[i]
		elif d[i] < 0.0:
			tmax[i] = t0 + (c[i] - p[i]) / d[i]
			tdelta[i] = -1.0 / d[i]
	var normal := Vector3i.ZERO
	var s := t0
	for _k in 2000:
		if casas.has(c):
			return {"casa": c, "normal": normal, "s": s}
		var i := 0
		if tmax.y < tmax[i]:
			i = 1
		if tmax.z < tmax[i]:
			i = 2
		s = tmax[i]
		if s > t1 + 1e-4:
			return {}
		c[i] += passo[i]
		tmax[i] += tdelta[i]
		normal = Vector3i.ZERO
		normal[i] = -passo[i]
	return {}


## Os ossos por cima da prévia: um ponto em cada ponto de giro, ligado ao do pai.
func _desenhar_sobre() -> void:
	var esq := _esq()
	if esq.is_empty() or peca == "":
		return
	var juntas := vista.juntas_de("prev")
	var fonte := get_theme_default_font()
	var pontos := {}
	for n: String in CowEsqueleto.ordem(esq):
		var j: Node3D = juntas.get(Catalogo.simples(n))
		if j == null or not j.is_inside_tree():
			continue
		pontos[n] = vista.posicao_na_tela(j.global_position)
	for n: String in pontos:
		var pai := str(CowEsqueleto.parte(esq, n).get("pai", ""))
		if pontos.has(pai):
			_sobre.draw_line(pontos[pai], pontos[n], Color(1, 1, 1, 0.45), 2.0)
	for n: String in pontos:
		var escolhida := n == parte
		var cor: Color = CowTema.AMBAR if escolhida else Catalogo.tinta(_cor_da_parte(n)).get("cor", Color.WHITE)
		_sobre.draw_circle(pontos[n], 6.0 if escolhida else 4.0, Color(0, 0, 0, 0.7))
		_sobre.draw_circle(pontos[n], 4.5 if escolhida else 3.0, cor)
		if modo == "esqueleto" or escolhida:
			_sobre.draw_string(fonte, pontos[n] + Vector2(8, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(cor, 0.95))
	# os encaixes
	var dados := CowMalhas.partes_da_peca(projeto, peca)
	for en: Dictionary in dados.get("encaixes", []):
		var j2: Node3D = juntas.get(en["chave_parte"])
		if j2 == null or not j2.is_inside_tree():
			continue
		var q := vista.posicao_na_tela(j2.global_transform * (en["pos"] as Vector3))
		var esc2 := str(en["nome"]) == encaixe_sel
		var r := 7.0 if esc2 else 5.0
		_sobre.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -r), q + Vector2(r, 0), q + Vector2(0, r), q + Vector2(-r, 0)]), CowTema.AZUL if not esc2 else CowTema.AMBAR)
		if modo == "esqueleto":
			_sobre.draw_string(fonte, q + Vector2(9, 4), "◇ " + str(en["nome"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CowTema.AZUL)
	# o pincel
	if modo == "esqueleto" and ferramenta == "pintar" and pincel == "bola" and _mouse.x >= 0.0:
		var px := raio * _vox * vista.size.y / maxf(vista.zoom, 0.01)
		_sobre.draw_arc(_mouse, maxf(px, 3.0), 0.0, TAU, 32, Color(CowTema.AMBAR, 0.8), 1.5)


# --- linha do tempo ------------------------------------------------------------------------------

## As faixas na ordem em que aparecem: as das partes (na ordem do esqueleto), depois propriedades.
func _faixas() -> Array:
	var a := _anim()
	var l: Array = []
	for i in (a.get("faixas", []) as Array).size():
		l.append(i)
	var ordem := CowEsqueleto.ordem(_esq())
	var canais := ["giro", "posicao", "tamanho", "material", "cor", "visivel", "valor"]
	l.sort_custom(func(x: int, y: int) -> bool:
		var fx: Dictionary = a["faixas"][x]
		var fy: Dictionary = a["faixas"][y]
		var ax := ordem.find(str(fx["nome"])) if str(fx["alvo"]) == "parte" else 1000
		var ay := ordem.find(str(fy["nome"])) if str(fy["alvo"]) == "parte" else 1000
		if ax != ay:
			return ax < ay
		if str(fx["nome"]) != str(fy["nome"]):
			return str(fx["nome"]) < str(fy["nome"])
		return canais.find(str(fx["canal"])) < canais.find(str(fy["canal"])))
	return l


func _x_de(tt: float) -> float:
	var dur := maxf(float(_anim().get("duracao", 1.0)), 0.01)
	return ESQ + tt / dur * (_tl.size.x - ESQ - 12.0)


func _t_de(x: float) -> float:
	var dur := maxf(float(_anim().get("duracao", 1.0)), 0.01)
	return clampf((x - ESQ) / maxf(_tl.size.x - ESQ - 12.0, 1.0) * dur, 0.0, dur)


func _desenhar_tl() -> void:
	var w := _tl.size.x
	var h := _tl.size.y
	_tl.draw_rect(Rect2(Vector2.ZERO, _tl.size), CowTema.PAINEL)
	var a := _anim()
	var fonte := get_theme_default_font()
	if a.is_empty():
		_tl.draw_string(fonte, Vector2(16, 40), "Crie ou escolha uma animação para ver a linha do tempo.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CowTema.APAGADO)
		return
	var dur := maxf(float(a["duracao"]), 0.01)
	# régua
	_tl.draw_rect(Rect2(0, 0, w, TOPO), CowTema.PAINEL_2)
	var passo := 0.1 if dur <= 2.0 else (0.25 if dur <= 5.0 else 0.5)
	var n := int(dur / passo + 0.001)
	for i in n + 1:
		var tt := i * passo
		var x := _x_de(tt)
		var grande := i % 5 == 0
		_tl.draw_line(Vector2(x, TOPO - (10 if grande else 5)), Vector2(x, TOPO), CowTema.BORDA_FORTE, 1.0)
		if grande:
			_tl.draw_string(fonte, Vector2(x + 3, 13), str(snappedf(tt, 0.01)) + " s", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CowTema.APAGADO)
		_tl.draw_line(Vector2(x, TOPO), Vector2(x, h), Color(1, 1, 1, 0.03 if not grande else 0.06), 1.0)
	# marcas
	var y := TOPO
	_tl.draw_string(fonte, Vector2(8, y + 14), "Marcas", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CowTema.APAGADO)
	var marcas: Array = a.get("marcas", [])
	for i in marcas.size():
		var m: Dictionary = marcas[i]
		var x := _x_de(float(m["t"]))
		var esc: bool = _sel.get("m", -1) == i
		_tl.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y + 3), Vector2(x + 5, y + 3), Vector2(x, y + 12)]), CowTema.AMBAR if esc else CowTema.AZUL)
		_tl.draw_string(fonte, Vector2(x + 6, y + 14), str(m["nome"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CowTema.AZUL)
	y += LIN
	_tl.draw_line(Vector2(0, y), Vector2(w, y), CowTema.BORDA, 1.0)
	# faixas
	var lista := _faixas()
	var cabem := int((h - y) / LIN)
	_rolar = clampi(_rolar, 0, maxi(lista.size() - cabem, 0))
	for li in range(_rolar, mini(lista.size(), _rolar + cabem)):
		var fi: int = lista[li]
		var f: Dictionary = a["faixas"][fi]
		var da_parte := str(f["alvo"]) == "parte" and str(f["nome"]) == parte
		if da_parte:
			_tl.draw_rect(Rect2(0, y, w, LIN), Color(CowTema.AMBAR, 0.07))
		var rot := "%s · %s" % [f["nome"], CowAnimacao.NOME_CANAL.get(f["canal"], f["canal"])]
		if str(f["alvo"]) == "prop":
			rot = "⚙ " + rot
		var cor_rot: Color = CowTema.TEXTO if da_parte else CowTema.APAGADO
		_tl.draw_string(fonte, Vector2(8, y + 14), rot, HORIZONTAL_ALIGNMENT_LEFT, ESQ - 12, 12, cor_rot)
		if str(f.get("tipo", "chaves")) in ["formula", "caixinha"]:
			# a curva do que a conta dá ao longo da animação (projetada nos eixos)
			if _sim_previa == null or _sim_previa.projeto != projeto:
				_sim_previa = CowSim.new(projeto, 1)
			CowAnimacao.contexto = {"sim": _sim_previa, "e": null}
			var vals: Array = []
			var vmin := INF
			var vmax := -INF
			var base0: Variant = CowAnimacao.padrao(str(f["canal"]))
			for k in 61:
				var tt := k / 60.0 * dur
				var v: Variant = CowAnimacao.valor_faixa(f, tt, dur)
				var num := 0.0
				if v is Vector3:
					var dv: Vector3 = (v as Vector3) - (base0 as Vector3 if base0 is Vector3 else Vector3.ZERO)
					num = dv.length() * (1.0 if dv.dot(Vector3.ONE) >= 0.0 else -1.0)
				elif v is float or v is int:
					num = float(v)
				elif v is bool:
					num = 1.0 if v else 0.0
				vals.append(num)
				vmin = minf(vmin, num)
				vmax = maxf(vmax, num)
			CowAnimacao.contexto = {}
			# do menor (embaixo) ao maior (em cima) da faixa
			var faixa_v := maxf(vmax - vmin, 0.0001)
			var pts2 := PackedVector2Array()
			for k in 61:
				var nv := (float(vals[k]) - vmin) / faixa_v - 0.5 if vmax - vmin > 0.0001 else 0.0
				pts2.append(Vector2(_x_de(k / 60.0 * dur), y + LIN * 0.5 - nv * LIN * 0.76))
			_tl.draw_polyline(pts2, Color(CowTema.AZUL, 0.85), 1.5)
			_tl.draw_string(fonte, Vector2(_x_de(0.0) + 4, y + LIN - 3), "ƒ " + (str(f["formula"].get("texto", "")) if str(f["tipo"]) == "formula" else "caixinha"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(CowTema.AZUL, 0.9))
		elif str(f.get("tipo", "chaves")) == "onda":
			var pts := PackedVector2Array()
			for k in 61:
				var tt := k / 60.0 * dur
				var v: Variant = CowAnimacao.valor_faixa(f, tt, dur)
				var amp: Variant = CowAnimacao.ler_v(f["onda"].get("amplitude", 1.0))
				var base: Variant = CowAnimacao.ler_v(f["onda"].get("base", 0.0))
				var den := maxf((amp as Vector3).length() if amp is Vector3 else absf(float(amp)), 0.0001)
				var val := ((v as Vector3) - (base as Vector3)).dot((amp as Vector3).normalized()) / den if v is Vector3 else (float(v) - float(base)) / den
				pts.append(Vector2(_x_de(tt), y + LIN * 0.5 - val * LIN * 0.38))
			_tl.draw_polyline(pts, Color(CowTema.VERDE, 0.85), 1.5)
		else:
			var ch: Array = f["chaves"]
			for ki in ch.size():
				var k: Dictionary = ch[ki]
				var x := _x_de(float(k["t"]))
				if ki + 1 < ch.size():
					_tl.draw_line(Vector2(x, y + LIN * 0.5), Vector2(_x_de(float(ch[ki + 1]["t"])), y + LIN * 0.5), Color(1, 1, 1, 0.12), 2.0)
				var esc: bool = _sel.get("f", -1) == fi and _sel.get("k", -1) == ki
				var r := 6.0 if esc else 5.0
				var c := Vector2(x, y + LIN * 0.5)
				var cor: Color = CowTema.AMBAR if esc else (CowTema.TEXTO if da_parte else Color(CowTema.APAGADO, 0.9))
				_tl.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), cor)
		y += LIN
		_tl.draw_line(Vector2(0, y), Vector2(w, y), Color(CowTema.BORDA, 0.6), 1.0)
	if lista.is_empty():
		_tl.draw_string(fonte, Vector2(ESQ, y + 22), "Escolha uma parte (clique nela na prévia) e mexa nela: cada mexida marca um quadro-chave aqui.", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CowTema.APAGADO)
	elif lista.size() > cabem:
		_tl.draw_string(fonte, Vector2(8, h - 4), "roda do mouse: mais faixas (%d)" % lista.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CowTema.APAGADO)
	# o tempo atual
	var xt := _x_de(t)
	_tl.draw_line(Vector2(xt, 0), Vector2(xt, h), CowTema.AMBAR, 2.0)
	_tl.draw_colored_polygon(PackedVector2Array([Vector2(xt - 6, 0), Vector2(xt + 6, 0), Vector2(xt, 8)]), CowTema.AMBAR)


## Onde está o mouse na linha do tempo: {"regua"}, {"marca": i}, {"marcas"}, {"chave": [f, k]}, {"faixa": f}.
func _no_tl(p: Vector2) -> Dictionary:
	var a := _anim()
	if a.is_empty():
		return {}
	if p.y < TOPO:
		return {"regua": true}
	if p.y < TOPO + LIN:
		var marcas: Array = a.get("marcas", [])
		for i in marcas.size():
			if absf(_x_de(float(marcas[i]["t"])) - p.x) <= 7.0:
				return {"marca": i}
		return {"marcas": true}
	var li := int((p.y - TOPO - LIN) / LIN) + _rolar
	var lista := _faixas()
	if li < 0 or li >= lista.size():
		return {}
	var fi: int = lista[li]
	var f: Dictionary = a["faixas"][fi]
	if p.x >= ESQ and str(f.get("tipo", "chaves")) == "chaves":
		var ch: Array = f["chaves"]
		for ki in ch.size():
			if absf(_x_de(float(ch[ki]["t"])) - p.x) <= 7.0:
				return {"chave": [fi, ki]}
	return {"faixa": fi}


func _mouse_tl(ev: InputEvent) -> void:
	var a := _anim()
	if a.is_empty():
		return
	if ev is InputEventMouseMotion:
		if _arrasto.is_empty():
			return
		var tt := snappedf(_t_de(ev.position.x), 0.01)
		match str(_arrasto.get("tipo", "")):
			"tempo":
				ir_para(tt)
			"chave":
				var f: Dictionary = a["faixas"][int(_arrasto["f"])]
				var k: Dictionary = _arrasto["k"]
				k["t"] = tt
				CowAnimacao.ordenar(f)
				_sel = {"f": int(_arrasto["f"]), "k": (f["chaves"] as Array).find(k)}
				ir_para(tt)
				mudou.emit()
			"marca":
				_arrasto["m"]["t"] = tt
				_tl.queue_redraw()
				mudou.emit()
		return
	if not (ev is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = ev
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
		_rolar -= 1
		_tl.queue_redraw()
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
		_rolar += 1
		_tl.queue_redraw()
		return
	if not mb.pressed:
		if not _arrasto.is_empty():
			_arrasto = {}
			_montar_direita()
		return
	var onde := _no_tl(mb.position)
	if onde.is_empty():
		return
	tocando = false
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		if onde.has("chave"):
			_sel = {"f": onde["chave"][0], "k": onde["chave"][1]}
			_apagar_escolhido()
		elif onde.has("marca"):
			_sel = {"m": onde["marca"]}
			_apagar_escolhido()
		return
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if onde.has("regua"):
		_arrasto = {"tipo": "tempo"}
		ir_para(_t_de(mb.position.x))
	elif onde.has("chave"):
		var fi: int = onde["chave"][0]
		var ki: int = onde["chave"][1]
		var f: Dictionary = a["faixas"][fi]
		_sel = {"f": fi, "k": ki}
		if str(f["alvo"]) == "parte":
			parte = str(f["nome"])
		_guardar()
		_arrasto = {"tipo": "chave", "f": fi, "k": f["chaves"][ki]}
		ir_para(float(f["chaves"][ki]["t"]))
		_montar_direita()
	elif onde.has("marca"):
		_sel = {"m": onde["marca"]}
		_guardar()
		_arrasto = {"tipo": "marca", "m": a["marcas"][int(onde["marca"])]}
		ir_para(float(a["marcas"][int(onde["marca"])]["t"]))
	elif onde.has("marcas"):
		if mb.double_click:
			_guardar()
			(a["marcas"] as Array).append({"t": snappedf(_t_de(mb.position.x), 0.01), "nome": "marca"})
			_montar_direita()
			mudou.emit()
		ir_para(_t_de(mb.position.x))
	elif onde.has("faixa"):
		var f2: Dictionary = a["faixas"][int(onde["faixa"])]
		_sel = {"f": onde["faixa"]}
		if str(f2["alvo"]) == "parte":
			parte = str(f2["nome"])
		if mb.position.x >= ESQ:
			ir_para(_t_de(mb.position.x))
			if mb.double_click and str(f2.get("tipo", "chaves")) == "chaves":
				_guardar()
				var k2 := CowAnimacao.por_chave(f2, t, CowAnimacao.valor_faixa(f2, t, float(a["duracao"]), bool(a.get("repetir", false))))
				_sel["k"] = (f2["chaves"] as Array).find(k2)
				mudou.emit()
		_montar_direita()
	_tl.queue_redraw()


func _apagar_escolhido() -> void:
	var a := _anim()
	if a.is_empty():
		return
	if _sel.has("m"):
		_guardar()
		(a["marcas"] as Array).remove_at(int(_sel["m"]))
	elif _sel.has("k"):
		_guardar()
		var f: Dictionary = a["faixas"][int(_sel["f"])]
		(f["chaves"] as Array).remove_at(int(_sel["k"]))
		if (f["chaves"] as Array).is_empty():
			(a["faixas"] as Array).erase(f)
	else:
		return
	_sel = {}
	_montar_direita()
	_tl.queue_redraw()
	_mexeu()


# --- desfazer -----------------------------------------------------------------------------------

## Guarda como estão o esqueleto e a animação, para Ctrl+Z.
func _guardar() -> void:
	_desfazer.append({"peca": peca, "esq": _esq().duplicate(true), "anim_id": anim_id, "anim": _anim().duplicate(true)})
	if _desfazer.size() > 80:
		_desfazer.pop_front()
	_refazer.clear()


## Para mexidas seguidas num campo: guarda só se a última guardada foi há mais de um instante.
func _guardar_leve() -> void:
	var agora := Time.get_ticks_msec()
	if agora - _ultima_guarda > 700:
		_guardar()
	_ultima_guarda = agora


func desfazer() -> void:
	if _desfazer.is_empty():
		recado.emit("Nada para desfazer.")
		return
	_refazer.append(_por_volta(_desfazer.pop_back()))
	_depois_de_voltar()


## Ctrl + Y (ou Ctrl + Shift + Z): refaz o que Ctrl + Z tirou.
func refazer() -> void:
	if _refazer.is_empty():
		recado.emit("Nada para refazer.")
		return
	_desfazer.append(_por_volta(_refazer.pop_back()))
	_depois_de_voltar()


## Põe de volta o esqueleto e a animação guardados; devolve como estavam agora (para a outra pilha).
func _por_volta(d: Dictionary) -> Dictionary:
	var agora := {"peca": d["peca"], "esq": (projeto.esqueletos.get(d["peca"], {}) as Dictionary).duplicate(true),
		"anim_id": d["anim_id"], "anim": (projeto.animacoes.get(d["anim_id"], {}) as Dictionary).duplicate(true)}
	if not (d["esq"] as Dictionary).is_empty():
		projeto.esqueletos[d["peca"]] = d["esq"]
		projeto.esqueleto_mudou(d["peca"])
	if not (d["anim"] as Dictionary).is_empty():
		projeto.animacoes[d["anim_id"]] = d["anim"]
	return agora


func _depois_de_voltar() -> void:
	_sel = {}
	_montar_lista()
	_montar_direita()
	_tl.queue_redraw()
	mudou.emit()


func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed:
		return
	var k: InputEventKey = e
	var foco := get_viewport().gui_get_focus_owner()
	if foco is LineEdit or foco is SpinBox or foco is TextEdit:
		return
	if k.ctrl_pressed and (k.keycode == KEY_Y or (k.keycode == KEY_Z and k.shift_pressed)):
		refazer()
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_Z and k.ctrl_pressed:
		desfazer()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_SPACE and modo == "movimento":
		alternar_tocar()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_DELETE and modo == "movimento":
		_apagar_escolhido()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_F and not k.ctrl_pressed:
		_enquadrar()
		get_viewport().set_input_as_handled()


func _mexeu() -> void:
	_tl.queue_redraw()
	mudou.emit()
