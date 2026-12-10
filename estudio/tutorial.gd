class_name CowTutorial
extends PanelContainer
## "Primeiros passos": um tutorial que acompanha o que você faz no próprio estúdio.
## Cada passo só avança quando você fez de verdade.

signal acabou

var logica: CowLogica
var _passo := 0
var _modelos_antes := {}
var _regras_antes := {}
var _novo_modelo := ""
var _nova_regra := ""
var _texto: Label
var _conta: Label
var _t := 0.0

var PASSOS := [
	["Crie um tipo de coisa para o seu jogo", "Clique em \"+ Modelo\" (em cima, à esquerda). Um modelo é um tipo de coisa: Galinha, Lobo, Vila…"],
	["Dê um nome e uma propriedade", "No painel da direita, troque o nome (ex.: Galinha) e aperte \"+ Propriedade\". Chame a propriedade de fome e aperte Enter."],
	["Crie uma regra para ele", "Com o seu modelo escolhido na lista, aperte \"+ Regra\". Ela já nasce presa nele, com um evento \"Ao nascer\"."],
	["Ponha um relógio", "No quadro do meio, aperte Espaço (ou clique com o botão direito) e procure \"a cada\". Dê dois cliques em \"A cada\"."],
	["Ponha \"Somar à propriedade\"", "Puxe a bolinha branca da direita de \"A cada\" e solte no vazio: aparecem só caixinhas que encaixam. Escolha \"Somar à propriedade\"."],
	["Diga qual propriedade", "Na caixinha \"Somar à propriedade\", escreva fome no campo \"propriedade\" (ou use a setinha ▾) e aperte Enter."],
	["Ponha uma no mundo", "Na lista da esquerda, clique em \"Quem existe no começo\" e aperte \"+ Pôr no começo\". Escolha o seu modelo."],
	["Rode!", "Lá embaixo, aperte ↺ Recomeçar e depois ▶ Rodar. Abra a sua entidade em \"Entidades\" e veja a fome subir. As caixinhas acendem quando rodam."],
]


func _ready() -> void:
	add_theme_stylebox_override("panel", CowTema.caixa(Color("1d2420"), CowTema.AMBAR, 12, 14, 2))
	custom_minimum_size = Vector2(380, 0)
	var vb := VBoxContainer.new()
	add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	_conta = CowTema.rotulo("", 12, CowTema.AMBAR)
	_conta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_conta)
	var pula := CowTema.botao("Pular passo", "Vai para o próximo passo sem fazer este")
	pula.pressed.connect(func() -> void: _avancar())
	hb.add_child(pula)
	var fecha := CowTema.botao("✕", "Fechar os primeiros passos")
	fecha.pressed.connect(func() -> void:
		acabou.emit()
		queue_free())
	hb.add_child(fecha)
	_texto = CowTema.rotulo("", 15)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size.x = 350
	vb.add_child(_texto)
	_modelos_antes = logica.projeto.modelos.duplicate()
	_regras_antes = logica.projeto.regras.duplicate()
	_mostrar()


func _mostrar() -> void:
	if _passo >= PASSOS.size():
		_conta.text = "PRONTO!"
		_texto.text = "Você fez sua primeira mecânica, sem escrever código.\n\nPróximo desafio: ponha um \"Se\" com \"Comparar\" para, quando a fome passar de 10, \"Mostrar no registro\" que a galinha está com fome. Os erros aparecem no painel da direita, explicados."
		return
	_conta.text = "PRIMEIROS PASSOS · %d de %d" % [_passo + 1, PASSOS.size()]
	_texto.text = "%s\n\n%s" % [PASSOS[_passo][0], PASSOS[_passo][1]]


func _avancar() -> void:
	_passo += 1
	_mostrar()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or _passo >= PASSOS.size():
		return
	_t = 0.4
	if _feito(_passo):
		_avancar()


func _feito(i: int) -> bool:
	var p := logica.projeto
	match i:
		0:
			for k in p.modelos:
				if not _modelos_antes.has(k):
					_novo_modelo = k
					return true
		1:
			var m: Dictionary = p.modelos.get(_alvo(), {})
			for pr: Dictionary in m.get("propriedades", []):
				if CowBusca.sem_acento(pr["nome"]) == "fome":
					return true
		2:
			for k in p.regras:
				if not _regras_antes.has(k) and p.modelos.get(_alvo(), {}).get("regras", []).has(k):
					_nova_regra = k
					return true
		3:
			return _tem_no("ev.cada")
		4:
			var g: CowGrafo = p.regras.get(_nova_regra)
			if g:
				for f: Array in g.fios:
					if f[3] == ">" and g.nos.has(f[0]) and g.nos.has(f[2]) and g.nos[f[0]]["op"] == "ev.cada" and g.nos[f[2]]["op"] == "dado.somar":
						return true
		5:
			var g: CowGrafo = p.regras.get(_nova_regra)
			if g:
				for no: Dictionary in g.nos.values():
					if no["op"] == "dado.somar" and CowBusca.sem_acento(str(no["v"].get("propriedade", ""))) == "fome":
						return true
		6:
			for w: Dictionary in p.mundos.values():
				for e: Dictionary in w.get("entidades", []):
					if p.resolver_modelo(str(e.get("modelo", ""))) == _alvo():
						return true
		7:
			var s := logica.lab.sim
			if s:
				for e: CowEntidade in s.todas(_alvo()):
					if CowTipos.para("num", e.props.get("fome", e.props.get("Fome", 0.0))) > 0.0:
						return true
	return false


func _alvo() -> String:
	if _novo_modelo != "":
		return _novo_modelo
	for k in logica.projeto.modelos:
		if k != CowProjeto.MUNDO:
			return k
	return ""


func _tem_no(op: String) -> bool:
	var g: CowGrafo = logica.projeto.regras.get(_nova_regra)
	if g == null:
		return false
	for no: Dictionary in g.nos.values():
		if no["op"] == op:
			return true
	return false
