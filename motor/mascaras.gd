class_name CowMascaras
## Pintar o chão por regras (máscaras). Cada regra pinta um tipo de chão onde TODAS as condições dela
## batem: altura, inclinação, distância até a água, manchas (um ruído largo, preso ao mundo), bioma e
## "só sobre" alguns chãos. A borda de cada condição é sorteada casa a casa ("borda", em metros), para a
## passagem de um chão para o outro não ser uma linha reta. As regras valem em ordem: a de baixo
## pinta por cima da de cima. A água nunca é repintada (a não ser que "sobre" diga Água).
##
## Ficam no mundo ("chao_regras"); o espaço Mundo aplica no mundo todo, e a caixinha
## "Pintar o chão pelas regras" aplica durante a geração.

static func regra(tipo := 1) -> Dictionary:
	return {"tipo": tipo, "ativa": true, "altura_min": -100.0, "altura_max": 100.0, "inclinacao_min": 0.0, "inclinacao_max": 9.0,
		"agua_min": 0.0, "agua_max": 0.0, "manchas": 1.0, "manchas_tamanho": 6.0, "sobre": [], "bioma": "", "borda": 0.6, "semente": 1}


## Conjuntos prontos para começar: [nome, explicação, regras].
static func prontas() -> Array:
	var areia := regra(2)
	areia.merge({"agua_max": 2.0, "borda": 0.8}, true)
	var escura := regra(5)
	escura.merge({"agua_max": 7.0, "sobre": [0], "borda": 1.5, "manchas": 0.7, "manchas_tamanho": 4.0}, true)
	var terra := regra(1)
	terra.merge({"manchas": 0.18, "manchas_tamanho": 5.0, "sobre": [0], "semente": 7}, true)
	var pedra := regra(3)
	pedra.merge({"inclinacao_min": 0.9, "borda": 0.4}, true)
	var neve := regra(6)
	neve.merge({"altura_min": 14.0, "borda": 1.5}, true)
	var seca := regra(1)
	seca.merge({"agua_min": 12.0, "manchas": 0.45, "manchas_tamanho": 8.0, "sobre": [0], "semente": 3}, true)
	var areia2 := regra(2)
	areia2.merge({"manchas": 0.5, "manchas_tamanho": 7.0, "sobre": [1], "semente": 5}, true)
	return [
		["Natural", "Areia na beira da água, grama escura perto dela, manchas de terra, pedra nas encostas e neve no alto", [areia, escura, terra, pedra, neve]],
		["Seco", "Muita terra longe da água, areia em manchas e pedra nas encostas", [seca, areia2, pedra.duplicate()]],
		["Só encostas de pedra", "Pinta pedra onde o chão é íngreme", [pedra.duplicate()]],
	]


static func _h(i: int, j: int, s: int) -> float:
	var k := (i * 73856093) ^ (j * 19349663) ^ (s * 83492791)
	k = (k ^ (k >> 13)) * 1274126177
	k = k ^ (k >> 16)
	return float(k & 0xffffff) / float(0x1000000)


static func _ruido(p: Vector2, s: int) -> float:
	var i := Vector2i(floori(p.x), floori(p.y))
	var f := p - Vector2(i)
	f = f * f * (Vector2.ONE * 3.0 - f * 2.0)
	return lerpf(lerpf(_h(i.x, i.y, s), _h(i.x + 1, i.y, s), f.x), lerpf(_h(i.x, i.y + 1, s), _h(i.x + 1, i.y + 1, s), f.x), f.y)


## Distância (metros) de cada casa até a água mais perto (casas a partir da água, 8 vizinhas).
static func distancias_agua(t: CowTerreno) -> PackedFloat32Array:
	var n := t.n
	var d := PackedFloat32Array()
	d.resize(n * n)
	d.fill(1.0e9)
	var fila: Array[int] = []
	for k in n * n:
		if t.chao[k] == CowTerreno.AGUA:
			d[k] = 0.0
			fila.append(k)
	# duas passadas (chanfro 3-4): rápido e quase redondo
	for passada in 2:
		var ordem := range(n * n) if passada == 0 else range(n * n - 1, -1, -1)
		for k: int in ordem:
			var i := k % n
			var j := k / n
			var melhor := d[k]
			for o: Array in ([[-1, 0, 1.0], [0, -1, 1.0], [-1, -1, 1.4142], [1, -1, 1.4142]] if passada == 0 else [[1, 0, 1.0], [0, 1, 1.0], [1, 1, 1.4142], [-1, 1, 1.4142]]):
				var i2: int = i + int(o[0])
				var j2: int = j + int(o[1])
				if i2 >= 0 and j2 >= 0 and i2 < n and j2 < n:
					melhor = minf(melhor, d[j2 * n + i2] + float(o[2]))
			d[k] = melhor
	for k in n * n:
		d[k] *= t.cel
	return d


## Aplica as regras no chão (no retângulo "area" do mundo, ou no chão todo). Devolve quantas casas mudaram.
static func aplicar(t: CowTerreno, regras: Array, area := Rect2()) -> int:
	if t == null or regras.is_empty():
		return 0
	var precisa_agua := false
	for r: Dictionary in regras:
		if bool(r.get("ativa", true)) and (float(r.get("agua_min", 0.0)) > 0.0 or float(r.get("agua_max", 0.0)) > 0.0):
			precisa_agua = true
	var dist := distancias_agua(t) if precisa_agua else PackedFloat32Array()
	var mudou := 0
	var n := t.n
	for j in n:
		for i in n:
			var k := j * n + i
			var p := Vector2(t.canto.x + (i + 0.5) * t.cel, t.canto.y + (j + 0.5) * t.cel)
			if area.has_area() and not area.has_point(p):
				continue
			var tipo := int(t.chao[k])
			var novo := tipo
			var h := -1.0e9
			var inc := -1.0
			for r: Dictionary in regras:
				if not bool(r.get("ativa", true)):
					continue
				var sobre: Array = r.get("sobre", [])
				if novo == CowTerreno.AGUA and not (sobre.has(CowTerreno.AGUA) or sobre.has(float(CowTerreno.AGUA))):
					continue
				if not sobre.is_empty() and not sobre.has(novo) and not sobre.has(float(novo)):
					continue
				var s := int(r.get("semente", 1))
				var borda := maxf(float(r.get("borda", 0.6)), 0.0)
				var jit := (_h(i, j, s + 101) - 0.5) * 2.0 * borda  # a beira sorteada, em metros
				if h < -1.0e8:
					h = t.altura_em(p.x, p.y)
				if h + jit < float(r.get("altura_min", -100.0)) or h + jit > float(r.get("altura_max", 100.0)):
					continue
				var i_min := float(r.get("inclinacao_min", 0.0))
				var i_max := float(r.get("inclinacao_max", 9.0))
				if i_min > 0.0 or i_max < 9.0:
					if inc < 0.0:
						inc = t.inclinacao_em(p.x, p.y)
					var ji := jit * 0.25
					if inc + ji < i_min or inc + ji > i_max:
						continue
				var a_min := float(r.get("agua_min", 0.0))
				var a_max := float(r.get("agua_max", 0.0))
				if (a_min > 0.0 or a_max > 0.0) and dist.size() == n * n:
					var da := dist[k]
					if a_min > 0.0 and da + jit < a_min:
						continue
					if a_max > 0.0 and da + jit > a_max:
						continue
				var man := float(r.get("manchas", 1.0))
				if man < 1.0:
					var tam := maxf(float(r.get("manchas_tamanho", 6.0)), 1.0)
					var nz := _ruido(p / tam, s) * 0.75 + _ruido(p / (tam * 0.35), s + 3) * 0.25
					if nz + (_h(i, j, s + 7) - 0.5) * 0.08 * borda > man:
						continue
				var bi := str(r.get("bioma", ""))
				if bi != "" and t.bioma_em(p.x, p.y) != bi:
					continue
				novo = int(r.get("tipo", 1))
			if novo != tipo:
				t.chao[k] = novo
				if tipo == CowTerreno.AGUA and t.liquido.size() == n * n:
					t.liquido[k] = 0
				mudou += 1
	return mudou
