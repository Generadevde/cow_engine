class_name CowCapimTracos
extends RefCounted
## Capim de traços: folhas de capim em pé, em 3D, desenhadas como traços (não letras) por cima do chão
## de grama. Liga no material "Chão de grama" (espaço Materiais › Capim de traços). Só existe na vista: o
## jogo não sabe dele (não colide, não é salvo).
##
## O mundo é dividido em pedaços de 8 m; só os pedaços perto do que a câmera olha têm folhas. Cada pedaço
## é um MultiMesh (uma folha = uma instância) desenhado duas vezes: no passo de dados (camada 1) e no de
## luz (camada 2). As folhas se refazem quando o chão do pedaço muda, quando o jeito do capim muda ou
## quando uma coisa grande (casa, pedra grande) aparece ou sai dali.

const PEDACO := 8.0
const MAX_FOLHAS := 70000
## Tipos de chão com capim: tipo -> [altura relativa, tinta da folha, outra tinta (variação)]
const CHAOS := {0: [1.0, 22, 23], 5: [1.25, 23, 22], 9: [0.3, 21, 22]}

var vista: Node  ## a CowVistaMundo
var m_dado: ShaderMaterial
var m_luz: ShaderMaterial
var _malha: ArrayMesh
var _pedacos := {}  ## Vector2i -> {"chave": int, "a": MultiMeshInstance3D, "b": MultiMeshInstance3D}
var _t := 0.0
var _chave_jeito := 0
var _evitar: Array = []  ## [Vector2 meio, raio] das coisas grandes (o capim não cresce dentro)
var _chave_evitar := 0
var folhas := 0  ## quantas folhas estão na vista agora


func _init(v: Node) -> void:
	vista = v
	m_dado = ShaderMaterial.new()
	m_dado.shader = preload("res://shaders/capim_dado.gdshader")
	m_luz = ShaderMaterial.new()
	m_luz.shader = preload("res://shaders/capim_luz.gdshader")
	m_luz.set_shader_parameter("paleta", Catalogo.paleta())
	_malha = _fazer_malha()


## A folha: uma fita de 3 partes (o pé até a ponta) e o quadradinho da ponta.
static func _fazer_malha() -> ArrayMesh:
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var linhas := [0.0, 0.4, 0.75, 1.0]
	for i in 3:
		var a: float = linhas[i]
		var b: float = linhas[i + 1]
		for q: Vector3 in [Vector3(-1, a, 0), Vector3(1, a, 0), Vector3(1, b, 0), Vector3(-1, a, 0), Vector3(1, b, 0), Vector3(-1, b, 0)]:
			vs.append(q)
			uvs.append(Vector2(0, 0))
	for q: Vector3 in [Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]:
		vs.append(q)
		uvs.append(Vector2(1, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# a folha anda com o vento: a caixa fica folgada para não sumir na beira da tela
	m.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	return m


## O jeito do capim no material Chão de grama.
static func jeito() -> Dictionary:
	return {"tracos": float(Catalogo.representacao(62, "tracos")), "altura": float(Catalogo.representacao(62, "tracos_altura")),
		"grossura": float(Catalogo.representacao(62, "tracos_grossura")), "ponta": float(Catalogo.representacao(62, "tracos_ponta")),
		"vento": float(Catalogo.representacao(62, "vento"))}


func limpar() -> void:
	for k: Vector2i in _pedacos.keys():
		_tirar(k)
	folhas = 0


func _tirar(k: Vector2i) -> void:
	var p: Dictionary = _pedacos[k]
	(p["a"] as Node).queue_free()
	(p["b"] as Node).queue_free()
	_pedacos.erase(k)


## A cada quadro: escolhe os pedaços perto do que a câmera olha e refaz os que mudaram (alguns por quadro).
func atualizar(delta: float, terreno: CowTerreno, alvo: Vector3, zoom: float, px_por_metro: float) -> void:
	var j := jeito()
	if terreno == null or j["tracos"] <= 0.001 or px_por_metro < 6.0:
		if not _pedacos.is_empty():
			limpar()
		return
	m_dado.set_shader_parameter("grossura_px", j["grossura"])
	m_luz.set_shader_parameter("grossura_px", j["grossura"])
	m_dado.set_shader_parameter("ponta_px", j["ponta"] * maxf(j["grossura"], 1.5) * 1.6)
	m_luz.set_shader_parameter("ponta_px", j["ponta"] * maxf(j["grossura"], 1.5) * 1.6)
	m_dado.set_shader_parameter("balanco", j["vento"])
	m_luz.set_shader_parameter("balanco", j["vento"])
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	_conferir_evitar()
	var chave_j := hash([j["tracos"], j["altura"], snappedf(clampf(px_por_metro, 6.0, 80.0), 4.0)])
	if chave_j != _chave_jeito:
		_chave_jeito = chave_j
		limpar()
	# o raio que a tela mostra (na isométrica, a tela cobre uns 1,3 zoom para cada lado do meio)
	var raio := clampf(zoom * 1.35, 8.0, 64.0)
	# folhas por metro quadrado: o jeito manda; de longe, menos (elas ficam miúdas), e no máximo MAX_FOLHAS
	var area := PI * raio * raio
	var dens := float(j["tracos"]) * 60.0 * clampf(px_por_metro / 55.0, 0.15, 1.0)
	dens = minf(dens, MAX_FOLHAS / maxf(area, 1.0))
	var precisa := {}
	var c0 := Vector2i(floori(alvo.x / PEDACO), floori(alvo.z / PEDACO))
	var r := ceili(raio / PEDACO)
	for cj in range(c0.y - r, c0.y + r + 1):
		for ci in range(c0.x - r, c0.x + r + 1):
			var meio := Vector2((ci + 0.5) * PEDACO, (cj + 0.5) * PEDACO)
			if meio.distance_to(Vector2(alvo.x, alvo.z)) <= raio + PEDACO * 0.75:
				precisa[Vector2i(ci, cj)] = true
	for k: Vector2i in _pedacos.keys():
		if not precisa.has(k):
			_tirar(k)
	# refaz no máximo 6 pedaços por vez (o resto vem nos próximos quadros)
	var feitos := 0
	var lista: Array = precisa.keys()
	lista.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (Vector2(a) - Vector2(c0)).length_squared() < (Vector2(b) - Vector2(c0)).length_squared())
	for k: Vector2i in lista:
		var ch := _chave_pedaco(terreno, k, dens)
		var p: Dictionary = _pedacos.get(k, {})
		if not p.is_empty() and int(p["chave"]) == ch:
			continue
		if feitos >= 6:
			_t = 0.0
			break
		feitos += 1
		_fazer(terreno, k, dens, j, ch)
	folhas = 0
	for p2: Dictionary in _pedacos.values():
		folhas += (p2["a"] as MultiMeshInstance3D).multimesh.instance_count


## Uma impressão digital do pedaço: o chão dele, a densidade e as coisas grandes que tiram o capim.
func _chave_pedaco(terreno: CowTerreno, k: Vector2i, dens: float) -> int:
	var a := terreno.casa_de(k.x * PEDACO, k.y * PEDACO)
	var b := terreno.casa_de((k.x + 1) * PEDACO - 0.01, (k.y + 1) * PEDACO - 0.01)
	var h := hash([snappedf(dens, 0.5), _chave_evitar, terreno.canto])
	if b.x < 0 or b.y < 0 or a.x >= terreno.n or a.y >= terreno.n:
		return h
	var n := terreno.n
	var com_capim := terreno.capim.size() == n * n
	for j in range(clampi(a.y, 0, n - 1), clampi(b.y, 0, n - 1) + 1):
		h = (h * 31 + hash(terreno.chao.slice(j * n + clampi(a.x, 0, n - 1), j * n + clampi(b.x, 0, n - 1) + 1))) & 0x3fffffffffffffff
		if com_capim:
			h = (h * 31 + hash(terreno.capim.slice(j * n + clampi(a.x, 0, n - 1), j * n + clampi(b.x, 0, n - 1) + 1))) & 0x3fffffffffffffff
		h = (h * 31 + hash(terreno.alturas.slice(j * (n + 1) + clampi(a.x, 0, n), j * (n + 1) + clampi(b.x + 1, 0, n) + 1))) & 0x3fffffffffffffff
	return h


## As coisas grandes da vista (casa, pedra grande, rocha): o capim não cresce embaixo delas.
func _conferir_evitar() -> void:
	var l: Array = []
	var estado: Dictionary = vista.get("_estado")
	for e: Dictionary in estado.values():
		var onde: Variant = e.get("onde")
		var r: float = float(e.get("raio", 0.0))
		if not (onde is Vector3) or r < 0.9:
			continue
		l.append([Vector2(onde.x, onde.z), r * 0.8])
	var h := 0
	for x: Array in l:
		h = (h * 31 + hash([snappedf((x[0] as Vector2).x, 0.5), snappedf((x[0] as Vector2).y, 0.5), snappedf(x[1], 0.25)])) & 0x3fffffffffffffff
	_evitar = l
	_chave_evitar = h


func _fazer(terreno: CowTerreno, k: Vector2i, dens: float, j: Dictionary, chave: int) -> void:
	var n_max := int(dens * PEDACO * PEDACO)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([k.x, k.y, 7])
	var ts: Array[Transform3D] = []
	var cs: Array[Color] = []
	var x0 := k.x * PEDACO
	var z0 := k.y * PEDACO
	var alt := float(j["altura"])
	var evitar_aqui: Array = _evitar.filter(func(e: Array) -> bool:
		var m: Vector2 = e[0]
		return m.x + e[1] > x0 and m.x - e[1] < x0 + PEDACO and m.y + e[1] > z0 and m.y - e[1] < z0 + PEDACO)
	for i in n_max:
		var x := x0 + rng.randf() * PEDACO
		var z := z0 + rng.randf() * PEDACO
		var r1 := rng.randf()
		var r2 := rng.randf()
		var r3 := rng.randf()
		if not terreno.dentro(x, z):
			continue
		var tipo := terreno.tipo_em(x, z)
		if not CHAOS.has(tipo):
			continue
		var fora := false
		for e: Array in evitar_aqui:
			if Vector2(x, z).distance_to(e[0]) < float(e[1]):
				fora = true
				break
		if fora:
			continue
		var cfg: Array = CHAOS[tipo]
		var cresce := terreno.capim_em(x, z)
		if cresce < 0.04:
			continue
		var h := alt * float(cfg[0]) * lerpf(0.45, 1.0, r1) * cresce
		var ang := r2 * TAU
		var incl := Vector2(cos(ang), sin(ang)) * h * lerpf(0.05, 0.35, r3)
		var tinta: int = int(cfg[1]) if r3 > 0.3 else int(cfg[2])
		ts.append(Transform3D(Basis.IDENTITY, Vector3(x, terreno.altura_em(x, z), z)))
		cs.append(Color(incl.x, incl.y, h, float(tinta)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _malha
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
		mm.set_instance_custom_data(i, cs[i])
	var p: Dictionary = _pedacos.get(k, {})
	if p.is_empty():
		var a := MultiMeshInstance3D.new()
		a.material_override = m_dado
		a.layers = 1
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := MultiMeshInstance3D.new()
		b.material_override = m_luz
		b.layers = 2
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tela: Node = vista.get("_tela")
		tela.add_child(a)
		tela.add_child(b)
		p = {"a": a, "b": b}
		_pedacos[k] = p
	(p["a"] as MultiMeshInstance3D).multimesh = mm
	(p["b"] as MultiMeshInstance3D).multimesh = mm
	p["chave"] = chave


## Os mesmos valores de luz, névoa e vento do resto do mundo (chamado pela vista a cada quadro).
func usar_luz(dir_sol: Vector3, sol_f: float, amb: float, luzes: PackedVector4Array, n_luzes: int, centro: Vector3, nevoa_ini: float, nevoa_fim: float, altura_no_g: bool) -> void:
	m_dado.set_shader_parameter("sol", dir_sol)
	m_dado.set_shader_parameter("sol_f", sol_f)
	m_dado.set_shader_parameter("amb", amb)
	m_dado.set_shader_parameter("luzes", luzes)
	m_dado.set_shader_parameter("n_luzes", n_luzes)
	m_dado.set_shader_parameter("altura_no_g", altura_no_g)
	for m: ShaderMaterial in [m_dado, m_luz]:
		m.set_shader_parameter("centro", centro)
		m.set_shader_parameter("nevoa_ini", nevoa_ini)
		m.set_shader_parameter("nevoa_fim", nevoa_fim)


func usar_vento(dir: Vector2, forca: float) -> void:
	for m: ShaderMaterial in [m_dado, m_luz]:
		m.set_shader_parameter("vento_m", Vector3(dir.x, dir.y, forca))


func usar_pisadas(lista: Array[Vector4], n: int) -> void:
	for m: ShaderMaterial in [m_dado, m_luz]:
		m.set_shader_parameter("pisadas_m", lista)
		m.set_shader_parameter("n_pisadas_m", n)


func atualizar_materiais() -> void:
	m_luz.set_shader_parameter("paleta", Catalogo.paleta())
