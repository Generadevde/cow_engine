class_name CowArvore
## Gerador de árvores por partes (Peças › Formas e mudanças › Árvore): tronco, raízes, galhos e copa com
## volume, em cubinhos. É uma ferramenta: o resultado vai para a peça aberta e você mexe à vontade.
##
## Parâmetros (todos em cubinhos, menos os de 0 a 1):
##   forma: "redonda", "pinheiro", "choupo" (alta e fina), "chorao", "arbusto", "palmeira" ou "seca"
##   altura, tronco (raio na base), galhos (quantos), copa (raio da copa), irregular (0 a 1),
##   raizes (sim/não), semente, e os valores (material * 64 + tinta) de tronco, copa e copa2 (a segunda
##   cor da copa, em manchas); frutos e flores (0 a 1: quantos na casca da copa) e os valores deles.

const FORMAS := ["redonda", "pinheiro", "choupo", "chorao", "arbusto", "palmeira", "seca", "cogumelo", "junco"]
const NOMES := {"redonda": "Redonda (carvalho)", "pinheiro": "Pinheiro", "choupo": "Alta e fina", "chorao": "Chorão",
	"arbusto": "Arbusto", "palmeira": "Palmeira", "seca": "Seca (só galhos)", "cogumelo": "Cogumelo", "junco": "Junco (planta de beira d'água)"}


static func padrao() -> Dictionary:
	return {"forma": "redonda", "altura": 70, "tronco": 3, "galhos": 5, "copa": 22, "irregular": 0.5, "raizes": true, "semente": 1,
		"tronco_v": Modelo.valor(5, 19), "copa_v": Modelo.valor(11, 22), "copa2_v": Modelo.valor(11, 23),
		"frutos": 0.0, "fruto_v": Modelo.valor(3, 15), "flores": 0.0, "flor_v": Modelo.valor(11, 13)}


static func _h(x: int, y: int, z: int, s: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (s * 2654435761)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffffff) / float(0x1000000)


## Ruído suave em 3D (0 a 1), para a copa não ficar uma bola lisa.
static func _ruido(p: Vector3, s: int) -> float:
	var i := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var f := p - Vector3(i)
	f = f * f * (Vector3.ONE * 3.0 - f * 2.0)
	var v := 0.0
	for dz in 2:
		for dy in 2:
			for dx in 2:
				var w := (f.x if dx == 1 else 1.0 - f.x) * (f.y if dy == 1 else 1.0 - f.y) * (f.z if dz == 1 else 1.0 - f.z)
				v += w * _h(i.x + dx, i.y + dy, i.z + dz, s)
	return v


## Os cubinhos da árvore: casa (base no 0, 0, 0) -> valor.
static func gerar(p: Dictionary) -> Dictionary:
	var q := padrao()
	q.merge(p, true)
	var forma := str(q["forma"])
	var alt := clampi(int(q["altura"]), 8, Modelo.ALTURA - 2)
	var rt := clampf(float(q["tronco"]), 1.0, 12.0)
	var copa := clampf(float(q["copa"]), 3.0, 60.0)
	var irr := clampf(float(q["irregular"]), 0.0, 1.0)
	var s := int(q["semente"])
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7919 + 17
	var c := {}
	var vt := int(q["tronco_v"])
	var vc := int(q["copa_v"])
	var vc2 := int(q["copa2_v"])
	# alturas do tronco e da copa por forma
	var h_tronco := alt
	match forma:
		"redonda":
			h_tronco = int(alt * 0.55)
		"choupo":
			h_tronco = int(alt * 0.3)
		"chorao":
			h_tronco = int(alt * 0.6)
		"arbusto":
			h_tronco = 0
		"pinheiro":
			h_tronco = int(alt * 0.95)
		"palmeira":
			h_tronco = int(alt * 0.9)
		"seca":
			h_tronco = int(alt * 0.7)
		"cogumelo":
			h_tronco = int(alt * 0.55)
		"junco":
			h_tronco = 0
	# --- tronco (afina para cima, entorta um pouco; a palmeira entorta mais)
	var curva := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized() * (alt * (0.18 if forma == "palmeira" else 0.05 * irr))
	var topo := Vector3.ZERO
	for y in h_tronco:
		var k := float(y) / maxf(float(h_tronco), 1.0)
		var r := rt * lerpf(1.0, 0.55 if forma != "palmeira" else 0.8, k)
		if bool(q["raizes"]) and y < 4 and forma != "arbusto":
			r += (4.0 - y) * rt * 0.22
		var meio := curva * k * k
		meio += Vector2(_ruido(Vector3(0, y * 0.08, 0), s) - 0.5, _ruido(Vector3(5, y * 0.08, 0), s) - 0.5) * irr * 2.0
		_disco(c, Vector3(meio.x, y, meio.y), r, vt)
		topo = Vector3(meio.x, y, meio.y)
	# raízes que saem pelo chão
	if bool(q["raizes"]) and forma != "arbusto" and forma != "palmeira":
		for i in 3 + int(irr * 3.0):
			var a := TAU * float(i) / (3.0 + int(irr * 3.0)) + rng.randf() * 0.6
			var fim := Vector3(cos(a), 0.0, sin(a)) * rt * rng.randf_range(2.2, 3.4)
			_galho(c, Vector3(0, 2.0, 0), fim, rt * 0.45, rt * 0.2, vt)
	# --- galhos
	var pontas: Array[Vector3] = []
	var n_galhos := clampi(int(q["galhos"]), 0, 16)
	if forma in ["redonda", "chorao", "seca", "choupo"]:
		for i in n_galhos:
			var a := float(i) * 2.39996 + rng.randf() * 0.5
			var hb := lerpf(0.55, 0.95, float(i) / maxf(float(n_galhos - 1), 1.0)) * h_tronco
			var base := Vector3(curva.x * pow(hb / h_tronco, 2.0), hb, curva.y * pow(hb / h_tronco, 2.0))
			var subida := rng.randf_range(0.45, 0.95) if forma != "choupo" else 1.6
			var comp := copa * (rng.randf_range(0.55, 0.85) if forma != "seca" else rng.randf_range(0.6, 1.0))
			var dir := Vector3(cos(a), subida, sin(a)).normalized()
			var fim := base + dir * comp
			_galho(c, base, fim, maxf(rt * 0.55, 1.0), maxf(rt * 0.25, 0.7), vt)
			pontas.append(fim)
			if forma == "seca":
				# galhinhos
				for j in 2:
					var a2 := a + (j * 2 - 1) * 0.7 + rng.randf_range(-0.2, 0.2)
					var meio2 := base.lerp(fim, rng.randf_range(0.5, 0.8))
					_galho(c, meio2, meio2 + Vector3(cos(a2), 0.9, sin(a2)).normalized() * comp * 0.45, 1.0, 0.6, vt)
	# --- copa
	match forma:
		"redonda":
			var centro := topo + Vector3(0, copa * 0.45, 0)
			_bolha(c, centro, Vector3(copa, copa * 0.75, copa), irr, s, vc, vc2)
			for pt in pontas:
				_bolha(c, pt + Vector3(0, copa * 0.15, 0), Vector3.ONE * copa * rng.randf_range(0.45, 0.6), irr, s + 3, vc, vc2)
		"choupo":
			var centro2 := Vector3(0, h_tronco + (alt - h_tronco) * 0.5, 0)
			_bolha(c, centro2, Vector3(copa * 0.55, (alt - h_tronco) * 0.55, copa * 0.55), irr, s, vc, vc2)
		"chorao":
			var centro3 := topo + Vector3(0, copa * 0.25, 0)
			_bolha(c, centro3, Vector3(copa, copa * 0.5, copa), irr, s, vc, vc2)
			# cortinas que caem da beira da copa
			for i in int(copa * 3.0):
				var a3 := TAU * rng.randf()
				var r3 := copa * rng.randf_range(0.75, 1.0)
				var cai := rng.randf_range(0.5, 1.0) * topo.y * 0.85
				var x0 := centro3 + Vector3(cos(a3) * r3, 0, sin(a3) * r3)
				for y in int(cai):
					var pc := Vector3i(roundi(x0.x + sin(y * 0.3 + a3) * 0.6), roundi(x0.y - y), roundi(x0.z))
					if pc.y > 0:
						c[pc] = vc2 if _h(pc.x, pc.y / 4, pc.z, s) > 0.6 else vc
		"arbusto":
			for i in 3:
				var o := Vector3(rng.randf_range(-0.5, 0.5) * copa, copa * 0.45, rng.randf_range(-0.5, 0.5) * copa)
				_bolha(c, o, Vector3(copa * 0.7, copa * 0.5, copa * 0.7), irr, s + i, vc, vc2)
		"pinheiro":
			# andares de cones, do maior (embaixo) ao menor (no topo)
			var andares := clampi(int(alt / 14.0), 3, 8)
			var y0 := alt * 0.25
			for i in andares:
				var k := float(i) / float(andares)
				var y := lerpf(y0, alt * 0.9, k)
				var r := copa * lerpf(1.0, 0.25, k)
				_cone(c, Vector3(topo.x * k, y, topo.z * k), r, (alt - y0) / andares * 1.6, irr, s + i, vc, vc2)
		"palmeira":
			for i in 7:
				var a4 := TAU * float(i) / 7.0 + rng.randf() * 0.3
				var anterior := topo
				for k in int(copa * 1.2):
					var t := float(k) / (copa * 1.2)
					var pt2 := topo + Vector3(cos(a4) * t * copa, copa * 0.35 * sin(t * PI * 0.9) - t * t * copa * 0.35, sin(a4) * t * copa)
					_galho(c, anterior, pt2, lerpf(1.6, 0.6, t), lerpf(1.6, 0.6, t), vc if k % 3 else vc2)
					anterior = pt2
		"cogumelo":
			# chapéu: meia bola achatada em cima do pé, com pintas (copa2)
			var rc := copa * 0.9
			for x in range(-ceili(rc), ceili(rc) + 1):
				for z in range(-ceili(rc), ceili(rc) + 1):
					for y in range(0, ceili(rc * 0.6) + 1):
						var d := Vector3(x / rc, y / (rc * 0.55), z / rc).length()
						if d <= 1.0 and d >= 1.0 - 2.5 / rc:
							var qc := Vector3i(roundi(topo.x) + x, h_tronco + y, roundi(topo.z) + z)
							c[qc] = vc2 if _h(qc.x / 2, qc.y / 2, qc.z / 2, s + 9) > 0.78 else vc
		"junco":
			# talos finos de alturas diferentes, com a ponta escura (taboa)
			for i in 7 + int(irr * 8.0):
				var pb := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * copa * 0.35
				var hj := int(alt * rng.randf_range(0.55, 1.0))
				var inc := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.12
				for y in hj:
					var q2 := Vector3i(roundi(pb.x + inc.x * y), y, roundi(pb.y + inc.y * y))
					c[q2] = vc2 if y > hj - 5 and i % 2 == 0 else vc
	# frutos e flores na casca da copa: cubinhos da copa que veem o céu ou o lado
	var fr := clampf(float(q.get("frutos", 0.0)), 0.0, 1.0)
	var fl := clampf(float(q.get("flores", 0.0)), 0.0, 1.0)
	if fr > 0.0 or fl > 0.0:
		var vf := int(q["fruto_v"])
		var vfl := int(q["flor_v"])
		for pc: Vector3i in c.keys():
			var v: int = c[pc]
			if v != vc and v != vc2:
				continue
			var fora := not c.has(pc + Vector3i(1, 0, 0)) or not c.has(pc + Vector3i(-1, 0, 0)) or not c.has(pc + Vector3i(0, 0, 1)) or not c.has(pc + Vector3i(0, 0, -1)) or not c.has(pc + Vector3i(0, 1, 0))
			if not fora:
				continue
			var u := _h(pc.x, pc.y, pc.z, s + 31)
			if u < fr * 0.06:
				c[pc] = vf
			elif u > 1.0 - fl * 0.1:
				c[pc] = vfl
	return c


## Um disco (fatia do tronco) de raio r na altura de "meio".
static func _disco(c: Dictionary, meio: Vector3, r: float, v: int) -> void:
	var ri := int(ceil(r))
	for x in range(-ri, ri + 1):
		for z in range(-ri, ri + 1):
			if Vector2(x + 0.5 - (meio.x - floor(meio.x)), z + 0.5 - (meio.z - floor(meio.z))).length() <= r:
				c[Vector3i(int(floor(meio.x)) + x, int(meio.y), int(floor(meio.z)) + z)] = v


## Um galho de "a" até "b", afinando de r0 para r1.
static func _galho(c: Dictionary, a: Vector3, b: Vector3, r0: float, r1: float, v: int) -> void:
	var passos := maxi(int(a.distance_to(b) * 1.5), 1)
	for i in passos + 1:
		var t := float(i) / float(passos)
		var p := a.lerp(b, t)
		var r := lerpf(r0, r1, t)
		var ri := int(ceil(r))
		for x in range(-ri, ri + 1):
			for y in range(-ri, ri + 1):
				for z in range(-ri, ri + 1):
					var q := Vector3i(roundi(p.x) + x, roundi(p.y) + y, roundi(p.z) + z)
					if q.y >= 0 and Vector3(q).distance_to(p) <= r + 0.3:
						c[q] = v


## Uma bolha de folhas: elipsoide com o contorno quebrado pelo ruído, oca por dentro (só a casca grossa).
static func _bolha(c: Dictionary, centro: Vector3, raio: Vector3, irr: float, s: int, v: int, v2: int) -> void:
	var r := Vector3i(ceili(raio.x * 1.3), ceili(raio.y * 1.3), ceili(raio.z * 1.3))
	for x in range(-r.x, r.x + 1):
		for y in range(-r.y, r.y + 1):
			for z in range(-r.z, r.z + 1):
				var q := Vector3i(roundi(centro.x) + x, roundi(centro.y) + y, roundi(centro.z) + z)
				if q.y < 0:
					continue
				var d := Vector3(x / raio.x, y / raio.y, z / raio.z).length()
				var n := _ruido(Vector3(q) * 0.16, s) - 0.5
				var lim := 1.0 + n * irr * 0.8
				if d > lim:
					continue
				# por dentro fica oco (economia): só os 3 cubinhos de fora de cada lado
				if d < lim - 3.2 / minf(raio.x, raio.y):
					continue
				if c.has(q) and c[q] != v and c[q] != v2:
					continue  # galho que atravessa a copa continua galho
				c[q] = v2 if _ruido(Vector3(q) * 0.22, s + 11) > 0.62 else v


## Um andar de pinheiro: cone de raio r e altura h, com a beira em dentes.
static func _cone(c: Dictionary, base: Vector3, r: float, h: float, irr: float, s: int, v: int, v2: int) -> void:
	var ri := ceili(r * 1.2)
	for y in int(h):
		var k := float(y) / h
		var rr := r * (1.0 - k)
		for x in range(-ri, ri + 1):
			for z in range(-ri, ri + 1):
				var d := Vector2(x, z).length()
				var a := atan2(z, x)
				var dente := 0.12 * sin(a * 9.0 + s) * irr
				if d <= rr * (1.0 + dente) + 0.4 and d >= rr - 3.0:
					var q := Vector3i(roundi(base.x) + x, roundi(base.y) + y - int(k * 0.0), roundi(base.z) + z)
					c[q] = v2 if _ruido(Vector3(q) * 0.2, s + 5) > 0.6 else v


## Põe a árvore no modelo, com a base em "base". Devolve quantos cubinhos.
static func por_no_modelo(m: Modelo, base: Vector3i, p: Dictionary) -> int:
	var c := gerar(p)
	m.comecar_traco()
	var n := 0
	for q: Vector3i in c:
		var k := base + q
		if m.cabe(k):
			m.por(k, int(c[q]))
			n += 1
	m.fechar_traco()
	return n
