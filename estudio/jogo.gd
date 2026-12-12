class_name CowModoJogo
extends Control
## O jogo sozinho, sem o Studio em volta: o que um jogo exportado abre. Procura o projeto em
## "--jogo=<pasta>" (na linha de comando), ou em res://jogo (quando exportado), e começa no mundo inicial.

var jogar: CowJogar
var _aviso: Label
var _esc_ate := 0.0


func _ready() -> void:
	theme = CowTema.criar()
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var pasta := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--jogo="):
			pasta = a.substr(7)
	if pasta == "" and FileAccess.file_exists("res://jogo/projeto.cow.json"):
		pasta = "res://jogo"
	var p := CowProjeto.abrir(ProjectSettings.globalize_path(pasta) if pasta.begins_with("res://") else pasta) if pasta != "" else null
	if p == null:
		var l := CowTema.rotulo("Não achei o jogo. Abra com --jogo=<pasta do projeto>.", 20)
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		add_child(l)
		return
	get_window().title = p.nome
	jogar = CowJogar.new()
	jogar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(jogar)
	jogar.parou.connect(_esc)
	jogar.recomecar.connect(func() -> void: jogar.comecar(p, p.mundo_inicial))
	jogar.comecar(p, p.mundo_inicial)
	_aviso = CowTema.rotulo("", 18, CowTema.AMBAR)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso.position.y = 20
	add_child(_aviso)


func _esc() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < _esc_ate:
		get_tree().quit()
		return
	_esc_ate = agora + 2.0
	_aviso.text = "Esc de novo para sair"


func _process(_d: float) -> void:
	if _aviso and Time.get_ticks_msec() / 1000.0 > _esc_ate:
		_aviso.text = ""
