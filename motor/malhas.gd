class_name CowMalhas
## Transforma peças de cubinhos (arquivos .cow.json do espaço Peças) em malhas para o mundo.
## As normais são suavizadas olhando os vizinhos, para a luz contornar as formas em vez de
## desenhar cada cubinho.

static var _cache := {}  ## caminho -> [data do arquivo, ArrayMesh, AABB]
static var _cache_partes := {}  ## peça -> [data do arquivo, versão do esqueleto, resultado]
static var _cache_lod := {}  ## "caminho|nível" -> [data do arquivo, ArrayMesh, AABB]
static var _ass_fios := ""  ## como estavam os fios dos materiais quando as malhas guardadas foram feitas
static var _versao_fios := 0
const FIOS_POR_M2 := 2500.0  ## com "fios" 1: um fio a cada 2 x 2 cm
const MAX_FIOS := 7000  ## por malha (peça ou parte): mais que isso, os fios ficam mais ralos


## Os fios dos materiais (pelo, cabelo) num texto: muda quando algum muda.
static func assinatura_fios() -> String:
	var s := ""
	for id in range(1, 64):
		var f := float(Catalogo.representacao_base(id, "fios"))
		if f > 0.0:
			s += "%d:%.3f,%.3f,%.2f,%.2f,%.2f,%.2f;" % [id, f, float(Catalogo.representacao_base(id, "fios_comprimento")), float(Catalogo.representacao_base(id, "fios_grossura")),
				float(Catalogo.representacao_base(id, "fios_ponta")), float(Catalogo.representacao_base(id, "fios_cair")), float(Catalogo.representacao_base(id, "fios_espalhar"))]
	return s


## Muda (sobe) quando os fios dos materiais mudam: quem desenha refaz as peças. Esquece as malhas velhas.
static func versao_fios() -> int:
	var a := assinatura_fios()
	if a != _ass_fios:
		_ass_fios = a
		_versao_fios += 1
		_cache.clear()
		_cache_partes.clear()
	return _versao_fios


static func esquecer() -> void:
	_cache.clear()
	_cache_partes.clear()
	_cache_lod.clear()


## Esquece uma peça só (o arquivo mudou duas vezes no mesmo segundo: a data não muda).
static func esquecer_caminho(caminho: String) -> void:
	_cache.erase(caminho)
	for k: String in _cache_lod.keys():
		if k.begins_with(caminho + "|"):
			_cache_lod.erase(k)


## A peça com menos detalhe, para de longe: nível 1 junta cada 2x2x2 cubinhos num só, nível 2 cada 4x4x4.
## Um cubinho grande existe se uma boa parte dos pequenos existia, com o material e a tinta mais comuns.
static func da_peca_lod(projeto: CowProjeto, peca: String, nivel: int) -> Array:
	if nivel <= 0:
		return da_peca(projeto, peca)
	var base := da_peca(projeto, peca)
	if base.is_empty():
		return []
	var caminho: String = projeto.pecas.get(peca, "")
	var quando := FileAccess.get_modified_time(caminho)
	var chave := "%s|%d" % [caminho, nivel]
	var c: Array = _cache_lod.get(chave, [])
	if not c.is_empty() and c[0] == quando:
		return [c[1], c[2]]
	var m := Modelo.abrir(caminho)
	if m == null:
		return base
	var f := 1 << nivel
	var cont := {}
	for v: Vector3i in m.cubos:
		var b := Vector3i(floori(v.x / float(f)), floori(v.y / float(f)), floori(v.z / float(f)))
		if not cont.has(b):
			cont[b] = {}
		var d: Dictionary = cont[b]
		d[m.cubos[v]] = int(d.get(m.cubos[v], 0)) + 1
	var minimo := maxi(int(f * f * f / 4.0), 1)
	var grandes := {}
	for b: Vector3i in cont:
		var d2: Dictionary = cont[b]
		var total := 0
		var melhor := 0
		var mais := -1
		for val: int in d2:
			total += int(d2[val])
			if int(d2[val]) > mais:
				mais = int(d2[val])
				melhor = val
		if total >= minimo:
			grandes[b] = melhor
	if grandes.is_empty():
		return base
	var malha := de_cubos(grandes, m.vox * f, 0.5, null, m.lisa)
	_cache_lod[chave] = [quando, malha, base[1]]
	return [malha, base[1]]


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
	var versao := int(projeto.versao_esqueleto.get(peca, 0)) * 1000 + versao_fios()
	var c: Array = _cache_partes.get(peca, [])
	if not c.is_empty() and c[0] == quando and c[1] == versao:
		return c[2]
	var m := Modelo.abrir(caminho)
	if m == null:
		return {}
	var r := separar(m.cubos, m.vox, esq, m.lisa)
	r["caixa"] = m.caixa()
	_cache_partes[peca] = [quando, versao, r]
	return r


## Separa os cubinhos nas partes do esqueleto e faz uma malha para cada uma.
static func separar(cubos: Dictionary, vox: float, esq: Dictionary, lisa := 0) -> Dictionary:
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
			"malha": com_fios(de_cubos(casas, vox, 0.75, desloc, lisa)) if not casas.is_empty() else null, "desloc": desloc, "casas": casas})
	# encaixes: o lugar (relativo ao ponto de giro da parte, em metros) e o giro de cada um
	var encs: Array = []
	for e: Dictionary in esq.get("encaixes", []):
		var pn := str(e.get("parte", CowEsqueleto.RAIZ))
		if CowEsqueleto.parte(esq, pn).is_empty():
			pn = CowEsqueleto.RAIZ
		var pos: Array = e.get("pos", [0, 0, 0])
		var gi: Array = e.get("giro", [0, 0, 0])
		var pv2 := CowEsqueleto.pivo(esq, pn) * vox - centro
		encs.append({"nome": str(e["nome"]), "chave_parte": Catalogo.simples(pn), "pos": Vector3(float(pos[0]), float(pos[1]), float(pos[2])) * vox - centro - pv2,
			"giro": Vector3(float(gi[0]), float(gi[1]), float(gi[2]))})
	return {"partes": partes, "vox": vox, "centro": centro, "encaixes": encs}


## A malha da peça (ou null). "projeto" diz onde procurar a peça pelo id.
static func da_peca(projeto: CowProjeto, peca: String) -> Array:
	if CowRocha.e_versao(peca):
		return CowRocha.malha_jogo(projeto, peca)  # rocha cavada durante o jogo
	var caminho: String = projeto.pecas.get(peca, "")
	if caminho == "":
		var tentativa := projeto.pasta.path_join("pecas/%s.cow.json" % peca)
		if FileAccess.file_exists(tentativa):
			caminho = tentativa
			projeto.pecas[peca] = caminho
	if caminho == "":
		return []
	versao_fios()
	var quando := FileAccess.get_modified_time(caminho)
	var c: Array = _cache.get(caminho, [])
	if not c.is_empty() and c[0] == quando:
		return [c[1], c[2]]
	var m := Modelo.abrir(caminho)
	if m == null:
		return []
	# rocha escavável: a casca olha a borda dos pedaços vizinhos (sem emenda)
	var malha := CowRocha.construir(projeto, peca, m) if CowRocha.e_rocha(peca) else com_fios(de_cubos(m.cubos, m.vox, 0.75, null, m.lisa))
	var caixa := m.caixa()
	_cache[caminho] = [quando, malha, caixa]
	return [malha, caixa]


## Os cubinhos viram uma malha só (faces de fora), centrada em x e z, com o pé em y = 0.
## Com "desloc", os cubinhos são deslocados por ele em vez de centrados (partes de um esqueleto).
## "vizinhos": cubinhos de fora (a borda dos pedaços de rocha ao lado) que contam para saber o que é
## face e para onde a casca lisa vai, mas não viram faces nem mudam o centro.
static func de_cubos(cubos: Dictionary, vox: float, suave := 0.75, desloc: Variant = null, lisa := 0, vizinhos := {}) -> ArrayMesh:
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
	# céu: peças grandes (cavernas, casas, pontes, árvores) ficam escuras onde o céu não chega
	var com_ceu := (mx.y - mn.y + 1) * vox >= 1.5 and maxi(mx.x - mn.x, mx.z - mn.z) * vox >= 2.5
	var topo := {}
	if com_ceu:
		for c0: Vector3i in cubos:
			var k0 := Vector2i(c0.x, c0.z)
			topo[k0] = maxi(int(topo.get(k0, c0.y)), c0.y)
	var passos := clampi(int(4.0 / vox), 8, 64)
	var todos := cubos
	if not vizinhos.is_empty():
		todos = cubos.duplicate()
		todos.merge(vizinhos)
	if lisa > 0:
		return _lisa(todos, vox, centro_xz, lisa, com_ceu, topo, passos, mx.y, cubos if not vizinhos.is_empty() else {})
	var cs := PackedColorArray()
	for c: Vector3i in cubos:
		var livres: Array[Vector3i] = []
		for l: Vector3i in Modelo.LADOS:
			if not todos.has(c + l):
				livres.append(l)
		if livres.is_empty():
			continue
		var g := Vector3.ZERO
		if suave > 0.0:
			for o: Vector3i in offs:
				if todos.has(c + o):
					g -= Vector3(o)
			g = g.normalized() if g.length() > 1.5 else Vector3.ZERO
		var v: int = cubos[c]
		@warning_ignore("integer_division")
		var uv := Vector2(v / 64, v % 64)
		var centro := (Vector3(c) + meio) * vox - centro_xz
		for l: Vector3i in livres:
			var cor := Color(1.0, 0.5, 1.0, 1.0)  # r = céu que vê; g = fundo médio (água numa peça: fonte, poço)
			if com_ceu:
				var fr := c + l
				var tapado := 1 if int(topo.get(Vector2i(fr.x, fr.z), -1048576)) > fr.y else 0
				for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					# subindo na diagonal, um passo de lado e um para cima (não passa entre os cubinhos)
					var q0 := fr
					for _i in passos:
						q0 += d
						if cubos.has(q0):
							tapado += 1
							break
						q0.y += 1
						if q0.y > mx.y:
							break
						if cubos.has(q0):
							tapado += 1
							break
				cor.r = 1.0 - tapado / 5.0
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
				cs.append(cor)
	var m := ArrayMesh.new()
	if vs.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if com_ceu:
		arr[Mesh.ARRAY_COLOR] = cs
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m



## Os fios (pelo, cabelo): onde a malha tem um material com "fios" > 0, nascem traços finos da superfície.
## Ficam numa segunda parte da mesma malha (andam junto com a peça e com a parte do esqueleto).
## Cada fio é uma fita de 2 ou 3 pedaços: VERTEX no meio do fio, NORMAL a da superfície (para a luz),
## TANGENT para onde o fio vai (a largura é aberta na tela pelo shader), UV o material e a tinta,
## UV2 = (lado * largura em pixels, 1 + quanto do fio: 0 no pé, 1 na ponta).
static func com_fios(m: ArrayMesh) -> ArrayMesh:
	if m == null or m.get_surface_count() != 1 or _ass_fios == "":
		return m
	var arr := m.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var n_tri := (idx.size() if not idx.is_empty() else vs.size()) / 3
	var conf := {}
	var quantos := 0.0
	var tris: Array = []  # [i0, i1, i2, área, material]
	for k in n_tri:
		var i0 := idx[k * 3] if not idx.is_empty() else k * 3
		var i1 := idx[k * 3 + 1] if not idx.is_empty() else k * 3 + 1
		var i2 := idx[k * 3 + 2] if not idx.is_empty() else k * 3 + 2
		var mat := int(uvs[i0].x + 0.5)
		if not conf.has(mat):
			var f := float(Catalogo.representacao_base(mat, "fios")) if mat >= 1 and mat < 64 else 0.0
			conf[mat] = [f, float(Catalogo.representacao_base(mat, "fios_comprimento")), float(Catalogo.representacao_base(mat, "fios_grossura")),
				float(Catalogo.representacao_base(mat, "fios_ponta")), float(Catalogo.representacao_base(mat, "fios_cair")), float(Catalogo.representacao_base(mat, "fios_espalhar"))] if f > 0.0 else []
		var c: Array = conf[mat]
		if c.is_empty():
			continue
		var area := (vs[i1] - vs[i0]).cross(vs[i2] - vs[i0]).length() * 0.5
		tris.append([i0, i1, i2, area, mat])
		quantos += area * float(c[0]) * FIOS_POR_M2
	if tris.is_empty():
		return m
	var ralo := minf(1.0, MAX_FIOS / maxf(quantos, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7177
	var fv := PackedVector3Array()
	var fn := PackedVector3Array()
	var ft := PackedFloat32Array()
	var fuv := PackedVector2Array()
	var fuv2 := PackedVector2Array()
	var fc := PackedColorArray()
	for tr: Array in tris:
		var c: Array = conf[tr[4]]
		var esperado: float = float(tr[3]) * float(c[0]) * FIOS_POR_M2 * ralo
		var n := int(esperado) + (1 if rng.randf() < esperado - floorf(esperado) else 0)
		var i0: int = tr[0]
		var i1: int = tr[1]
		var i2: int = tr[2]
		var cor := cs[i0] if not cs.is_empty() else Color(1.0, 0.5, 1.0, 1.0)
		for _f in n:
			var r1 := sqrt(rng.randf())
			var r2 := rng.randf()
			var a := 1.0 - r1
			var b := r1 * (1.0 - r2)
			var g := r1 * r2
			var p := vs[i0] * a + vs[i1] * b + vs[i2] * g
			var nrm := (ns[i0] * a + ns[i1] * b + ns[i2] * g).normalized()
			_um_fio(p, nrm, uvs[i0], cor, c, rng, fv, fn, ft, fuv, fuv2, fc)
	if fv.is_empty():
		return m
	var fa := []
	fa.resize(Mesh.ARRAY_MAX)
	fa[Mesh.ARRAY_VERTEX] = fv
	fa[Mesh.ARRAY_NORMAL] = fn
	fa[Mesh.ARRAY_TANGENT] = ft
	fa[Mesh.ARRAY_TEX_UV] = fuv
	fa[Mesh.ARRAY_TEX_UV2] = fuv2
	fa[Mesh.ARRAY_COLOR] = fc
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa)
	return m


## Um fio: do pé (p, na superfície de normal nrm) para fora, curvando para baixo com "cair".
## c = [fios, comprimento, grossura, ponta, cair, espalhar].
static func _um_fio(p: Vector3, nrm: Vector3, uv: Vector2, cor: Color, c: Array, rng: RandomNumberGenerator, fv: PackedVector3Array, fn: PackedVector3Array,
		ft: PackedFloat32Array, fuv: PackedVector2Array, fuv2: PackedVector2Array, fc: PackedColorArray) -> void:
	var comp: float = float(c[1]) * rng.randf_range(0.7, 1.3)
	var gross: float = c[2]
	var ponta: float = c[3]
	var cair: float = c[4]
	var bag: float = c[5]
	var torto := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * bag
	var d0 := (nrm + torto).normalized()
	if d0.length() < 0.1:
		d0 = nrm
	var partes := 3 if cair > 0.25 else 2
	var pts: Array[Vector3] = [p - nrm * 0.004]
	var dirs: Array[Vector3] = []
	for k in partes:
		var tk := (k + 0.5) / partes
		var dk := (d0 * (1.0 - cair * tk) + Vector3.DOWN * cair * tk * 1.6).normalized()
		if dk.length() < 0.1:
			dk = d0
		dirs.append(dk)
		pts.append(pts[k] + dk * comp / partes)
	for k in partes:
		# a ordem dos cantos deixa a fita sempre de frente para a câmera (a largura abre na tela)
		for lado_t: Array in [[-1.0, 0], [1.0, 1], [1.0, 0], [-1.0, 0], [-1.0, 1], [1.0, 1]]:
			var j: int = k + int(lado_t[1])
			var t := float(j) / partes
			var dir: Vector3 = dirs[mini(j, partes - 1)] if j == 0 or j == partes else (dirs[j - 1] + dirs[j]).normalized()
			fv.append(pts[j])
			fn.append(nrm)
			ft.append_array([dir.x, dir.y, dir.z, 1.0])
			fuv.append(uv)
			fuv2.append(Vector2(float(lado_t[0]) * gross * (1.0 - ponta * 0.85 * t), 1.0 + t))
			fc.append(cor)


## Quanto céu a face (do cubinho "c", para o lado "l") vê: 1 = aberto, 0 = tapado (peças grandes).
static func _ceu(cubos: Dictionary, c: Vector3i, l: Vector3i, topo: Dictionary, passos: int, mx_y: int) -> float:
	var fr := c + l
	var tapado := 1 if int(topo.get(Vector2i(fr.x, fr.z), -1048576)) > fr.y else 0
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var q0 := fr
		for _i in passos:
			q0 += d
			if cubos.has(q0):
				tapado += 1
				break
			q0.y += 1
			if q0.y > mx_y:
				break
			if cubos.has(q0):
				tapado += 1
				break
	return 1.0 - tapado / 5.0


## Superfície lisa (peça com "lisa" 1 ou 2): em vez das faces dos cubinhos, uma casca que passa entre
## eles (surface nets). Os cantos de dentro e de fora viram curva; partes finas (bandeira, espada) não
## somem, porque quem decide onde há casca são os próprios cubinhos. "lisa" 2 alisa mais. Cada pedaço
## da casca leva o material e a tinta do cubinho de onde ela sai, então as letras e as cores continuam.
static func _lisa(cubos: Dictionary, vox: float, centro_xz: Vector3, lisa: int, com_ceu: bool, topo: Dictionary, passos: int, mx_y: int, so: Dictionary = {}) -> ArrayMesh:
	var cantos: Array[Vector3i] = []
	for i in 8:
		cantos.append(Vector3i(i & 1, (i >> 1) & 1, (i >> 2) & 1))
	var arestas: Array = []  # pares de cantos da célula
	for i in 8:
		for j in range(i + 1, 8):
			var d: Vector3i = cantos[i] - cantos[j]
			if absi(d.x) + absi(d.y) + absi(d.z) == 1:
				arestas.append([i, j])
	var pos := {}  # célula (canto de menor índice) -> posição em casas (centro dos cubinhos = c + 0,5)
	var quads: Array = []  # [células (4), cubinho, lado]
	var viz := {}  # célula -> {célula vizinha: true}
	for c: Vector3i in cubos:
		for l: Vector3i in Modelo.LADOS:
			if cubos.has(c + l):
				continue
			var nn := Vector3(l)
			var u := Vector3i(int(nn.y), int(nn.z), int(nn.x))
			var w := Vector3i(Vector3(l).cross(Vector3(u)))
			# o centro da face, em casas; as 4 células em volta dela têm o centro em f ± u/2 ± w/2
			var f2 := c * 2 + Vector3i.ONE + l  # dobro, para ficar inteiro
			var cel: Array[Vector3i] = []
			for sgn: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var centro2 := f2 + u * sgn.x + w * sgn.y  # o dobro do centro da célula
				@warning_ignore("integer_division")
				var p := Vector3i(centro2.x / 2, centro2.y / 2, centro2.z / 2) - Vector3i.ONE
				cel.append(p)
				if not pos.has(p):
					var soma := Vector3.ZERO
					var n := 0
					for a: Array in arestas:
						var ca: Vector3i = p + cantos[a[0]]
						var cb: Vector3i = p + cantos[a[1]]
						if cubos.has(ca) != cubos.has(cb):
							soma += (Vector3(ca) + Vector3(cb)) * 0.5 + Vector3(0.5, 0.5, 0.5)
							n += 1
					pos[p] = soma / maxf(n, 1.0)
			for k in 4:
				var a2: Vector3i = cel[k]
				var b2: Vector3i = cel[(k + 1) % 4]
				if not viz.has(a2):
					viz[a2] = {}
				if not viz.has(b2):
					viz[b2] = {}
				viz[a2][b2] = true
				viz[b2][a2] = true
			quads.append([cel, c, l])
	# alisar: cada ponto vai para perto da média dos vizinhos, sem sair da sua célula
	var vezes := 2 if lisa <= 1 else 6
	for _v in vezes:
		var novo := {}
		for p: Vector3i in pos:
			var m := Vector3.ZERO
			var nv := 0
			for q: Vector3i in viz.get(p, {}):
				m += pos[q]
				nv += 1
			var alvo: Vector3 = pos[p] if nv == 0 else (pos[p] as Vector3).lerp(m / nv, 0.6)
			var lo := Vector3(p) + Vector3(0.5, 0.5, 0.5)
			novo[p] = alvo.clamp(lo, lo + Vector3.ONE)
		pos = novo
	# normais: a soma das faces em volta de cada ponto
	var nrm := {}
	for qd: Array in quads:
		var cel2: Array = qd[0]
		var a3: Vector3 = pos[cel2[0]]
		var b3: Vector3 = pos[cel2[1]]
		var c3: Vector3 = pos[cel2[2]]
		var d3: Vector3 = pos[cel2[3]]
		var fn := (c3 - a3).cross(d3 - b3)
		if fn.dot(Vector3(qd[2])) < 0.0:
			fn = -fn
		for p2: Vector3i in cel2:
			nrm[p2] = (nrm.get(p2, Vector3.ZERO) as Vector3) + fn
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cs := PackedColorArray()
	for qd2: Array in quads:
		var cel3: Array = qd2[0]
		var c4: Vector3i = qd2[1]
		var l4: Vector3i = qd2[2]
		if not so.is_empty() and not so.has(c4):
			continue  # a face é de um cubinho do vizinho: ele desenha
		var v: int = cubos[c4]
		@warning_ignore("integer_division")
		var uv := Vector2(v / 64, v % 64)
		var cor := Color(1.0, 0.5, 1.0, 1.0)
		if com_ceu:
			cor.r = _ceu(cubos, c4, l4, topo, passos, mx_y)
		var q: Array = []
		for p3: Vector3i in cel3:
			q.append((pos[p3] as Vector3) * vox - centro_xz)
		for k2: int in [0, 2, 1, 0, 3, 2]:
			vs.append(q[k2])
			var nv2: Vector3 = nrm.get(cel3[k2], Vector3(l4))
			ns.append(nv2.normalized() if nv2.length() > 0.0001 else Vector3(l4))
			uvs.append(uv)
			cs.append(cor)
	var malha := ArrayMesh.new()
	if vs.is_empty():
		return malha
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if com_ceu:
		arr[Mesh.ARRAY_COLOR] = cs
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha
