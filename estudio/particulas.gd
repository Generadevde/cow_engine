class_name CowParticulas
extends Node3D
## Um efeito rodando: solta e move as letras de cada camada. Cada camada é um MultiMesh de
## quadradinhos virados para a câmera (shaders/particula.gdshader).

const SHADER := preload("res://shaders/particula.gdshader")
const SHADER_TRACO := preload("res://shaders/particula_traco.gdshader")
const MAX_TOTAL := 2500  ## proteção: um efeito nunca passa disso, por mais que se peça

var ef: Dictionary
var t := 0.0
var duracao := 0.0  ## 0 = a do efeito
var parar := false  ## para de soltar (as que existem terminam a vida)
var _camadas: Array = []
var _rng := RandomNumberGenerator.new()
## Onde fica o chão (altura do mundo) em x, z, para quem está na altura y: as camadas que "batem no chão"
## usam. Vazio = sem chão (efeito dentro de uma tela).
var chao: Callable
static var _material: ShaderMaterial
static var _material_traco: ShaderMaterial
static var _malha_traco: ArrayMesh


## Onde fica o risco de uma partícula: o eixo x vai de onde ela estava (rastro segundos atrás) até onde está.
## Os outros eixos só servem para a conta não ficar achatada.
static func transform_traco(p: Vector3, v: Vector3, rastro: float) -> Transform3D:
	var tr := v * rastro
	if tr.length() < 0.02:
		tr = Vector3(0, -0.02, 0)
	var lado := tr.cross(Vector3.FORWARD if absf(tr.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(tr, lado, tr.cross(lado).normalized()), p)


## A fita de um traço: lado -1 e 1, do rabo (0) à ponta (1).
static func _fita() -> ArrayMesh:
	if _malha_traco == null:
		var vs := PackedVector3Array([Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		_malha_traco = ArrayMesh.new()
		_malha_traco.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_malha_traco.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	return _malha_traco


func montar(efeito: Dictionary, dur := 0.0) -> void:
	ef = efeito
	duracao = dur if dur > 0.0 else float(efeito.get("duracao", 0.0))
	_rng.randomize()
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	if _material_traco == null:
		_material_traco = ShaderMaterial.new()
		_material_traco.shader = SHADER_TRACO
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var total := 0
	for c: Dictionary in ef.get("camadas", []):
		var mx := clampi(int(c.get("max", 300.0)), 1, MAX_TOTAL - total)
		if mx <= 0:
			break
		total += mx
		var traco := str(c.get("desenho", "letras")) == "traços"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _fita() if traco else quad
		mm.instance_count = mx
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _material_traco if traco else _material
		mi.extra_cull_margin = 50.0
		add_child(mi)
		_camadas.append({"c": c, "mm": mm, "max": mx, "p": PackedVector3Array(), "v": PackedVector3Array(), "idade": PackedFloat32Array(), "vida": PackedFloat32Array(),
			"acum": 0.0, "letras": CowEfeito.indices_de_letras(str(c.get("letras", "*"))), "bateu": PackedByteArray()})


## Quanto de luz o efeito dá agora (cresce com as camadas que estão soltando).
func luz() -> float:
	var forca := float(ef.get("luz", 0.0))
	if forca <= 0.0:
		return 0.0
	var vivas := 0
	var cap := 0
	for k: Dictionary in _camadas:
		vivas += k["p"].size()
		cap += mini(k["max"], int(float(k["c"].get("quantidade", 0.0)) * float(k["c"].get("vida", 1.0))) + 1)
	return forca * clampf(float(vivas) / maxf(cap * 0.6, 1.0), 0.0, 1.0)


func acabou() -> bool:
	if duracao <= 0.0 and not parar:
		return false
	if not parar and t < duracao:
		return false
	for k: Dictionary in _camadas:
		if k["p"].size() > 0:
			return false
	return true


func passo(dt: float) -> void:
	t += dt
	for k: Dictionary in _camadas:
		_camada(k, dt)


func _camada(k: Dictionary, dt: float) -> void:
	var c: Dictionary = k["c"]
	var ini := float(c.get("inicio", 0.0))
	var fim := float(c.get("fim", 0.0))
	var soltando := not parar and t >= ini and (fim <= 0.0 or t < fim) and (duracao <= 0.0 or t < duracao)
	if soltando:
		var sub := float(c.get("subida", 0.0))
		var rampa := clampf((t - ini) / sub, 0.0, 1.0) if sub > 0.0 else 1.0
		k["acum"] += float(c.get("quantidade", 0.0)) * rampa * dt
		while k["acum"] >= 1.0 and k["p"].size() < k["max"]:
			k["acum"] -= 1.0
			_nascer(k, c)
		if k["p"].size() >= k["max"]:
			k["acum"] = 0.0
	var o: Array = c.get("origem", [0, 0, 0])
	var origem := Vector3(o[0], o[1], o[2])
	var grav := float(c.get("gravidade", 0.0))
	var giro := float(c.get("giro", 0.0))
	var puxar := float(c.get("puxar", 0.0))
	var p: PackedVector3Array = k["p"]
	var v: PackedVector3Array = k["v"]
	var idade: PackedFloat32Array = k["idade"]
	var vida: PackedFloat32Array = k["vida"]
	var bateu: PackedByteArray = k["bateu"]
	var bate := str(c.get("bate", "nao"))
	var com_chao := bate != "nao" and chao.is_valid()
	var quique := clampf(float(c.get("quique", 0.4)), 0.0, 1.0)
	var respingos: Array = []  ## [ponto local] onde soltar o respingo depois do laço
	var anda_linha := str(c.get("forma", "")) == "caminho" and bool(c.get("andar_na_linha", false))
	var i := 0
	while i < p.size():
		idade[i] += dt
		if idade[i] >= vida[i]:
			var u := p.size() - 1
			p[i] = p[u]
			v[i] = v[u]
			idade[i] = idade[u]
			vida[i] = vida[u]
			bateu[i] = bateu[u]
			p.resize(u)
			v.resize(u)
			idade.resize(u)
			vida.resize(u)
			bateu.resize(u)
			continue
		if anda_linha:
			# anda pela linha do começo ao fim durante a vida (a velocidade guarda o desvio de cada uma)
			p[i] = origem + _na_linha(k, c, idade[i] / vida[i]) + v[i]
			i += 1
			continue
		v[i] += Vector3(0, -grav, 0) * dt
		if puxar != 0.0:
			var rel := p[i] - origem
			v[i] += Vector3(-rel.x, 0, -rel.z) * puxar * dt
		var np := p[i] + v[i] * dt
		if giro != 0.0:
			var rel2 := np - origem
			var a := giro * dt
			np = origem + Vector3(rel2.x * cos(a) - rel2.z * sin(a), rel2.y, rel2.x * sin(a) + rel2.z * cos(a))
		if com_chao:
			var w := position + np
			var g: float = chao.call(w.x, w.z, position.y + p[i].y + 0.05)
			if w.y <= g:
				np.y = g - position.y
				var forte := v[i].length() > 0.8
				if bateu[i] == 0 and forte and str(c.get("respingo", "")) != "":
					respingos.append(np)
				bateu[i] = 1
				match bate:
					"para":
						v[i] = Vector3.ZERO
					"quica":
						v[i] = Vector3(v[i].x * 0.7, -v[i].y * quique, v[i].z * 0.7)
						if absf(v[i].y) < 0.3:
							v[i].y = 0.0
					"some":
						idade[i] = vida[i]
		p[i] = np
		i += 1
	k["p"] = p
	k["v"] = v
	k["idade"] = idade
	k["vida"] = vida
	k["bateu"] = bateu
	if not respingos.is_empty():
		_respingar(str(c.get("respingo", "")), respingos, int(c.get("respingo_n", 3.0)))
	# desenhar
	var mm: MultiMesh = k["mm"]
	var letras: PackedInt32Array = k["letras"]
	var cores: Array = c.get("cores", [7])
	if cores.is_empty():
		cores = [0]
	var t0 := float(c.get("tamanho", 0.28))
	var t1 := float(c.get("tamanho_fim", t0))
	var b0 := float(c.get("brilho", 1.0))
	var b1 := float(c.get("brilho_fim", b0))
	mm.visible_instance_count = p.size()
	if str(c.get("desenho", "letras")) == "traços":
		# traço: do lugar de agora para trás, na direção em que anda ("rastro" segundos de caminho)
		var rastro := float(c.get("rastro", 0.06))
		var larg := float(c.get("grossura", 1.5)) / 16.0
		for j in p.size():
			var f2 := idade[j] / vida[j]
			mm.set_instance_transform(j, transform_traco(p[j], v[j], rastro))
			var cor2 := int(cores[mini(int(f2 * cores.size()), cores.size() - 1)])
			mm.set_instance_custom_data(j, Color(larg, cor2 / 63.0, lerpf(b0, b1, f2), 1.0))
		return
	for j in p.size():
		var f := idade[j] / vida[j]
		var s := lerpf(t0, t1, f)
		mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3(s, s, s)), p[j]))
		var gl := letras[mini(int(f * letras.size()), letras.size() - 1)]
		var cor := int(cores[mini(int(f * cores.size()), cores.size() - 1)])
		mm.set_instance_custom_data(j, Color(gl / 127.0, cor / 63.0, lerpf(b0, b1, f), 1.0))


## Solta letras de outra camada (pelo nome) onde estas bateram: respingo da chuva, faísca no chão.
func _respingar(nome: String, onde: Array, n: int) -> void:
	for k2: Dictionary in _camadas:
		if str(k2["c"].get("nome", "")) == nome:
			for pt: Vector3 in onde:
				for j in clampi(n, 0, 20):
					if k2["p"].size() >= k2["max"]:
						return
					_nascer(k2, k2["c"], pt)
			return


func _nascer(k: Dictionary, c: Dictionary, base: Variant = null) -> void:
	var o: Array = c.get("origem", [0, 0, 0])
	var pos: Vector3 = Vector3(o[0], o[1], o[2]) if not (base is Vector3) else base
	var r := float(c.get("raio", 0.2))
	match str(c.get("forma", "ponto")):
		"disco":
			var a := _rng.randf() * TAU
			var d := sqrt(_rng.randf()) * r
			pos += Vector3(cos(a) * d, 0, sin(a) * d)
		"anel":
			var a2 := _rng.randf() * TAU
			pos += Vector3(cos(a2) * r, 0, sin(a2) * r)
		"esfera":
			pos += _aleatoria() * r * _rng.randf()
		"casca":
			pos += _aleatoria() * r
		"quadrado":
			pos += Vector3(_rng.randf_range(-r, r), 0, _rng.randf_range(-r, r))
		"caminho":
			# um ponto qualquer da linha (ou o começo, se as partículas andam por ela)
			var anda := bool(c.get("andar_na_linha", false))
			var jit := _aleatoria() * r * _rng.randf()
			if anda:
				var vel0: Array = c.get("velocidade", [0, 0, 0])
				k["p"].append(pos + _na_linha(k, c, 0.0) + jit)
				k["v"].append(jit)
				k["idade"].append(0.0)
				k["vida"].append(maxf(float(c.get("vida", 1.0)) * (1.0 + _rng.randf_range(-1.0, 1.0) * float(c.get("vida_var", 0.0))), 0.05))
				k["bateu"].append(0)
				return
			pos += _na_linha(k, c, _rng.randf()) + jit
	var vel: Array = c.get("velocidade", [0, 1, 0])
	var v := Vector3(vel[0], vel[1], vel[2]) + _aleatoria() * float(c.get("espalhar", 0.0)) * _rng.randf()
	var vida := maxf(float(c.get("vida", 1.0)) * (1.0 + _rng.randf_range(-1.0, 1.0) * float(c.get("vida_var", 0.0))), 0.05)
	k["p"].append(pos)
	k["v"].append(v)
	k["idade"].append(0.0)
	k["vida"].append(vida)
	k["bateu"].append(0)


## O ponto "u" (0 a 1, pelo comprimento) da linha da camada (c["linha"], pontos relativos ao começo).
func _na_linha(k: Dictionary, c: Dictionary, u: float) -> Vector3:
	var pts: Array = c.get("linha", [])
	if pts.size() < 2:
		return Vector3.ZERO
	if not k.has("_linha_l") or int(k.get("_linha_n", -1)) != pts.size():
		var acum := PackedFloat32Array([0.0])
		for j in range(1, pts.size()):
			acum.append(acum[j - 1] + CowCaminho._v(pts[j]).distance_to(CowCaminho._v(pts[j - 1])))
		k["_linha_l"] = acum
		k["_linha_n"] = pts.size()
	var ac: PackedFloat32Array = k["_linha_l"]
	var alvo := clampf(u, 0.0, 1.0) * ac[ac.size() - 1]
	var j2 := 1
	while j2 < ac.size() - 1 and ac[j2] < alvo:
		j2 += 1
	var t := (alvo - ac[j2 - 1]) / maxf(ac[j2] - ac[j2 - 1], 0.0001)
	return CowCaminho._v(pts[j2 - 1]).lerp(CowCaminho._v(pts[j2]), clampf(t, 0.0, 1.0))


func _aleatoria() -> Vector3:
	var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.001 else Vector3.UP
