class_name CowQuadro
extends RefCounted
## Uma execução de um grafo: para quem ela roda, o que cada caixinha já devolveu e os valores guardados.
## Quando uma caixinha personalizada é usada, abre-se um quadro novo "dentro" do quadro de quem chamou.

var grafo: CowGrafo
var eu: CowEntidade
var saidas := {}  ## no_id -> {porta: valor}
var vars := {}  ## "Guardar valor"
var pai: CowQuadro = null
var no_pai := ""  ## a caixinha, no grafo de quem chamou
var profundidade := 0
var interromper := false


func _init(g: CowGrafo, e: CowEntidade) -> void:
	grafo = g
	eu = e
