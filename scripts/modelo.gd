class_name Modelo
extends RefCounted
## Um modelo de cubinhos. Cada cubinho mora numa casa (x, y, z) e guarda o
## material e a tinta num número só: material * 64 + tinta.
## O material 1 é o primeiro de Catalogo.MATERIAIS; a tinta 0 é a primeira tinta.

const LIMITE := 64  ## casas para cada lado em x e z
const ALTURA := 128  ## casas para cima (y vai de 0 a ALTURA - 1)
const LADOS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var nome := "sem_nome"
var vox := 0.04  ## tamanho do cubinho, em metros
var cubos := {}  ## Vector3i -> int
var mudou := false  ## tem mudança ainda não salva

var _traco := {}  ## casa -> valor de antes (-1 = vazia), só do traço em curso
var _em_traco := false
var _desfazer: Array = []  ## cada item: [[casa, antes, depois], ...]
var _refazer: Array = []


static func valor(material: int, tinta: int) -> int:
	return material * 64 + tinta


func cabe(c: Vector3i) -> bool:
	return c.x >= -LIMITE and c.x < LIMITE and c.z >= -LIMITE and c.z < LIMITE and c.y >= 0 and c.y < ALTURA


# --- mexer, sempre dentro de um traço (para poder desfazer de uma vez) ---------------

func comecar_traco() -> void:
	_traco = {}
	_em_traco = true


func por(c: Vector3i, v: int) -> void:
	if not cabe(c):
		return
	var antes: int = cubos.get(c, -1)
	if antes == v:
		return
	if _em_traco and not _traco.has(c):
		_traco[c] = antes
	cubos[c] = v


func tirar(c: Vector3i) -> void:
	if not cubos.has(c):
		return
	if _em_traco and not _traco.has(c):
		_traco[c] = cubos[c]
	cubos.erase(c)


## Fecha o traço; devolve true se ele mudou alguma coisa.
func fechar_traco() -> bool:
	_em_traco = false
	var passos := []
	for c: Vector3i in _traco:
		var depois: int = cubos.get(c, -1)
		if depois != _traco[c]:
			passos.append([c, _traco[c], depois])
	_traco = {}
	if passos.is_empty():
		return false
	_desfazer.append(passos)
	if _desfazer.size() > 200:
		_desfazer.pop_front()
	_refazer.clear()
	mudou = true
	return true


func desfazer() -> bool:
	if _desfazer.is_empty():
		return false
	var passos: Array = _desfazer.pop_back()
	for p in passos:
		_aplicar(p[0], p[1])
	_refazer.append(passos)
	mudou = true
	return true


func refazer() -> bool:
	if _refazer.is_empty():
		return false
	var passos: Array = _refazer.pop_back()
	for p in passos:
		_aplicar(p[0], p[2])
	_desfazer.append(passos)
	mudou = true
	return true


func _aplicar(c: Vector3i, v: int) -> void:
	if v < 0:
		cubos.erase(c)
	else:
		cubos[c] = v


# --- malha -------------------------------------------------------------------------

## A malha do modelo inteiro: só as faces de fora. O material e a tinta de
## cada cubinho vão no UV (x = material, y = tinta).
func malha() -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var meio := Vector3(0.5, 0.5, 0.5)
	for c: Vector3i in cubos:
		var v: int = cubos[c]
		@warning_ignore("integer_division")
		var uv := Vector2(v / 64, v % 64)
		var centro := (Vector3(c) + meio) * vox
		for l: Vector3i in LADOS:
			if cubos.has(c + l):
				continue
			var n := Vector3(l)
			var u := Vector3(n.y, n.z, n.x)
			var w := n.cross(u)
			var f := centro + n * vox * 0.5
			var i0 := vs.size()
			vs.append(f + (-u - w) * vox * 0.5)
			vs.append(f + (u - w) * vox * 0.5)
			vs.append(f + (u + w) * vox * 0.5)
			vs.append(f + (-u + w) * vox * 0.5)
			for k in 4:
				ns.append(n)
				uvs.append(uv)
			idx.append_array([i0, i0 + 2, i0 + 1, i0, i0 + 3, i0 + 2])
	var m := ArrayMesh.new()
	if vs.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## A caixa que envolve o modelo, em metros (vazia se não há cubinhos).
func caixa() -> AABB:
	var primeiro := true
	var a := Vector3i.ZERO
	var b := Vector3i.ZERO
	for c: Vector3i in cubos:
		if primeiro:
			a = c
			b = c
			primeiro = false
		else:
			a = a.min(c)
			b = b.max(c)
	if primeiro:
		return AABB()
	return AABB(Vector3(a) * vox, Vector3(b - a + Vector3i.ONE) * vox)


# --- arquivo -----------------------------------------------------------------------

## Formato: {"formato": 1, "nome", "cubinho_cm", "cubos": [x, y, z, material, tinta, x, y, z, ...]}
func salvar(caminho: String) -> bool:
	var lista := PackedInt32Array()
	for c: Vector3i in cubos:
		var v: int = cubos[c]
		@warning_ignore("integer_division")
		lista.append_array([c.x, c.y, c.z, v / 64, v % 64])
	var dados := {"formato": 1, "nome": nome, "cubinho_cm": snappedf(vox * 100.0, 0.01), "cubos": lista}
	var arq := FileAccess.open(caminho, FileAccess.WRITE)
	if arq == null:
		return false
	arq.store_string(JSON.stringify(dados))
	arq.close()
	mudou = false
	return true


static func abrir(caminho: String) -> Modelo:
	var arq := FileAccess.open(caminho, FileAccess.READ)
	if arq == null:
		return null
	var dados: Variant = JSON.parse_string(arq.get_as_text())
	arq.close()
	if not (dados is Dictionary) or not dados.has("cubos"):
		return null
	var m := Modelo.new()
	m.nome = str(dados.get("nome", caminho.get_file().get_basename()))
	m.vox = clampf(float(dados.get("cubinho_cm", 4.0)) / 100.0, 0.01, 0.5)
	var lista: Array = dados["cubos"]
	@warning_ignore("integer_division")
	for i in lista.size() / 5:
		var c := Vector3i(int(lista[i * 5]), int(lista[i * 5 + 1]), int(lista[i * 5 + 2]))
		if m.cabe(c):
			m.cubos[c] = valor(int(lista[i * 5 + 3]), int(lista[i * 5 + 4]))
	return m
