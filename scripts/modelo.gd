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
var lisa := 0  ## 0 = cubinhos; 1 = superfície lisa; 2 = bem lisa (veja CowMalhas._lisa)
var icone := {}  ## o ícone da peça no inventário (veja CowIcones): modo, ângulo, desenho à mão
var extra := {}  ## dados de quem usa a peça de um jeito especial (a rocha escavável guarda "base")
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


# --- formas, transformar, deformar, cortar, juntar e variar ----------------------
## Tudo dentro de um traço (desfaz de uma vez). "so_tinta" >= 0: mexe só nos cubinhos dessa tinta
## (assim dá para pintar uma parte de uma cor e mexer só nela).

const FORMAS := ["caixa", "bola", "cilindro", "cone", "piramide", "anel", "rocha", "ilha", "tunel"]


## Põe uma forma com a base em "base" (x e z no meio), do tamanho "tam" em cubinhos. Devolve quantos pôs.
func forma(tipo: String, base: Vector3i, tam: Vector3i, v: int, oca := false) -> int:
	tam = tam.max(Vector3i.ONE)
	@warning_ignore("integer_division")
	var ini := Vector3i(base.x - tam.x / 2, base.y, base.z - tam.z / 2)
	var dentro := {}
	for x in tam.x:
		for y in tam.y:
			for z in tam.z:
				if _na_forma(tipo, Vector3(x + 0.5, y + 0.5, z + 0.5), Vector3(tam)):
					dentro[Vector3i(x, y, z)] = true
	comecar_traco()
	var n := 0
	for c: Vector3i in dentro:
		if oca:
			var casca := false
			for l: Vector3i in LADOS:
				if not dentro.has(c + l):
					casca = true
					break
			if not casca:
				continue
		por(ini + c, v)
		n += 1
	fechar_traco()
	return n


static func _na_forma(tipo: String, p: Vector3, t: Vector3) -> bool:
	var u := (p.x / t.x) * 2.0 - 1.0
	var w := (p.z / t.z) * 2.0 - 1.0
	var h := p.y / t.y
	match tipo:
		"bola":
			var y := h * 2.0 - 1.0
			return u * u + y * y + w * w <= 1.0
		"cilindro":
			return u * u + w * w <= 1.0
		"cone":
			return sqrt(u * u + w * w) <= 1.0 - h + 0.5 / t.y
		"piramide":
			return maxf(absf(u), absf(w)) <= 1.0 - h + 0.5 / t.y
		"anel":
			var r_xz := sqrt(u * u + w * w)
			var y2 := h * 2.0 - 1.0
			return (r_xz - 0.65) * (r_xz - 0.65) / (0.35 * 0.35) + y2 * y2 <= 1.0
		"rocha":
			# uma bola irregular (pedra, rochedo, pedaço de montanha)
			var y3 := h * 2.0 - 1.0
			var r3 := sqrt(u * u + y3 * y3 + w * w)
			return r3 <= 0.78 + 0.22 * _ruido3(p * 0.35)
		"ilha":
			# ilha flutuante: em cima quase plana, embaixo uma ponta de rocha irregular
			var r4 := sqrt(u * u + w * w)
			if h >= 0.62:
				var q := (h - 0.62) / 0.38
				return r4 <= (1.0 - q * q * 0.35) * (0.9 + 0.1 * _ruido3(p * 0.4))
			return r4 <= pow(h / 0.62, 0.9) * (0.82 + 0.18 * _ruido3(p * 0.3))
		"tunel":
			# um bloco com um arco aberto de um lado ao outro (em x): túnel, caverna, ponte, porta de muralha
			var y5 := h / 0.72
			return w * w / (0.55 * 0.55) + y5 * y5 > 1.0
	return true  # caixa


## Um ruído simples de 0 a 1, sempre igual para o mesmo ponto (para as formas irregulares).
static func _ruido3(p: Vector3) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var s := 0.0
	for dz in 2:
		for dy in 2:
			for dx in 2:
				var c := i + Vector3(dx, dy, dz)
				var hsh := fposmod(sin(c.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453, 1.0)
				s += hsh * (f.x if dx == 1 else 1.0 - f.x) * (f.y if dy == 1 else 1.0 - f.y) * (f.z if dz == 1 else 1.0 - f.z)
	return s


## As casas que a mudança mexe (tudo, ou só a tinta).
func _escolhidas(so_tinta: int) -> Array:
	if so_tinta < 0:
		return cubos.keys()
	return cubos.keys().filter(func(c: Vector3i) -> bool: return int(cubos[c]) % 64 == so_tinta)


static func _caixa_de(casas: Array) -> Array:
	var a: Vector3i = casas[0]
	var b: Vector3i = casas[0]
	for c: Vector3i in casas:
		a = a.min(c)
		b = b.max(c)
	return [a, b]


## Tira as casas e põe de novo onde "f" mandar (f: Vector3i -> Vector3i).
func _mudar_casas(casas: Array, f: Callable) -> void:
	var valores := {}
	for c: Vector3i in casas:
		valores[c] = cubos[c]
	comecar_traco()
	for c: Vector3i in casas:
		tirar(c)
	for c: Vector3i in valores:
		por(f.call(c), valores[c])
	fechar_traco()


func mover(d: Vector3i, so_tinta := -1) -> void:
	var cs := _escolhidas(so_tinta)
	if not cs.is_empty():
		_mudar_casas(cs, func(c: Vector3i) -> Vector3i: return c + d)


## Gira 90° (vezes 1 a 3) em volta do meio do que foi escolhido. Em "y" a base fica no chão.
func girar(eixo: String, vezes := 1, so_tinta := -1) -> void:
	var cs := _escolhidas(so_tinta)
	if cs.is_empty():
		return
	var cx: Array = _caixa_de(cs)
	var m := (Vector3(cx[0]) + Vector3(cx[1]) + Vector3.ONE) * 0.5
	var chao: int = cx[0].y
	_mudar_casas(cs, func(c: Vector3i) -> Vector3i:
		var p := Vector3(c) + Vector3(0.5, 0.5, 0.5) - m
		for i in posmod(vezes, 4):
			match eixo:
				"y":
					p = Vector3(-p.z, p.y, p.x)
				"x":
					p = Vector3(p.x, -p.z, p.y)
				_:
					p = Vector3(-p.y, p.x, p.z)
		var r := Vector3i((p + m - Vector3(0.5, 0.5, 0.5)).round())
		return r)
	if eixo != "y":  # deitou: a base volta para o chão que era
		var cs2 := _escolhidas(so_tinta)
		if not cs2.is_empty():
			var baixo: int = _caixa_de(cs2)[0].y
			if baixo != chao:
				_juntar_traco_anterior(func() -> void: mover(Vector3i(0, chao - baixo, 0), so_tinta))


## Junta a próxima mudança ao último traço (para desfazer as duas de uma vez).
func _juntar_traco_anterior(f: Callable) -> void:
	var antes: Array = _desfazer.pop_back() if not _desfazer.is_empty() else []
	f.call()
	if not antes.is_empty():
		var agora: Array = _desfazer.pop_back() if not _desfazer.is_empty() else []
		_desfazer.append(antes + agora)


func espelhar(eixo: String, so_tinta := -1) -> void:
	var cs := _escolhidas(so_tinta)
	if cs.is_empty():
		return
	var cx: Array = _caixa_de(cs)
	var a: Vector3i = cx[0]
	var b: Vector3i = cx[1]
	_mudar_casas(cs, func(c: Vector3i) -> Vector3i:
		match eixo:
			"x":
				return Vector3i(a.x + b.x - c.x, c.y, c.z)
			"y":
				return Vector3i(c.x, a.y + b.y - c.y, c.z)
		return Vector3i(c.x, c.y, a.z + b.z - c.z))


## Dobra (x2) ou corta pela metade (x0,5) o tamanho, com a base no mesmo chão e o meio no mesmo lugar.
func escalar(dobro: bool, so_tinta := -1) -> void:
	var cs := _escolhidas(so_tinta)
	if cs.is_empty():
		return
	var cx: Array = _caixa_de(cs)
	var a: Vector3i = cx[0]
	var b: Vector3i = cx[1]
	var mx := (a.x + b.x + 1) * 0.5
	var mz := (a.z + b.z + 1) * 0.5
	var valores := {}
	for c: Vector3i in cs:
		valores[c] = cubos[c]
	comecar_traco()
	for c: Vector3i in cs:
		tirar(c)
	for c: Vector3i in valores:
		if dobro:
			var base := Vector3i(floori(mx + (c.x - mx) * 2.0), a.y + (c.y - a.y) * 2, floori(mz + (c.z - mz) * 2.0))
			for dx in 2:
				for dy in 2:
					for dz in 2:
						por(base + Vector3i(dx, dy, dz), valores[c])
		else:
			var n := Vector3i(floori(mx + (c.x + 0.5 - mx) * 0.5), a.y + floori((c.y - a.y) * 0.5), floori(mz + (c.z + 0.5 - mz) * 0.5))
			if not cubos.has(n):
				por(n, valores[c])
	fechar_traco()


## Deforma pelo caminho de volta: cada casa nova pergunta "de onde eu vim?" (sem buracos).
## "volta": (ponto novo, altura de 0 a 1) -> ponto de origem.
func _deformar(so_tinta: int, folga: int, volta: Callable) -> void:
	var cs := _escolhidas(so_tinta)
	if cs.is_empty():
		return
	var cx: Array = _caixa_de(cs)
	var a: Vector3i = cx[0] - Vector3i(folga, 0, folga)
	var b: Vector3i = cx[1] + Vector3i(folga, 0, folga)
	var alt := maxf(float(cx[1].y - cx[0].y), 1.0)
	var m := Vector3((cx[0].x + cx[1].x + 1) * 0.5, 0.0, (cx[0].z + cx[1].z + 1) * 0.5)
	var origem := {}
	for c: Vector3i in cs:
		origem[c] = cubos[c]
	comecar_traco()
	for c: Vector3i in cs:
		tirar(c)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				var p := Vector3(x + 0.5 - m.x, y, z + 0.5 - m.z)
				var de: Vector3 = volta.call(p, (y - cx[0].y) / alt)
				var c0 := Vector3i(floori(de.x + m.x), y, floori(de.z + m.z))
				if origem.has(c0):
					por(Vector3i(x, y, z), origem[c0])
	fechar_traco()


## Torce em volta do eixo de pé: em cima gira "graus" a mais que embaixo.
func torcer(graus: float, so_tinta := -1) -> void:
	var cs := _escolhidas(so_tinta)
	var folga := 0
	if not cs.is_empty():
		var cx: Array = _caixa_de(cs)
		folga = int(maxf(cx[1].x - cx[0].x, cx[1].z - cx[0].z) * 0.3) + 1
	_deformar(so_tinta, folga, func(p: Vector3, h: float) -> Vector3:
		return p.rotated(Vector3.UP, -deg_to_rad(graus) * h))


## Afina (fator < 1) ou alarga (> 1) para cima: em cima fica "fator" vezes a largura de baixo.
func afinar(fator: float, so_tinta := -1) -> void:
	var cs := _escolhidas(so_tinta)
	var folga := 0
	if not cs.is_empty() and fator > 1.0:
		var cx: Array = _caixa_de(cs)
		folga = int(maxf(cx[1].x - cx[0].x, cx[1].z - cx[0].z) * (fator - 1.0) * 0.5) + 1
	_deformar(so_tinta, folga, func(p: Vector3, h: float) -> Vector3:
		var e := maxf(lerpf(1.0, fator, h), 0.05)
		return Vector3(p.x / e, p.y, p.z / e))


## Curva para o lado (x): em cima anda "cubinhos" para o lado, embaixo nada (como uma árvore torta).
func curvar(cubinhos: float, so_tinta := -1) -> void:
	_deformar(so_tinta, int(absf(cubinhos)) + 1, func(p: Vector3, h: float) -> Vector3:
		return Vector3(p.x - cubinhos * h * h, p.y, p.z))


## Deixa a superfície irregular (pedra, tronco, terra): tira e põe cubinhos na casca, ao acaso.
func irregular(forca: float, semente := 1, so_tinta := -1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var cs := _escolhidas(so_tinta)
	var casca: Array = cs.filter(func(c: Vector3i) -> bool:
		for l: Vector3i in LADOS:
			if not cubos.has(c + l):
				return true
		return false)
	forca = clampf(forca, 0.0, 1.0)
	comecar_traco()
	for c: Vector3i in casca:
		var r := rng.randf()
		if r < forca * 0.5:
			tirar(c)
		elif r < forca:
			var l: Vector3i = LADOS[rng.randi_range(0, 5)]
			if l.y >= 0 and not cubos.has(c + l):
				por(c + l, cubos[c])
	fechar_traco()


## Tira o que está de um lado de um plano ("acima" ou "abaixo" de "valor" no eixo). Devolve o que tirou.
func cortar(eixo: String, valor: int, lado: String) -> Dictionary:
	var tirados := {}
	comecar_traco()
	for c: Vector3i in cubos.keys():
		var k: int = c.y if eixo == "y" else (c.x if eixo == "x" else c.z)
		if (lado == "acima" and k >= valor) or (lado == "abaixo" and k < valor):
			tirados[c] = cubos[c]
			tirar(c)
	fechar_traco()
	return tirados


## Põe os cubinhos de outra peça nesta, deslocados (a outra pode ter outro tamanho de cubinho:
## ela entra no tamanho desta).
func juntar(outro: Modelo, desloc := Vector3i.ZERO) -> void:
	var f := outro.vox / vox
	comecar_traco()
	for c: Vector3i in outro.cubos:
		if is_equal_approx(f, 1.0):
			por(c + desloc, outro.cubos[c])
		else:
			var a := Vector3i((Vector3(c) * f).floor())
			var b := Vector3i((Vector3(c + Vector3i.ONE) * f).ceil()) - Vector3i.ONE
			for x in range(a.x, maxi(b.x, a.x) + 1):
				for y in range(a.y, maxi(b.y, a.y) + 1):
					for z in range(a.z, maxi(b.z, a.z) + 1):
						por(Vector3i(x, y, z) + desloc, outro.cubos[c])
	fechar_traco()


## Uma variação desta peça (nova, esta não muda): tintas vizinhas trocadas ao acaso ("cores", 0 a 1),
## um pouco de torção e curva ("forma", 0 a 1) e superfície irregular ("irregular", 0 a 1).
func variacao(semente: int, cores: float, forma_: float, irregular_: float) -> Modelo:
	var m := Modelo.new()
	m.vox = vox
	m.nome = nome
	m.cubos = cubos.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	if cores > 0.0:
		var troca := {}
		for v: int in m.cubos.values():
			if not troca.has(v) and rng.randf() < cores:
				@warning_ignore("integer_division")
				var mat := v / 64
				troca[v] = valor(mat, clampi(v % 64 + rng.randi_range(-1, 1) * (1 + rng.randi_range(0, 1)), 0, 63))
		for c: Vector3i in m.cubos:
			if troca.has(m.cubos[c]):
				m.cubos[c] = troca[m.cubos[c]]
	if forma_ > 0.0 and not m.cubos.is_empty():
		var cx: Array = _caixa_de(m.cubos.keys())
		var alt := float(cx[1].y - cx[0].y + 1)
		m.torcer(rng.randf_range(-25.0, 25.0) * forma_)
		m.curvar(rng.randf_range(-0.15, 0.15) * alt * forma_)
	if irregular_ > 0.0:
		m.irregular(irregular_ * 0.5, semente)
	m._desfazer.clear()
	m.mudou = true
	return m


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
	if lisa > 0:
		dados["lisa"] = lisa
	if not icone.is_empty():
		dados["icone"] = icone
	if not extra.is_empty():
		dados["extra"] = extra
	if not CowArquivo.gravar(caminho, JSON.stringify(dados)):
		return false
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
	m.lisa = clampi(int(float(dados.get("lisa", 0))), 0, 2)
	m.icone = (dados["icone"] as Dictionary).duplicate() if dados.get("icone") is Dictionary else {}
	m.extra = (dados["extra"] as Dictionary).duplicate() if dados.get("extra") is Dictionary else {}
	var lista: Array = dados["cubos"]
	@warning_ignore("integer_division")
	for i in lista.size() / 5:
		var c := Vector3i(int(lista[i * 5]), int(lista[i * 5 + 1]), int(lista[i * 5 + 2]))
		if m.cabe(c):
			m.cubos[c] = valor(int(lista[i * 5 + 3]), int(lista[i * 5 + 4]))
	return m
