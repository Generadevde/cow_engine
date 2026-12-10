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
