class_name CowVistaMundo
extends Control
## Desenha um mundo em letras, visto de cima de lado (isométrico): o chão, as entidades com as
## peças de cubinhos delas, as luzes e o dia e a noite. Serve para o espaço Mundo e para o Jogar.

const DADO := preload("res://shaders/mundo_dado.gdshader")
const LETRAS := preload("res://shaders/mundo_letras.gdshader")
const LUZ := preload("res://shaders/mundo_luz.gdshader")
const INCLINACAO := -35.264  ## o ângulo clássico do isométrico

var projeto: CowProjeto
var terreno: CowTerreno
var alvo := Vector3.ZERO  ## para onde a câmera olha
var zoom := 18.0  ## quantos metros cabem na altura da tela (o de agora; anda suave até zoom_alvo)
var zoom_alvo := 18.0
var ancora_zoom: Variant = null  ## ponto da tela que fica parado enquanto o zoom anda (o mouse)
var config: Dictionary = CowProjeto.LETRAS_PADRAO.duplicate()  ## letras e zoom do projeto
var celula_px := 14.0
## Onde está quem o jogador controla (x, altura acima do chão, z). Se ele está dentro de uma
## construção, os telhados e os andares de cima somem para dar para ver dentro.
var esconder_por: Variant = null
## No editor: esconde as partes de construção acima desta altura (ver um andar por vez). INF = nada.
var cortar_acima := INF
var _padroes := {}  ## modelo -> valores iniciais das propriedades (para as formas de construção)  ## altura das letras agora, em pixels (para mostrar na interface)
var giro := 45.0  ## de que lado a câmera olha, em graus
var hora := 10.0  ## 0 a 24
var letras := true
## "simples": a luz é calculada no próprio passo de dados (leve, como na 0.4).
## "media": luz de verdade com sombras. "alta": também oclusão, reflexos e mais sombras.
var qualidade := "alta"
var escolhido: Variant = null  ## a chave da entidade realçada

var _tela: SubViewport
var _camera: Camera3D
var _chao: MeshInstance3D
var _m_dado: ShaderMaterial
var _m_letras: ShaderMaterial
var _objs := {}  ## chave -> {"no": Node3D (raiz), "peca", "mat", "mat_luz", "juntas", ...} (veja _montar_obj)
## O relógio das animações: quem joga põe aqui o tempo do jogo a cada quadro.
var tempo_anim := 0.0
var _mundo3d: World3D
var _luz: SubViewport
var _cam_luz: Camera3D
var _sol: DirectionalLight3D
var _omnis: Array[OmniLight3D] = []
var _env_luz: Environment
var _m_luz: ShaderMaterial
var _chao_luz: MeshInstance3D
var _luzes := PackedVector4Array()
var _luzes_fx := PackedVector4Array()  ## luzes dos efeitos, refeitas a cada quadro
var _fx_presos := {}  ## chave da entidade -> CowParticulas (propriedade "efeito")
var _fx_soltos: Array = []  ## [CowParticulas, entidade a seguir ou null]
var _sombras := PackedVector4Array()


func _ready() -> void:
	clip_contents = true
	# dois passos sobre o mesmo mundo: dados (camada 1: material, tinta, bordas) e luz (camada 2)
	_mundo3d = World3D.new()
	_tela = SubViewport.new()
	_tela.world_3d = _mundo3d
	_tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_tela)
	var env_dado := Environment.new()
	env_dado.background_mode = Environment.BG_COLOR
	env_dado.background_color = Color.BLACK
	env_dado.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.1
	_camera.far = 400.0
	_camera.cull_mask = 1
	_camera.environment = env_dado
	_tela.add_child(_camera)
	_m_dado = ShaderMaterial.new()
	_m_dado.shader = DADO
	_chao = MeshInstance3D.new()
	_chao.material_override = _m_dado
	_chao.layers = 1
	_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tela.add_child(_chao)
	_montar_luz()
	var quadro := ColorRect.new()
	quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_letras = ShaderMaterial.new()
	_m_letras.shader = LETRAS
	_m_letras.set_shader_parameter("dados", _tela.get_texture())
	_m_letras.set_shader_parameter("cor_luz", _luz.get_texture())
	_m_letras.set_shader_parameter("glifos", glifos())
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
	_m_letras.set_shader_parameter("brilho_mat", Catalogo.campo("brilho", 1.0))
	_m_dado.set_shader_parameter("transparencia", Catalogo.campo("transparencia", 0.0))
	quadro.material = _m_letras
	add_child(quadro)
	resized.connect(_ajustar)
	_ajustar()


func _montar_luz() -> void:
	_luz = SubViewport.new()
	_luz.world_3d = _mundo3d
	_luz.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_luz)
	_env_luz = Environment.new()
	_env_luz.background_mode = Environment.BG_COLOR
	_env_luz.background_color = Color.BLACK
	_env_luz.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_luz.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env_luz.tonemap_exposure = 1.1
	_env_luz.glow_enabled = true
	_env_luz.glow_intensity = 0.9
	_env_luz.glow_bloom = 0.04
	_env_luz.glow_hdr_threshold = 0.9
	_env_luz.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_env_luz.ssao_radius = 1.4
	_env_luz.ssao_intensity = 2.2
	_env_luz.ssr_max_steps = 48
	_cam_luz = Camera3D.new()
	_cam_luz.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam_luz.near = 0.1
	_cam_luz.far = 400.0
	_cam_luz.cull_mask = 2
	_cam_luz.environment = _env_luz
	_luz.add_child(_cam_luz)
	_sol = DirectionalLight3D.new()
	_sol.light_cull_mask = 2
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sol.shadow_bias = 0.04
	_sol.shadow_normal_bias = 1.2
	_luz.add_child(_sol)
	for i in 8:
		var o := OmniLight3D.new()
		o.light_cull_mask = 2
		o.light_color = Color(1.0, 0.68, 0.38)
		o.visible = false
		_luz.add_child(o)
		_omnis.append(o)
	_m_luz = ShaderMaterial.new()
	_m_luz.shader = LUZ
	_materiais_em(_m_luz)
	_chao_luz = MeshInstance3D.new()
	_chao_luz.material_override = _m_luz
	_chao_luz.layers = 2
	_tela.add_child(_chao_luz)


## Põe os materiais e as cores do catálogo num material do passo de luz.
func _materiais_em(m: ShaderMaterial) -> void:
	m.set_shader_parameter("paleta", Catalogo.paleta())
	m.set_shader_parameter("rugosidade", Catalogo.campo("rugosidade", 0.85))
	m.set_shader_parameter("metal", Catalogo.campo("metal", 0.0))
	m.set_shader_parameter("emissao", Catalogo.campo("emissao", 0.0))
	m.set_shader_parameter("transparencia", Catalogo.campo("transparencia", 0.0))


## Chamado quando o projeto muda materiais ou cores: tudo passa a usar o catálogo novo.
func atualizar_materiais() -> void:
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
	_m_letras.set_shader_parameter("brilho_mat", Catalogo.campo("brilho", 1.0))
	var tr := Catalogo.campo("transparencia", 0.0)
	_m_dado.set_shader_parameter("transparencia", tr)
	_materiais_em(_m_luz)
	for o: Dictionary in _objs.values():
		for m: ShaderMaterial in o["mats"]:
			m.set_shader_parameter("transparencia", tr)
		for m: ShaderMaterial in o["mats_luz"]:
			_materiais_em(m)


func _ajustar() -> void:
	var t := Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))
	_tela.size = t
	_luz.size = t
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
	_padroes.clear()
	_chao.mesh = t.malha()
	_chao_luz.mesh = _chao.mesh


## Põe no mundo o que existe: CowEntidade (jogando) ou {"chave", "modelo", "props"} (editando).
func sincronizar(lista: Array) -> void:
	var vistos := {}
	_luzes = PackedVector4Array()
	_sombras = PackedVector4Array()
	var dentro := _dentro_de_construcao(lista)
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
		var malha_direta: ArrayMesh = x.get("malha") if x is Dictionary and x.get("malha") is ArrayMesh else null
		var peca: String = str(props.get("aparencia", ""))
		if malha_direta:
			peca = "malha:%d" % malha_direta.get_instance_id()
		elif peca == "":
			peca = str(_herdado(modelo, "aparencia"))
		var forma := ""
		var giro_extra := 0.0
		if CowConstrucao.e_forma(peca):
			forma = peca
			var todas := _com_padroes(modelo, props)
			var py: float = (props["posicao"] as Vector3).y
			if py > cortar_acima:
				continue
			if dentro and esconder_por is Vector3:
				var ep: Vector3 = esconder_por
				var longe := Vector2(ep.x, ep.z).distance_to(Vector2(props["posicao"].x, props["posicao"].z)) > 16.0
				if not longe and (forma == "@telhado" or py > ep.y + 1.2):
					continue
			if forma == "@porta" and bool(todas.get("aberta", false)):
				giro_extra = 90.0
			var mc := CowConstrucao.malha(forma, todas)
			malha_direta = mc[0]
			peca = "malha:%d" % malha_direta.get_instance_id()
		var pos: Vector3 = props["posicao"]
		var y := terreno.altura_em(pos.x, pos.z) if terreno else 0.0
		var onde := Vector3(pos.x, y + pos.y, pos.z)
		var luz_v: Variant = _prop(modelo, props, "luz")
		var luz := float(luz_v) if luz_v is float else 0.0
		if luz > 0.0 and _luzes.size() < 8:
			_luzes.append(Vector4(onde.x, onde.y + 0.8, onde.z, luz))
		vistos[chave] = true
		var ef_v: Variant = _prop(modelo, props, "efeito")
		_efeito_preso(chave, ef_v if ef_v is String else "", onde)
		if peca == "":
			continue
		# peça com esqueleto: uma junta para cada parte, que a animação mexe
		var chave_peca := peca
		if malha_direta == null and projeto and projeto.esqueletos.has(peca):
			chave_peca = "esq:%s:%d" % [peca, int(projeto.versao_esqueleto.get(peca, 0))]
		var o: Dictionary = _objs.get(chave, {})
		if o.is_empty() or o["peca"] != chave_peca:
			if not o.is_empty():
				o["no"].queue_free()
			o = _montar_obj(peca, chave_peca, malha_direta)
			if o.is_empty():
				_objs.erase(chave)
				continue
			_objs[chave] = o
		var esc := float(props.get("tamanho", 1.0)) if props.get("tamanho") is float else 1.0
		var raiz: Node3D = o["no"]
		raiz.position = onde
		raiz.rotation.y = deg_to_rad((float(props.get("giro", 0.0)) if props.get("giro") is float else 0.0) + giro_extra)
		raiz.scale = Vector3.ONE * esc
		var realce := 0.35 if chave == escolhido else 0.0
		if o["realce"] != realce:
			o["realce"] = realce
			o["mat"].set_shader_parameter("realce", realce)
			o["mat_luz"].set_shader_parameter("realce", realce * 0.7)
			for k: String in o["partes_mat"]:
				o["partes_feitas"][k] = "?"
		# materiais trocados nesta entidade (caixinha "Trocar material")
		var troca: Variant = props.get("troca_material", {})
		var chave_troca := str(troca) if troca is Dictionary else ""
		if o.get("troca", "") != chave_troca:
			o["troca"] = chave_troca
			o["troca_arr"] = _troca_de(troca)
			o["mat"].set_shader_parameter("troca", o["troca_arr"])
			o["mat_luz"].set_shader_parameter("troca", o["troca_arr"])
			for k: String in o["partes_mat"]:
				o["partes_feitas"][k] = "?"
		if not o["juntas"].is_empty():
			var pose := {}
			if x is CowEntidade:
				if not x.anim.is_empty():
					pose = CowAnimacao.pose(projeto.animacoes, x.anim, tempo_anim)
			elif x.get("anim") is Dictionary:
				pose = CowAnimacao.pose(projeto.animacoes, x["anim"], tempo_anim)
			elif x.get("pose") is Dictionary:
				pose = x["pose"]
			_posar(o, pose, x.get("pintar_partes", {}) if x is Dictionary else {}, str(x.get("realce_parte", "")) if x is Dictionary else "")
		if _sombras.size() < 64:
			_sombras.append(Vector4(onde.x, onde.z, o["raio"] * esc, 0.5))
	for k in _fx_presos.keys():
		if not vistos.has(k):
			_fx_presos[k].queue_free()
			_fx_presos.erase(k)
	for k in _objs.keys():
		if not vistos.has(k):
			_objs[k]["no"].queue_free()
			_objs.erase(k)


## Cria o que desenha uma entidade: uma raiz com a malha (ou as juntas das partes, cada uma com a sua).
## Cada malha vai duas vezes: no passo de dados (camada 1) e no de luz (camada 2).
func _montar_obj(peca: String, chave_peca: String, malha_direta: ArrayMesh) -> Dictionary:
	var raiz := Node3D.new()
	var mat := _m_dado.duplicate() as ShaderMaterial
	var ml := _m_luz.duplicate() as ShaderMaterial
	var o := {"no": raiz, "peca": chave_peca, "mat": mat, "mat_luz": ml, "mats": [mat], "mats_luz": [ml],
		"juntas": {}, "base": {}, "mi": {}, "partes_mat": {}, "partes_feitas": {}, "realce": -1.0, "troca_arr": _troca_de(null)}
	var caixa := AABB()
	var partes := {}
	if chave_peca.begins_with("esq:"):
		partes = CowMalhas.partes_da_peca(projeto, peca)
	if partes.is_empty():
		var mm := [malha_direta, malha_direta.get_aabb()] if malha_direta else CowMalhas.da_peca(projeto, peca)
		if mm.is_empty():
			raiz.free()
			return {}
		_malhas_em(raiz, mm[0], o, "")
		caixa = mm[1]
	else:
		var pivos := {}
		for p: Dictionary in partes["partes"]:
			var j := Node3D.new()
			var pai_k := Catalogo.simples(str(p["pai"]))
			var pai_no: Node3D = o["juntas"].get(pai_k, raiz)
			var base: Vector3 = p["pivo"] - (pivos[pai_k] as Vector3 if pivos.has(pai_k) else Vector3.ZERO)
			j.position = base
			pai_no.add_child(j)
			o["juntas"][p["chave"]] = j
			o["base"][p["chave"]] = base
			pivos[p["chave"]] = p["pivo"]
			if p["malha"] != null:
				_malhas_em(j, p["malha"], o, p["chave"])
		caixa = partes["caixa"]
	_tela.add_child(raiz)
	o["raio"] = maxf(caixa.size.x, caixa.size.z) * 0.45
	return o


func _malhas_em(no: Node3D, malha: ArrayMesh, o: Dictionary, parte: String) -> void:
	var d := MeshInstance3D.new()
	d.mesh = malha
	d.material_override = o["mat"]
	d.layers = 1
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(d)
	var l := MeshInstance3D.new()
	l.mesh = malha
	l.material_override = o["mat_luz"]
	l.layers = 2
	no.add_child(l)
	if parte != "":
		o["mi"][parte] = [d, l]


func _troca_de(troca: Variant) -> PackedInt32Array:
	var arr := PackedInt32Array()
	arr.resize(32)
	if troca is Dictionary:
		for k: Variant in troca:
			var de := int(str(k))
			if de > 0 and de < 32:
				arr[de] = int(troca[k])
	return arr


## Mexe as juntas conforme a pose. Uma parte só ganha material próprio quando precisa
## (cor ou material trocados, ou realçada no editor); as outras usam o da entidade.
func _posar(o: Dictionary, pose: Dictionary, pintar: Dictionary, realce_parte: String) -> void:
	var pp: Dictionary = pose.get("partes", {})
	for k: String in o["juntas"]:
		var j: Node3D = o["juntas"][k]
		var q: Dictionary = pp.get(k, {})
		var g: Vector3 = q.get("giro", Vector3.ZERO)
		j.position = o["base"][k] + (q.get("posicao", Vector3.ZERO) as Vector3)
		j.rotation = Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z))
		var t: Vector3 = q.get("tamanho", Vector3.ONE)
		j.scale = Vector3(maxf(absf(t.x), 0.001), maxf(absf(t.y), 0.001), maxf(absf(t.z), 0.001))
		var mis: Array = o["mi"].get(k, [])
		if mis.is_empty():
			continue
		var vis := bool(q.get("visivel", true))
		if mis[0].visible != vis:
			mis[0].visible = vis
			mis[1].visible = vis
		var cor := int(pintar.get(k, q.get("cor", -1)))
		var mat_p := int(q.get("material", 0))
		var rl := 0.45 if realce_parte != "" and realce_parte == k else 0.0
		var quer := "%d|%d|%.2f" % [cor, mat_p, rl]
		if o["partes_feitas"].get(k, "-1|0|0.00") == quer:
			continue
		o["partes_feitas"][k] = quer
		if not o["partes_mat"].has(k):
			if quer == "-1|0|0.00":
				continue
			var md := o["mat"].duplicate() as ShaderMaterial
			var mlz := o["mat_luz"].duplicate() as ShaderMaterial
			o["partes_mat"][k] = [md, mlz]
			o["mats"].append(md)
			o["mats_luz"].append(mlz)
			mis[0].material_override = md
			mis[1].material_override = mlz
		var par: Array = o["partes_mat"][k]
		var arr: PackedInt32Array = o["troca_arr"]
		if mat_p > 0:
			arr = PackedInt32Array()
			arr.resize(32)
			arr.fill(mat_p)
		for m: ShaderMaterial in par:
			m.set_shader_parameter("troca", arr)
			m.set_shader_parameter("tinta_troca", cor)
		par[0].set_shader_parameter("realce", maxf(rl, o["realce"]))
		par[1].set_shader_parameter("realce", maxf(rl, o["realce"]) * 0.7)


## As juntas de uma entidade desenhada (parte -> Node3D), para o editor apontar e mexer.
func juntas_de(chave: Variant) -> Dictionary:
	return _objs.get(chave, {}).get("juntas", {})


func raiz_de(chave: Variant) -> Node3D:
	return _objs.get(chave, {}).get("no")


## O raio da câmera que passa por um ponto da tela (origem e direção, no mundo).
func raio_em(p: Vector2) -> Array:
	return [_camera.project_ray_origin(p), _camera.project_ray_normal(p)]


## Uma propriedade da entidade; se ela não tem (editando o mundo), o valor inicial do modelo.
func _prop(modelo: String, props: Dictionary, nome: String) -> Variant:
	if props.has(nome):
		return props[nome]
	if projeto == null or modelo == "":
		return null
	var p := projeto.propriedade(modelo, nome)
	return p.get("inicial") if not p.is_empty() else null


## As propriedades com os valores iniciais do modelo por baixo (para as formas de construção).
func _com_padroes(modelo: String, props: Dictionary) -> Dictionary:
	if projeto == null or modelo == "":
		return props
	if not _padroes.has(modelo):
		var d := {}
		for p: Dictionary in projeto.propriedades_de(modelo):
			d[p["nome"]] = p.get("inicial")
		_padroes[modelo] = d
	var r: Dictionary = (_padroes[modelo] as Dictionary).duplicate()
	r.merge(props, true)
	return r


## Esquece os valores iniciais guardados (os modelos mudaram).
func esquecer_modelos() -> void:
	_padroes.clear()


## Se quem o jogador controla está em cima de um piso (dentro de uma construção).
func _dentro_de_construcao(lista: Array) -> bool:
	if not (esconder_por is Vector3):
		return false
	var ep: Vector3 = esconder_por
	for x in lista:
		var modelo: String = x.modelo if x is CowEntidade else str(x.get("modelo", ""))
		var props: Dictionary = x.props if x is CowEntidade else x.get("props", {})
		var peca := str(props.get("aparencia", ""))
		if peca == "":
			peca = str(_herdado(modelo, "aparencia"))
		if peca != "@piso" or not (props.get("posicao") is Vector3):
			continue
		var t := _com_padroes(modelo, props)
		var p: Vector3 = t["posicao"]
		if p.y > ep.y + 0.6:
			continue
		var g := deg_to_rad(float(t.get("giro", 0.0)))
		var rel := Vector2(ep.x - p.x, ep.z - p.z)
		var u := Vector2(cos(g), -sin(g))
		if absf(rel.dot(u)) <= float(t.get("largura", 4.0)) * 0.5 and absf(rel.dot(Vector2(-u.y, u.x))) <= float(t.get("fundo", 4.0)) * 0.5:
			return true
	return false


func _efeito_preso(chave: Variant, nome: String, onde: Vector3) -> void:
	var atual: CowParticulas = _fx_presos.get(chave)
	if atual and atual.get_meta("nome", "") != nome:
		atual.queue_free()
		_fx_presos.erase(chave)
		atual = null
	if nome == "" or projeto == null:
		return
	if atual == null:
		var ef := projeto.resolver_efeito(nome)
		if ef.is_empty():
			return
		atual = _novo_fx(ef, 0.0)
		atual.set_meta("nome", nome)
		_fx_presos[chave] = atual
	atual.position = onde


func _novo_fx(ef: Dictionary, dur: float) -> CowParticulas:
	var fx := CowParticulas.new()
	fx.montar(ef, dur)
	for c in fx.get_children():
		if c is GeometryInstance3D:
			c.layers = 1
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tela.add_child(fx)
	return fx


## Solta um efeito uma vez num ponto do mundo (ou seguindo uma entidade).
func soltar_efeito(ef: Dictionary, onde: Vector3, dur := 0.0, seguir: Variant = null) -> void:
	if ef.is_empty() or _fx_soltos.size() > 200:
		return
	var fx := _novo_fx(ef, dur)
	if float(ef.get("duracao", 0.0)) <= 0.0 and dur <= 0.0:
		fx.duracao = 3.0
	fx.position = onde
	_fx_soltos.append([fx, seguir])


## Reinicia um efeito preso (para a prévia do espaço Efeitos).
func recomecar_efeitos() -> void:
	for fx: CowParticulas in _fx_presos.values():
		fx.queue_free()
	_fx_presos.clear()


func _passo_efeitos(delta: float) -> void:
	var dt := minf(delta, 0.1)
	_luzes_fx = PackedVector4Array()
	for fx: CowParticulas in _fx_presos.values():
		fx.passo(dt)
		var l := fx.luz()
		if l > 0.05:
			_luzes_fx.append(Vector4(fx.position.x, fx.position.y + float(fx.ef.get("luz_altura", 0.6)), fx.position.z, l))
	var i := 0
	while i < _fx_soltos.size():
		var fx: CowParticulas = _fx_soltos[i][0]
		var seg: Variant = _fx_soltos[i][1]
		if seg is CowEntidade and seg.viva and seg.props.get("posicao") is Vector3:
			var p: Vector3 = seg.props["posicao"]
			fx.position = Vector3(p.x, (terreno.altura_em(p.x, p.z) if terreno else 0.0) + p.y, p.z)
		fx.passo(dt)
		if fx.acabou():
			fx.queue_free()
			_fx_soltos.remove_at(i)
			continue
		var l2 := fx.luz()
		if l2 > 0.05:
			_luzes_fx.append(Vector4(fx.position.x, fx.position.y + float(fx.ef.get("luz_altura", 0.6)), fx.position.z, l2))
		i += 1


## As luzes das coisas e dos efeitos juntas (no máximo 8).
func _todas_luzes() -> PackedVector4Array:
	var r := _luzes.duplicate()
	for l in _luzes_fx:
		if r.size() >= 8:
			break
		r.append(l)
	return r


func _herdado(modelo: String, campo: String) -> Variant:
	var r: Variant = ""
	for m: Dictionary in projeto.cadeia(modelo):
		if str(m.get(campo, "")) != "":
			r = m[campo]
	return r


func _process(delta: float) -> void:
	if _camera == null:
		return
	# escondida (outro espaço aberto): não desenha nada, para não gastar a placa de vídeo
	if not is_visible_in_tree():
		_tela.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_luz.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_passo_efeitos(delta)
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
	_camera.look_at_from_position(alvo + dir * 120.0, alvo)
	# a luz do céu muda com a hora
	var sol_ang := (hora - 6.0) / 12.0 * PI  # 0 de manhã, PI no fim da tarde
	var de_dia := hora >= 6.0 and hora <= 18.0
	var claro := clampf(sin(sol_ang), 0.0, 1.0) if de_dia else 0.0
	var dia := smoothstep(0.0, 0.35, claro)
	var dir_sol := Vector3(-cos(sol_ang), maxf(sin(sol_ang), 0.25), 0.45).normalized() if de_dia else Vector3(-0.4, 0.7, 0.55).normalized()
	var altura_no_g := qualidade != "simples" and letras
	var mats: Array = [_m_dado]
	for o: Dictionary in _objs.values():
		mats.append_array(o["mats"])
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("altura_no_g", altura_no_g)
		m.set_shader_parameter("sol", dir_sol)
		m.set_shader_parameter("sol_f", lerpf(0.32, 0.78, dia))
		m.set_shader_parameter("amb", lerpf(0.10, 0.30, dia))
		m.set_shader_parameter("luzes", _completar(_todas_luzes(), 8))
		m.set_shader_parameter("n_luzes", _todas_luzes().size())
		m.set_shader_parameter("sombras", _completar(_sombras, 64))
		m.set_shader_parameter("n_sombras", _sombras.size())
		m.set_shader_parameter("centro", alvo)
		m.set_shader_parameter("nevoa_ini", zoom * 1.6)
		m.set_shader_parameter("nevoa_fim", zoom * 3.2)
	_m_letras.set_shader_parameter("dia", dia)
	_luz_de_verdade(dir_sol, dia, de_dia)
	# a grade de letras, presa ao mundo
	var nv := niveis(size.y / maxf(zoom, 0.01), config)
	var asp := 0.5  # as letras têm o dobro de altura da largura
	_m_letras.set_shader_parameter("cel_a", Vector2(nv["a"] * asp, nv["a"]))
	_m_letras.set_shader_parameter("cel_b", Vector2(nv["b"] * asp, nv["b"]))
	_m_letras.set_shader_parameter("mistura", nv["w"])
	_m_letras.set_shader_parameter("px_por_metro", size.y / maxf(zoom, 0.01))
	_m_letras.set_shader_parameter("ancora", _camera.unproject_position(Vector3.ZERO))
	_m_letras.set_shader_parameter("filtro", bool(config.get("filtro", true)))
	celula_px = nv["a"] if nv["w"] < 0.5 else nv["b"]
	_m_letras.set_shader_parameter("modo", 1 if letras else 0)


## O passo de luz: câmera igual, sol ou lua, luzes das coisas, ambiente e qualidade.
func _luz_de_verdade(dir_sol: Vector3, dia: float, de_dia: bool) -> void:
	qualidade = str(config.get("qualidade", "alta"))
	# sem Vulkan (modo de compatibilidade) a luz de verdade não fica boa: usa a luz simples
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		qualidade = "simples"
	var com := qualidade != "simples"
	_m_letras.set_shader_parameter("com_luz", com)
	_luz.render_target_update_mode = SubViewport.UPDATE_ALWAYS if com else SubViewport.UPDATE_DISABLED
	if not com:
		return
	_cam_luz.global_transform = _camera.global_transform
	_cam_luz.size = zoom
	var alta := qualidade == "alta"
	_sol.global_transform = Transform3D(Basis.looking_at(-dir_sol), Vector3.ZERO)
	_sol.light_energy = lerpf(0.22, 1.5, dia)
	_sol.light_color = Color(1.0, 0.95, 0.86).lerp(Color(0.55, 0.65, 1.0), 1.0 - dia) if de_dia else Color(0.55, 0.65, 1.0)
	_sol.light_angular_distance = 1.5 if alta else 0.0
	_sol.directional_shadow_max_distance = 120.0 + zoom * 1.6
	_env_luz.ambient_light_color = Color(0.16, 0.2, 0.34).lerp(Color(0.62, 0.7, 0.85), dia)
	_env_luz.ambient_light_energy = lerpf(0.55, 0.75, dia)
	_env_luz.ssao_enabled = alta
	_env_luz.ssr_enabled = alta
	var todas := _todas_luzes()
	for i in _omnis.size():
		var o := _omnis[i]
		if i < todas.size():
			var l := todas[i]
			o.visible = true
			o.position = Vector3(l.x, l.y, l.z)
			var tremor := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.009 + i * 3.7) * sin(Time.get_ticks_msec() * 0.0053 + i)
			o.light_energy = l.w * 0.9 * tremor
			o.omni_range = 3.0 + l.w * 2.6
			o.shadow_enabled = alta and i < 2
		else:
			o.visible = false
	var mats_l: Array = [_m_luz]
	for x: Dictionary in _objs.values():
		mats_l.append_array(x["mats_luz"])
	for m: ShaderMaterial in mats_l:
		m.set_shader_parameter("centro", alvo)
		m.set_shader_parameter("nevoa_ini", zoom * 1.6)
		m.set_shader_parameter("nevoa_fim", zoom * 3.2)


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
		var no: Node3D = _objs[k]["no"]
		var raio_tela := maxf(_objs[k]["raio"] / zoom * size.y, 14.0)
		var c := _camera.unproject_position(no.position + Vector3(0, _objs[k]["raio"], 0))
		var d := c.distance_to(p)
		if d < maxf(md, raio_tela) and d < md + raio_tela:
			md = d
			melhor = k
	return melhor


func posicao_na_tela(mundo: Vector3) -> Vector2:
	return _camera.unproject_position(mundo)
