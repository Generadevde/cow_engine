class_name CowMalhas
## Transforma peças de cubinhos (arquivos .cow.json do espaço Peças) em malhas para o mundo.
## As normais são suavizadas olhando os vizinhos, para a luz contornar as formas em vez de
## desenhar cada cubinho.

static var _cache := {}  ## caminho -> [data do arquivo, ArrayMesh, AABB]
static var _cache_partes := {}  ## peça -> [data do arquivo, versão do esqueleto, resultado]


static func esquecer() -> void:
	_cache.clear()
	_cache_partes.clear()


## A peça separada nas partes do esqueleto (vazio se a peça não tem esqueleto).
## {"partes": [{"nome", "chave", "pai", "pivo" (m, relativo à peça), "malha", "desloc", "casas"}],
##  "caixa": AABB, "vox", "centro"}. A malha de cada parte fica em volta do ponto de giro dela.
static func partes_da_peca(projeto: CowProjeto, peca: String) -> Dictionary:
	var esq: Dictionary = projeto.esqueletos.get(peca, {})
	if esq.is_empty():
		return {}
	if da_peca(projeto, peca).is_empty():
		return {}
	var caminho: String = projeto.pecas.get(peca, "")
	var quando := FileAccess.get_modified_time(caminho)
	var versao := int(projeto.versao_esqueleto.get(peca, 0))
	var c: Array = _cache_partes.get(peca, [])
	if not c.is_empty() and c[0] == quando and c[1] == versao:
		return c[2]
	var m := Modelo.abrir(caminho)
	if m == null:
		return {}
	var r := separar(m.cubos, m.vox, esq)
	r["caixa"] = m.caixa()
	_cache_partes[peca] = [quando, versao, r]
	return r


## Separa os cubinhos nas partes do esqueleto e faz uma malha para cada uma.
static func separar(cubos: Dictionary, vox: float, esq: Dictionary) -> Dictionary:
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := -mn
	for c: Vector3i in cubos:
		mn = mn.min(c)
		mx = mx.max(c)
	var centro := Vector3((mn.x + mx.x + 1) * 0.5, mn.y, (mn.z + mx.z + 1) * 0.5) * vox
	var mapa := CowEsqueleto.mapa(esq)
	var por := {}
	for c: Vector3i in cubos:
		var n: String = mapa.get(c, CowEsqueleto.RAIZ)
		if CowEsqueleto.parte(esq, n).is_empty():
			n = CowEsqueleto.RAIZ
		if not por.has(n):
			por[n] = {}
		por[n][c] = cubos[c]
	var partes: Array = []
	for n: String in CowEsqueleto.ordem(esq):
		var p := CowEsqueleto.parte(esq, n)
		var pv := CowEsqueleto.pivo(esq, n) * vox - centro
		var desloc := centro + pv
		var casas: Dictionary = por.get(n, {})
		partes.append({"nome": n, "chave": Catalogo.simples(n), "pai": str(p.get("pai", "")), "pivo": pv,
			"malha": de_cubos(casas, vox, 0.75, desloc) if not casas.is_empty() else null, "desloc": desloc, "casas": casas})
	return {"partes": partes, "vox": vox, "centro": centro}


## A malha da peça (ou null). "projeto" diz onde procurar a peça pelo id.
static func da_peca(projeto: CowProjeto, peca: String) -> Array:
	var caminho: String = projeto.pecas.get(peca, "")
	if caminho == "":
		var tentativa := projeto.pasta.path_join("pecas/%s.cow.json" % peca)
		if FileAccess.file_exists(tentativa):
			caminho = tentativa
			projeto.pecas[peca] = caminho
	if caminho == "":
		return []
	var quando := FileAccess.get_modified_time(caminho)
	var c: Array = _cache.get(caminho, [])
	if not c.is_empty() and c[0] == quando:
		return [c[1], c[2]]
	var m := Modelo.abrir(caminho)
	if m == null:
		return []
	var malha := de_cubos(m.cubos, m.vox)
	var caixa := m.caixa()
	_cache[caminho] = [quando, malha, caixa]
	return [malha, caixa]


## Os cubinhos viram uma malha só (faces de fora), centrada em x e z, com o pé em y = 0.
## Com "desloc", os cubinhos são deslocados por ele em vez de centrados (partes de um esqueleto).
static func de_cubos(cubos: Dictionary, vox: float, suave := 0.75, desloc: Variant = null) -> ArrayMesh:
	var offs: Array[Vector3i] = []
	for x in range(-2, 3):
		for y in range(-2, 3):
			for z in range(-2, 3):
				if x != 0 or y != 0 or z != 0:
					offs.append(Vector3i(x, y, z))
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var meio := Vector3(0.5, 0.5, 0.5)
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := -mn
	for c: Vector3i in cubos:
		mn = mn.min(c)
		mx = mx.max(c)
	var centro_xz := Vector3((mn.x + mx.x + 1) * 0.5, mn.y, (mn.z + mx.z + 1) * 0.5) * vox
	if desloc is Vector3:
		centro_xz = desloc
	for c: Vector3i in cubos:
		var livres: Array[Vector3i] = []
		for l: Vector3i in Modelo.LADOS:
			if not cubos.has(c + l):
				livres.append(l)
		if livres.is_empty():
			continue
		var g := Vector3.ZERO
		if suave > 0.0:
			for o: Vector3i in offs:
				if cubos.has(c + o):
					g -= Vector3(o)
			g = g.normalized() if g.length() > 1.5 else Vector3.ZERO
		var v: int = cubos[c]
		@warning_ignore("integer_division")
		var uv := Vector2(v / 64, v % 64)
		var centro := (Vector3(c) + meio) * vox - centro_xz
		for l: Vector3i in livres:
			var nn := Vector3(l)
			var nsuave := (nn * 0.5 + g * suave).normalized()
			var u := Vector3(nn.y, nn.z, nn.x)
			var w := nn.cross(u)
			var f := centro + nn * vox * 0.5
			var q := [f + (-u - w) * vox * 0.5, f + (u - w) * vox * 0.5, f + (u + w) * vox * 0.5, f + (-u + w) * vox * 0.5]
			for k: int in [0, 2, 1, 0, 3, 2]:
				vs.append(q[k])
				ns.append(nsuave)
				uvs.append(uv)
	var m := ArrayMesh.new()
	if vs.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
