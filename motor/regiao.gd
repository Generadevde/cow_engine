class_name CowRegiao
## Regiões desenhadas no mapa: áreas com nome, prioridade e propriedades suas (uma cidade, um
## reino, uma zona perigosa, uma floresta mágica). As regras sabem quando alguém entra ou sai e
## podem ler os valores da região. Regiões podem se sobrepor; a de maior prioridade vem primeiro.
##
## Região: {"id", "nome", "forma": "retangulo"|"circulo"|"poligono", "pontos": [[x, z], ...] (retângulo: 2
## cantos; círculo: centro e um ponto da beira), "prioridade", "props": {}, "protegida" (a geração não mexe)}

static func nova(id: String, nome: String, forma: String, pontos: Array) -> Dictionary:
	return {"id": id, "nome": nome, "forma": forma, "pontos": pontos, "prioridade": 0.0, "props": {}, "protegida": false}


static func _pt(v: Variant) -> Vector2:
	if v is Vector2:
		return v
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2.ZERO


static func contem(r: Dictionary, p: Vector2) -> bool:
	var pts: Array = r.get("pontos", [])
	match str(r.get("forma", "retangulo")):
		"circulo":
			if pts.size() < 2:
				return false
			return p.distance_to(_pt(pts[0])) <= _pt(pts[0]).distance_to(_pt(pts[1]))
		"poligono":
			var poly := PackedVector2Array()
			for q in pts:
				poly.append(_pt(q))
			return poly.size() >= 3 and Geometry2D.is_point_in_polygon(p, poly)
		_:
			if pts.size() < 2:
				return false
			var a := _pt(pts[0])
			var b := _pt(pts[1])
			return p.x >= minf(a.x, b.x) and p.x <= maxf(a.x, b.x) and p.y >= minf(a.y, b.y) and p.y <= maxf(a.y, b.y)


## Os nomes das regiões que têm o ponto, da maior prioridade para a menor.
static func em(regioes: Array, p: Vector2) -> Array:
	var r := []
	for x: Dictionary in regioes:
		if contem(x, p):
			r.append(x)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("prioridade", 0.0)) > float(b.get("prioridade", 0.0)))
	return r.map(func(x: Dictionary) -> String: return str(x.get("nome", "")))


static func achar(regioes: Array, nome: String) -> Dictionary:
	var a := Catalogo.simples(nome)
	for x: Dictionary in regioes:
		if Catalogo.simples(str(x.get("nome", ""))) == a or str(x.get("id", "")) == nome:
			return x
	return {}


## O contorno para desenhar (pontos x, z).
static func contorno(r: Dictionary) -> PackedVector2Array:
	var pts: Array = r.get("pontos", [])
	var c := PackedVector2Array()
	match str(r.get("forma", "retangulo")):
		"circulo":
			if pts.size() >= 2:
				var m := _pt(pts[0])
				var raio := m.distance_to(_pt(pts[1]))
				for k in 41:
					var a := k / 40.0 * TAU
					c.append(m + Vector2(cos(a), sin(a)) * raio)
		"poligono":
			for q in pts:
				c.append(_pt(q))
			if c.size() > 0:
				c.append(c[0])
		_:
			if pts.size() >= 2:
				var a := _pt(pts[0])
				var b := _pt(pts[1])
				c = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a])
	return c
