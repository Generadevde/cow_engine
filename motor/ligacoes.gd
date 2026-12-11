class_name CowLigacoes
## Ligações físicas entre coisas (ou entre uma coisa e um ponto do mundo), resolvidas a cada passo da física.
## Dá para inventar porta, ponte levadiça, elevador, moinho, pêndulo, armadilha, trem, criatura de partes.
##
## Ligação: {"id", "tipo", "a": CowEntidade (a que se mexe), "b": CowEntidade ou null (presa ao mundo),
## "ancora": Vector3 (no mundo; com "b", relativa a ele), "eixo": Vector3 (dobradiça, eixo, trilho, pistão),
## "comprimento", "rigidez", "amortecimento", "forca", "velocidade" (motor: graus/s ou m/s), "min", "max"
## (limites: graus na dobradiça, metros no trilho e no pistão), "resistencia" (0 = não rompe), "peso"
## (a dobradiça cai com a gravidade), "alvo" (pistão: 0 a 1 entre min e max), "elos" e "modelo_elo"
## (corrente)}. Estado: "angulo", "vel_ang", "ext", "esforco", "rompida".
##
## Tipos: rigida (solda: anda e gira junto), corda (até o comprimento), corrente (corda com elos à mostra),
## mola (volta ao comprimento, com rigidez e amortecimento), dobradica (gira em volta da âncora num eixo,
## com limites, motor e peso), eixo (gira no próprio lugar: roda, moinho, engrenagem), esferica (barra de
## comprimento fixo que gira para qualquer lado: pêndulo), trilho (só anda na linha do eixo, entre os
## limites), pistao (trilho com motor que vai até "alvo").

const TIPOS := [["rigida", "Rígida (solda)"], ["corda", "Corda"], ["corrente", "Corrente (com elos)"], ["mola", "Mola"], ["dobradica", "Dobradiça (porta, ponte levadiça)"],
	["eixo", "Eixo (roda, moinho)"], ["esferica", "Articulação esférica (pêndulo)"], ["trilho", "Trilho deslizante"], ["pistao", "Pistão (elevador)"]]


static func nova(tipo: String, a: CowEntidade, b: CowEntidade, ancora: Vector3, cfg := {}) -> Dictionary:
	var l := {"tipo": tipo, "a": a, "b": b, "ancora": ancora, "eixo": Vector3.UP, "comprimento": -1.0, "rigidez": 20.0, "amortecimento": 2.0,
		"forca": 0.0, "velocidade": 0.0, "min": 0.0, "max": 0.0, "resistencia": 0.0, "peso": false, "alvo": 0.0, "elos": 0, "modelo_elo": "",
		"angulo": 0.0, "vel_ang": 0.0, "ext": 0.0, "esforco": 0.0, "rompida": false}
	l.merge(cfg, true)
	if l["eixo"] is Array:
		l["eixo"] = CowCaminho._v(l["eixo"])
	l["eixo"] = (l["eixo"] as Vector3).normalized() if (l["eixo"] as Vector3).length() > 0.001 else Vector3.UP
	return l


## O ponto da âncora no mundo agora (relativo a "b", se tiver).
static func ancora_agora(l: Dictionary) -> Vector3:
	var b: Variant = l.get("b")
	if b is CowEntidade and (b as CowEntidade).viva:
		var bp: Vector3 = (b as CowEntidade).props.get("posicao", Vector3.ZERO)
		var g := deg_to_rad(float((b as CowEntidade).props.get("giro", 0.0)) if (b as CowEntidade).props.get("giro") is float else 0.0)
		return bp + (l["ancora"] as Vector3).rotated(Vector3.UP, g)
	return l["ancora"]


## Começa a ligação: guarda o jeito de agora (distância, ângulo, desvio) como o de descanso.
static func preparar(l: Dictionary) -> void:
	var a: CowEntidade = l["a"]
	var pa: Vector3 = a.props.get("posicao", Vector3.ZERO)
	var an := ancora_agora(l)
	if float(l["comprimento"]) < 0.0:
		l["comprimento"] = pa.distance_to(an)
	l["desvio"] = pa - an  # da âncora até a coisa, no começo
	l["giro0"] = float(a.props.get("giro", 0.0)) if a.props.get("giro") is float else 0.0
	l["tombo0"] = a.props.get("tombo", Vector3.ZERO) if a.props.get("tombo") is Vector3 else Vector3.ZERO
	var b: Variant = l.get("b")
	if b is CowEntidade:
		l["giro_b0"] = float((b as CowEntidade).props.get("giro", 0.0)) if (b as CowEntidade).props.get("giro") is float else 0.0
	l["ext"] = (pa - an).dot(l["eixo"])
	if str(l["tipo"]) in ["trilho", "pistao"] and float(l["min"]) == 0.0 and float(l["max"]) == 0.0:
		l["min"] = -1000.0
		l["max"] = 1000.0


## Um passo de "h" segundos para todas as ligações. Devolve as que romperam agora.
static func passo(sim: CowSim, ligacoes: Array, h: float, quadro := 0.0) -> Array:
	var dtq := maxf(quadro, h)
	var romperam := []
	for l: Dictionary in ligacoes:
		if bool(l.get("rompida", false)):
			continue
		var a: CowEntidade = l["a"]
		var b: Variant = l.get("b")
		if a == null or not a.viva or (b is CowEntidade and not (b as CowEntidade).viva):
			l["rompida"] = true
			continue
		if not l.has("desvio"):
			preparar(l)
		l["esforco"] = 0.0
		match str(l["tipo"]):
			"rigida":
				_rigida(sim, l)
			"corda", "corrente":
				_corda(sim, l, false, dtq)
			"esferica":
				_corda(sim, l, true, dtq)
			"mola":
				_mola(sim, l, h)
			"dobradica", "eixo":
				_girar(sim, l, h)
			"trilho", "pistao":
				_trilho(sim, l, h)
		var res := float(l.get("resistencia", 0.0))
		if res > 0.0 and float(l["esforco"]) > res:
			l["rompida"] = true
			romperam.append(l)
	return romperam


static func _vel(a: CowEntidade) -> Vector3:
	return a.props.get("velocidade", Vector3.ZERO) if a.props.get("velocidade") is Vector3 else Vector3.ZERO


## Solda: anda e gira junto com "b" (ou fica parada no mundo).
static func _rigida(sim: CowSim, l: Dictionary) -> void:
	var a: CowEntidade = l["a"]
	var b: Variant = l.get("b")
	if not (b is CowEntidade):
		sim.mudar(a, "posicao", (l["ancora"] as Vector3) + (l["desvio"] as Vector3))
		return
	var gb := float((b as CowEntidade).props.get("giro", 0.0)) if (b as CowEntidade).props.get("giro") is float else 0.0
	var dg := deg_to_rad(gb - float(l.get("giro_b0", 0.0)))
	var bp: Vector3 = (b as CowEntidade).props.get("posicao", Vector3.ZERO)
	var base := bp + (l["ancora"] as Vector3).rotated(Vector3.UP, deg_to_rad(float(l.get("giro_b0", 0.0))))
	var alvo := bp + ((base - bp) + (l["desvio"] as Vector3)).rotated(Vector3.UP, dg)
	var pa: Vector3 = a.props.get("posicao", Vector3.ZERO)
	l["esforco"] = pa.distance_to(alvo) * 50.0
	sim.mudar(a, "posicao", alvo)
	sim.mudar(a, "giro", float(l["giro0"]) + rad_to_deg(dg))
	sim.mudar(a, "velocidade", _vel(b))


## Corda (até o comprimento) e barra (esférica: sempre no comprimento, o pêndulo).
static func _corda(sim: CowSim, l: Dictionary, barra: bool, h: float) -> void:
	var a: CowEntidade = l["a"]
	var an := ancora_agora(l)
	var pa: Vector3 = a.props.get("posicao", Vector3.ZERO)
	var d := pa - an
	var dist := d.length()
	var L := maxf(float(l["comprimento"]), 0.01)
	if not sim._moveis.has(a.id) and (barra or float(a.props.get("gravidade", 0.0)) > 0.0):
		sim._moveis[a.id] = a  # quem tem peso cai até a corda esticar
	if dist < 0.0001 or (not barra and dist <= L):
		return
	var dir := d / dist
	var b: Variant = l.get("b")
	var dois := b is CowEntidade and sim._moveis.has((b as CowEntidade).id)
	var meu := (dist - L) * (0.5 if dois else 1.0)
	sim.mudar(a, "posicao", pa - dir * meu)
	if dois:
		var bp: Vector3 = (b as CowEntidade).props.get("posicao", Vector3.ZERO)
		sim.mudar(b, "posicao", bp + dir * ((dist - L) - meu))
	# tira da velocidade a parte que sai da corda (na barra, também a que entra)
	var v := _vel(a)
	var radial := v.dot(dir)
	# o esforço é a força que a corda faz (massa × o que ela tira da velocidade por segundo): uma coisa de
	# 1 kg pendurada faz uns 9,8
	var massa := maxf(sim._np(a, "massa", 1.0), 0.05)
	l["esforco"] = massa * absf(radial) / maxf(h, 0.001) + massa * absf(dist - L) * 20.0
	if radial > 0.0 or barra:
		sim.mudar(a, "velocidade", v - dir * radial)


static func _mola(sim: CowSim, l: Dictionary, h: float) -> void:
	var a: CowEntidade = l["a"]
	var an := ancora_agora(l)
	var pa: Vector3 = a.props.get("posicao", Vector3.ZERO)
	var d := pa - an
	var dist := d.length()
	if dist < 0.0001:
		return
	var dir := d / dist
	var estica := dist - float(l["comprimento"])
	var v := _vel(a)
	var massa := maxf(sim._np(a, "massa", 1.0), 0.05)
	var f := -float(l["rigidez"]) * estica - float(l["amortecimento"]) * v.dot(dir)
	l["esforco"] = absf(f)  # newtons
	sim.mudar(a, "velocidade", v + dir * f / massa * h)
	if not sim._moveis.has(a.id):
		sim._moveis[a.id] = a


## Dobradiça e eixo: um ângulo que anda (motor, peso, amortecimento, limites) e a coisa gira em volta da
## âncora (no eixo, gira no próprio lugar).
static func _girar(sim: CowSim, l: Dictionary, h: float) -> void:
	var a: CowEntidade = l["a"]
	var eixo: Vector3 = l["eixo"]
	var w := float(l["vel_ang"])
	var motor_v := float(l.get("velocidade", 0.0))
	var motor_f := float(l.get("forca", 0.0))
	if motor_f > 0.0:
		w = move_toward(w, motor_v, motor_f * h)
	if bool(l.get("peso", false)) and str(l["tipo"]) == "dobradica":
		# a gravidade puxa a ponta para baixo (o torque depende de quanto ela está deitada)
		var lado := ((l["desvio"] as Vector3).rotated(eixo, deg_to_rad(float(l["angulo"]))))
		var torque := eixo.dot(lado.cross(Vector3.DOWN)) * 9.8 / maxf(lado.length_squared(), 0.25)
		w += rad_to_deg(torque) * h
	w *= maxf(1.0 - float(l.get("amortecimento", 0.0)) * 0.1 * h, 0.0)
	var ang := float(l["angulo"]) + w * h
	var mn := float(l["min"])
	var mx := float(l["max"])
	if mn != 0.0 or mx != 0.0:
		if ang < mn:
			l["esforco"] = absf(w) * 0.2
			ang = mn
			w = 0.0
		elif ang > mx:
			l["esforco"] = absf(w) * 0.2
			ang = mx
			w = 0.0
	l["angulo"] = ang
	l["vel_ang"] = w
	if a.props.get("velocidade") is Vector3:
		sim.mudar(a, "velocidade", Vector3.ZERO)
	var r := deg_to_rad(ang)
	if str(l["tipo"]) == "dobradica":
		var an := ancora_agora(l)
		sim.mudar(a, "posicao", an + (l["desvio"] as Vector3).rotated(eixo, r))
	# o jeito da coisa: em volta do eixo de pé, o giro; deitado, o "tombo"
	if absf(eixo.dot(Vector3.UP)) > 0.99:
		sim.mudar(a, "giro", float(l["giro0"]) + ang * signf(eixo.y))
	else:
		var q := Quaternion(eixo, r) * Quaternion.from_euler((l["tombo0"] as Vector3) * PI / 180.0)
		sim.mudar(a, "tombo", q.get_euler() * 180.0 / PI)


## Trilho e pistão: só anda na linha do eixo, entre os limites; o pistão vai até "alvo" com o motor.
static func _trilho(sim: CowSim, l: Dictionary, h: float) -> void:
	var a: CowEntidade = l["a"]
	var eixo: Vector3 = l["eixo"]
	var an := ancora_agora(l)
	var pa: Vector3 = a.props.get("posicao", Vector3.ZERO)
	var ext := (pa - an).dot(eixo)
	var mn := float(l["min"])
	var mx := float(l["max"])
	if str(l["tipo"]) == "pistao":
		var quer := lerpf(mn, mx, clampf(float(l.get("alvo", 0.0)), 0.0, 1.0))
		var vel := maxf(float(l.get("velocidade", 1.0)), 0.01)
		ext = move_toward(float(l.get("ext", ext)), quer, vel * h)
	var dentro := clampf(ext, mn, mx)
	if dentro != ext:
		l["esforco"] = absf(dentro - ext) * 40.0
	l["ext"] = dentro
	# fica na linha: a parte de fora do eixo volta para a do começo
	var fora := (l["desvio"] as Vector3) - eixo * (l["desvio"] as Vector3).dot(eixo)
	sim.mudar(a, "posicao", an + fora + eixo * dentro)
	var v := _vel(a)
	if str(l["tipo"]) == "pistao":
		sim.mudar(a, "velocidade", Vector3.ZERO)
	else:
		sim.mudar(a, "velocidade", eixo * v.dot(eixo))


## Onde ficam os elos de uma corrente (para desenhar): entre a âncora e a coisa, caindo um pouco no meio.
static func elos(l: Dictionary) -> Array:
	var n := int(l.get("elos", 0))
	var r := []
	if n <= 0:
		return r
	var a: CowEntidade = l["a"]
	var an := ancora_agora(l)
	var pa: Vector3 = a.props.get("posicao", Vector3.ZERO)
	var folga := maxf(float(l["comprimento"]) - an.distance_to(pa), 0.0)
	for i in n:
		var t := float(i + 1) / float(n + 1)
		r.append(an.lerp(pa, t) + Vector3.DOWN * folga * 0.5 * sin(t * PI))
	return r
