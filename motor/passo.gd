class_name CowPasso
extends RefCounted
## O que uma caixinha pronta recebe quando roda: como ler as entradas, devolver saídas e seguir o fluxo.

var sim: CowSim
var q: CowQuadro
var no_id := ""
var no: Dictionary
var m: Dictionary  ## a descrição das portas (CowProjeto.meta)
var lidos := {}  ## para o depurador: o que foi lido em cada entrada


## O valor de uma entrada: do fio, ou o que foi escrito na caixinha, ou o padrão.
func v(nome: String) -> Variant:
	var x: Variant = sim.valor(q, no_id, nome, m)
	if sim.rastrear:
		lidos[nome] = x
	return x


func n(nome: String) -> float:
	return CowTipos.para("num", v(nome))


func t(nome: String) -> String:
	return CowTipos.para("texto", v(nome))


func b(nome: String) -> bool:
	return CowTipos.para("sim_nao", v(nome))


func l(nome: String) -> Array:
	return CowTipos.para("lista", v(nome))


func p(nome: String) -> Vector3:
	return CowTipos.para("ponto", v(nome))


## A entrada como entidade; vazia vira "eu".
func e(nome: String) -> CowEntidade:
	var x: Variant = v(nome)
	if x == null or (x is String and x == ""):
		return q.eu
	return x if x is CowEntidade and x.viva else null


## A entrada tem um fio ligado?
func ligada(nome: String) -> bool:
	return not q.grafo.fonte(no_id, nome).is_empty()


## O texto escrito na caixinha (sem olhar fio).
func escrito(nome: String, padrao: Variant = "") -> Variant:
	return no["v"].get(nome, padrao)


func sai(nome: String, valor: Variant) -> void:
	if not q.saidas.has(no_id):
		q.saidas[no_id] = {}
	q.saidas[no_id][nome] = valor


## Roda agora tudo o que está ligado numa saída de fluxo (usado por "Repetir" e "Para cada").
func seguir(porta: String) -> void:
	sim.correr_porta(q, no_id, porta)


func eu() -> CowEntidade:
	return q.eu


func avisar(texto: String) -> void:
	sim.avisar(texto, q.grafo.id, no_id, q.eu)
