class_name CowParticulasTela
extends RefCounted
## Um efeito (do espaço Efeitos) rodando dentro de uma tela: as mesmas camadas, letras e cores, num
## desenho plano (x para o lado, y para cima; o fundo z aparece um pouco de lado). A origem do efeito
## fica embaixo, no meio da caixa do elemento.

var ef: Dictionary
var t := 0.0
var visto := 0.0  ## quando foi desenhado da última vez (relógio)
var _camadas: Array = []
var _rng := RandomNumberGenerator.new()


func _init(efeito: Dictionary) -> void:
	ef = efeito
	_rng.randomize()
	for c: Dictionary in ef.get("camadas", []):
		_camadas.append({"c": c, "max": clampi(int(c.get("max", 300.0)), 1, 600), "p": PackedVector3Array(), "v": PackedVector3Array(),
			"idade": PackedFloat32Array(), "vida": PackedFloat32Array(), "acum": 0.0, "letras": str(c.get("letras", "*"))})


func acabou() -> bool:
	var dur := float(ef.get("duracao", 0.0))
	if dur <= 0.0 or t < dur:
		return false
	for k: Dictionary in _camadas:
		if k["p"].size() > 0:
			return false
	return true


func passo(dt: float) -> void:
	dt = minf(dt, 0.1)
	t += dt
	var dur := float(ef.get("duracao", 0.0))
	for k: Dictionary in _camadas:
		var c: Dictionary = k["c"]
		var ini := float(c.get("inicio", 0.0))
		var fim := float(c.get("fim", 0.0))
		if t >= ini and (fim <= 0.0 or t < fim) and (dur <= 0.0 or t < dur):
			var sub := float(c.get("subida", 0.0))
			k["acum"] += float(c.get("quantidade", 0.0)) * (clampf((t - ini) / sub, 0.0, 1.0) if sub > 0.0 else 1.0) * dt
			while k["acum"] >= 1.0 and k["p"].size() < k["max"]:
				k["acum"] -= 1.0
				_nascer(k, c)
			if k["p"].size() >= k["max"]:
				k["acum"] = 0.0
		var grav := float(c.get("gravidade", 0.0))
		var puxar := float(c.get("puxar", 0.0))
		var giro := float(c.get("giro", 0.0))
		var o: Array = c.get("origem", [0, 0, 0])
		var origem := Vector3(o[0], o[1], o[2])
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
				var r2 := np - origem
				var a := giro * dt
				np = origem + Vector3(r2.x * cos(a) - r2.z * sin(a), r2.y, r2.x * sin(a) + r2.z * cos(a))
			p[i] = np
			i += 1
		k["p"] = p
		k["v"] = v
		k["idade"] = idade
		k["vida"] = vida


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
	k["p"].append(pos)
	k["v"].append(Vector3(vel[0], vel[1], vel[2]) + _aleatoria() * float(c.get("espalhar", 0.0)) * _rng.randf())
	k["idade"].append(0.0)
	k["vida"].append(maxf(float(c.get("vida", 1.0)) * (1.0 + _rng.randf_range(-1.0, 1.0) * float(c.get("vida_var", 0.0))), 0.05))


func _aleatoria() -> Vector3:
	var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return v.normalized() if v.length() > 0.001 else Vector3.UP


## Quantas letras vivas agora.
func vivas() -> int:
	var n := 0
	for k: Dictionary in _camadas:
		n += k["p"].size()
	return n


## Desenha as letras em "pincel" (CowPincelTelas): origem do efeito em "base", "ppm" pixels por metro.
func desenhar(pincel: CowPincelTelas, fonte: Font, base: Vector2, ppm: float, alfa: float) -> void:
	var paleta := Catalogo.paleta()
	for k: Dictionary in _camadas:
		var c: Dictionary = k["c"]
		var letras: String = k["letras"]
		if letras == "":
			letras = "*"
		var cores: Array = c.get("cores", [7])
		if cores.is_empty():
			cores = [0]
		var t0 := float(c.get("tamanho", 0.28))
		var t1 := float(c.get("tamanho_fim", t0))
		var b0 := float(c.get("brilho", 1.0))
		var b1 := float(c.get("brilho_fim", b0))
		var p: PackedVector3Array = k["p"]
		var idade: PackedFloat32Array = k["idade"]
		var vida: PackedFloat32Array = k["vida"]
		for j in p.size():
			var f := idade[j] / vida[j]
			var tam := maxf(lerpf(t0, t1, f) * ppm * 1.6, 5.0)
			var ch := letras[mini(int(f * letras.length()), letras.length() - 1)]
			var ci := clampi(int(cores[mini(int(f * cores.size()), cores.size() - 1)]), 0, paleta.size() - 1)
			var base_cor: Variant = paleta[ci]
			var cor := Color(base_cor.x, base_cor.y, base_cor.z) if base_cor is Vector3 else (base_cor as Color)
			cor = cor * lerpf(b0, b1, f) * 1.3
			cor.a = alfa * clampf(1.0 - maxf(f - 0.8, 0.0) * 5.0, 0.0, 1.0)
			var q := p[j]
			var pt := base + Vector2(q.x + q.z * 0.35, -q.y + q.z * 0.2) * ppm
			pincel.draw_string(fonte, pt + Vector2(-tam * 0.3, tam * 0.35), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), cor)
