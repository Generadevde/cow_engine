class_name CowVistaMundo
extends Control
## Desenha um mundo em letras, visto de cima de lado (isométrico): o chão, as entidades com as
## peças de cubinhos delas, as luzes e o dia e a noite. Serve para o espaço Mundo e para o Jogar.

const DADO := preload("res://shaders/mundo_dado.gdshader")
const LETRAS := preload("res://shaders/mundo_letras.gdshader")
const INCLINACAO := -35.264  ## o ângulo clássico do isométrico

var projeto: CowProjeto
var terreno: CowTerreno
var alvo := Vector3.ZERO  ## para onde a câmera olha
var zoom := 18.0  ## quantos metros cabem na altura da tela
var giro := 45.0  ## de que lado a câmera olha, em graus
var hora := 10.0  ## 0 a 24
var letras := true
var escolhido: Variant = null  ## a chave da entidade realçada

var _tela: SubViewport
var _camera: Camera3D
var _chao: MeshInstance3D
var _m_dado: ShaderMaterial
var _m_letras: ShaderMaterial
var _objs := {}  ## chave -> {"no": MeshInstance3D, "peca": id, "mat": ShaderMaterial}
var _luzes := PackedVector4Array()
var _sombras := PackedVector4Array()


func _ready() -> void:
	clip_contents = true
	_tela = SubViewport.new()
	_tela.own_world_3d = true
	_tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_tela)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color.BLACK
	_tela.add_child(amb)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.1
	_camera.far = 500.0
	_tela.add_child(_camera)
	_m_dado = ShaderMaterial.new()
	_m_dado.shader = DADO
	_chao = MeshInstance3D.new()
	_chao.material_override = _m_dado
	_tela.add_child(_chao)
	var quadro := ColorRect.new()
	quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_letras = ShaderMaterial.new()
	_m_letras.shader = LETRAS
	_m_letras.set_shader_parameter("dados", _tela.get_texture())
	_m_letras.set_shader_parameter("glifos", ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://arte/glifos.png"))))
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
	quadro.material = _m_letras
	add_child(quadro)
	resized.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var t := Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))
	_tela.size = t
	_m_letras.set_shader_parameter("tam", Vector2(t))


func usar_terreno(t: CowTerreno) -> void:
	terreno = t
	_chao.mesh = t.malha()


## Põe no mundo o que existe: CowEntidade (jogando) ou {"chave", "modelo", "props"} (editando).
func sincronizar(lista: Array) -> void:
	var vistos := {}
	_luzes = PackedVector4Array()
	_sombras = PackedVector4Array()
	for x in lista:
		var chave: Variant
		var modelo: String
		var props: Dictionary
		if x is CowEntidade:
			chave = x.id
			modelo = x.modelo
			props = x.props
		else:
			chave = x["chave"]
			modelo = x["modelo"]
			props = x["props"]
		if not (props.get("posicao") is Vector3):
			continue
		var m: Dictionary = projeto.modelos.get(modelo, {})
		var peca: String = str(props.get("aparencia", ""))
		if peca == "":
			peca = str(_herdado(modelo, "aparencia"))
		var pos: Vector3 = props["posicao"]
		var y := terreno.altura_em(pos.x, pos.z) if terreno else 0.0
		var onde := Vector3(pos.x, y + pos.y, pos.z)
		var luz := float(props.get("luz", 0.0)) if (props.get("luz") is float) else 0.0
		if luz > 0.0 and _luzes.size() < 8:
			_luzes.append(Vector4(onde.x, onde.y + 0.8, onde.z, luz))
		vistos[chave] = true
		if peca == "":
			continue
		var o: Dictionary = _objs.get(chave, {})
		if o.is_empty() or o["peca"] != peca:
			if not o.is_empty():
				o["no"].queue_free()
			var mm := CowMalhas.da_peca(projeto, peca)
			if mm.is_empty():
				continue
			var no := MeshInstance3D.new()
			no.mesh = mm[0]
			var mat := _m_dado.duplicate() as ShaderMaterial
			no.material_override = mat
			_tela.add_child(no)
			var caixa: AABB = mm[1]
			o = {"no": no, "peca": peca, "mat": mat, "raio": maxf(caixa.size.x, caixa.size.z) * 0.45}
			_objs[chave] = o
		var esc := float(props.get("tamanho", 1.0)) if props.get("tamanho") is float else 1.0
		var no2: MeshInstance3D = o["no"]
		no2.position = onde
		no2.rotation.y = deg_to_rad(float(props.get("giro", 0.0)) if props.get("giro") is float else 0.0)
		no2.scale = Vector3.ONE * esc
		o["mat"].set_shader_parameter("realce", 0.35 if chave == escolhido else 0.0)
		if _sombras.size() < 64:
			_sombras.append(Vector4(onde.x, onde.z, o["raio"] * esc, 0.5))
	for k in _objs.keys():
		if not vistos.has(k):
			_objs[k]["no"].queue_free()
			_objs.erase(k)


func _herdado(modelo: String, campo: String) -> Variant:
	var r: Variant = ""
	for m: Dictionary in projeto.cadeia(modelo):
		if str(m.get(campo, "")) != "":
			r = m[campo]
	return r


func _process(_d: float) -> void:
	if _camera == null:
		return
	var g := deg_to_rad(giro)
	var inc := deg_to_rad(-INCLINACAO)
	var dir := Vector3(sin(g) * cos(inc), sin(inc), cos(g) * cos(inc))
	_camera.size = zoom
	_camera.look_at_from_position(alvo + dir * 150.0, alvo)
	# a luz do céu muda com a hora
	var sol_ang := (hora - 6.0) / 12.0 * PI  # 0 de manhã, PI no fim da tarde
	var de_dia := hora >= 6.0 and hora <= 18.0
	var claro := clampf(sin(sol_ang), 0.0, 1.0) if de_dia else 0.0
	var dia := smoothstep(0.0, 0.35, claro)
	var dir_sol := Vector3(-cos(sol_ang), maxf(sin(sol_ang), 0.25), 0.45).normalized() if de_dia else Vector3(-0.4, 0.7, 0.55).normalized()
	for m: ShaderMaterial in [_m_dado] + _objs.values().map(func(o: Dictionary) -> ShaderMaterial: return o["mat"]):
		m.set_shader_parameter("sol", dir_sol)
		m.set_shader_parameter("sol_f", lerpf(0.32, 0.78, dia))
		m.set_shader_parameter("amb", lerpf(0.10, 0.30, dia))
		m.set_shader_parameter("luzes", _completar(_luzes, 8))
		m.set_shader_parameter("n_luzes", _luzes.size())
		m.set_shader_parameter("sombras", _completar(_sombras, 64))
		m.set_shader_parameter("n_sombras", _sombras.size())
		m.set_shader_parameter("centro", alvo)
		m.set_shader_parameter("nevoa_ini", zoom * 1.6)
		m.set_shader_parameter("nevoa_fim", zoom * 3.2)
	_m_letras.set_shader_parameter("dia", dia)
	_m_letras.set_shader_parameter("modo", 1 if letras else 0)


func _completar(a: PackedVector4Array, n: int) -> PackedVector4Array:
	var r := a.duplicate()
	while r.size() < n:
		r.append(Vector4(0, -999, 0, 0))
	return r


## Onde o mouse (em coordenadas deste controle) toca o chão, ou null.
func chao_em(p: Vector2) -> Variant:
	if terreno == null:
		return null
	return terreno.raio_toca(_camera.project_ray_origin(p), _camera.project_ray_normal(p))


## A chave da entidade desenhada mais perto do mouse, ou null.
func entidade_em(p: Vector2) -> Variant:
	var melhor: Variant = null
	var md := 28.0
	for k in _objs:
		var no: MeshInstance3D = _objs[k]["no"]
		var raio_tela := maxf(_objs[k]["raio"] / zoom * size.y, 14.0)
		var c := _camera.unproject_position(no.position + Vector3(0, _objs[k]["raio"], 0))
		var d := c.distance_to(p)
		if d < maxf(md, raio_tela) and d < md + raio_tela:
			md = d
			melhor = k
	return melhor


func posicao_na_tela(mundo: Vector3) -> Vector2:
	return _camera.unproject_position(mundo)
