class_name CowEntidade
extends RefCounted
## Qualquer coisa que existe no jogo: pessoa, árvore, vila, espada, reino, uma força invisível.
## Não tem nenhum atributo obrigatório: é só um saco de propriedades com um modelo de origem.

var id := 0
var modelo := ""  ## o id do modelo de entidade de onde ela nasceu
var nome := ""
var props := {}  ## nome da propriedade -> valor
var viva := true
var ouvintes := {}  ## chave do evento -> [[grafo, no_id], ...] (eventos só desta entidade)
var feitos := {}  ## marcas de "só uma vez"
var cel := Vector3i(0x7fffffff, 0, 0)  ## em que casa do índice de espaço ela está
## As animações tocando nela e as partes mexidas pela lógica (veja CowAnimacao). Vazio = parada.
var anim := {}
## A mente dela no jogo: memórias, relações, quem percebe, grupos, notas (veja CowIA). Vazio = nada.
var ia := {}


func rotulo() -> String:
	var n: String = nome if nome != "" else modelo
	return "%s #%d" % [n, id]
