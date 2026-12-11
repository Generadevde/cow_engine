class_name CowParticulas
extends Node3D
## Um efeito rodando: solta e move as letras de cada camada. Cada camada é um MultiMesh de
## quadradinhos virados para a câmera (shaders/particula.gdshader).

const SHADER := preload("res://shaders/particula.gdshader")
const MAX_TOTAL := 2500  ## proteção: um efeito nunca passa disso, por mais que se peça

var ef: Dictionary
var t := 0.0
var duracao := 0.0  ## 0 = a do efeito
var parar := false  ## para de soltar (as que existem terminam a vida)
var _camadas: Array = []
var _rng := RandomNumberGenerator.new()
static var _material: ShaderMaterial


func montar(efeito: Dictionary, dur := 0.0) -> void:
	ef = efeito
	duracao = dur if dur > 0.0 else float(efeito.get("duracao", 0.0))
	_rng.randomize()
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var total := 0
	for c: Dictionary in ef.get("camadas", []):
		var mx := clampi(int(c.get("max", 300.0)), 1, MAX_TOTAL - total)
		if mx <= 0:
			break
		total += mx
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = mx
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _material
		mi.extra_cull_margin = 50.0
		add_child(mi)
		_camadas.append({"c": c, "mm": mm, "max": mx, "p": PackedVector3Array(), "v": PackedVector3Array(), "idade": PackedFloat32Array(), "vida": PackedFloat32Array(),
			"acum": 0.0, "letras": CowEfeito.indices_de_letras(str(c.get("letras", "*")))})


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
	var i := 0
	while i < p.size():
		idade[i] += dt
		if idade[i] >= vida[i]:
			var u := p.size() - 1
			p[i] = p[u]
			v[i] = v[u]
			idade[i] = idade[u]
			vida[i] = vida[u]
			p.resize(u)
			v.resize(u)
			idade.resize(u)
			vida.resize(u)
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
		p[i] = np
		i += 1
	k["p"] = p
	k["v"] = v
	k["idade"] = idade
	k["vida"] = vida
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
	for j in p.size():
		var f := idade[j] / vida[j]
		var s := lerpf(t0, t1, f)
		mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3(s, s, s)), p[j]))
		var gl := letras[mini(int(f * letras.size()), letras.size() - 1)]
		var cor := int(cores[mini(int(f * cores.size()), cores.size() - 1)])
		mm.set_instance_custom_data(j, Color(gl / 63.0, cor / 31.0, lerpf(b0, b1, f), 1.0))


func _nascer(k: Dictionary, c: Dictionary) -> void:
	var o: Array = c.get("origem", [0, 0, 0])
	var pos := Vector3(o[0], o[1], o[2])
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
		"quadrado":
			pos += Vector3(_rng.randf_range(-r, r), 0, _rng.randf_range(-r, r))
	var vel: Array = c.get("velocidade", [0, 1, 0])
	var v := Vector3(vel[0], vel[1], vel[2]) + _aleatoria() * float(c.get("espalhar", 0.0)) * _rng.randf()
	var vida := maxf(float(c.get("vida", 1.0)) * (1.0 + _rng.randf_range(-1.0, 1.0) * float(c.get("vida_var", 0.0))), 0.05)
	k["p"].append(pos)
	k["v"].append(v)
	k["idade"].append(0.0)
	k["vida"].append(vida)


func _aleatoria() -> Vector3:
	var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.001 else Vector3.UP
