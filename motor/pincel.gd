class_name CowPincel
## Pincéis de coisas (fábrica de pincéis do espaço Mundo). Um pincel espalha elementos (modelos)
## com chance, tamanho e giro variados, respeitando distância mínima, inclinação, altura e o
## tipo de chão, e pode pintar o chão. Opcionalmente uma caixinha decide ponto por ponto.
##
## Os pontos candidatos vêm de uma grade presa ao mundo, com sorteio fixo por casa: passar o
## pincel duas vezes no mesmo lugar não empilha coisas, e a prévia mostra exatamente o que vai sair.

static func novo(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "descricao": "", "densidade": 0.25, "espaco": 1.5, "semente": randi() % 100000,
		"chao": -1, "chao_mistura": 0.5, "na_agua": false, "inclinacao_max": 0.7, "altura_min": -100.0, "altura_max": 100.0,
		"so_chao": [], "caixinha": "", "agrupar": 0.0, "grupo_tamanho": 8.0, "agua_min": 0.0, "agua_max": 0.0,
		"elementos": [elemento("")]}


static func elemento(modelo: String) -> Dictionary:
	return {"modelo": modelo, "chance": 1.0, "tamanho_min": 0.85, "tamanho_max": 1.15, "girar": true, "altura": 0.0}


static func _h(i: int, j: int, s: int) -> float:
	var n := (i * 73856093) ^ (j * 19349663) ^ (s * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffffff) / float(0x1000000)


## Os pontos (x, z) que o pincel tenta usar dentro de um círculo, com o sorteio de cada um (0 a 1).
## Devolve [[Vector2, sorteio], ...].
static func candidatos(p: Dictionary, centro: Vector3, raio: float) -> Array:
	var dens := maxf(float(p.get("densidade", 0.25)), 0.0001)
	var esp := maxf(float(p.get("espaco", 1.5)), 0.1)
	var passo := maxf(esp, 1.0 / sqrt(dens))
	var chance_casa := clampf(dens * passo * passo, 0.0, 1.0)
	var s := int(p.get("semente", 1))
	var r := []
	var i0 := int(floor((centro.x - raio) / passo))
	var i1 := int(ceil((centro.x + raio) / passo))
	var j0 := int(floor((centro.z - raio) / passo))
	var j1 := int(ceil((centro.z + raio) / passo))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if _h(i, j, s) > chance_casa:
				continue
			var pt := Vector2((i + 0.15 + 0.7 * _h(i, j, s + 1)) * passo, (j + 0.15 + 0.7 * _h(i, j, s + 2)) * passo)
			if pt.distance_to(Vector2(centro.x, centro.z)) <= raio:
				r.append([pt, _h(i, j, s + 3)])
	return r


## Se um ponto passa nas condições do pincel (inclinação, altura, chão).
static func pode(p: Dictionary, t: CowTerreno, pt: Vector2) -> bool:
	if t == null:
		return true
	if not t.dentro(pt.x, pt.y):
		return false
	var tipo := t.tipo_em(pt.x, pt.y)
	if tipo == CowTerreno.AGUA and not bool(p.get("na_agua", false)):
		return false
	var so: Array = p.get("so_chao", [])
	if not so.is_empty() and not so.has(float(tipo)) and not so.has(tipo):
		return false
	if t.inclinacao_em(pt.x, pt.y) > float(p.get("inclinacao_max", 0.7)):
		return false
	var h := t.altura_em(pt.x, pt.y)
	if h < float(p.get("altura_min", -100.0)) or h > float(p.get("altura_max", 100.0)):
		return false
	# em grupos: um ruído largo decide onde há mato (bosques, moitas) e onde fica aberto
	var ag := float(p.get("agrupar", 0.0))
	if ag > 0.0:
		var tam := maxf(float(p.get("grupo_tamanho", 8.0)), 1.0)
		if _ruido(pt / tam, int(p.get("semente", 1)) + 911) < ag * 0.75:
			return false
	# perto ou longe da água
	var amin := float(p.get("agua_min", 0.0))
	var amax := float(p.get("agua_max", 0.0))
	if amin > 0.0 or amax > 0.0:
		var d := distancia_agua(t, pt, maxf(amin, amax) + 1.0)
		if amin > 0.0 and d < amin:
			return false
		if amax > 0.0 and d > amax:
			return false
	return true


## Ruído suave (0 a 1) preso ao mundo, para os grupos.
static func _ruido(p: Vector2, s: int) -> float:
	var i := Vector2i(floori(p.x), floori(p.y))
	var f := p - Vector2(i)
	f = f * f * (Vector2.ONE * 3.0 - f * 2.0)
	var a := _h(i.x, i.y, s)
	var b := _h(i.x + 1, i.y, s)
	var c := _h(i.x, i.y + 1, s)
	var d := _h(i.x + 1, i.y + 1, s)
	return lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)


## A distância (metros) até a água mais perto, procurando até "ate" metros (ate + 1 se não achou).
static func distancia_agua(t: CowTerreno, pt: Vector2, ate: float) -> float:
	if t.tipo_em(pt.x, pt.y) == CowTerreno.AGUA or t.liquido_em(pt.x, pt.y) != "":
		return 0.0
	var passo := maxf(t.cel, 0.5)
	var melhor := ate + 1.0
	var n := int(ceil(ate / passo))
	for r in range(1, n + 1):
		if float(r - 1) * passo >= melhor:
			break
		for k in range(-r, r + 1):
			for q: Vector2 in [Vector2(k, -r), Vector2(k, r), Vector2(-r, k), Vector2(r, k)]:
				var x := pt.x + q.x * passo
				var z := pt.y + q.y * passo
				if t.dentro(x, z) and (t.tipo_em(x, z) == CowTerreno.AGUA or t.liquido_em(x, z) != ""):
					melhor = minf(melhor, Vector2(q.x, q.y).length() * passo)
	return melhor


## Escolhe um elemento pelo peso de chance, usando o sorteio u (0 a 1).
static func escolher(p: Dictionary, u: float) -> Dictionary:
	var els: Array = p.get("elementos", [])
	var total := 0.0
	for e: Dictionary in els:
		if str(e.get("modelo", "")) != "":
			total += maxf(float(e.get("chance", 1.0)), 0.0)
	if total <= 0.0:
		return {}
	var x := u * total
	for e: Dictionary in els:
		if str(e.get("modelo", "")) == "":
			continue
		x -= maxf(float(e.get("chance", 1.0)), 0.0)
		if x <= 0.0:
			return e
	return els.back()


## O que o pincel poria agora (sem mexer no mundo): [{"modelo", "props"}]. "entidades" são as que
## já existem no mundo (para respeitar a distância mínima). sim (opcional) roda a caixinha do pincel.
static func planejar(projeto: CowProjeto, p: Dictionary, t: CowTerreno, entidades: Array, centro: Vector3, raio: float, sim: CowSim = null) -> Array:
	var esp := maxf(float(p.get("espaco", 1.5)), 0.0)
	var grade := {}
	var cel := maxf(esp, 0.5)
	for e: Dictionary in entidades:
		var pos: Variant = e.get("props", {}).get("posicao")
		if pos is Vector3 and Vector2(pos.x, pos.z).distance_to(Vector2(centro.x, centro.z)) <= raio + esp + 1.0:
			var k := Vector2i(floori(pos.x / cel), floori(pos.z / cel))
			if not grade.has(k):
				grade[k] = []
			grade[k].append(Vector2(pos.x, pos.z))
	var r := []
	var cx: CowGrafo = projeto.caixinhas.get(str(p.get("caixinha", ""))) if projeto else null
	for c: Array in candidatos(p, centro, raio):
		var pt: Vector2 = (c[0] as Vector2).snapped(Vector2(0.01, 0.01))
		var u: float = c[1]
		if not pode(p, t, pt):
			continue
		var perto := false
		var k0 := Vector2i(floori(pt.x / cel), floori(pt.y / cel))
		for dj in range(-1, 2):
			for di in range(-1, 2):
				for q: Vector2 in grade.get(k0 + Vector2i(di, dj), []):
					if q.distance_to(pt) < esp:
						perto = true
		if perto:
			continue
		var el := escolher(p, u)
		if el.is_empty():
			continue
		var modelo := str(el["modelo"])
		var a := float(el.get("tamanho_min", 1.0))
		var b := float(el.get("tamanho_max", 1.0))
		var tam := lerpf(a, b, fposmod(u * 7.31, 1.0))
		var giro := fposmod(u * 9173.0, 360.0) if bool(el.get("girar", true)) else 0.0
		if cx and sim:
			var dec := rodar_caixinha(sim, cx, pt, t)
			if dec.get("colocar") == false:
				continue
			if dec.get("modelo") is String and str(dec["modelo"]) != "":
				modelo = str(dec["modelo"])
			if dec.get("tamanho") is float:
				tam *= float(dec["tamanho"])
			if dec.get("giro") is float:
				giro = float(dec["giro"])
		var props := {"posicao": Vector3(pt.x, float(el.get("altura", 0.0)), pt.y)}
		if not is_equal_approx(tam, 1.0):
			props["tamanho"] = snappedf(tam, 0.01)
		if giro != 0.0:
			props["giro"] = snappedf(giro, 0.1)
		r.append({"modelo": modelo, "nome": "", "props": props})
		var kk := Vector2i(floori(pt.x / cel), floori(pt.y / cel))
		if not grade.has(kk):
			grade[kk] = []
		grade[kk].append(pt)
	return r


## Roda a caixinha de um pincel num ponto. Entradas que ela pode ter: ponto, altura, inclinação, chão.
## Saídas que ela pode dar: colocar (sim/não), modelo (texto), tamanho (número, multiplica), giro.
static func rodar_caixinha(sim: CowSim, cx: CowGrafo, pt: Vector2, t: CowTerreno) -> Dictionary:
	var g := CowGrafo.new()
	g.id = "_pincel"
	var v := {}
	var h := t.altura_em(pt.x, pt.y) if t else 0.0
	for e: Dictionary in cx.entradas:
		var nome := str(e.get("nome", ""))
		match Catalogo.simples(nome):
			"ponto":
				v[nome] = Vector3(pt.x, h, pt.y)
			"altura":
				v[nome] = h
			"inclinacao":
				v[nome] = t.inclinacao_em(pt.x, pt.y) if t else 0.0
			"chao":
				v[nome] = CowTerreno.TIPOS[t.tipo_em(pt.x, pt.y)]["nome"] if t else ""
	var no := g.novo_no("cx:" + cx.id, v)
	var q := CowQuadro.new(g, sim.mundo)
	sim.abortado = false
	sim._passos = 0
	return sim._calcular(q, no, sim.meta(g, no))


## Tira as coisas dos modelos deste pincel dentro do círculo. Devolve quantas tirou.
static func apagar(projeto: CowProjeto, p: Dictionary, entidades: Array, centro: Vector3, raio: float) -> int:
	var modelos := {}
	for e: Dictionary in p.get("elementos", []):
		modelos[projeto.resolver_modelo(str(e.get("modelo", "")))] = true
	var n := 0
	for i in range(entidades.size() - 1, -1, -1):
		var e: Dictionary = entidades[i]
		var pos: Variant = e.get("props", {}).get("posicao")
		if pos is Vector3 and Vector2(pos.x, pos.z).distance_to(Vector2(centro.x, centro.z)) <= raio and modelos.has(projeto.resolver_modelo(str(e.get("modelo", "")))):
			entidades.remove_at(i)
			n += 1
	return n
