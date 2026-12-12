class_name CowTerreno
extends RefCounted
## O chão de um mundo: uma grade de alturas e, em cada casa, que tipo de chão ela é.
## Fica guardado dentro do arquivo do mundo (mundos/<id>.json, campo "terreno").

const TIPOS := [
	{"nome": "Grama", "mat": 62, "tinta": 22, "cor": Color("3f7f4e")},
	{"nome": "Terra", "mat": 61, "tinta": 19, "cor": Color("6b4a2b")},
	{"nome": "Areia", "mat": 61, "tinta": 8, "cor": Color("d9c58c")},
	{"nome": "Pedra", "mat": 10, "tinta": 2, "cor": Color("7a8089")},
	{"nome": "Água", "mat": 14, "tinta": 25, "cor": Color("2456a6")},
	{"nome": "Grama escura", "mat": 62, "tinta": 23, "cor": Color("244f2d")},
	{"nome": "Neve", "mat": 61, "tinta": 0, "cor": Color("e6ecf0")},
	# (os de baixo vieram depois: ficam no fim para os mundos antigos não mudarem)
	{"nome": "Lama", "mat": 61, "tinta": 20, "cor": Color("4a3524")},
	{"nome": "Cinzas", "mat": 61, "tinta": 3, "cor": Color("4a4c52")},
	{"nome": "Musgo", "mat": 62, "tinta": 21, "cor": Color("6f8a3c")},
	{"nome": "Chão mágico", "mat": 62, "tinta": 27, "cor": Color("6a4a9a")},
]
const AGUA := 4

var n := 48  ## casas de cada lado
var cel := 1.0  ## tamanho da casa, em metros
var alturas := PackedFloat32Array()  ## (n + 1) x (n + 1) cantos
var chao := PackedByteArray()  ## n x n casas
## Onde fica o canto da grade (casa 0, 0) no mundo, em x e z. Num mundo comum o chão fica no meio
## (canto = -meio); num mundo aberto o chão é uma janela que anda com o jogador.
var canto := Vector2.ZERO
## O bioma de cada casa (n x n): 0 = nenhum; k = o bioma biomas[k - 1] (ids do projeto).
var bioma := PackedByteArray()
var biomas: Array = []
## O líquido de cada casa de água (n x n): 0 = a água comum; k = o líquido liquidos[k - 1] (ids do projeto).
var liquido := PackedByteArray()
var liquidos: Array = []
## A altura do capim de cada casa (n x n), para o capim de traços: 0 = a normal (do material); k > 0 = (k - 1)%
## da normal (1 = cortado, 101 = normal, até 255 = 2,5 vezes). Vazio = tudo normal.
var capim := PackedByteArray()
const CAPIM_TIPOS := [0, 5, 9]  ## grama, grama escura e musgo: onde nasce capim
## A cor de cada líquido do projeto (id -> tinta), para desenhar (CowLiquido.publicar).
static var tintas_liquidos := {}


static func novo(casas := 48, tamanho := 1.0) -> CowTerreno:
	var t := CowTerreno.new()
	t.n = casas
	t.cel = tamanho
	t.alturas.resize((casas + 1) * (casas + 1))
	t.alturas.fill(0.0)
	t.chao.resize(casas * casas)
	t.chao.fill(0)
	t.canto = Vector2(-t.meio(), -t.meio())
	t.bioma.resize(casas * casas)
	t.bioma.fill(0)
	t.liquido.resize(casas * casas)
	t.liquido.fill(0)
	return t


## O líquido (id) numa casa de água, ou "" (água comum, ou não é água).
func liquido_em(x: float, z: float) -> String:
	if tipo_em(x, z) != AGUA or liquido.size() != n * n:
		return ""
	var c := casa_de(x, z)
	var l := liquido[clampi(c.y, 0, n - 1) * n + clampi(c.x, 0, n - 1)]
	return str(liquidos[l - 1]) if l > 0 and l <= liquidos.size() else ""


func codigo_liquido(id: String) -> int:
	if id == "":
		return 0
	var i := liquidos.find(id)
	if i < 0:
		if liquidos.size() >= 255:
			return 0
		liquidos.append(id)
		i = liquidos.size() - 1
	return i + 1


## Põe um líquido numa casa (o chão dela vira água). "" = água comum.
func por_liquido(i: int, j: int, id: String) -> void:
	if i >= 0 and j >= 0 and i < n and j < n:
		if liquido.size() != n * n:
			liquido.resize(n * n)
			liquido.fill(0)
		chao[j * n + i] = AGUA
		liquido[j * n + i] = codigo_liquido(id)


## O bioma (id) numa casa, ou "".
func bioma_em(x: float, z: float) -> String:
	if not dentro(x, z):
		return ""
	var c := casa_de(x, z)
	var b := bioma[clampi(c.y, 0, n - 1) * n + clampi(c.x, 0, n - 1)]
	return str(biomas[b - 1]) if b > 0 and b <= biomas.size() else ""


## O número de um bioma neste chão (põe na lista se ainda não está).
func codigo_bioma(id: String) -> int:
	if id == "":
		return 0
	var i := biomas.find(id)
	if i < 0:
		if biomas.size() >= 255:
			return 0
		biomas.append(id)
		i = biomas.size() - 1
	return i + 1


func por_bioma(i: int, j: int, id: String) -> void:
	if i >= 0 and j >= 0 and i < n and j < n:
		bioma[j * n + i] = codigo_bioma(id)


## Metade do tamanho (num mundo comum o chão vai de -meio a +meio em x e z).
func meio() -> float:
	return n * cel * 0.5


## O tamanho do chão em metros.
func lado() -> float:
	return n * cel


## O meio do chão no mundo.
func centro() -> Vector2:
	return canto + Vector2(lado(), lado()) * 0.5


## Se o ponto (x, z) está em cima do chão (com "margem" metros a mais).
func dentro(x: float, z: float, margem := 0.0) -> bool:
	return x >= canto.x - margem and z >= canto.y - margem and x <= canto.x + lado() + margem and z <= canto.y + lado() + margem


## A casa (coluna, linha) de um ponto, sem limitar à grade.
func casa_de(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - canto.x) / cel), floori((z - canto.y) / cel))


## O ponto do mundo de um canto da grade (i, j).
func ponto_de(i: float, j: float) -> Vector2:
	return Vector2(canto.x + i * cel, canto.y + j * cel)


func altura_em(x: float, z: float) -> float:
	var fx := clampf((x - canto.x) / cel, 0.0, n - 0.0001)
	var fz := clampf((z - canto.y) / cel, 0.0, n - 0.0001)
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
	var i := clampi(floori((x - canto.x) / cel), 0, n - 1)
	var j := clampi(floori((z - canto.y) / cel), 0, n - 1)
	return chao[j * n + i]


## A altura do capim num ponto, em relação à normal do material (1 = normal, 0 = cortado).
func capim_em(x: float, z: float) -> float:
	if capim.size() != n * n:
		return 1.0
	var i := clampi(floori((x - canto.x) / cel), 0, n - 1)
	var j := clampi(floori((z - canto.y) / cel), 0, n - 1)
	var v := capim[j * n + i]
	return 1.0 if v == 0 else (v - 1) / 100.0


## Muda o capim num círculo: "crescer" e "encurtar" (quanto = parte da altura normal), "cortar", "altura"
## (quanto = a altura, 1 = normal), "queimar" (corta e a grama vira cinzas) e "normal" (volta ao do
## material). Devolve quantas casas mudaram.
func mudar_capim(centro: Vector3, raio: float, modo: String, quanto := 0.2, formato := "redondo") -> int:
	if capim.size() != n * n:
		capim.resize(n * n)
		capim.fill(0)
	var c := Vector2(centro.x, centro.z)
	var feitas := 0
	var a := casa_de(centro.x - raio, centro.z - raio)
	var b := casa_de(centro.x + raio, centro.z + raio)
	for j in range(clampi(a.y, 0, n - 1), clampi(b.y, 0, n - 1) + 1):
		for i in range(clampi(a.x, 0, n - 1), clampi(b.x, 0, n - 1) + 1):
			var p := Vector2(canto.x + (i + 0.5) * cel, canto.y + (j + 0.5) * cel)
			var d := p - c
			if (maxf(absf(d.x), absf(d.y)) if formato == "quadrado" else d.length()) > raio:
				continue
			var k := j * n + i
			var v := capim[k]
			var atual := 1.0 if v == 0 else (v - 1) / 100.0
			var novo := atual
			match modo:
				"crescer":
					novo = atual + quanto
				"encurtar":
					novo = atual - quanto
				"cortar":
					novo = 0.0
				"altura":
					novo = quanto
				"queimar":
					novo = 0.0
					if CAPIM_TIPOS.has(chao[k]):
						chao[k] = 8
				"normal":
					if v != 0:
						capim[k] = 0
						feitas += 1
					continue
			var nv := clampi(roundi(clampf(novo, 0.0, 2.54) * 100.0) + 1, 1, 255)
			if nv != v:
				capim[k] = nv
				feitas += 1
	return feitas


## Pinta o chão num círculo.
func pintar(centro: Vector3, raio: float, tipo: int, liq := "") -> void:
	var cl := codigo_liquido(liq) if tipo == AGUA else 0
	if tipo == AGUA and liquido.size() != n * n:
		liquido.resize(n * n)
		liquido.fill(0)
	for j in n:
		for i in n:
			var p := Vector2(canto.x + (i + 0.5) * cel, canto.y + (j + 0.5) * cel)
			if p.distance_to(Vector2(centro.x, centro.z)) <= raio:
				chao[j * n + i] = tipo
				if tipo == AGUA:
					liquido[j * n + i] = cl


## Sobe (quanto > 0) ou desce o terreno, mais no meio do pincel e menos na beira.
func elevar(centro: Vector3, raio: float, quanto: float) -> void:
	for j in n + 1:
		for i in n + 1:
			var p := Vector2(canto.x + i * cel, canto.y + j * cel)
			var d := p.distance_to(Vector2(centro.x, centro.z))
			if d <= raio:
				var k := 1.0 - d / raio
				alturas[j * (n + 1) + i] += quanto * k * k * (3.0 - 2.0 * k)


## Alisa o terreno no pincel.
func alisar(centro: Vector3, raio: float) -> void:
	var nova := alturas.duplicate()
	for j in range(1, n):
		for i in range(1, n):
			var p := Vector2(canto.x + i * cel, canto.y + j * cel)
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
	var i0 := clampi(int(floor((centro.x - raio - canto.x) / cel)), 0, n)
	var i1 := clampi(int(ceil((centro.x + raio - canto.x) / cel)), 0, n)
	var j0 := clampi(int(floor((centro.z - raio - canto.y) / cel)), 0, n)
	var j1 := clampi(int(ceil((centro.z + raio - canto.y) / cel)), 0, n)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var w := peso_pincel(canto.x + i * cel - centro.x, canto.y + j * cel - centro.z, raio, formato, suave)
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
				alturas[j * (n + 1) + i] += ru.get_noise_2d(i + roundi(canto.x / cel), j + roundi(canto.y / cel)) * forca * 2.0 * w)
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
func pintar_pincel(centro: Vector3, raio: float, tipo: int, formato := "redondo", suave := 0.0, semente := 1, liq := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var cl := codigo_liquido(liq) if tipo == AGUA else 0
	if tipo == AGUA and liquido.size() != n * n:
		liquido.resize(n * n)
		liquido.fill(0)
	for j in n:
		for i in n:
			var w := peso_pincel(canto.x + (i + 0.5) * cel - centro.x, canto.y + (j + 0.5) * cel - centro.z, raio, formato, suave)
			if w > 0.0 and (suave <= 0.0 or rng.randf() < w * 1.4):
				chao[j * n + i] = tipo
				if tipo == AGUA:
					liquido[j * n + i] = cl


## A inclinação (0 = plano, 1 = 45 graus) num ponto.
func inclinacao_em(x: float, z: float) -> float:
	var e := cel * 0.5
	var gx := (altura_em(x + e, z) - altura_em(x - e, z)) / (2.0 * e)
	var gz := (altura_em(x, z + e) - altura_em(x, z - e)) / (2.0 * e)
	return Vector2(gx, gz).length()


## Os índices de cantos (i0, j0, i1, j1) de um retângulo do mundo, dentro do chão.
func _retangulo(a: Vector2, b: Vector2) -> Rect2i:
	var i0 := clampi(int(round((minf(a.x, b.x) - canto.x) / cel)), 0, n)
	var i1 := clampi(int(round((maxf(a.x, b.x) - canto.x) / cel)), 0, n)
	var j0 := clampi(int(round((minf(a.y, b.y) - canto.y) / cel)), 0, n)
	var j1 := clampi(int(round((maxf(a.y, b.y) - canto.y) / cel)), 0, n)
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
func colar_regiao(d: Dictionary, canto_c: Vector2, com_chao := true, com_alturas := true) -> void:
	var w: int = d["w"]
	var h: int = d["h"]
	var i0 := int(round((canto_c.x - self.canto.x) / cel))
	var j0 := int(round((canto_c.y - self.canto.y) / cel))
	var base := altura_em(canto_c.x, canto_c.y)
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
			var x := canto.x + i * cel
			var z := canto.y + j * cel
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
				var x := canto.x + i * cel
				var z := canto.y + j * cel
				if x >= mn.x and x <= mx.x and z >= mn.y and z <= mx.y:
					s += alturas[j * (n + 1) + i]
					c += 1
		altura = s / c if c > 0 else altura_em((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5)
	for j in n + 1:
		for i in n + 1:
			var x := canto.x + i * cel
			var z := canto.y + j * cel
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
		if not dentro(p.x, p.z, 50.0):
			if t > 2000.0:
				return null
		if dentro(p.x, p.z) and p.y <= altura_em(p.x, p.z):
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
			if chao[j * n + i] == AGUA and liquido.size() == n * n and liquido[j * n + i] > 0 and liquido[j * n + i] <= liquidos.size():
				uv.y = float(tintas_liquidos.get(str(liquidos[liquido[j * n + i] - 1]), tp["tinta"]))
			var ids := [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]
			var ps := []
			for k in 4:
				var ii: int = ids[k] % (n + 1)
				@warning_ignore("integer_division")
				var jj: int = ids[k] / (n + 1)
				ps.append(Vector3(canto.x + ii * cel, alturas[ids[k]], canto.y + jj * cel))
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
			uvs.append(Vector2(61, 20))
	var xa := canto.x
	var xb := canto.x + lado()
	var za := canto.y
	var zb := canto.y + lado()
	for i in n:
		var x0 := canto.x + i * cel
		var x1 := x0 + cel
		var z0 := canto.y + i * cel
		var z1 := z0 + cel
		borda.call(Vector3(x1, alturas[n * (n + 1) + i + 1], zb), Vector3(x0, alturas[n * (n + 1) + i], zb), Vector3(0, 0, 1))
		borda.call(Vector3(x0, alturas[i], za), Vector3(x1, alturas[i + 1], za), Vector3(0, 0, -1))
		borda.call(Vector3(xb, alturas[i * (n + 1) + n], z0), Vector3(xb, alturas[(i + 1) * (n + 1) + n], z1), Vector3(1, 0, 0))
		borda.call(Vector3(xa, alturas[(i + 1) * (n + 1)], z1), Vector3(xa, alturas[i * (n + 1)], z0), Vector3(-1, 0, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## O ruído que entorta a divisa entre dois chãos (o mesmo em todo o mundo: os pedaços se encaixam).
static var _ruido_divisa: FastNoiseLite = null
const DIVISA_PARTES := 4  ## cada casa da divisa vira 4 × 4 pedacinhos
const DIVISA_ONDA := 0.55  ## quanto a divisa entorta, em casas


## O chão de uma casa como fica na malha: material e tinta (a água de um líquido com a cor dele).
func _uv_casa(i: int, j: int, uv_tipo: Array[Vector2], com_liq: bool) -> Vector2:
	var k := clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)
	var uv: Vector2 = uv_tipo[mini(chao[k], uv_tipo.size() - 1)]
	if com_liq and chao[k] == AGUA:
		var lq := liquido[k]
		if lq > 0 and lq <= liquidos.size():
			uv.y = float(tintas_liquidos.get(str(liquidos[lq - 1]), uv.y))
	return uv


## Se a casa encosta (dos lados ou na diagonal) noutro chão.
func _na_divisa(i: int, j: int, com_liq: bool) -> bool:
	var k := j * n + i
	var c := chao[k]
	var l := liquido[k] if com_liq else 0
	for dj in range(-1, 2):
		var jj := clampi(j + dj, 0, n - 1)
		for di in range(-1, 2):
			var kk := jj * n + clampi(i + di, 0, n - 1)
			if chao[kk] != c or (com_liq and liquido[kk] != l):
				return true
	return false


## Uma casa na divisa entre chãos: vira pedacinhos, e cada um pega o chão que "pesa" mais no ponto
## (a mistura das 4 casas em volta, de centro a centro), um pouco entortado pelo ruído. A escadinha de
## quadrados vira uma beira ondulada; as alturas seguem os mesmos dois triângulos da casa (não abre fresta).
func _casa_organica(i: int, j: int, b: int, nw: int, normal: PackedVector3Array, fu: PackedFloat32Array, uv_tipo: Array[Vector2], com_liq: bool, vs: PackedVector3Array, ns: PackedVector3Array, uvs: PackedVector2Array, cores: PackedColorArray) -> void:
	if _ruido_divisa == null:
		_ruido_divisa = FastNoiseLite.new()
		_ruido_divisa.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_ruido_divisa.frequency = 0.35
		_ruido_divisa.fractal_octaves = 2
	var w := n + 1
	var h00 := alturas[j * w + i]
	var h10 := alturas[j * w + i + 1]
	var h11 := alturas[(j + 1) * w + i + 1]
	var h01 := alturas[(j + 1) * w + i]
	var n00 := normal[b]
	var n10 := normal[b + 1]
	var n11 := normal[b + nw + 1]
	var n01 := normal[b + nw]
	var f00 := _fundo_canto(fu, i, j)
	var f10 := _fundo_canto(fu, i + 1, j)
	var f11 := _fundo_canto(fu, i + 1, j + 1)
	var f01 := _fundo_canto(fu, i, j + 1)
	var x0 := canto.x + i * cel
	var z0 := canto.y + j * cel
	var s := DIVISA_PARTES
	var ps: Array[Vector3] = []
	var nn: Array[Vector3] = []
	var ff: Array[float] = []
	for sj in s + 1:
		var v := float(sj) / s
		for si in s + 1:
			var u := float(si) / s
			var h := (h00 + u * (h10 - h00) + v * (h11 - h10)) if u >= v else (h00 + v * (h01 - h00) + u * (h11 - h01))
			ps.append(Vector3(x0 + u * cel, h, z0 + v * cel))
			nn.append((n00 * (1.0 - u) * (1.0 - v) + n10 * u * (1.0 - v) + n11 * u * v + n01 * (1.0 - u) * v).normalized())
			ff.append(f00 * (1.0 - u) * (1.0 - v) + f10 * u * (1.0 - v) + f11 * u * v + f01 * (1.0 - u) * v)
	for sj in s:
		for si in s:
			# o ponto do meio do pedacinho, entortado, em "casas" (0 = centro da casa 0)
			var cx := i + (si + 0.5) / s
			var cz := j + (sj + 0.5) / s
			var wx := _ruido_divisa.get_noise_2d(cx * cel / maxf(cel, 0.01), cz) * DIVISA_ONDA
			var wz := _ruido_divisa.get_noise_2d(cx + 173.0, cz - 91.0) * DIVISA_ONDA
			var gx := clampf(cx + wx - 0.5, i - 1.0, i + 1.0)
			var gz := clampf(cz + wz - 0.5, j - 1.0, j + 1.0)
			var ia := floori(gx)
			var ja := floori(gz)
			var fx := gx - ia
			var fz := gz - ja
			var pesos := {}
			for q: Array in [[ia, ja, (1.0 - fx) * (1.0 - fz)], [ia + 1, ja, fx * (1.0 - fz)], [ia, ja + 1, (1.0 - fx) * fz], [ia + 1, ja + 1, fx * fz]]:
				var uvq := _uv_casa(int(q[0]), int(q[1]), uv_tipo, com_liq)
				pesos[uvq] = float(pesos.get(uvq, 0.0)) + float(q[2])
			var uv: Vector2 = uv_tipo[0]
			var maior := -1.0
			for k2: Vector2 in pesos:
				if float(pesos[k2]) > maior:
					maior = float(pesos[k2])
					uv = k2
			var agua := uv.x == float(TIPOS[AGUA]["mat"]) and (uv.y == float(TIPOS[AGUA]["tinta"]) or _tinta_de_liquido(uv.y))
			var a := sj * (s + 1) + si
			for k3: int in [a, a + 1, a + s + 2, a, a + s + 2, a + s + 1]:
				vs.append(ps[k3])
				ns.append(nn[k3])
				uvs.append(uv)
				cores.append(Color(1.0, ff[k3], 0.0, 1.0) if agua else Color(1.0, 0.0, 0.0, 1.0))


func _tinta_de_liquido(t: float) -> bool:
	for v: Variant in tintas_liquidos.values():
		if float(v) == t:
			return true
	return false


## Uma impressão digital de um pedaço do chão (com uma casa de margem, porque as normais da borda
## olham os vizinhos, e a divisa entre chãos olha as casas vizinhas): muda quando qualquer altura ou
## tipo de chão do pedaço (ou da volta dele) muda.
func hash_pedaco(i0: int, j0: int, i1: int, j1: int) -> int:
	var w := n + 1
	var h := 17
	var a := maxi(i0 - 1, 0)
	var b := mini(i1 + 2, w)
	for j in range(maxi(j0 - 1, 0), mini(j1 + 2, w)):
		h = (h * 31 + hash(alturas.slice(j * w + a, j * w + b))) & 0x3fffffffffffffff
	var ca := maxi(i0 - 1, 0)
	var cb := mini(i1 + 1, n)
	for j in range(maxi(j0 - 1, 0), mini(j1 + 1, n)):
		h = (h * 31 + hash(chao.slice(j * n + ca, j * n + cb))) & 0x3fffffffffffffff
		if liquido.size() == n * n:
			h = (h * 31 + hash(liquido.slice(j * n + ca, j * n + cb))) & 0x3fffffffffffffff
	return (h * 31 + hash(tintas_liquidos)) & 0x3fffffffffffffff if not tintas_liquidos.is_empty() else h


## A malha de um pedaço do chão (casas i0..i1-1, j0..j1-1), com a saia só onde ele toca a borda do mundo.
## Quão funda é cada casa de água (0 na beira, 1 a 4 m ou mais da beira): a água fica mais clara e
## verde perto da terra e escura no meio. Guardado até o chão mudar.
var _fundo := PackedFloat32Array()
var _fundo_hash := 0


func fundos() -> PackedFloat32Array:
	var h := hash(chao)
	if h == _fundo_hash and _fundo.size() == n * n:
		return _fundo
	_fundo_hash = h
	_fundo.resize(n * n)
	var tem := false
	for k in n * n:
		_fundo[k] = 1.0e9 if chao[k] == AGUA else 0.0
		tem = tem or chao[k] == AGUA
	if tem:
		for passada in 2:
			var ordem := range(n * n) if passada == 0 else range(n * n - 1, -1, -1)
			var viz: Array = [[-1, 0, 1.0], [0, -1, 1.0], [-1, -1, 1.4142], [1, -1, 1.4142]] if passada == 0 else [[1, 0, 1.0], [0, 1, 1.0], [1, 1, 1.4142], [-1, 1, 1.4142]]
			for k: int in ordem:
				if _fundo[k] == 0.0:
					continue
				var i := k % n
				var j := k / n
				var melhor := _fundo[k]
				for o: Array in viz:
					var i2: int = i + int(o[0])
					var j2: int = j + int(o[1])
					if i2 >= 0 and j2 >= 0 and i2 < n and j2 < n:
						melhor = minf(melhor, _fundo[j2 * n + i2] + float(o[2]))
				_fundo[k] = melhor
		for k in n * n:
			_fundo[k] = clampf((_fundo[k] * cel - 0.5) / 4.0, 0.0, 1.0)
	return _fundo


## O fundo num canto da grade: a média das 4 casas em volta (beira = 0).
func _fundo_canto(f: PackedFloat32Array, i: int, j: int) -> float:
	var s := 0.0
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		var a := i + d.x
		var b := j + d.y
		if a >= 0 and b >= 0 and a < n and b < n:
			s += f[b * n + a]
	return s * 0.25


func malha_pedaco(i0: int, j0: int, i1: int, j1: int, saias := true, organica := true) -> ArrayMesh:
	var vs := PackedVector3Array()
	var cores := PackedColorArray()
	var fu := fundos()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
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
	var com_liq := liquido.size() == n * n and not liquidos.is_empty()
	for j in range(j0, j1):
		var z0 := canto.y + j * cel
		var z1 := z0 + cel
		for i in range(i0, i1):
			var uv: Vector2 = uv_tipo[mini(chao[j * n + i], ult)]
			if com_liq and chao[j * n + i] == AGUA:
				var lq := liquido[j * n + i]
				if lq > 0 and lq <= liquidos.size():
					uv.y = float(tintas_liquidos.get(str(liquidos[lq - 1]), uv.y))
			if organica and _na_divisa(i, j, com_liq):
				_casa_organica(i, j, (j - j0) * nw + (i - i0), nw, normal, fu, uv_tipo, com_liq, vs, ns, uvs, cores)
				continue
			var x0 := canto.x + i * cel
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
			if chao[j * n + i] == AGUA:
				var f00 := _fundo_canto(fu, i, j)
				var f10 := _fundo_canto(fu, i + 1, j)
				var f11 := _fundo_canto(fu, i + 1, j + 1)
				var f01 := _fundo_canto(fu, i, j + 1)
				for fv: float in [f00, f10, f11, f00, f11, f01]:
					cores.append(Color(1.0, fv, 0.0, 1.0))
			else:
				for _k in 6:
					cores.append(Color(1.0, 0.0, 0.0, 1.0))
	# a saia: paredes nas bordas do mundo, para ele não parecer uma folha de papel
	var fundo := -3.0
	var saia := Vector2(61, 20)
	var borda := func(a: Vector3, b2: Vector3, nn: Vector3) -> void:
		for p: Vector3 in [a, b2, Vector3(b2.x, fundo, b2.z), a, Vector3(b2.x, fundo, b2.z), Vector3(a.x, fundo, a.z)]:
			vs.append(p)
			ns.append(nn)
			uvs.append(saia)
			cores.append(Color(1.0, 0.0, 0.0, 1.0))
	var xa := canto.x
	var xb := canto.x + lado()
	var za := canto.y
	var zb := canto.y + lado()
	if j1 == n and saias:
		for i in range(i0, i1):
			var x0 := canto.x + i * cel
			borda.call(Vector3(x0 + cel, alturas[n * w + i + 1], zb), Vector3(x0, alturas[n * w + i], zb), Vector3(0, 0, 1))
	if j0 == 0 and saias:
		for i in range(i0, i1):
			var x0 := canto.x + i * cel
			borda.call(Vector3(x0, alturas[i], za), Vector3(x0 + cel, alturas[i + 1], za), Vector3(0, 0, -1))
	if i1 == n and saias:
		for j in range(j0, j1):
			var z0 := canto.y + j * cel
			borda.call(Vector3(xb, alturas[j * w + n], z0), Vector3(xb, alturas[(j + 1) * w + n], z0 + cel), Vector3(1, 0, 0))
	if i0 == 0 and saias:
		for j in range(j0, j1):
			var z0 := canto.y + j * cel
			borda.call(Vector3(xa, alturas[(j + 1) * w], z0 + cel), Vector3(xa, alturas[j * w], z0), Vector3(-1, 0, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cores
	var mm := ArrayMesh.new()
	if vs.is_empty():
		return mm
	mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mm


# --- janela (mundo aberto) ---------------------------------------------------------------------

## Um pedaço quadrado de "tam" casas a partir da casa (i0, j0): {"alturas": [...], "chao": base64}.
func fatia(i0: int, j0: int, tam: int) -> Dictionary:
	var hs := []
	hs.resize((tam + 1) * (tam + 1))
	var k := 0
	for j in range(j0, j0 + tam + 1):
		for i in range(i0, i0 + tam + 1):
			hs[k] = snappedf(alturas[clampi(j, 0, n) * (n + 1) + clampi(i, 0, n)], 0.01)
			k += 1
	var ch := PackedByteArray()
	ch.resize(tam * tam)
	var bi := PackedByteArray()
	bi.resize(tam * tam)
	var tem_bioma := false
	var li := PackedByteArray()
	li.resize(tam * tam)
	var tem_liq := false
	k = 0
	for j in range(j0, j0 + tam):
		for i in range(i0, i0 + tam):
			var kk := clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)
			ch[k] = chao[kk]
			bi[k] = bioma[kk] if kk < bioma.size() else 0
			tem_bioma = tem_bioma or bi[k] > 0
			li[k] = liquido[kk] if kk < liquido.size() else 0
			tem_liq = tem_liq or li[k] > 0
			k += 1
	var d := {"alturas": hs, "chao": Marshalls.raw_to_base64(ch)}
	if capim.size() == n * n:
		var cp := PackedByteArray()
		cp.resize(tam * tam)
		var tem_cp := false
		var kc := 0
		for j in range(j0, j0 + tam):
			for i in range(i0, i0 + tam):
				cp[kc] = capim[clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)]
				tem_cp = tem_cp or cp[kc] != 0
				kc += 1
		if tem_cp:
			d["capim"] = Marshalls.raw_to_base64(cp)
	if tem_bioma:
		d["bioma"] = Marshalls.raw_to_base64(bi)
		d["biomas"] = biomas.duplicate()
	if tem_liq:
		d["liquido"] = Marshalls.raw_to_base64(li)
		d["liquidos"] = liquidos.duplicate()
	return d


## Põe um pedaço (de fatia()) a partir da casa (i0, j0). Sem alturas, fica plano; sem chão, grama.
func por_fatia(d: Dictionary, i0: int, j0: int, tam: int) -> void:
	var hs: Array = d.get("alturas", [])
	var ch := Marshalls.base64_to_raw(str(d.get("chao", "")))
	var tem_h := hs.size() == (tam + 1) * (tam + 1)
	var tem_c := ch.size() == tam * tam
	var bi := Marshalls.base64_to_raw(str(d.get("bioma", "")))
	var nomes: Array = d.get("biomas", [])
	var cod := PackedByteArray()  # o número do bioma do pedaço -> o número dele aqui
	cod.resize(256)
	cod.fill(0)
	for q in nomes.size():
		cod[q + 1] = codigo_bioma(str(nomes[q]))
	var tem_b := bi.size() == tam * tam
	var li := Marshalls.base64_to_raw(str(d.get("liquido", "")))
	var nomes_l: Array = d.get("liquidos", [])
	var cod_l := PackedByteArray()
	cod_l.resize(256)
	cod_l.fill(0)
	for q in nomes_l.size():
		cod_l[q + 1] = codigo_liquido(str(nomes_l[q]))
	var tem_l := li.size() == tam * tam
	if liquido.size() != n * n:
		liquido.resize(n * n)
		liquido.fill(0)
	var cp := Marshalls.base64_to_raw(str(d.get("capim", "")))
	var tem_cp := cp.size() == tam * tam
	if tem_cp and capim.size() != n * n:
		capim.resize(n * n)
		capim.fill(0)
	for j in tam + 1:
		var jj := j0 + j
		if jj < 0 or jj > n:
			continue
		for i in tam + 1:
			var ii := i0 + i
			if ii < 0 or ii > n:
				continue
			alturas[jj * (n + 1) + ii] = float(hs[j * (tam + 1) + i]) if tem_h else 0.0
	for j in tam:
		var jj := j0 + j
		if jj < 0 or jj >= n:
			continue
		for i in tam:
			var ii := i0 + i
			if ii < 0 or ii >= n:
				continue
			chao[jj * n + ii] = ch[j * tam + i] if tem_c else 0
			bioma[jj * n + ii] = cod[bi[j * tam + i]] if tem_b else 0
			liquido[jj * n + ii] = cod_l[li[j * tam + i]] if tem_l else 0
			if capim.size() == n * n:
				capim[jj * n + ii] = cp[j * tam + i] if tem_cp else 0


## Anda a janela do chão para outro canto (em casas inteiras). O que continua dentro fica; o resto
## fica plano, esperando quem carregar.
func deslocar(novo_canto: Vector2) -> void:
	var di := roundi((novo_canto.x - canto.x) / cel)
	var dj := roundi((novo_canto.y - canto.y) / cel)
	if di == 0 and dj == 0:
		canto = novo_canto
		return
	var w := n + 1
	# linha por linha, com pedaços inteiros (rápido): o que cai fora vira zero
	var h2 := PackedFloat32Array()
	var zeros_h := PackedFloat32Array()
	zeros_h.resize(w)
	zeros_h.fill(0.0)
	for j in w:
		var jv := j + dj
		if jv < 0 or jv >= w:
			h2.append_array(zeros_h)
			continue
		var a := clampi(di, 0, w)
		var b := clampi(w + di, 0, w)
		var esq := clampi(-di, 0, w)
		h2.append_array(zeros_h.slice(0, esq))
		h2.append_array(alturas.slice(jv * w + a, jv * w + b))
		h2.append_array(zeros_h.slice(0, w - esq - (b - a)))
	var c2 := PackedByteArray()
	var zeros_c := PackedByteArray()
	zeros_c.resize(n)
	zeros_c.fill(0)
	for j in n:
		var jv2 := j + dj
		if jv2 < 0 or jv2 >= n:
			c2.append_array(zeros_c)
			continue
		var a2 := clampi(di, 0, n)
		var b2 := clampi(n + di, 0, n)
		var esq2 := clampi(-di, 0, n)
		c2.append_array(zeros_c.slice(0, esq2))
		c2.append_array(chao.slice(jv2 * n + a2, jv2 * n + b2))
		c2.append_array(zeros_c.slice(0, n - esq2 - (b2 - a2)))
	alturas = h2
	chao = c2
	if bioma.size() == n * n:
		var b2 := PackedByteArray()
		for j in n:
			var jv3 := j + dj
			if jv3 < 0 or jv3 >= n:
				b2.append_array(zeros_c)
				continue
			var a3 := clampi(di, 0, n)
			var b3 := clampi(n + di, 0, n)
			var esq3 := clampi(-di, 0, n)
			b2.append_array(zeros_c.slice(0, esq3))
			b2.append_array(bioma.slice(jv3 * n + a3, jv3 * n + b3))
			b2.append_array(zeros_c.slice(0, n - esq3 - (b3 - a3)))
		bioma = b2
	if liquido.size() == n * n:
		var l2 := PackedByteArray()
		for j in n:
			var jv4 := j + dj
			if jv4 < 0 or jv4 >= n:
				l2.append_array(zeros_c)
				continue
			var a4 := clampi(di, 0, n)
			var b4 := clampi(n + di, 0, n)
			var esq4 := clampi(-di, 0, n)
			l2.append_array(zeros_c.slice(0, esq4))
			l2.append_array(liquido.slice(jv4 * n + a4, jv4 * n + b4))
			l2.append_array(zeros_c.slice(0, n - esq4 - (b4 - a4)))
		liquido = l2
	if capim.size() == n * n:
		var k2 := PackedByteArray()
		for j in n:
			var jv5 := j + dj
			if jv5 < 0 or jv5 >= n:
				k2.append_array(zeros_c)
				continue
			var a5 := clampi(di, 0, n)
			var b5 := clampi(n + di, 0, n)
			var esq5 := clampi(-di, 0, n)
			k2.append_array(zeros_c.slice(0, esq5))
			k2.append_array(capim.slice(jv5 * n + a5, jv5 * n + b5))
			k2.append_array(zeros_c.slice(0, n - esq5 - (b5 - a5)))
		capim = k2
	canto = Vector2(canto.x + di * cel, canto.y + dj * cel)


func para_json() -> Dictionary:
	var hs := []
	for h in alturas:
		hs.append(snappedf(h, 0.01))
	var d := {"casas": n, "cel": cel, "alturas": hs, "chao": Marshalls.raw_to_base64(chao)}
	if not biomas.is_empty() and bioma.size() == n * n:
		d["bioma"] = Marshalls.raw_to_base64(bioma)
		d["biomas"] = biomas.duplicate()
	if capim.size() == n * n and capim.count(0) < capim.size():
		d["capim"] = Marshalls.raw_to_base64(capim)
	if not liquidos.is_empty() and liquido.size() == n * n:
		d["liquido"] = Marshalls.raw_to_base64(liquido)
		d["liquidos"] = liquidos.duplicate()
	if not canto.is_equal_approx(Vector2(-meio(), -meio())):
		d["canto"] = [canto.x, canto.y]
	return d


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
	var bi := Marshalls.base64_to_raw(str(d.get("bioma", "")))
	if bi.size() == t.n * t.n:
		t.bioma = bi
		t.biomas = (d.get("biomas", []) as Array).duplicate()
	var cpj := Marshalls.base64_to_raw(str(d.get("capim", "")))
	if cpj.size() == t.n * t.n:
		t.capim = cpj
	var li := Marshalls.base64_to_raw(str(d.get("liquido", "")))
	if li.size() == t.n * t.n:
		t.liquido = li
		t.liquidos = (d.get("liquidos", []) as Array).duplicate()
	var ca: Variant = d.get("canto")
	if ca is Array and (ca as Array).size() == 2:
		t.canto = Vector2(float(ca[0]), float(ca[1]))
	return t
