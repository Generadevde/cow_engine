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
var zoom := 18.0  ## quantos metros cabem na altura da tela (o de agora; anda suave até zoom_alvo)
var zoom_alvo := 18.0
var ancora_zoom: Variant = null  ## ponto da tela que fica parado enquanto o zoom anda (o mouse)
var config: Dictionary = CowProjeto.LETRAS_PADRAO.duplicate()  ## letras e zoom do projeto
var celula_px := 14.0  ## altura das letras agora, em pixels (para mostrar na interface)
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
	_m_letras.set_shader_parameter("glifos", glifos())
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


static var _glifos: Texture2DArray

## As letras numa pilha de imagens (uma por letra), cada uma com as versões menores já
## calculadas: assim uma letra miúda vira a média dela mesma e não pisca nem serrilha.
static func glifos() -> Texture2DArray:
	if _glifos == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://arte/glifos.png"))
		var l := img.get_width() / 64
		var camadas: Array[Image] = []
		for i in 64:
			var g := img.get_region(Rect2i(i * l, 0, l, img.get_height()))
			g.generate_mipmaps()
			camadas.append(g)
		_glifos = Texture2DArray.new()
		_glifos.create_from_images(camadas)
	return _glifos


## O tamanho das letras para um zoom. ppm = pixels por metro na tela.
## As letras ficam presas ao mundo ("densidade" letras por metro) e crescem e diminuem com ele.
## Passando da maior, cada letra vira 4 menores; abaixo da menor, 4 viram 1. Perto desses
## limites as duas grades se misturam (w), para a troca ser suave.
## Devolve a (altura da grade principal), b (da outra), w (quanto da outra) e nivel.
static func niveis(ppm: float, cfg: Dictionary) -> Dictionary:
	var dens := maxf(float(cfg.get("densidade", 3.5)), 0.1)
	var menor := maxf(float(cfg.get("menor", 2.5)), 1.0)
	var maior := maxf(float(cfg.get("maior", 44.0)), menor * 2.5)
	var a := maxf(ppm, 0.001) / dens
	var n := 0
	while a > maior and n < 30:
		a *= 0.5
		n += 1
	while a < menor and n > -30:
		a *= 2.0
		n -= 1
	var b := a
	var w := 0.0
	if a > maior * 0.88:
		b = a * 0.5
		w = smoothstep(maior * 0.88, maior, a)
	elif a < menor * 1.14:
		b = a * 2.0
		w = 1.0 - smoothstep(menor, menor * 1.14, a)
	return {"a": a, "b": b, "w": w, "nivel": n}


func limitar(z: float) -> float:
	return clampf(z, float(config.get("perto", 7.0)), maxf(float(config.get("longe", 120.0)), float(config.get("perto", 7.0))))


## Aproxima (fator < 1) ou afasta (fator > 1), suave. "ponto" (da tela) fica parado.
func aproximar(fator: float, ponto: Variant = null) -> void:
	zoom_alvo = limitar(zoom_alvo * fator)
	ancora_zoom = ponto


## Vai direto para um zoom, sem andar.
func pular_zoom(z: float) -> void:
	zoom = limitar(z)
	zoom_alvo = zoom
	ancora_zoom = null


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


func _process(delta: float) -> void:
	if _camera == null:
		return
	var g := deg_to_rad(giro)
	# zoom suave: anda pela escala (log) até o alvo; o ponto do mouse fica parado
	zoom_alvo = limitar(zoom_alvo)
	if absf(zoom - zoom_alvo) > 0.0005 * zoom_alvo:
		var rapidez := lerpf(30.0, 2.5, clampf(float(config.get("suave", 0.5)), 0.0, 1.0))
		var f := 1.0 - exp(-rapidez * minf(delta, 0.1))
		var z2 := exp(lerpf(log(zoom), log(zoom_alvo), f))
		if absf(z2 - zoom_alvo) < 0.001 * zoom_alvo:
			z2 = zoom_alvo
		if ancora_zoom is Vector2 and size.y > 0.0:
			var d: Vector2 = ancora_zoom - size * 0.5
			var lado := Vector3(cos(g), 0, -sin(g))
			var frente := Vector3(-sin(g), 0, -cos(g))
			alvo += (lado * d.x - frente * d.y / 0.577) * (zoom - z2) / size.y
		zoom = z2
	else:
		zoom = zoom_alvo
		ancora_zoom = null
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
	# a grade de letras, presa ao mundo
	var nv := niveis(size.y / maxf(zoom, 0.01), config)
	var asp := 0.5  # as letras têm o dobro de altura da largura
	_m_letras.set_shader_parameter("cel_a", Vector2(nv["a"] * asp, nv["a"]))
	_m_letras.set_shader_parameter("cel_b", Vector2(nv["b"] * asp, nv["b"]))
	_m_letras.set_shader_parameter("mistura", nv["w"])
	_m_letras.set_shader_parameter("ancora", _camera.unproject_position(Vector3.ZERO))
	_m_letras.set_shader_parameter("filtro", bool(config.get("filtro", true)))
	celula_px = nv["a"] if nv["w"] < 0.5 else nv["b"]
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
