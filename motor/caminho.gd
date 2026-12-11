class_name CowCaminho
## Caminhos (trajetórias) desenhados no mundo: retas, curvas suaves (Bézier pelos pontos), arcos, espirais,
## órbitas, fechados ou não. Ficam em mundo["caminhos"]. Qualquer coisa anda neles: entidades, plataformas,
## projéteis, efeitos, a câmera. Os pontos são [x, y, z] com y em metros acima do chão (ou do mundo, com
## "no_chao" desligado).
##
## Caminho: {"id", "nome", "forma": "pontos"|"reta"|"arco"|"espiral"|"orbita", "pontos": [[x, y, z]...],
## "suave": curva pelos pontos (Bézier automática) ou retas entre eles, "fechado": volta ao começo,
## "no_chao": y é a altura acima do chão; para as formas: "centro" [x, y, z], "raio", "voltas", "subida"
## (metros por volta, espiral), "inicio" (graus), "sentido" (1 horário, -1 anti), "arco" (graus do arco)}

const FORMAS := [["pontos", "Pontos (Bézier suave ou retas)"], ["reta", "Reta (do primeiro ao último ponto)"], ["arco", "Arco"], ["espiral", "Espiral"], ["orbita", "Órbita (círculo fechado)"]]

static var _curvas := {}  ## chave -> Curve3D assada


static func novo(id: String, nome: String, forma := "pontos") -> Dictionary:
	return {"id": id, "nome": nome, "forma": forma, "pontos": [], "suave": true, "fechado": forma == "orbita", "no_chao": true,
		"centro": [0.0, 1.0, 0.0], "raio": 6.0, "voltas": 1.0 if forma != "espiral" else 3.0, "subida": 0.0 if forma != "espiral" else 2.0,
		"inicio": 0.0, "sentido": 1.0, "arco": 180.0}


static func achar(caminhos: Array, nome: String) -> Dictionary:
	var s := Catalogo.simples(nome)
	for c: Dictionary in caminhos:
		if Catalogo.simples(str(c.get("nome", ""))) == s or str(c.get("id", "")) == nome:
			return c
	return {}


static func _v(a: Variant) -> Vector3:
	if a is Vector3:
		return a
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


## Os pontos de controle do caminho (as formas geradas viram pontos), em metros (y acima do chão).
static func controle(c: Dictionary) -> Array:
	var forma := str(c.get("forma", "pontos"))
	var r: Array = []
	match forma:
		"arco", "espiral", "orbita":
			var ce := _v(c.get("centro", [0, 0, 0]))
			var raio := float(c.get("raio", 6.0))
			var voltas := 1.0 if forma == "orbita" else (float(c.get("arco", 180.0)) / 360.0 if forma == "arco" else float(c.get("voltas", 3.0)))
			var sub := float(c.get("subida", 0.0)) if forma == "espiral" else 0.0
			var n := maxi(int(ceil(absf(voltas) * 16.0)), 4)
			var ini := deg_to_rad(float(c.get("inicio", 0.0)))
			var sent := 1.0 if float(c.get("sentido", 1.0)) >= 0.0 else -1.0
			var ate := n if forma != "orbita" else n - 1
			for i in ate + 1:
				var t := float(i) / float(n)
				var a := ini + sent * t * voltas * TAU
				r.append(ce + Vector3(cos(a) * raio, sub * voltas * t, sin(a) * raio))
		"reta":
			var pts: Array = c.get("pontos", [])
			if pts.size() >= 2:
				r = [_v(pts[0]), _v(pts[-1])]
		_:
			for p: Variant in c.get("pontos", []):
				r.append(_v(p))
	return r


## A curva assada do caminho (Curve3D, em metros, y acima do chão); guardada até o caminho mudar.
static func curva(c: Dictionary) -> Curve3D:
	var chave := str(c).hash()
	if _curvas.has(chave):
		return _curvas[chave]
	var pts := controle(c)
	var cv := Curve3D.new()
	cv.bake_interval = 0.1
	var forma := str(c.get("forma", "pontos"))
	var fechado := bool(c.get("fechado", false)) or forma == "orbita"
	var suave := bool(c.get("suave", true)) or forma in ["arco", "espiral", "orbita"]
	if fechado and pts.size() >= 3:
		pts.append(pts[0])
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dentro := Vector3.ZERO
		var fora := Vector3.ZERO
		if suave and pts.size() >= 3:
			# Bézier automática (Catmull-Rom): as alças seguem a direção do ponto de antes para o de depois
			var a: Vector3 = pts[i - 1] if i > 0 else (pts[-2] if fechado else p)
			var b: Vector3 = pts[i + 1] if i < pts.size() - 1 else (pts[1] if fechado else p)
			var tan := (b - a) / 6.0
			dentro = -tan
			fora = tan
		cv.add_point(p, dentro, fora)
	if _curvas.size() > 200:
		_curvas.clear()
	_curvas[chave] = cv
	return cv


static func comprimento(c: Dictionary) -> float:
	var cv := curva(c)
	return cv.get_baked_length() if cv.point_count >= 2 else 0.0


## O ponto do caminho a "s" metros do começo (y acima do chão).
static func ponto(c: Dictionary, s: float) -> Vector3:
	var cv := curva(c)
	if cv.point_count == 0:
		return Vector3.ZERO
	if cv.point_count == 1:
		return cv.get_point_position(0)
	return cv.sample_baked(clampf(s, 0.0, cv.get_baked_length()), true)


## A direção do caminho a "s" metros do começo.
static func direcao(c: Dictionary, s: float) -> Vector3:
	var L := comprimento(c)
	if L <= 0.001:
		return Vector3.FORWARD
	var a := ponto(c, clampf(s - 0.15, 0.0, L))
	var b := ponto(c, clampf(s + 0.15, 0.0, L))
	return (b - a).normalized() if a.distance_to(b) > 0.0001 else Vector3.FORWARD


## Pontos para desenhar (a cada "passo" metros).
static func amostras(c: Dictionary, passo := 0.5) -> PackedVector3Array:
	var r := PackedVector3Array()
	var L := comprimento(c)
	if L <= 0.0:
		for p: Vector3 in controle(c):
			r.append(p)
		return r
	var n := clampi(int(L / passo), 2, 2000)
	for i in n + 1:
		r.append(ponto(c, L * float(i) / float(n)))
	return r


## Andar num caminho: o estado de quem anda guarda "s" (metros andados), "vel" (m/s), "sentido" (1 ou -1
## no vai e volta) e "voltas". Devolve {"s", "vel", "sentido", "acabou", "voltou"} depois de "dt" segundos.
## "repetir": "uma vez", "repetir" (volta ao começo) ou "vai e volta".
static func andar(c: Dictionary, est: Dictionary, dt: float) -> Dictionary:
	var L := comprimento(c)
	var vel := float(est.get("vel", 2.0)) + float(est.get("acel", 0.0)) * dt
	vel = clampf(vel, 0.0, maxf(float(est.get("vel_max", 1000.0)), 0.0)) if float(est.get("vel_max", 0.0)) > 0.0 else maxf(vel, 0.0)
	var sentido := float(est.get("sentido", 1.0))
	var s := float(est.get("s", 0.0)) + vel * dt * sentido
	var rep := str(est.get("repetir", "uma vez"))
	var acabou := false
	var voltou := false
	if L <= 0.0:
		return {"s": 0.0, "vel": vel, "sentido": sentido, "acabou": true, "voltou": false}
	if s >= L or s < 0.0:
		match rep:
			"repetir":
				s = fposmod(s, L)
				voltou = true
			"vai e volta":
				s = clampf(s, 0.0, L)
				sentido = -sentido
				voltou = true
			_:
				s = clampf(s, 0.0, L)
				acabou = true
	return {"s": s, "vel": vel, "sentido": sentido, "acabou": acabou, "voltou": voltou}
