class_name CowGrafo
extends RefCounted
## Um desenho de caixinhas ligadas por fios. Serve para duas coisas:
## - "regra": fica presa num modelo de entidade e reage a eventos;
## - "caixinha": uma caixinha nova feita de outras caixinhas, que pode ser usada em qualquer regra.
##
## Cada nó: {"op": "mat.somar", "v": {porta: valor digitado}, "pos": [x, y]}
## Cada fio: [de_no, de_porta, para_no, para_porta]. Fio de fluxo chega na porta ">".

var id := ""
var nome := ""
var tipo := "regra"  ## "regra" ou "caixinha"
var descricao := ""
var nos := {}
var fios: Array = []
var notas: Array = []  ## comentários soltos no quadro: [{"texto", "pos", "tam"}]
var grupos: Array = []  ## caixinhas juntas numa moldura com nome: [{"id", "nome", "nos": [ids], "recolhido"}]

# Só para caixinhas personalizadas
var categoria := "Minhas caixinhas"
var cor := Color(0.55, 0.75, 0.62)
var icone := ""
var entradas: Array = []  ## [{"nome", "tipo", "padrao"}]
var saidas: Array = []  ## [{"nome", "tipo"}]
var fluxo := true  ## tem fio de fluxo (é uma ação) ou não (é um cálculo)
var fluxo_saidas: Array = ["depois"]  ## os nomes das saídas de fluxo
var versao := 1

var cache := {}  ## no_id -> descrição das portas (preenchido por quem roda; some ao editar)
var _dado := {}  ## para_no -> {porta: [no, porta]}
var _fluxo := {}  ## de_no -> {porta: [no, no, ...]}
const _NADA := {}
const _VAZIA := []
var _proximo := 1


func indexar() -> void:
	_dado.clear()
	_fluxo.clear()
	cache.clear()
	for f: Array in fios:
		if f[3] == ">":
			if not _fluxo.has(f[0]):
				_fluxo[f[0]] = {}
			if not _fluxo[f[0]].has(f[1]):
				_fluxo[f[0]][f[1]] = []
			_fluxo[f[0]][f[1]].append(f[2])
		else:
			if not _dado.has(f[2]):
				_dado[f[2]] = {}
			_dado[f[2]][f[3]] = [f[0], f[1]]
	for k: String in nos:
		if k.begins_with("n") and k.substr(1).is_valid_int():
			_proximo = maxi(_proximo, k.substr(1).to_int() + 1)


## De onde vem o valor desta entrada (ou [] se ela não tem fio).
func fonte(no_id: String, porta: String) -> Array:
	return _dado.get(no_id, _NADA).get(porta, _VAZIA)


## Para onde vai esta saída de fluxo.
func alvos(no_id: String, porta: String) -> Array:
	return _fluxo.get(no_id, _NADA).get(porta, _VAZIA)


func novo_no(op: String, v := {}, pos := Vector2.ZERO) -> String:
	var k := "n%d" % _proximo
	_proximo += 1
	nos[k] = {"op": op, "v": v.duplicate(true), "pos": [pos.x, pos.y]}
	return k


func ligar(de_no: String, de_porta: String, para_no: String, para_porta: String) -> void:
	if para_porta != ">":
		desligar_entrada(para_no, para_porta)
	for f: Array in fios:
		if f[0] == de_no and f[1] == de_porta and f[2] == para_no and f[3] == para_porta:
			return
	fios.append([de_no, de_porta, para_no, para_porta])
	indexar()


func desligar(de_no: String, de_porta: String, para_no: String, para_porta: String) -> void:
	fios = fios.filter(func(f: Array) -> bool: return not (f[0] == de_no and f[1] == de_porta and f[2] == para_no and f[3] == para_porta))
	indexar()


func desligar_entrada(no_id: String, porta: String) -> void:
	fios = fios.filter(func(f: Array) -> bool: return not (f[2] == no_id and f[3] == porta))
	indexar()


func apagar_no(no_id: String) -> void:
	nos.erase(no_id)
	fios = fios.filter(func(f: Array) -> bool: return f[0] != no_id and f[2] != no_id)
	indexar()


## Os ids das caixinhas personalizadas usadas aqui dentro.
func usa() -> Array:
	var r := []
	for k: String in nos:
		var op: String = nos[k]["op"]
		if op.begins_with("cx:") and not r.has(op.substr(3)):
			r.append(op.substr(3))
	return r


func copia() -> CowGrafo:
	return CowGrafo.de_json(para_json())


func para_json() -> Dictionary:
	var d := {"formato": 1, "id": id, "nome": nome, "tipo": tipo, "descricao": descricao,
		"nos": CowTipos.para_json(nos), "fios": fios.duplicate(true), "notas": notas.duplicate(true)}
	if not grupos.is_empty():
		d["grupos"] = grupos.duplicate(true)
	if tipo == "caixinha":
		d["categoria"] = categoria
		d["cor"] = cor.to_html(false)
		d["icone"] = icone
		d["entradas"] = CowTipos.para_json(entradas)
		d["saidas"] = saidas.duplicate(true)
		d["fluxo"] = fluxo
		d["fluxo_saidas"] = fluxo_saidas.duplicate()
		d["versao"] = versao
		d["usa"] = usa()
	return d


static func de_json(d: Dictionary) -> CowGrafo:
	var g := CowGrafo.new()
	g.id = str(d.get("id", ""))
	g.nome = str(d.get("nome", g.id))
	g.tipo = str(d.get("tipo", "regra"))
	g.descricao = str(d.get("descricao", ""))
	g.nos = CowTipos.de_json(d.get("nos", {}))
	for k: String in g.nos:
		var n: Dictionary = g.nos[k]
		if not n.has("v"):
			n["v"] = {}
		if not n.has("pos"):
			n["pos"] = [0, 0]
	g.fios = []
	for f in d.get("fios", []):
		g.fios.append([str(f[0]), str(f[1]), str(f[2]), str(f[3])])
	g.notas = d.get("notas", []).duplicate(true)
	g.grupos = (d.get("grupos", []) as Array).duplicate(true)
	g.categoria = str(d.get("categoria", "Minhas caixinhas"))
	g.cor = Color.html(str(d.get("cor", "8cbf9e")))
	g.icone = str(d.get("icone", ""))
	g.entradas = CowTipos.de_json(d.get("entradas", []))
	g.saidas = d.get("saidas", []).duplicate(true)
	g.fluxo = bool(d.get("fluxo", true))
	g.fluxo_saidas = Array(d.get("fluxo_saidas", ["depois"]))
	g.versao = int(d.get("versao", 1))
	g.indexar()
	return g
