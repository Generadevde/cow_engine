class_name JanelaPeca
extends Window
## Formas e mudanças da peça (editor de cubinhos): pôr formas prontas (caixa, bola, cilindro, cone,
## pirâmide, anel), transformar (mover, girar, espelhar, dobrar), deformar (torcer, afinar, curvar,
## irregular), cortar, juntar outra peça e fazer variações. Tudo desfaz com Ctrl + Z.

const NOMES_FORMAS := {"caixa": "Caixa", "bola": "Bola", "cilindro": "Cilindro", "cone": "Cone", "piramide": "Pirâmide", "anel": "Anel",
	"rocha": "Rocha", "ilha": "Ilha flutuante", "tunel": "Túnel (arco)"}

var editor: Control  ## o editor de cubinhos (principal.gd)
var _afeta: OptionButton
var _forma: OptionButton
var _tam: Array[SpinBox] = []
var _oca: CheckBox
var _mov: Array[SpinBox] = []
var _juntar: OptionButton
var _arquivos: Array = []


func _ready() -> void:
	title = "Formas e mudanças da peça"
	size = Vector2i(460, 760)
	min_size = Vector2i(380, 420)
	close_requested.connect(func() -> void: hide())
	var fundo := PanelContainer.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fundo.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)

	_titulo(v, "MEXE EM")
	_afeta = OptionButton.new()
	_afeta.add_item("A peça toda")
	_afeta.add_item("Só os cubinhos da tinta escolhida")
	_afeta.tooltip_text = "Pinte uma parte de uma cor e mexa só nela (o braço, a copa da árvore)"
	v.add_child(_afeta)

	_titulo(v, "FORMAS")
	var hf := HBoxContainer.new()
	v.add_child(hf)
	_forma = OptionButton.new()
	for k: String in Modelo.FORMAS:
		_forma.add_item(NOMES_FORMAS[k])
	_forma.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hf.add_child(_forma)
	_oca = CheckBox.new()
	_oca.text = "Oca"
	_oca.tooltip_text = "Só a casca (vaso, casa, barril)"
	hf.add_child(_oca)
	var ht := HBoxContainer.new()
	v.add_child(ht)
	for par: Array in [["Largura", 12], ["Altura", 12], ["Fundo", 12]]:
		ht.add_child(_rotulo(par[0]))
		var sp := _spin(1, 120, par[1], 1)
		ht.add_child(sp)
		_tam.append(sp)
	_botao(v, "Pôr a forma no meio do chão de trabalho", "Com o material e a tinta escolhidos, com a base na altura do chão de trabalho", func() -> void:
		var m: Modelo = editor.vista.modelo
		var n := m.forma(Modelo.FORMAS[_forma.selected], Vector3i(0, editor.vista.camada, 0), Vector3i(int(_tam[0].value), int(_tam[1].value), int(_tam[2].value)), Modelo.valor(editor.vista.mat, editor.vista.tinta), _oca.button_pressed)
		_feito("%s com %d cubinhos." % [NOMES_FORMAS[Modelo.FORMAS[_forma.selected]], n]))

	_titulo(v, "ÁRVORE (TRONCO, GALHOS E COPA)")
	var fa := OptionButton.new()
	for k: String in CowArvore.FORMAS:
		fa.add_item(CowArvore.NOMES[k])
	fa.tooltip_text = "O jeito da árvore"
	v.add_child(fa)
	var a_alt := _linha_num(v, "Altura (cubinhos)", 8, 126, 70, 1)
	var a_tr := _linha_num(v, "Grossura do tronco", 1, 12, 3, 1)
	var a_ga := _linha_num(v, "Galhos", 0, 16, 5, 1)
	var a_co := _linha_num(v, "Tamanho da copa", 3, 60, 22, 1)
	var a_ir := _linha_num(v, "Irregular (0 a 1)", 0, 1, 0.5, 0.05)
	var a_se := _linha_num(v, "Semente (outro sorteio)", 1, 99999, 1, 1)
	var a_fr := _linha_num(v, "Frutos (0 a 1)", 0, 1, 0, 0.05)
	var a_fl := _linha_num(v, "Flores (0 a 1)", 0, 1, 0, 0.05)
	var raiz := CheckBox.new()
	raiz.text = "Raízes"
	raiz.button_pressed = true
	v.add_child(raiz)
	var cores := CheckBox.new()
	cores.text = "Copa com o material e a tinta escolhidos"
	cores.tooltip_text = "Sem marcar: tronco de Madeira marrom e copa de Folha em dois verdes"
	v.add_child(cores)
	var params := func() -> Dictionary:
		var p := {"forma": CowArvore.FORMAS[fa.selected], "altura": int(a_alt.value), "tronco": int(a_tr.value), "galhos": int(a_ga.value),
			"copa": int(a_co.value), "irregular": a_ir.value, "raizes": raiz.button_pressed, "semente": int(a_se.value),
			"frutos": a_fr.value, "flores": a_fl.value}
		if cores.button_pressed:
			p["copa_v"] = Modelo.valor(editor.vista.mat, editor.vista.tinta)
			p["copa2_v"] = Modelo.valor(editor.vista.mat, editor.vista.tinta)
		return p
	var ha := HBoxContainer.new()
	v.add_child(ha)
	_botao(ha, "Pôr a árvore", "No meio do chão de trabalho. Pinte, corte e mexa depois como quiser", func() -> void:
		var n := CowArvore.por_no_modelo(editor.vista.modelo, Vector3i(0, editor.vista.camada, 0), params.call())
		_feito("Árvore com %d cubinhos." % n))
	_botao(ha, "Outra (sorteia)", "Tira a peça toda e põe outra árvore com outra semente", func() -> void:
		a_se.value = randi() % 99999 + 1
		var m: Modelo = editor.vista.modelo
		m.comecar_traco()
		for q: Vector3i in m.cubos.keys():
			m.tirar(q)
		m.fechar_traco()
		var n2 := CowArvore.por_no_modelo(m, Vector3i(0, editor.vista.camada, 0), params.call())
		_feito("Árvore nova com %d cubinhos." % n2))

	_titulo(v, "TRANSFORMAR")
	var hm := HBoxContainer.new()
	v.add_child(hm)
	for eixo in ["x", "y", "z"]:
		hm.add_child(_rotulo(eixo))
		var sp2 := _spin(-120, 120, 0, 1)
		hm.add_child(sp2)
		_mov.append(sp2)
	_botao(hm, "Mover", "Anda tantos cubinhos em cada direção", func() -> void:
		editor.vista.modelo.mover(Vector3i(int(_mov[0].value), int(_mov[1].value), int(_mov[2].value)), _so())
		_feito("Movido."))
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for par2: Array in [["Girar em pé (90°)", "y", "Gira em volta do eixo de pé"], ["Deitar de lado", "z", "Gira 90° para o lado (a base volta para o chão)"], ["Deitar para a frente", "x", "Gira 90° para a frente"]]:
		var eixo2: String = par2[1]
		_botao(g, par2[0], par2[2], func() -> void:
			editor.vista.modelo.girar(eixo2, 1, _so())
			_feito("Girado."))
	for par3: Array in [["Espelhar o lado", "x"], ["Espelhar a frente", "z"], ["De cabeça para baixo", "y"]]:
		var eixo3: String = par3[1]
		_botao(g, par3[0], "", func() -> void:
			editor.vista.modelo.espelhar(eixo3, _so())
			_feito("Espelhado."))
	_botao(g, "Dobrar o tamanho", "Cada cubinho vira 8", func() -> void:
		editor.vista.modelo.escalar(true, _so())
		_feito("Dobrado."))
	_botao(g, "Metade do tamanho", "Cada 8 cubinhos viram 1", func() -> void:
		editor.vista.modelo.escalar(false, _so())
		_feito("Pela metade."))

	_titulo(v, "DEFORMAR")
	var s_torcer := _linha_num(v, "Torcer (graus)", -720, 720, 90, 5)
	_botao(v, "Torcer", "Em cima gira esses graus a mais que embaixo (parafuso, chifre, tronco torcido)", func() -> void:
		editor.vista.modelo.torcer(s_torcer.value, _so())
		_feito("Torcido."))
	var s_afinar := _linha_num(v, "Em cima fica (× largura)", 0.05, 4.0, 0.4, 0.05)
	_botao(v, "Afinar ou alargar para cima", "Menos que 1 afina (cone, chifre); mais que 1 alarga (taça, copa)", func() -> void:
		editor.vista.modelo.afinar(s_afinar.value, _so())
		_feito("Afinado."))
	var s_curvar := _linha_num(v, "Curvar (cubinhos para o lado)", -120, 120, 6, 1)
	_botao(v, "Curvar", "Em cima vai para o lado, embaixo fica (árvore torta, rabo, pescoço)", func() -> void:
		editor.vista.modelo.curvar(s_curvar.value, _so())
		_feito("Curvado."))
	var s_irr := _linha_num(v, "Irregular (%)", 1, 100, 30, 1)
	_botao(v, "Deixar irregular", "Tira e põe cubinhos na casca ao acaso (pedra, terra, tronco velho)", func() -> void:
		editor.vista.modelo.irregular(s_irr.value / 100.0, randi(), _so())
		_feito("Irregular."))

	_titulo(v, "CORTAR")
	var gc := GridContainer.new()
	gc.columns = 2
	v.add_child(gc)
	_botao(gc, "Tirar acima do chão", "Tira tudo do chão de trabalho para cima", func() -> void:
		var t: Dictionary = editor.vista.modelo.cortar("y", editor.vista.camada, "acima")
		_feito("Tirados %d cubinhos." % t.size()))
	_botao(gc, "Tirar abaixo do chão", "Tira tudo abaixo do chão de trabalho", func() -> void:
		var t: Dictionary = editor.vista.modelo.cortar("y", editor.vista.camada, "abaixo")
		_feito("Tirados %d cubinhos." % t.size()))
	_botao(v, "Separar acima do chão como peça nova", "O que está do chão de trabalho para cima vira outra peça (salva com o nome + _parte)", func() -> void:
		var m: Modelo = editor.vista.modelo
		var t: Dictionary = m.cortar("y", editor.vista.camada, "acima")
		if t.is_empty():
			_feito("Nada acima do chão de trabalho.")
			return
		var nova := Modelo.new()
		nova.vox = m.vox
		for c: Vector3i in t:
			nova.cubos[c - Vector3i(0, editor.vista.camada, 0)] = t[c]
		var base: String = editor._nome.text.strip_edges().validate_filename().replace(" ", "_")
		nova.nome = (base if base != "" else "peca") + "_parte"
		nova.salvar(editor._pasta().path_join(nova.nome + ".cow.json"))
		_feito("Separada: %s (%d cubinhos)." % [nova.nome, t.size()]))

	_titulo(v, "JUNTAR OUTRA PEÇA")
	var hj := HBoxContainer.new()
	v.add_child(hj)
	_juntar = OptionButton.new()
	_juntar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_juntar.clip_text = true
	hj.add_child(_juntar)
	var s_jx := _spin(-120, 120, 0, 1)
	s_jx.tooltip_text = "Para o lado (cubinhos)"
	hj.add_child(s_jx)
	var s_jy := _spin(-120, 120, 0, 1)
	s_jy.tooltip_text = "Para cima (cubinhos)"
	hj.add_child(s_jy)
	_botao(v, "Juntar", "Põe os cubinhos da outra peça nesta (a cabeça no corpo, a espada na mão)", func() -> void:
		if _juntar.selected < 0 or _juntar.selected >= _arquivos.size():
			return
		var o := Modelo.abrir(_arquivos[_juntar.selected])
		if o == null:
			_feito("Não consegui abrir essa peça.")
			return
		editor.vista.modelo.juntar(o, Vector3i(int(s_jx.value), int(s_jy.value), 0))
		_feito("Juntada: %s." % o.nome))

	_titulo(v, "VARIAÇÕES")
	var s_qt := _linha_num(v, "Quantas", 1, 12, 3, 1)
	var s_cor := _linha_num(v, "Cores mudam (%)", 0, 100, 40, 5)
	var s_for := _linha_num(v, "Forma muda (%)", 0, 100, 30, 5)
	var s_ir := _linha_num(v, "Irregular (%)", 0, 100, 0, 5)
	_botao(v, "Fazer e salvar as variações", "Cópias diferentes desta peça (árvores, pedras, inimigos), salvas como nome_v1, nome_v2...", func() -> void:
		var base: String = editor._nome.text.strip_edges().validate_filename().replace(" ", "_")
		if base == "":
			_feito("Dê um nome à peça antes (caixa ao lado de Salvar).")
			return
		var m: Modelo = editor.vista.modelo
		for i in int(s_qt.value):
			var va := m.variacao(randi(), s_cor.value / 100.0, s_for.value / 100.0, s_ir.value / 100.0)
			va.nome = "%s_v%d" % [base, i + 1]
			va.salvar(editor._pasta().path_join(va.nome + ".cow.json"))
		_listar()
		_feito("%d variações salvas (%s_v1...)." % [int(s_qt.value), base]))


func abrir() -> void:
	_listar()
	popup_centered()


func _listar() -> void:
	_juntar.clear()
	_arquivos.clear()
	var d := DirAccess.open(editor._pasta())
	if d == null:
		return
	var fs := Array(d.get_files()).filter(func(f: String) -> bool: return f.ends_with(".cow.json"))
	fs.sort()
	for f: String in fs:
		_arquivos.append(editor._pasta().path_join(f))
		_juntar.add_item(f.trim_suffix(".cow.json"))


func _so() -> int:
	return editor.vista.tinta if _afeta.selected == 1 else -1


func _feito(texto: String) -> void:
	editor.vista._suja = true
	editor._atualizar()
	editor._avisar(texto + "  (Ctrl + Z desfaz)")


func _titulo(pai: Control, t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("f0b34a"))
	pai.add_child(l)


func _rotulo(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color("8d826f"))
	return l


func _spin(de: float, ate: float, valor: float, passo: float) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.value = valor
	s.custom_minimum_size.x = 76
	return s


func _linha_num(pai: Control, nome: String, de: float, ate: float, valor: float, passo: float) -> SpinBox:
	var h := HBoxContainer.new()
	pai.add_child(h)
	var l := _rotulo(nome)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var s := _spin(de, ate, valor, passo)
	h.add_child(s)
	return s


func _botao(pai: Control, texto: String, dica: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(f)
	pai.add_child(b)
	return b
