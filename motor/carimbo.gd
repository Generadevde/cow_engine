class_name CowCarimbo
## Carimbos: um conjunto de coisas (e, se quiser, o chão) guardado de uma área do mundo para pôr
## de uma vez em outro lugar: uma casa mobiliada, uma vila, um acampamento, uma ponte.
## Ao pôr, pode girar, mudar de tamanho e variar (girar ao acaso, faltar coisas, tamanhos diferentes),
## então cada carimbada pode sair diferente.
##
## Carimbo: {"id", "nome", "tam": [largura, fundo], "entidades": [{modelo, nome, props (posicao relativa ao canto)}],
##           "terreno": {} ou a região copiada, "variar": {"girar_tudo", "faltar", "tamanho"}}

static func novo(id: String, nome: String, entidades: Array, tam: Vector2, terreno := {}) -> Dictionary:
	return {"id": id, "nome": nome, "tam": [tam.x, tam.y], "entidades": entidades, "terreno": terreno,
		"variar": {"girar_tudo": false, "faltar": 0.0, "tamanho": 0.0}}


## As coisas que o carimbo põe com o meio em "centro" (x, z), girado "giro" graus e com "escala".
## semente decide as variações (a mesma semente dá o mesmo resultado, para a prévia bater).
static func planejar(c: Dictionary, centro: Vector2, giro: float, escala := 1.0, semente := 1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var var_: Dictionary = c.get("variar", {})
	if bool(var_.get("girar_tudo", false)):
		giro += rng.randi_range(0, 3) * 90.0
	var t: Array = c.get("tam", [1.0, 1.0])
	var meio := Vector2(float(t[0]), float(t[1])) * 0.5
	var a := deg_to_rad(giro)
	var r := []
	for e0: Dictionary in c.get("entidades", []):
		if rng.randf() < float(var_.get("faltar", 0.0)):
			continue
		var e: Dictionary = CowTipos.de_json(CowTipos.para_json(e0))
		var props: Dictionary = e.get("props", {})
		var p: Vector3 = props.get("posicao", Vector3.ZERO)
		var rel := (Vector2(p.x, p.z) - meio) * escala
		var rot := Vector2(rel.x * cos(a) + rel.y * sin(a), -rel.x * sin(a) + rel.y * cos(a))
		props["posicao"] = Vector3(centro.x + rot.x, p.y * escala, centro.y + rot.y)
		props["giro"] = fposmod(float(props.get("giro", 0.0)) + giro, 360.0)
		var tam := float(props.get("tamanho", 1.0)) * escala * (1.0 + rng.randf_range(-1.0, 1.0) * float(var_.get("tamanho", 0.0)))
		if not is_equal_approx(tam, 1.0):
			props["tamanho"] = snappedf(tam, 0.01)
		e["props"] = props
		r.append(e)
	return r


## Os 4 cantos (x, z) do carimbo posto, para desenhar o contorno.
static func cantos(c: Dictionary, centro: Vector2, giro: float, escala := 1.0) -> Array:
	var t: Array = c.get("tam", [1.0, 1.0])
	var meio := Vector2(float(t[0]), float(t[1])) * 0.5 * escala
	var a := deg_to_rad(giro)
	var r := []
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var rel := k * meio
		r.append(centro + Vector2(rel.x * cos(a) + rel.y * sin(a), -rel.x * sin(a) + rel.y * cos(a)))
	return r
