class_name CowQuadroArvore
extends Control
## O desenho de uma árvore de comportamento (espaço IA): cada nó é uma caixa, os filhos ficam embaixo,
## da esquerda (primeiro) para a direita. Clique escolhe. Com "vis" (o resultado de cada nó, do jogo ou
## do laboratório), pinta o que rodou: verde deu certo, vermelho falhou, âmbar rodando.

signal escolheu(id: int)

const LARG := 134.0
const ALT := 44.0
const VAO_X := 10.0
const VAO_Y := 30.0
const CORES := {
	"seletor": Color("7fb6f2"), "sequencia": Color("86d39a"), "paralelo": Color("5fc9c9"), "aleatorio": Color("c79bff"),
	"pontuacao": Color("f2b84b"), "condicao": Color("e8d28a"), "acao": Color("eef2ed"), "plano": Color("ff9f6b"), "sub": Color("b3bdb6"),
}

var raiz: Dictionary = {}
var escolhido := -1
var vis: Dictionary = {}  ## chave do nó (prefixo + id) -> resultado
var prefixo := ""
var _caixas: Array = []  ## [Rect2, id]


func mostrar(r: Dictionary, pre := "") -> void:
	raiz = r
	prefixo = pre
	_arrumar()
	queue_redraw()


func _arrumar() -> void:
	_caixas.clear()
	if raiz.is_empty():
		custom_minimum_size = Vector2(300, 80)
		return
	var fim := _pos(raiz, 0, 0.0)
	var fundo := 0.0
	for c: Array in _caixas:
		fundo = maxf(fundo, (c[0] as Rect2).end.y)
	custom_minimum_size = Vector2(maxf(fim, 300.0) + 20.0, fundo + 20.0)


## Põe o nó e os filhos; devolve onde acaba (x) a faixa dele.
func _pos(n: Dictionary, prof: int, x0: float) -> float:
	var fs: Array = n.get("filhos", [])
	var y := 10.0 + prof * (ALT + VAO_Y)
	if fs.is_empty():
		_caixas.append([Rect2(x0 + 10.0, y, LARG, ALT), int(n.get("id", 0)), n, prof])
		return x0 + LARG + VAO_X
	var x := x0
	var primeiro := _caixas.size()
	for f: Dictionary in fs:
		x = _pos(f, prof + 1, x)
	# no meio dos filhos diretos
	var cx := 0.0
	var nf := 0
	for i in range(primeiro, _caixas.size()):
		if int(_caixas[i][3]) == prof + 1:
			cx += (_caixas[i][0] as Rect2).get_center().x
			nf += 1
	cx = cx / nf if nf > 0 else x0 + LARG * 0.5
	_caixas.append([Rect2(cx - LARG * 0.5, y, LARG, ALT), int(n.get("id", 0)), n, prof])
	return maxf(x, x0 + LARG + VAO_X)


## Onde está o nó (para rolar até ele).
func rect_de(id: int) -> Rect2:
	return _rect(id)


func _rect(id: int) -> Rect2:
	for c: Array in _caixas:
		if int(c[1]) == id:
			return c[0]
	return Rect2()


func _draw() -> void:
	var fonte := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), CowTema.FUNDO)
	if raiz.is_empty():
		draw_string(fonte, Vector2(14, 30), "Árvore vazia: use \"Começar a árvore\".", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CowTema.SUAVE)
		return
	# as linhas primeiro (de cada nó para os filhos)
	for c: Array in _caixas:
		var r: Rect2 = c[0]
		for f: Dictionary in (c[2] as Dictionary).get("filhos", []):
			var rf := _rect(int(f.get("id", 0)))
			var a := Vector2(r.get_center().x, r.end.y)
			var b := Vector2(rf.get_center().x, rf.position.y)
			var meio := (a.y + b.y) * 0.5
			var cor := _cor_res(prefixo + str(f.get("id", 0)), Color(CowTema.BORDA_FORTE, 1.0))
			draw_polyline(PackedVector2Array([a, Vector2(a.x, meio), Vector2(b.x, meio), b]), cor, 2.0 if vis.has(prefixo + str(f.get("id", 0))) else 1.2)
	for c: Array in _caixas:
		var r: Rect2 = c[0]
		var n: Dictionary = c[2]
		var tipo := str(n.get("tipo", ""))
		var cor_t: Color = CORES.get(tipo, CowTema.APAGADO)
		var k := prefixo + str(c[1])
		var fundo := CowTema.PAINEL_2 if vis.is_empty() or vis.has(k) else CowTema.PAINEL
		draw_rect(r, fundo)
		draw_rect(Rect2(r.position, Vector2(5, r.size.y)), cor_t)
		var borda := _cor_res(k, CowTema.BORDA_FORTE)
		draw_rect(r, borda, false, 2.0 if vis.has(k) else 1.0)
		if int(c[1]) == escolhido:
			draw_rect(r.grow(3), CowTema.DESTAQUE, false, 2.0)
		var tn: String = (CowDecisao.TIPOS.get(tipo, ["?"]) as Array)[0]
		draw_string(fonte, r.position + Vector2(10, 15), tn, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30, 11, Color(cor_t, 0.9))
		draw_string(fonte, r.position + Vector2(10, 33), CowDecisao.nome_no(n), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14, 12, CowTema.TEXTO)
		if vis.has(k):
			var marca: String = {"certo": "✓", "falhou": "✗", "rodando": "…"}.get(str(vis[k]), "")
			draw_string(fonte, Vector2(r.end.x - 18, r.position.y + 15), marca, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, borda)


func _cor_res(k: String, padrao: Color) -> Color:
	match str(vis.get(k, "")):
		"certo":
			return CowTema.VERDE
		"falhou":
			return CowTema.VERMELHO
		"rodando":
			return CowTema.AMBAR
	return padrao


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for c: Array in _caixas:
			if (c[0] as Rect2).has_point(ev.position):
				escolhido = int(c[1])
				queue_redraw()
				escolheu.emit(escolhido)
				accept_event()
				return
