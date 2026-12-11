class_name CowTerreno
extends RefCounted
## O chão de um mundo: uma grade de alturas e, em cada casa, que tipo de chão ela é.
## Fica guardado dentro do arquivo do mundo (mundos/<id>.json, campo "terreno").

const TIPOS := [
	{"nome": "Grama", "mat": 30, "tinta": 22, "cor": Color("3f7f4e")},
	{"nome": "Terra", "mat": 29, "tinta": 19, "cor": Color("6b4a2b")},
	{"nome": "Areia", "mat": 29, "tinta": 8, "cor": Color("d9c58c")},
	{"nome": "Pedra", "mat": 10, "tinta": 2, "cor": Color("7a8089")},
	{"nome": "Água", "mat": 14, "tinta": 25, "cor": Color("2456a6")},
	{"nome": "Grama escura", "mat": 30, "tinta": 23, "cor": Color("244f2d")},
	{"nome": "Neve", "mat": 29, "tinta": 0, "cor": Color("e6ecf0")},
]
const AGUA := 4

var n := 48  ## casas de cada lado
var cel := 1.0  ## tamanho da casa, em metros
var alturas := PackedFloat32Array()  ## (n + 1) x (n + 1) cantos
var chao := PackedByteArray()  ## n x n casas


static func novo(casas := 48, tamanho := 1.0) -> CowTerreno:
	var t := CowTerreno.new()
	t.n = casas
	t.cel = tamanho
	t.alturas.resize((casas + 1) * (casas + 1))
	t.alturas.fill(0.0)
	t.chao.resize(casas * casas)
	t.chao.fill(0)
	return t


## Metade do tamanho: o mundo vai de -meio a +meio em x e z.
func meio() -> float:
	return n * cel * 0.5


func altura_em(x: float, z: float) -> float:
	var fx := clampf((x + meio()) / cel, 0.0, n - 0.0001)
	var fz := clampf((z + meio()) / cel, 0.0, n - 0.0001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a := alturas[j * (n + 1) + i]
	var b := alturas[j * (n + 1) + i + 1]
	var c := alturas[(j + 1) * (n + 1) + i]
	var d := alturas[(j + 1) * (n + 1) + i + 1]
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)


func tipo_em(x: float, z: float) -> int:
	var i := clampi(int((x + meio()) / cel), 0, n - 1)
	var j := clampi(int((z + meio()) / cel), 0, n - 1)
	return chao[j * n + i]


## Pinta o chão num círculo.
func pintar(centro: Vector3, raio: float, tipo: int) -> void:
	for j in n:
		for i in n:
			var p := Vector2((i + 0.5) * cel - meio(), (j + 0.5) * cel - meio())
			if p.distance_to(Vector2(centro.x, centro.z)) <= raio:
				chao[j * n + i] = tipo


## Sobe (quanto > 0) ou desce o terreno, mais no meio do pincel e menos na beira.
func elevar(centro: Vector3, raio: float, quanto: float) -> void:
	for j in n + 1:
		for i in n + 1:
			var p := Vector2(i * cel - meio(), j * cel - meio())
			var d := p.distance_to(Vector2(centro.x, centro.z))
			if d <= raio:
				var k := 1.0 - d / raio
				alturas[j * (n + 1) + i] += quanto * k * k * (3.0 - 2.0 * k)


## Alisa o terreno no pincel.
func alisar(centro: Vector3, raio: float) -> void:
	var nova := alturas.duplicate()
	for j in range(1, n):
		for i in range(1, n):
			var p := Vector2(i * cel - meio(), j * cel - meio())
			if p.distance_to(Vector2(centro.x, centro.z)) <= raio:
				var s := 0.0
				for dj in [-1, 0, 1]:
					for di in [-1, 0, 1]:
						s += alturas[(j + dj) * (n + 1) + i + di]
				nova[j * (n + 1) + i] = lerpf(alturas[j * (n + 1) + i], s / 9.0, 0.5)
	alturas = nova


## Quanto um ponto (a "d" metros do centro, com "dx, dz" de distância em cada eixo) pega do
## pincel: 1 no meio, caindo até 0 na beira. formato: "redondo" ou "quadrado". suave: 0 (beira
## dura) a 1 (cai desde o meio).
static func peso_pincel(dx: float, dz: float, raio: float, formato := "redondo", suave := 1.0) -> float:
	var d := maxf(absf(dx), absf(dz)) if formato == "quadrado" else sqrt(dx * dx + dz * dz)
	if d > raio or raio <= 0.0:
		return 0.0
	var k := 1.0 - d / raio
	var duro := 1.0 - clampf(suave, 0.0, 1.0)
	var t := clampf(k / maxf(1.0 - duro, 0.001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Chama f(i, j, peso) para cada canto dentro do pincel.
func _cantos(centro: Vector3, raio: float, formato: String, suave: float, f: Callable) -> void:
	var i0 := clampi(int(floor((centro.x - raio + meio()) / cel)), 0, n)
	var i1 := clampi(int(ceil((centro.x + raio + meio()) / cel)), 0, n)
	var j0 := clampi(int(floor((centro.z - raio + meio()) / cel)), 0, n)
	var j1 := clampi(int(ceil((centro.z + raio + meio()) / cel)), 0, n)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var w := peso_pincel(i * cel - meio() - centro.x, j * cel - meio() - centro.z, raio, formato, suave)
			if w > 0.0:
				f.call(i, j, w)


## Esculpir com pincel. modo: subir, descer, alisar, nivelar (até "alvo"), ruido, erosao.
func esculpir(modo: String, centro: Vector3, raio: float, forca := 0.12, formato := "redondo", suave := 1.0, alvo := 0.0, semente := 1) -> void:
	match modo:
		"subir", "descer":
			var q := forca if modo == "subir" else -forca
			_cantos(centro, raio, formato, suave, func(i: int, j: int, w: float) -> void: alturas[j * (n + 1) + i] += q * w)
		"nivelar":
			_cantos(centro, raio, formato, suave, func(i: int, j: int, w: float) -> void:
				var k := j * (n + 1) + i
				alturas[k] = lerpf(alturas[k], alvo, clampf(w * forca * 4.0, 0.0, 1.0)))
		"alisar":
			var antes := alturas.duplicate()
			_cantos(centro, raio, formato, suave, func(i: int, j: int, w: float) -> void:
				if i == 0 or j == 0 or i == n or j == n:
					return
				var s := 0.0
				for dj in [-1, 0, 1]:
					for di in [-1, 0, 1]:
						s += antes[(j + dj) * (n + 1) + i + di]
				var k := j * (n + 1) + i
				alturas[k] = lerpf(antes[k], s / 9.0, clampf(w * (0.3 + forca * 3.0), 0.0, 1.0)))
		"ruido":
			var ru := FastNoiseLite.new()
			ru.seed = semente
			ru.frequency = 0.25 / maxf(cel, 0.01)
			_cantos(centro, raio, formato, suave, func(i: int, j: int, w: float) -> void:
				alturas[j * (n + 1) + i] += ru.get_noise_2d(i, j) * forca * 2.0 * w)
		"erosao":
			# a terra desce dos lugares íngremes para os vizinhos mais baixos (deixa morros mais naturais)
			var talude := cel * 0.6
			for vez in 4:
				var antes2 := alturas.duplicate()
				_cantos(centro, raio, formato, suave, func(i: int, j: int, w: float) -> void:
					if i == 0 or j == 0 or i == n or j == n:
						return
					var k := j * (n + 1) + i
					var baixo := k
					var dif := 0.0
					for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var k2 := (j + o.y) * (n + 1) + i + o.x
						if antes2[k] - antes2[k2] > dif:
							dif = antes2[k] - antes2[k2]
							baixo = k2
					if dif > talude:
						var mv := (dif - talude) * 0.5 * w * clampf(forca * 4.0, 0.1, 1.0)
						alturas[k] -= mv
						alturas[baixo] += mv)


## Pinta o chão com pincel (formato e suavidade decidem a beira, com um pouco de mistura).
func pintar_pincel(centro: Vector3, raio: float, tipo: int, formato := "redondo", suave := 0.0, semente := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	for j in n:
		for i in n:
			var w := peso_pincel((i + 0.5) * cel - meio() - centro.x, (j + 0.5) * cel - meio() - centro.z, raio, formato, suave)
			if w > 0.0 and (suave <= 0.0 or rng.randf() < w * 1.4):
				chao[j * n + i] = tipo


## A inclinação (0 = plano, 1 = 45 graus) num ponto.
func inclinacao_em(x: float, z: float) -> float:
	var e := cel * 0.5
	var gx := (altura_em(x + e, z) - altura_em(x - e, z)) / (2.0 * e)
	var gz := (altura_em(x, z + e) - altura_em(x, z - e)) / (2.0 * e)
	return Vector2(gx, gz).length()


## Os índices de cantos (i0, j0, i1, j1) de um retângulo do mundo, dentro do chão.
func _retangulo(a: Vector2, b: Vector2) -> Rect2i:
	var i0 := clampi(int(round((minf(a.x, b.x) + meio()) / cel)), 0, n)
	var i1 := clampi(int(round((maxf(a.x, b.x) + meio()) / cel)), 0, n)
	var j0 := clampi(int(round((minf(a.y, b.y) + meio()) / cel)), 0, n)
	var j1 := clampi(int(round((maxf(a.y, b.y) + meio()) / cel)), 0, n)
	return Rect2i(i0, j0, i1 - i0, j1 - j0)


## Copia alturas e chão de um retângulo do mundo (a e b são cantos em x, z).
func copiar_regiao(a: Vector2, b: Vector2) -> Dictionary:
	var r := _retangulo(a, b)
	var al := PackedFloat32Array()
	var ch := PackedByteArray()
	var base := INF
	for j in range(r.position.y, r.end.y + 1):
		for i in range(r.position.x, r.end.x + 1):
			base = minf(base, alturas[j * (n + 1) + i])
	for j in range(r.position.y, r.end.y + 1):
		for i in range(r.position.x, r.end.x + 1):
			al.append(alturas[j * (n + 1) + i] - base)
			if j < r.end.y and i < r.end.x and j < n and i < n:
				ch.append(chao[j * n + i])
	return {"w": r.size.x, "h": r.size.y, "alturas": al, "chao": ch, "cel": cel}


## Cola uma região copiada com o canto de menor x e z em "canto". Sobe a região para a altura do lugar.
func colar_regiao(d: Dictionary, canto: Vector2, com_chao := true, com_alturas := true) -> void:
	var w: int = d["w"]
	var h: int = d["h"]
	var i0 := int(round((canto.x + meio()) / cel))
	var j0 := int(round((canto.y + meio()) / cel))
	var base := altura_em(canto.x, canto.y)
	var al := PackedFloat32Array(d["alturas"])
	var ch := PackedByteArray(d["chao"])
	for j in h + 1:
		for i in w + 1:
			var ii := i0 + i
			var jj := j0 + j
			if ii < 0 or jj < 0 or ii > n or jj > n:
				continue
			if com_alturas:
				alturas[jj * (n + 1) + ii] = base + al[j * (w + 1) + i]
	if com_chao:
		var k := 0
		for j in h:
			for i in w:
				var ii := i0 + i
				var jj := j0 + j
				if ii >= 0 and jj >= 0 and ii < n and jj < n and k < ch.size():
					chao[jj * n + ii] = ch[k]
				k += 1


## Sobe ou desce todo um retângulo (com a beira suave de "borda" metros).
func elevar_regiao(a: Vector2, b: Vector2, quanto: float, borda := 1.0) -> void:
	var mn := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var mx := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	for j in n + 1:
		for i in n + 1:
			var x := i * cel - meio()
			var z := j * cel - meio()
			var fora := maxf(maxf(mn.x - x, x - mx.x), maxf(mn.y - z, z - mx.y))
			if fora <= 0.0:
				alturas[j * (n + 1) + i] += quanto
			elif fora < borda:
				var k := 1.0 - fora / borda
				alturas[j * (n + 1) + i] += quanto * k * k * (3.0 - 2.0 * k)


## Deixa todo um retângulo numa altura só (a média dele, ou "altura" se dada), com a beira suave.
func nivelar_regiao(a: Vector2, b: Vector2, altura := NAN, borda := 1.5) -> float:
	var mn := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var mx := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
	if is_nan(altura):
		var s := 0.0
		var c := 0
		for j in n + 1:
			for i in n + 1:
				var x := i * cel - meio()
				var z := j * cel - meio()
				if x >= mn.x and x <= mx.x and z >= mn.y and z <= mx.y:
					s += alturas[j * (n + 1) + i]
					c += 1
		altura = s / c if c > 0 else altura_em((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5)
	for j in n + 1:
		for i in n + 1:
			var x := i * cel - meio()
			var z := j * cel - meio()
			var fora := maxf(maxf(mn.x - x, x - mx.x), maxf(mn.y - z, z - mx.y))
			var k := j * (n + 1) + i
			if fora <= 0.0:
				alturas[k] = altura
			elif fora < borda:
				var t := 1.0 - fora / borda
				alturas[k] = lerpf(alturas[k], altura, t * t * (3.0 - 2.0 * t))
	return altura


## Onde um raio (da câmera, pelo mouse) encosta no chão. Devolve null se não encosta.
func raio_toca(origem: Vector3, dir: Vector3) -> Variant:
	var t := 0.0
	var passo := cel * 0.25
	var antes := origem
	for k in 4000:
		var p := origem + dir * t
		if absf(p.x) > meio() + 50 or absf(p.z) > meio() + 50:
			if t > 2000.0:
				return null
		if absf(p.x) <= meio() and absf(p.z) <= meio() and p.y <= altura_em(p.x, p.z):
			var a := antes
			var b := p
			for r in 8:
				var m := (a + b) * 0.5
				if m.y <= altura_em(m.x, m.z):
					b = m
				else:
					a = m
			return b
		antes = p
		t += passo
	return null


## A malha do chão. Cada casa leva no UV o material e a tinta do tipo dela.
func malha() -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normal := PackedVector3Array()
	normal.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			var hx := alturas[j * (n + 1) + mini(i + 1, n)] - alturas[j * (n + 1) + maxi(i - 1, 0)]
			var hz := alturas[mini(j + 1, n) * (n + 1) + i] - alturas[maxi(j - 1, 0) * (n + 1) + i]
			normal[j * (n + 1) + i] = Vector3(-hx, 2.0 * cel, -hz).normalized()
	for j in n:
		for i in n:
			var tp: Dictionary = TIPOS[mini(chao[j * n + i], TIPOS.size() - 1)]
			var uv := Vector2(tp["mat"], tp["tinta"])
			var ids := [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]
			var ps := []
			for k in 4:
				var ii: int = ids[k] % (n + 1)
				@warning_ignore("integer_division")
				var jj: int = ids[k] / (n + 1)
				ps.append(Vector3(ii * cel - meio(), alturas[ids[k]], jj * cel - meio()))
			for k: int in [0, 1, 2, 0, 2, 3]:
				vs.append(ps[k])
				ns.append(normal[ids[k]])
				uvs.append(uv)
	# a saia: paredes nas bordas, para o mundo não parecer uma folha de papel
	var fundo := -3.0
	var borda := func(a: Vector3, b: Vector3, nn: Vector3) -> void:
		for p: Vector3 in [a, Vector3(b.x, b.y, b.z), Vector3(b.x, fundo, b.z), a, Vector3(b.x, fundo, b.z), Vector3(a.x, fundo, a.z)]:
			vs.append(p)
			ns.append(nn)
			uvs.append(Vector2(29, 20))
	for i in n:
		var x0 := i * cel - meio()
		var x1 := x0 + cel
		borda.call(Vector3(x1, alturas[n * (n + 1) + i + 1], meio()), Vector3(x0, alturas[n * (n + 1) + i], meio()), Vector3(0, 0, 1))
		borda.call(Vector3(x0, alturas[i], -meio()), Vector3(x1, alturas[i + 1], -meio()), Vector3(0, 0, -1))
		borda.call(Vector3(meio(), alturas[i * (n + 1) + n], x0), Vector3(meio(), alturas[(i + 1) * (n + 1) + n], x1), Vector3(1, 0, 0))
		borda.call(Vector3(-meio(), alturas[(i + 1) * (n + 1)], x1), Vector3(-meio(), alturas[i * (n + 1)], x0), Vector3(-1, 0, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Uma impressão digital de um pedaço do chão (com uma casa de margem, porque as normais da borda
## olham os vizinhos): muda quando qualquer altura ou tipo de chão do pedaço muda.
func hash_pedaco(i0: int, j0: int, i1: int, j1: int) -> int:
	var w := n + 1
	var h := 17
	var a := maxi(i0 - 1, 0)
	var b := mini(i1 + 2, w)
	for j in range(maxi(j0 - 1, 0), mini(j1 + 2, w)):
		h = (h * 31 + hash(alturas.slice(j * w + a, j * w + b))) & 0x3fffffffffffffff
	for j in range(j0, j1):
		h = (h * 31 + hash(chao.slice(j * n + i0, j * n + i1))) & 0x3fffffffffffffff
	return h


## A malha de um pedaço do chão (casas i0..i1-1, j0..j1-1), com a saia só onde ele toca a borda do mundo.
func malha_pedaco(i0: int, j0: int, i1: int, j1: int) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var m := meio()
	var w := n + 1
	var nw := i1 - i0 + 1
	var normal := PackedVector3Array()
	normal.resize(nw * (j1 - j0 + 1))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var hx := alturas[j * w + mini(i + 1, n)] - alturas[j * w + maxi(i - 1, 0)]
			var hz := alturas[mini(j + 1, n) * w + i] - alturas[maxi(j - 1, 0) * w + i]
			normal[(j - j0) * nw + (i - i0)] = Vector3(-hx, 2.0 * cel, -hz).normalized()
	var uv_tipo: Array[Vector2] = []
	for tp: Dictionary in TIPOS:
		uv_tipo.append(Vector2(tp["mat"], tp["tinta"]))
	var ult := TIPOS.size() - 1
	for j in range(j0, j1):
		var z0 := j * cel - m
		var z1 := z0 + cel
		for i in range(i0, i1):
			var uv: Vector2 = uv_tipo[mini(chao[j * n + i], ult)]
			var x0 := i * cel - m
			var x1 := x0 + cel
			var p00 := Vector3(x0, alturas[j * w + i], z0)
			var p10 := Vector3(x1, alturas[j * w + i + 1], z0)
			var p11 := Vector3(x1, alturas[(j + 1) * w + i + 1], z1)
			var p01 := Vector3(x0, alturas[(j + 1) * w + i], z1)
			var b := (j - j0) * nw + (i - i0)
			var n00 := normal[b]
			var n10 := normal[b + 1]
			var n11 := normal[b + nw + 1]
			var n01 := normal[b + nw]
			vs.append(p00)
			vs.append(p10)
			vs.append(p11)
			vs.append(p00)
			vs.append(p11)
			vs.append(p01)
			ns.append(n00)
			ns.append(n10)
			ns.append(n11)
			ns.append(n00)
			ns.append(n11)
			ns.append(n01)
			for _k in 6:
				uvs.append(uv)
	# a saia: paredes nas bordas do mundo, para ele não parecer uma folha de papel
	var fundo := -3.0
	var saia := Vector2(29, 20)
	var borda := func(a: Vector3, b2: Vector3, nn: Vector3) -> void:
		for p: Vector3 in [a, b2, Vector3(b2.x, fundo, b2.z), a, Vector3(b2.x, fundo, b2.z), Vector3(a.x, fundo, a.z)]:
			vs.append(p)
			ns.append(nn)
			uvs.append(saia)
	if j1 == n:
		for i in range(i0, i1):
			var x0 := i * cel - m
			borda.call(Vector3(x0 + cel, alturas[n * w + i + 1], m), Vector3(x0, alturas[n * w + i], m), Vector3(0, 0, 1))
	if j0 == 0:
		for i in range(i0, i1):
			var x0 := i * cel - m
			borda.call(Vector3(x0, alturas[i], -m), Vector3(x0 + cel, alturas[i + 1], -m), Vector3(0, 0, -1))
	if i1 == n:
		for j in range(j0, j1):
			var z0 := j * cel - m
			borda.call(Vector3(m, alturas[j * w + n], z0), Vector3(m, alturas[(j + 1) * w + n], z0 + cel), Vector3(1, 0, 0))
	if i0 == 0:
		for j in range(j0, j1):
			var z0 := j * cel - m
			borda.call(Vector3(-m, alturas[(j + 1) * w], z0 + cel), Vector3(-m, alturas[j * w], z0), Vector3(-1, 0, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mm := ArrayMesh.new()
	if vs.is_empty():
		return mm
	mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mm


func para_json() -> Dictionary:
	var hs := []
	for h in alturas:
		hs.append(snappedf(h, 0.01))
	return {"casas": n, "cel": cel, "alturas": hs, "chao": Marshalls.raw_to_base64(chao)}


static func de_json(d: Variant) -> CowTerreno:
	if not (d is Dictionary) or not d.has("casas"):
		return novo()
	var t := novo(int(d["casas"]), float(d.get("cel", 1.0)))
	var hs: Array = d.get("alturas", [])
	if hs.size() == t.alturas.size():
		for i in hs.size():
			t.alturas[i] = float(hs[i])
	var c := Marshalls.base64_to_raw(str(d.get("chao", "")))
	if c.size() == t.chao.size():
		t.chao = c
	return t
