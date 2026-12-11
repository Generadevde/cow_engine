class_name CowDesfazer
extends RefCounted
## Desfazer e refazer por pedaços do projeto, para os espaços que não têm um desfazer próprio
## (Materiais, Efeitos, Som, IA, Conversas, Cenas, Missões). Cada espaço diz quais campos do projeto
## ele mexe; a cada mudança o estado de antes vai para a pilha. Mudanças seguidas (arrastar um
## controle) viram um passo só.

const ESPERA_MS := 700  ## mudanças mais perto que isto juntam num passo
const MAXIMO := 60  ## passos guardados por espaço

## Os campos do projeto que cada espaço mexe.
const CAMPOS := {
	"Materiais": ["materiais", "cores"],
	"Efeitos": ["efeitos"],
	"Som": ["sons", "musicas", "som_opcoes"],
	"IA": ["mentes", "modelos"],
	"conversas": ["conversas"],
	"cenas": ["cenas"],
	"missoes": ["missoes"],
}

var projeto: CowProjeto
var _por := {}  ## chave -> {"base": foto, "pilha": [fotos], "refazer": [fotos], "quando": msec}


func _init(p: CowProjeto = null) -> void:
	projeto = p


## Projeto novo: esquece tudo.
func esquecer(p: CowProjeto) -> void:
	projeto = p
	_por.clear()


func _foto(chave: String) -> Dictionary:
	var f := {}
	for c: String in CAMPOS.get(chave, []):
		var v: Variant = projeto.get(c)
		f[c] = (v as Dictionary).duplicate(true) if v is Dictionary else v
	return f


func _estado(chave: String) -> Dictionary:
	if not _por.has(chave):
		_por[chave] = {"base": _foto(chave), "pilha": [], "refazer": [], "quando": -100000}
	return _por[chave]


## Entrou no espaço: o estado de agora é o ponto de partida (o que mudou em outro lugar não se perde).
func comecar(chave: String) -> void:
	if projeto == null or not CAMPOS.has(chave):
		return
	_estado(chave)["base"] = _foto(chave)


## O espaço mudou alguma coisa: o estado de antes vai para a pilha.
func mudou(chave: String) -> void:
	if projeto == null or not CAMPOS.has(chave):
		return
	var e := _estado(chave)
	var agora := Time.get_ticks_msec()
	var nova := _foto(chave)
	if nova == e["base"]:
		return
	if agora - int(e["quando"]) > ESPERA_MS or (e["pilha"] as Array).is_empty():
		(e["pilha"] as Array).append(e["base"])
		if (e["pilha"] as Array).size() > MAXIMO:
			(e["pilha"] as Array).pop_front()
	e["quando"] = agora
	e["base"] = nova
	(e["refazer"] as Array).clear()


func pode_desfazer(chave: String) -> bool:
	return _por.has(chave) and not (_por[chave]["pilha"] as Array).is_empty()


func pode_refazer(chave: String) -> bool:
	return _por.has(chave) and not (_por[chave]["refazer"] as Array).is_empty()


## Volta um passo. Devolve se voltou.
func desfazer(chave: String) -> bool:
	if not pode_desfazer(chave):
		return false
	var e: Dictionary = _por[chave]
	(e["refazer"] as Array).append(_foto(chave))
	var f: Dictionary = (e["pilha"] as Array).pop_back()
	_por_foto(f)
	e["base"] = _foto(chave)
	e["quando"] = -100000
	return true


## Refaz o passo desfeito. Devolve se refez.
func refazer(chave: String) -> bool:
	if not pode_refazer(chave):
		return false
	var e: Dictionary = _por[chave]
	(e["pilha"] as Array).append(_foto(chave))
	var f: Dictionary = (e["refazer"] as Array).pop_back()
	_por_foto(f)
	e["base"] = _foto(chave)
	e["quando"] = -100000
	return true


## Põe a foto de volta no projeto sem trocar os dicionários de cima (quem guarda referência a eles,
## como o catálogo de materiais, continua certo).
func _por_foto(f: Dictionary) -> void:
	for c: String in f:
		var atual: Variant = projeto.get(c)
		if atual is Dictionary and f[c] is Dictionary:
			(atual as Dictionary).clear()
			(atual as Dictionary).merge((f[c] as Dictionary).duplicate(true))
		else:
			projeto.set(c, f[c])
