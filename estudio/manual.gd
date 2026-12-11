class_name CowManual
extends PanelContainer
## O Manual dentro do Studio: fica do lado direito enquanto você trabalha (as páginas ensinam pelo que
## se quer fazer, os botões ▸ abrem a ferramenta citada). F1 abre a página do espaço aberto.

signal fechou

var studio: Node  ## CowStudio (para abrir espaços, demonstrações, o tutorial e a Lógica)
var _texto: RichTextLabel
var _busca: LineEdit
var _avancado: CheckBox
var _historico: Array = []  ## páginas vistas (para Voltar)
var _atual := "inicio"


func _ready() -> void:
	add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL, CowTema.AMBAR, 12, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 4)
	vb.add_child(topo)
	topo.add_child(CowTema.rotulo("Manual", 17, CowTema.AMBAR))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(esp)
	var bv := CowTema.botao("‹ Voltar", "Volta para a página de antes")
	bv.pressed.connect(voltar)
	topo.add_child(bv)
	var bi := CowTema.botao("Começo", "As páginas por objetivo")
	bi.pressed.connect(func() -> void: abrir("inicio"))
	topo.add_child(bi)
	var bf := CowTema.botao("✕", "Fechar o Manual (F1 abre de novo)")
	bf.pressed.connect(fechar)
	topo.add_child(bf)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Procurar: pular, vida em cima da cabeça, chuva, inventário…"
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(func(t: String) -> void:
		if t.strip_edges().length() >= 2:
			_mostrar_busca(t)
		elif t.strip_edges() == "":
			_mostrar(_atual))
	vb.add_child(_busca)
	_avancado = CheckBox.new()
	_avancado.text = "Mostrar o avançado"
	_avancado.tooltip_text = "As partes avançadas: detalhes de como funciona, números, limites e jeitos mais livres de fazer"
	_avancado.toggled.connect(func(_on: bool) -> void: _mostrar(_atual))
	vb.add_child(_avancado)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.selection_enabled = true
	_texto.meta_underlined = false
	_texto.add_theme_font_size_override("normal_font_size", 14)
	_texto.add_theme_font_size_override("bold_font_size", 14)
	_texto.add_theme_constant_override("line_separation", 3)
	_texto.meta_clicked.connect(_clicou)
	vb.add_child(_texto)
	_mostrar("inicio")


## Abre uma página (ou "caixinha:<op>").
func abrir(id: String) -> void:
	if id != _atual:
		_historico.append(_atual)
		if _historico.size() > 50:
			_historico.pop_front()
	_busca.text = ""
	_mostrar(id)


func voltar() -> void:
	if _historico.is_empty():
		_mostrar("inicio")
		return
	_busca.text = ""
	_mostrar(_historico.pop_back())


func fechar() -> void:
	fechou.emit()
	queue_free()


func pagina_atual() -> String:
	return _atual


func _mostrar(id: String) -> void:
	_atual = id
	_texto.text = CowManualPaginas.bbcode(id, _avancado.button_pressed)
	_texto.scroll_to_line(0)


func _mostrar_busca(t: String) -> void:
	_texto.text = CowManualPaginas.bbcode_busca(t)
	_texto.scroll_to_line(0)


func _clicou(meta: Variant) -> void:
	var m := str(meta)
	var i := m.find(":")
	var tipo := m.substr(0, i) if i >= 0 else m
	var arg := m.substr(i + 1) if i >= 0 else ""
	match tipo:
		"pagina":
			abrir(arg)
		"caixinha":
			abrir("caixinha:" + arg)
		"abrir":
			if studio:
				studio.ir_para(arg)
		"demo":
			if studio:
				studio.abrir_demonstracao(arg)
		"tutorial":
			if studio:
				studio.abrir_tutorial()
		"por":
			if studio:
				studio.ir_para("Lógica")
				if not studio.logica.por_caixinha_do_manual(arg):
					studio.avisar("Abra uma regra (ou caixinha) na Lógica primeiro: a caixinha entra no quadro aberto.")
