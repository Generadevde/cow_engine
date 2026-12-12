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
## No editor, com um andar por vez: as peças de cubinhos somem acima desta altura (o teto do andar).
var cortar_pecas := INF
var _padroes := {}  ## modelo -> valores iniciais das propriedades (para as formas de construção)  ## altura das letras agora, em pixels (para mostrar na interface)
var giro := 45.0  ## de que lado a câmera olha, em graus
## O quanto a câmera olha de cima, em graus (35,26 = isométrico; 90 = de cima).
var inclinacao := -INCLINACAO
## Câmera com perspectiva (o que está perto fica maior). Sem ela, a câmera é a do isométrico.
var perspectiva := false
const FOV := 45.0
var fov := FOV  ## campo de visão da câmera com perspectiva, em graus
var distancia_cam := 0.0  ## perspectiva: metros da câmera até o alvo (0 = o que o zoom pede)
var primeira_pessoa := false  ## perspectiva: a câmera fica no alvo e olha para a frente
## Prévia (Animação, Efeitos, Materiais): a câmera gira livre em volta, até por baixo (veja mouse_orbita).
var orbita_livre := false
var ocultar_chave: Variant = null  ## quem não é desenhado (na primeira pessoa, o próprio personagem)
## O que fica entre a câmera e o alvo: {"modo": "transparente" | "contorno", "alvo": Vector3, "raio": metros}
## (vazio = nada some). Só a aparência: colisão, chuva e o resto continuam iguais.
var linha_visao := {}
var _animando_visao := {}
var _fade_teto := {}
var quadros := 0.0  ## quantas vezes por segundo a vista se refaz (0 = sempre): as "Visões de câmera" das telas
var pausada := false  ## não se refaz (a última imagem fica): visão de câmera parada ou escondida
var _medindo := false
var luz_visao := ""  ## nas visões de câmera: "" (a luz do jogo), "leve" (luz pela metade, sem efeitos caros) ou "simples"
var _t_quadro := 0.0  ## chave -> quanto o telhado (ou andar de cima) já sumiu (0 a 1)  ## quem está sumindo ou aparecendo aos poucos (redesenha a cada quadro)
var _escala_din := 1.0  ## resolução dinâmica: o passo de luz encolhe quando o quadro demora (1 = inteiro)
var _t_quadros := 0.0
var _n_quadros := 0
var hora := 10.0  ## 0 a 24
## A luz e o ar do lugar (CowBioma.ar_normal): cor da luz, névoa, efeito no ar seguindo a câmera.
var ar := {}
var _ar_efeito := ""
var _liq_hash := 0
var _ondulacoes: Array = []  ## [Vector4(x, z, quando, força)]: anéis na água de quem anda nela
var _ond_ultima := {}  ## chave -> quando fez o último anel
var _fx_ar: CowParticulas = null
var letras := true
var bordas_organicas := true  ## a divisa entre dois chãos ondulada (falso = a escadinha de quadrados)
## "simples": a luz é calculada no próprio passo de dados (leve, como na 0.4).
## "media": luz de verdade com sombras. "alta": também oclusão, reflexos e mais sombras.
var qualidade := "alta"
var escolhido: Variant = null  ## a chave da entidade realçada

var _tela: SubViewport
var _camera: Camera3D
var _m_dado: ShaderMaterial
var _m_letras: ShaderMaterial
## Distorções da tela: [{"tipo" (0 a 4), "onde": Vector3 do mundo, "seguir": entidade ou null, "raio" (m),
## "forca", "dur" (s; 0 = sem fim), "t" (idade)}]. Veja distorcer().
var distorcoes: Array = []
const TIPOS_DISTORCAO := ["onda de choque", "calor", "redemoinho", "lente", "tremor"]
var _objs := {}  ## chave -> {"no": Node3D (raiz), "peca", "mat", "mat_luz", "juntas", ...} (veja _montar_obj)
## O relógio das animações: quem joga põe aqui o tempo do jogo a cada quadro.
var tempo_anim := 0.0
## Muitas coisas iguais e paradas (árvores, pedras) vão em lotes: uma malha desenhada muitas vezes,
## separada por pedaços do mundo (para o que está fora da tela não ser desenhado). Longe, usa versões
## com menos cubinhos (nível de detalhe).
const LOTE_M := 32.0
const PEDACO := 32  ## casas de chão por pedaço
var _estado := {}  ## chave -> {"onde", "raio", "lote"}
var _lotes := {}  ## chave do lote -> {"mm", "a", "b", "membros": {chave: Transform3D}, "sujo", "peca"}
var _lod := 0
signal pecas_mudaram  ## as malhas das peças mudaram (fios dos materiais): quem mostra a lista sincroniza de novo
var _fios_v := 0  ## versão dos fios dos materiais (pelo, cabelo): quando muda, as peças são refeitas
var _raios := {}  ## malha -> raio
var _info_mod := {}  ## modelo -> aparência herdada
var _luz_de := {}  ## chave -> Vector4 (as coisas que brilham)
var _formas := {}  ## chave -> {"forma", "t"} (partes de construção)
## Telhados e andares de cima escondidos porque o jogador entrou: continuam fazendo sombra no passo de
## luz (sem aparecer), assim dentro fica com a luz de dentro e não com o sol de fora.
var _sombras_ocultas := {}  ## chave -> MeshInstance3D
var _posados := {}  ## chaves com pose aplicada (para voltar ao descanso quando a animação acaba)
var _dentro := false
var _t_sombras := 0.0
var _m_lote: ShaderMaterial
var _capim: CowCapimTracos  ## o capim de traços (quando o Chão de grama pede)
var _m_lote_luz: ShaderMaterial
var _pedacos := {}  ## Vector2i -> [MeshInstance3D dados, MeshInstance3D luz, impressão]
var _sim_visto: CowSim = null
var _terreno_visto := -1
var _mundo3d: World3D
var _luz: SubViewport
var luz_de_estudio := false
var _dia := 1.0  ## 1 = dia claro, 0 = noite (o desta hora)
var _claro := 1.0  ## a altura do sol (0 no horizonte, 1 a pino)
var _preench: DirectionalLight3D  ## a luz de preenchimento: do lado oposto ao sol, fraca e azulada (o lado na sombra não some)
var _dens_obj := {}  ## chave -> [densidade, destaque] das coisas que pedem (propriedades letras_densidade, destaque)
var foco_pos: Variant = null  ## onde está quem a câmera segue (no jogo): ganha o "destaque do jogador"
var _pisou := {}  ## quem andou no chão há pouco: chave -> [onde, quando] (o capim amassa em volta)  ## prévias (Materiais): luz de lado e pouco ambiente, para a forma aparecer
var _cam_luz: Camera3D
var _sol: DirectionalLight3D
var _omnis: Array[OmniLight3D] = []
var _env_luz: Environment
var _m_luz: ShaderMaterial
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
	# a tela de dados guarda números (material, tinta, luz): 16 bits e sem conversão de cor, para chegarem exatos
	_tela.use_hdr_2d = true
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
	_montar_luz()
	_m_lote = _m_dado.duplicate() as ShaderMaterial
	_m_lote_luz = _m_luz.duplicate() as ShaderMaterial
	_capim = CowCapimTracos.new(self)
	var quadro := ColorRect.new()
	quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_letras = ShaderMaterial.new()
	_m_letras.shader = LETRAS
	_m_letras.set_shader_parameter("dados", _tela.get_texture())
	_m_letras.set_shader_parameter("cor_luz", _luz.get_texture())
	_m_letras.set_shader_parameter("glifos", glifos())
	_m_letras.set_shader_parameter("tinta_glifo", Catalogo.tinta_glifos())
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
	_m_letras.set_shader_parameter("brilho_mat", Catalogo.campo("brilho", 1.0))
	_m_letras.set_shader_parameter("repr", Catalogo.tabela_representacao())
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
	# a luz também é filtrada pela câmera: fora da camada 2 a câmera da luz não via o sol (só o ambiente)
	_sol.layers = 2
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sol.shadow_bias = 0.04
	_sol.shadow_normal_bias = 1.2
	_luz.add_child(_sol)
	_preench = DirectionalLight3D.new()
	_preench.light_cull_mask = 2
	_preench.layers = 2
	_preench.shadow_enabled = false
	_preench.light_specular = 0.0
	_luz.add_child(_preench)
	for i in 8:
		var o := OmniLight3D.new()
		o.light_cull_mask = 2
		o.layers = 2
		o.light_color = Color(1.0, 0.68, 0.38)
		o.visible = false
		_luz.add_child(o)
		_omnis.append(o)
	_m_luz = ShaderMaterial.new()
	_m_luz.shader = LUZ
	_materiais_em(_m_luz)


## Põe os materiais e as cores do catálogo num material do passo de luz.
func _materiais_em(m: ShaderMaterial) -> void:
	m.set_shader_parameter("paleta", Catalogo.paleta())
	m.set_shader_parameter("rugosidade", Catalogo.campo("rugosidade", 0.85))
	m.set_shader_parameter("metal", Catalogo.campo("metal", 0.0))
	m.set_shader_parameter("emissao", Catalogo.campo("emissao", 0.0))
	m.set_shader_parameter("transparencia", Catalogo.campo("transparencia", 0.0))


## Chamado quando o projeto muda materiais ou cores: tudo passa a usar o catálogo novo.
## Só a tabela do jeito das letras (barato: as regras mudam aos poucos, quadro a quadro).
func atualizar_representacao() -> void:
	_m_letras.set_shader_parameter("repr", Catalogo.tabela_representacao())


func atualizar_materiais() -> void:
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
	_m_letras.set_shader_parameter("brilho_mat", Catalogo.campo("brilho", 1.0))
	_m_letras.set_shader_parameter("repr", Catalogo.tabela_representacao())
	var tr := Catalogo.campo("transparencia", 0.0)
	_m_dado.set_shader_parameter("transparencia", tr)
	_m_lote.set_shader_parameter("transparencia", tr)
	_materiais_em(_m_luz)
	_materiais_em(_m_lote_luz)
	if _capim:
		_capim.atualizar_materiais()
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


## As letras numa pilha de imagens (uma por letra), cada uma com as versões menores já
## calculadas: assim uma letra miúda vira a média dela mesma e não pisca nem serrilha.
static func glifos() -> Texture2DArray:
	return Catalogo.folha_letras()


## O tamanho das letras para um zoom. ppm = pixels por metro na tela.
## As letras ficam presas ao mundo ("densidade" letras por metro) e crescem e diminuem com ele.
## Passando da maior, cada letra vira 4 menores; abaixo da menor, 4 viram 1. Perto desses
## limites as duas grades se misturam (w), para a troca ser suave.
## Devolve a (altura da grade principal), b (da outra), w (quanto da outra) e nivel.
static func niveis(ppm: float, cfg: Dictionary) -> Dictionary:
	var dens := maxf(float(cfg.get("densidade", 3.5)), 0.1)
	var menor := maxf(float(cfg.get("menor", 2.5)), 1.0)
	var maior := maxf(float(cfg.get("maior", 44.0)), menor * 2.5)
	if bool(cfg.get("grade_tela", false)):
		# letras do mesmo tamanho na tela em qualquer zoom (a câmera separada da grade)
		var t := clampf(float(cfg.get("tamanho_tela", 10.0)), 3.0, 40.0)
		return {"a": t, "b": t, "w": 0.0, "nivel": 0}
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
	# perto dos limites as duas grades se misturam (uma faixa larga: a troca não salta)
	# (sem a outra grade passar da menor nem da maior)
	var ini := maxf(maior * 0.78, menor * 2.0)
	var fim := minf(menor * 1.25, maior * 0.5)
	if a > ini:
		b = a * 0.5
		w = smoothstep(ini, maior, a)
	elif a < fim:
		b = a * 2.0
		w = 1.0 - smoothstep(menor, fim, a)
	return {"a": a, "b": b, "w": w, "nivel": n}


## Quanto esta vista gastou no último quadro que desenhou (ms, processador e placa de vídeo, dos dois
## passos). Liga a medida na primeira vez.
func custo_ms() -> float:
	if not _medindo:
		_medindo = true
		for vp: SubViewport in [_tela, _luz]:
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		return 0.0
	var t := 0.0
	for vp2: SubViewport in [_tela, _luz]:
		var rid := vp2.get_viewport_rid()
		t += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return t


## Onde a câmera está no mundo agora.
func posicao_camera() -> Vector3:
	return _camera.global_position if _camera else alvo


## Quantos metros a tela mostra no alvo, para o tamanho das letras: o zoom, ou (perspectiva com distância)
## o que essa distância e o campo de visão mostram; na primeira pessoa, uns 4 metros.
func zoom_grade() -> float:
	if perspectiva and primeira_pessoa:
		return 4.0
	if perspectiva and distancia_cam > 0.01:
		return 2.0 * distancia_cam * tan(deg_to_rad(fov * 0.5))
	return zoom


func limitar(z: float) -> float:
	return clampf(z, float(config.get("perto", 7.0)), maxf(float(config.get("longe", 120.0)), float(config.get("perto", 7.0))))


## Aproxima (fator < 1) ou afasta (fator > 1), suave. "ponto" (da tela) fica parado.
## O mouse das prévias: botão direito gira em volta (para os lados e por cima ou por baixo), botão do
## meio ou Shift + direito arrasta a vista, a roda aproxima onde o mouse está. Devolve se usou o evento.
func mouse_orbita(ev: InputEvent) -> bool:
	if ev is InputEventMouseMotion:
		var mv := ev as InputEventMouseMotion
		var arrastar := (mv.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0 or ((mv.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 and mv.shift_pressed)
		if arrastar and _camera:
			var k := zoom / maxf(size.y, 1.0)
			var b := _camera.global_transform.basis
			alvo += (-b.x * mv.relative.x + b.y * mv.relative.y) * k
			ancora_zoom = null
			return true
		if mv.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			orbita_livre = true
			giro = fposmod(giro - mv.relative.x * 0.4, 360.0)
			inclinacao = clampf(inclinacao + mv.relative.y * 0.35, -80.0, 89.0)
			return true
		return false
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			aproximar(0.88, mb.position)
			return true
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aproximar(1.0 / 0.88, mb.position)
			return true
	return false


func aproximar(fator: float, ponto: Variant = null) -> void:
	zoom_alvo = limitar(zoom_alvo * fator)
	ancora_zoom = ponto


## Vai direto para um zoom, sem andar.
func pular_zoom(z: float) -> void:
	zoom = limitar(z)
	zoom_alvo = zoom
	ancora_zoom = null


## O chão é desenhado em pedaços; só os pedaços que mudaram desde a última vez são refeitos.
func usar_terreno(t: CowTerreno) -> void:
	if t != terreno:
		for p: Array in _pedacos.values():
			(p[0] as Node).queue_free()
			(p[1] as Node).queue_free()
		_pedacos.clear()
	terreno = t
	_padroes.clear()
	var np := ceili(t.n / float(PEDACO))
	# os pedaços são guardados pelo lugar no mundo: quando a janela de um mundo aberto anda, os que
	# continuam dentro não são refeitos
	var base := Vector2i(roundi(t.canto.x / (t.cel * PEDACO)), roundi(t.canto.y / (t.cel * PEDACO)))
	var usados := {}
	for cj in np:
		for ci in np:
			var i0 := ci * PEDACO
			var j0 := cj * PEDACO
			var i1 := mini(i0 + PEDACO, t.n)
			var j1 := mini(j0 + PEDACO, t.n)
			var borda := int(i0 == 0) | int(j0 == 0) << 1 | int(i1 == t.n) << 2 | int(j1 == t.n) << 3
			var h := t.hash_pedaco(i0, j0, i1, j1) ^ (borda << 50) ^ hash(t.ponto_de(i0, j0)) ^ (int(bordas_organicas) << 55)
			var k := base + Vector2i(ci, cj)
			usados[k] = true
			var pd: Array = _pedacos.get(k, [])
			if not pd.is_empty() and pd[2] == h:
				continue
			var m := t.malha_pedaco(i0, j0, i1, j1, true, bordas_organicas)
			if pd.is_empty():
				var a := MeshInstance3D.new()
				a.material_override = _m_dado
				a.layers = 1
				a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_tela.add_child(a)
				var b := MeshInstance3D.new()
				b.material_override = _m_luz
				b.layers = 2
				_tela.add_child(b)
				pd = [a, b, h]
				_pedacos[k] = pd
			(pd[0] as MeshInstance3D).mesh = m
			(pd[1] as MeshInstance3D).mesh = m
			pd[2] = h
	for k2: Vector2i in _pedacos.keys():
		if not usados.has(k2):
			var p: Array = _pedacos[k2]
			(p[0] as Node).queue_free()
			(p[1] as Node).queue_free()
			_pedacos.erase(k2)


## Põe no mundo o que existe: CowEntidade (jogando) ou {"chave", "modelo", "props"} (editando).
## O que não está na lista sai. Uma coisa que não mudou desde a última vez quase não custa.
func sincronizar(lista: Array) -> void:
	var vistos := {}
	_dentro = _dentro_de_construcao(lista)
	for x in lista:
		var chave: Variant = x.id if x is CowEntidade else x["chave"]
		vistos[chave] = true
		_aplicar(x)
	for k in _estado.keys():
		if not vistos.has(k):
			_tirar(k)
	_fechar_sincronia()


## No jogo: só o que o sim diz que mudou desde o último quadro, e o que está animando. Com muitas
## coisas paradas (uma floresta), quase nada é refeito a cada quadro.
func sincronizar_sim(sim: CowSim) -> void:
	if sim != _sim_visto or sim.terreno_versao != _terreno_visto:
		_sim_visto = sim
		_terreno_visto = sim.terreno_versao
		sim.mudados = {}
		sincronizar(sim.entidades.values())
		return
	var fazer: Dictionary = sim.mudados
	sim.mudados = {}
	# quem o jogador é entrou ou saiu de uma construção: telhados e andares de cima mudam
	var d := _dentro_formas()
	if d != _dentro:
		_dentro = d
		for k: Variant in _formas:
			fazer[k] = true
	elif _dentro:
		for k: Variant in _formas:
			fazer[k] = true
	# quem está sumindo ou aparecendo aos poucos, e o telhado que está sumindo
	for k_v: Variant in _animando_visao.keys():
		fazer[k_v] = true
	for id: Variant in fazer:
		var e: CowEntidade = sim.entidades.get(id)
		if e == null or not e.viva:
			_tirar(id)
		else:
			_aplicar(e)
	for id: Variant in sim._animados:
		if not fazer.has(id):
			var e2: CowEntidade = sim._animados[id]
			if e2.viva:
				_aplicar(e2)
	# o que estava animando e parou: uma última vez, para voltar à pose de descanso
	for id: Variant in _posados.keys():
		if not sim._animados.has(id) and not fazer.has(id):
			var e3: CowEntidade = sim.entidades.get(id)
			if e3:
				_aplicar(e3)
			_posados.erase(id)
	_fechar_sincronia()


func _aparencia_modelo(modelo: String) -> String:
	if not _info_mod.has(modelo):
		_info_mod[modelo] = str(_herdado(modelo, "aparencia"))
	return _info_mod[modelo]


## Desenha (ou atualiza) uma coisa.
func _aplicar(x: Variant) -> void:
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
	var pos_v: Variant = props.get("posicao")
	if not (pos_v is Vector3):
		_tirar(chave)
		return
	var pos: Vector3 = pos_v
	var malha_direta: ArrayMesh = x.get("malha") if x is Dictionary and x.get("malha") is ArrayMesh else null
	var peca: String = str(props.get("aparencia", ""))
	if malha_direta:
		peca = "malha:%d" % malha_direta.get_instance_id()
	elif peca == "":
		peca = _aparencia_modelo(modelo)
	var giro_extra := 0.0
	var oculto := false
	var transp_teto := 0.0
	var malha_sombra: ArrayMesh = null
	if CowConstrucao.e_forma(peca):
		var forma := peca
		var todas := _com_padroes(modelo, props)
		_formas[chave] = {"forma": forma, "t": todas}
		if pos.y > cortar_acima:
			oculto = true
		else:
			# o telhado e os andares de cima somem aos poucos quando o jogador entra (e voltam ao sair)
			var quer := false
			if _dentro and esconder_por is Vector3:
				var ep: Vector3 = esconder_por
				var longe := Vector2(ep.x, ep.z).distance_to(Vector2(pos.x, pos.z)) > 16.0
				quer = not longe and (forma == "@telhado" or pos.y > ep.y + 1.2)
			var fv := float(_fade_teto.get(chave, 0.0))
			var passo := get_process_delta_time() / maxf(float(config.get("teto_segundos", 0.35)), 0.001)
			fv = move_toward(fv, 1.0 if quer else 0.0, passo)
			if fv > 0.0:
				_fade_teto[chave] = fv
			else:
				_fade_teto.erase(chave)
			if fv >= 0.995:
				oculto = true
				malha_sombra = CowConstrucao.malha(forma, todas)[0]
			elif fv > 0.001:
				transp_teto = fv
			if fv > 0.0 and fv < 1.0:
				_animando_visao[chave] = x
		if forma == "@porta" and bool(todas.get("aberta", false)):
			giro_extra = 90.0
		if not oculto:
			malha_direta = CowConstrucao.malha(forma, todas)[0]
			peca = "malha:%d" % malha_direta.get_instance_id()
	elif _formas.has(chave):
		_formas.erase(chave)
	var y := terreno.altura_em(pos.x, pos.z) if terreno else 0.0
	var onde := Vector3(pos.x, y + pos.y, pos.z)
	var onde_antes: Variant = (_estado.get(chave, {}) as Dictionary).get("onde")
	if onde_antes is Vector3 and (onde_antes as Vector3).distance_to(onde) > 0.02 and pos.y < 0.6:
		_ondular(chave, onde)
	var dl_v: Variant = props.get("letras_densidade") if props.has("letras_densidade") else _prop(modelo, props, "letras_densidade")
	var de_v: Variant = props.get("destaque") if props.has("destaque") else _prop(modelo, props, "destaque")
	var cl_v: Variant = props.get("classe_visual") if props.has("classe_visual") else _prop(modelo, props, "classe_visual")
	var cl: Array = CowEstilos.CLASSES.get(CowEstilos.classe_de(cl_v), [1.0, 1.0])
	var dl := float(dl_v) if (dl_v is float or dl_v is int) else float(cl[0])
	var de := float(de_v) if (de_v is float or de_v is int) else float(cl[1])
	if not is_equal_approx(dl, 1.0) or not is_equal_approx(de, 1.0):
		_dens_obj[chave] = [clampf(dl, 0.25, 4.0), clampf(de, 0.3, 2.0)]
	elif _dens_obj.has(chave):
		_dens_obj.erase(chave)
	var luz_v: Variant = props.get("luz") if props.has("luz") else _prop(modelo, props, "luz")
	var luz := float(luz_v) if luz_v is float else 0.0
	if luz > 0.0:
		_luz_de[chave] = Vector4(onde.x, onde.y + 0.8, onde.z, luz)
	elif _luz_de.has(chave):
		_luz_de.erase(chave)
	var ef_v: Variant = props.get("efeito") if props.has("efeito") else _prop(modelo, props, "efeito")
	if ef_v is String and ef_v != "" or _fx_presos.has(chave):
		_efeito_preso(chave, ef_v if ef_v is String else "", onde)
	# visibilidade da coisa (caixinha "Mostrar ou esconder"): escondida, transparente ou só o contorno,
	# na hora ou aos poucos. Só a aparência: colisão e o resto continuam
	var visao: Variant = props.get("visao")
	var transp := maxf(CowCamera.transparencia(visao, tempo_anim) if visao is Dictionary else 0.0, transp_teto)
	var contorno := visao is Dictionary and str((visao as Dictionary).get("modo", "")) == "contorno"
	if visao is Dictionary and float((visao as Dictionary).get("dur", 0.0)) > 0.0 and tempo_anim - float((visao as Dictionary).get("t0", 0.0)) < float((visao as Dictionary).get("dur", 0.0)) + 0.1:
		_animando_visao[chave] = x
	elif _animando_visao.has(chave) and not (transp_teto > 0.0 and transp_teto < 1.0):
		_animando_visao.erase(chave)
	if transp >= 0.995 or (ocultar_chave != null and chave == ocultar_chave):
		oculto = true
	if peca == "" or oculto:
		_tirar_desenho(chave)
		_estado[chave] = {"onde": onde, "raio": 0.0, "lote": ""}
		if malha_sombra:
			var esc0 := float(props.get("tamanho", 1.0)) if props.get("tamanho") is float else 1.0
			var g0 := deg_to_rad((float(props.get("giro", 0.0)) if props.get("giro") is float else 0.0) + giro_extra)
			_por_sombra(chave, malha_sombra, Transform3D(Basis(Vector3.UP, g0).scaled(Vector3.ONE * esc0), onde))
		return
	_tirar_sombra(chave)
	var esc := float(props.get("tamanho", 1.0)) if props.get("tamanho") is float else 1.0
	var g := deg_to_rad((float(props.get("giro", 0.0)) if props.get("giro") is float else 0.0) + giro_extra)
	var troca: Variant = props.get("troca_material")
	var troca_t: Variant = props.get("troca_tinta")
	var com_troca := (troca is Dictionary and not (troca as Dictionary).is_empty()) or (troca_t is Dictionary and not (troca_t as Dictionary).is_empty())
	var animado := false
	if x is CowEntidade:
		animado = not (x as CowEntidade).anim.is_empty()
	else:
		animado = x.has("anim") or x.has("pose") or x.has("pintar_partes") or x.has("realce_parte")
	var esq := malha_direta == null and projeto != null and projeto.esqueletos.has(peca)
	# esqueleto só com a raiz (só pontos de conexão ou encaixes) e nada preso: vai no lote, como peça parada
	var so_raiz := esq and ((projeto.esqueletos[peca] as Dictionary).get("partes", []) as Array).size() <= 1 and not props.has("equipar")
	# o que dá para subir e entrar (ponte, caverna) fica fora dos lotes: ela é cortada quando o jogador entra
	var volume := malha_direta == null and CowVolume.e_volume(peca, _com_padroes(modelo, props))
	var com_visao := transp > 0.001 or contorno
	if (not esq or so_raiz) and not animado and not com_troca and chave != escolhido and not volume and not com_visao:
		_tirar_obj(chave)
		var tr := Transform3D(_base_giro(props, g).scaled(Vector3.ONE * esc), onde)
		var lk := _por_no_lote(chave, peca, malha_direta, tr)
		_estado[chave] = {"onde": onde, "raio": _raio_de(peca, malha_direta) * esc, "lote": lk}
		return
	_tirar_do_lote(chave)
	# peça com esqueleto: uma junta para cada parte, que a animação mexe
	var chave_peca := "%s#%d" % [peca, _fios_v]
	if esq:
		chave_peca = "esq:%s:%d#%d" % [peca, int(projeto.versao_esqueleto.get(peca, 0)), _fios_v]
	var o: Dictionary = _objs.get(chave, {})
	if o.is_empty() or o["peca"] != chave_peca:
		if not o.is_empty():
			o["no"].queue_free()
		o = _montar_obj(peca, chave_peca, malha_direta)
		if o.is_empty():
			_objs.erase(chave)
			_estado[chave] = {"onde": onde, "raio": 0.0, "lote": ""}
			return
		_objs[chave] = o
	o["volume"] = volume
	var raiz: Node3D = o["no"]
	if raiz.position != onde:
		raiz.position = onde
	var tb: Variant = props.get("tombo")
	if tb is Vector3 and (tb as Vector3).length() > 0.01:
		raiz.basis = _base_giro(props, g)
	elif raiz.rotation.y != g or raiz.rotation.x != 0.0 or raiz.rotation.z != 0.0:
		raiz.rotation = Vector3(0, g, 0)
	if raiz.scale.x != esc:
		raiz.scale = Vector3.ONE * esc
	var realce := 0.35 if chave == escolhido else 0.0
	if o["realce"] != realce:
		o["realce"] = realce
		o["mat"].set_shader_parameter("realce", realce)
		o["mat_luz"].set_shader_parameter("realce", realce * 0.7)
		for k: String in o["partes_mat"]:
			o["partes_feitas"][k] = "?"
	# transparência e contorno desta coisa (no passo de dados e no de luz; a sombra fica)
	var vis_chave := "%.3f:%s" % [transp, contorno]
	if o.get("vis", "0.000:false") != vis_chave:
		o["vis"] = vis_chave
		for mv: ShaderMaterial in o["mats"] + o["mats_luz"]:
			mv.set_shader_parameter("transp_obj", transp)
			mv.set_shader_parameter("contorno_obj", contorno)
	# materiais trocados nesta entidade (caixinha "Trocar material")
	var chave_troca := (str(troca) + "|" + str(troca_t)) if com_troca else ""
	if o.get("troca", "") != chave_troca:
		o["troca"] = chave_troca
		o["troca_arr"] = _troca_de(troca)
		o["troca_t_arr"] = _troca_de(troca_t, 1)
		o["mat"].set_shader_parameter("troca", o["troca_arr"])
		o["mat_luz"].set_shader_parameter("troca", o["troca_arr"])
		o["mat"].set_shader_parameter("troca_tinta", o["troca_t_arr"])
		o["mat_luz"].set_shader_parameter("troca_tinta", o["troca_t_arr"])
		for k: String in o["partes_mat"]:
			o["partes_feitas"][k] = "?"
	if not o["juntas"].is_empty():
		_equipar(o, props.get("equipar"))
		var pose := {}
		if x is CowEntidade:
			if not x.anim.is_empty():
				CowAnimacao.contexto = {"sim": _sim_visto, "e": x}
				pose = CowAnimacao.pose(projeto.animacoes, x.anim, tempo_anim)
				CowAnimacao.contexto = {}
		elif x.get("anim") is Dictionary:
			pose = CowAnimacao.pose(projeto.animacoes, x["anim"], tempo_anim)
		elif x.get("pose") is Dictionary:
			pose = x["pose"]
		_posar(o, pose, x.get("pintar_partes", {}) if x is Dictionary else {}, str(x.get("realce_parte", "")) if x is Dictionary else "")
		if pose.is_empty():
			_posados.erase(chave)
		else:
			_posados[chave] = true
	_estado[chave] = {"onde": onde, "raio": o["raio"] * esc, "lote": ""}


## Tira uma coisa do mundo (e o que ela tinha preso: luz, efeito).
## Luz de dentro separada da de fora: as pegadas dos tetos escondidos (o jogador entrou) vão para os
## shaders, que tiram o sol e parte do céu de baixo deles. As luzes das coisas continuam.
func _dentro_shaders(mats_dado: Array) -> void:
	var a: PackedVector4Array = []
	var b: PackedVector4Array = []
	for mi: MeshInstance3D in _sombras_ocultas.values():
		if a.size() >= 8 or not mi.has_meta("pegada"):
			continue
		var pg: Array = mi.get_meta("pegada")
		a.append(pg[0])
		b.append(pg[1])
	var n := a.size()
	var aa := _completar(a, 8)
	var bb := _completar(b, 8)
	var todos: Array = mats_dado.duplicate()
	todos.append_array([_m_luz, _m_lote_luz])
	var cortados := {}  ## materiais das coisas com forma sólida (o corte vale para elas)
	for x: Dictionary in _objs.values():
		todos.append_array(x["mats_luz"])
		if x.get("volume", false):
			for mc: ShaderMaterial in x["mats"] + x["mats_luz"]:
				cortados[mc] = true
	var c := corte_agora()
	var c_chao := c if c.z < 1000.0 else Vector4.ZERO  # no editor o chão não é cortado; no jogo, sim
	var vmodo := 0
	var vpor := Vector4.ZERO
	if not linha_visao.is_empty() and linha_visao.get("alvo") is Vector3:
		vmodo = {"contorno": 2, "esconder": 3}.get(str(linha_visao.get("modo", "")), 1)
		var va: Vector3 = linha_visao["alvo"]
		vpor = Vector4(va.x, va.y, va.z, float(linha_visao.get("raio", 1.2)))
	var vcam := _camera.global_position if _camera else Vector3.ZERO
	for m: ShaderMaterial in todos:
		m.set_shader_parameter("dentro_a", aa)
		m.set_shader_parameter("dentro_b", bb)
		m.set_shader_parameter("n_dentro", n)
		m.set_shader_parameter("ver_modo", vmodo)
		m.set_shader_parameter("ver_por", vpor)
		m.set_shader_parameter("ver_cam", vcam)
		m.set_shader_parameter("corte", c if cortados.has(m) else (c_chao if (m == _m_dado or m == _m_luz) else Vector4.ZERO))


## Ver por dentro: quem o jogador controla está debaixo de um teto de peça (caverna, túnel, debaixo da
## ponte ou do andar de cima de cubinhos)? Então o que está acima da cabeça dele some num círculo em volta.
## No editor, "cortar acima" (ver um andar por vez) corta as peças também.
func corte_agora() -> Vector4:
	if esconder_por is Vector3 and _sim_visto and not _sim_visto._volumes.is_empty():
		var ep: Vector3 = esconder_por
		var t := _sim_visto.teto(ep.x, ep.z, ep.y)
		if t < INF:
			var ch := terreno.altura_em(ep.x, ep.z) if terreno else 0.0
			# corta na altura da cintura: a câmera vê por cima das paredes até ele
			return Vector4(ep.x, ep.z, 7.0, ch + ep.y + clampf(t - ep.y - 0.1, 0.8, 1.6))
	if cortar_pecas < INF:
		var ch2 := terreno.altura_em(alvo.x, alvo.z) if terreno else 0.0
		return Vector4(alvo.x, alvo.z, 1000.5, ch2 + cortar_pecas)
	return Vector4.ZERO


## Uma parte escondida que só faz sombra (no passo de luz, sem aparecer).
func _por_sombra(chave: Variant, malha: ArrayMesh, tr: Transform3D) -> void:
	var mi: MeshInstance3D = _sombras_ocultas.get(chave)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.layers = 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY  # material comum: só a sombra conta
		_tela.add_child(mi)
		_sombras_ocultas[chave] = mi
	mi.mesh = malha
	mi.global_transform = tr
	# a pegada (no chão) do teto, para os shaders deixarem o sol de fora
	var cx := malha.get_aabb()
	var c := tr * cx.get_center()
	var g := tr.basis.get_euler().y
	var esc := tr.basis.get_scale().x
	mi.set_meta("pegada", [Vector4(c.x, c.z, cx.size.x * 0.5 * esc, cx.size.z * 0.5 * esc), Vector4(cos(g), -sin(g), (tr * cx.end).y, 0.0)])


func _tirar_sombra(chave: Variant) -> void:
	var mi: MeshInstance3D = _sombras_ocultas.get(chave)
	if mi:
		mi.queue_free()
		_sombras_ocultas.erase(chave)


func _tirar(chave: Variant) -> void:
	_tirar_sombra(chave)
	_tirar_desenho(chave)
	_estado.erase(chave)
	_luz_de.erase(chave)
	_formas.erase(chave)
	_posados.erase(chave)
	if _fx_presos.has(chave):
		_fx_presos[chave].queue_free()
		_fx_presos.erase(chave)


func _tirar_desenho(chave: Variant) -> void:
	_tirar_obj(chave)
	_tirar_do_lote(chave)


func _tirar_obj(chave: Variant) -> void:
	if _objs.has(chave):
		_objs[chave]["no"].queue_free()
		_objs.erase(chave)


func _tirar_do_lote(chave: Variant) -> void:
	var lk := str(_estado.get(chave, {}).get("lote", ""))
	if lk == "" or not _lotes.has(lk):
		return
	var l: Dictionary = _lotes[lk]
	if (l["membros"] as Dictionary).erase(chave):
		l["sujo"] = true
	_estado[chave]["lote"] = ""


## Põe a coisa no lote da peça dela, no pedaço do mundo onde ela está. Devolve a chave do lote.
func _por_no_lote(chave: Variant, peca: String, malha_direta: ArrayMesh, tr: Transform3D) -> String:
	var lk := "%s|%d|%d|%d" % [peca, floori(tr.origin.x / LOTE_M), floori(tr.origin.z / LOTE_M), _fios_v]
	var antigo := str(_estado.get(chave, {}).get("lote", ""))
	if antigo != "" and antigo != lk:
		_tirar_do_lote(chave)
	var l: Dictionary = _lotes.get(lk, {})
	if l.is_empty():
		l = _novo_lote(peca, malha_direta)
		if l.is_empty():
			return ""
		_lotes[lk] = l
	var membros: Dictionary = l["membros"]
	var atual: Variant = membros.get(chave)
	if atual == null or atual != tr:
		membros[chave] = tr
		l["sujo"] = true
	return lk


func _novo_lote(peca: String, malha_direta: ArrayMesh) -> Dictionary:
	var malha: Mesh = malha_direta if malha_direta else _malha_lod(peca, _lod)
	if malha == null:
		return {}
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.material_override = _m_lote
	a.layers = 1
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tela.add_child(a)
	var b := MultiMeshInstance3D.new()
	b.multimesh = mm
	b.material_override = _m_lote_luz
	b.layers = 2
	_tela.add_child(b)
	return {"mm": mm, "a": a, "b": b, "membros": {}, "sujo": true, "peca": peca if malha_direta == null else ""}


func _malha_lod(peca: String, nivel: int) -> Mesh:
	var mm := CowMalhas.da_peca_lod(projeto, peca, nivel) if projeto else []
	return mm[0] if not mm.is_empty() else null


func _raio_de(peca: String, malha_direta: ArrayMesh) -> float:
	if malha_direta:
		var c := malha_direta.get_aabb()
		return maxf(c.size.x, c.size.z) * 0.45
	if not _raios.has(peca):
		var mm := CowMalhas.da_peca(projeto, peca) if projeto else []
		_raios[peca] = maxf((mm[1] as AABB).size.x, (mm[1] as AABB).size.z) * 0.45 if not mm.is_empty() else 0.5
	return _raios[peca]


## Depois de mexer: refaz os lotes que mudaram, escolhe as luzes e as sombras mais perto.
func _fechar_sincronia() -> void:
	for lk: String in _lotes.keys():
		var l: Dictionary = _lotes[lk]
		if not l["sujo"]:
			continue
		l["sujo"] = false
		var membros: Dictionary = l["membros"]
		var n := membros.size()
		var mm: MultiMesh = l["mm"]
		if n == 0:
			(l["a"] as Node).queue_free()
			(l["b"] as Node).queue_free()
			_lotes.erase(lk)
			continue
		var buf := PackedFloat32Array()
		buf.resize(n * 12)
		var i := 0
		for t: Transform3D in membros.values():
			var bs := t.basis
			buf[i] = bs.x.x
			buf[i + 1] = bs.y.x
			buf[i + 2] = bs.z.x
			buf[i + 3] = t.origin.x
			buf[i + 4] = bs.x.y
			buf[i + 5] = bs.y.y
			buf[i + 6] = bs.z.y
			buf[i + 7] = t.origin.y
			buf[i + 8] = bs.x.z
			buf[i + 9] = bs.y.z
			buf[i + 10] = bs.z.z
			buf[i + 11] = t.origin.z
			i += 12
		if mm.instance_count != n:
			mm.instance_count = n
		mm.buffer = buf
	# as 8 luzes mais perto do que a câmera olha
	_luzes = PackedVector4Array()
	if _luz_de.size() <= 8:
		for v: Vector4 in _luz_de.values():
			_luzes.append(v)
	else:
		var todas: Array = _luz_de.values()
		todas.sort_custom(func(a: Vector4, b: Vector4) -> bool: return Vector2(a.x - alvo.x, a.z - alvo.z).length_squared() < Vector2(b.x - alvo.x, b.z - alvo.z).length_squared())
		for k in 8:
			_luzes.append(todas[k])
	_sombras_perto(false)


## As sombras redondas (para a luz simples): as coisas mais perto do meio da tela, no máximo 64.
func _sombras_perto(forcar: bool) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if not forcar and agora < _t_sombras:
		return
	_t_sombras = agora + 0.15
	_sombras = PackedVector4Array()
	var alcance := zoom * 1.4
	for est: Dictionary in _estado.values():
		var r: float = est["raio"]
		if r <= 0.0:
			continue
		var o: Vector3 = est["onde"]
		if absf(o.x - alvo.x) > alcance or absf(o.z - alvo.z) > alcance:
			continue
		_sombras.append(Vector4(o.x, o.z, r, 0.5))
		if _sombras.size() >= 64:
			break


## Quem o jogador é está dentro de uma construção (em cima de um piso)? Pelo que já está desenhado.
func _dentro_formas() -> bool:
	if not (esconder_por is Vector3):
		return false
	var ep: Vector3 = esconder_por
	for f: Dictionary in _formas.values():
		if f["forma"] != "@piso":
			continue
		if _sobre_piso(f["t"], ep):
			return true
	return false


func _sobre_piso(t: Dictionary, ep: Vector3) -> bool:
	var p: Vector3 = t["posicao"]
	if p.y > ep.y + 0.6:
		return false
	var g := deg_to_rad(float(t.get("giro", 0.0)))
	var rel := Vector2(ep.x - p.x, ep.z - p.z)
	var u := Vector2(cos(g), -sin(g))
	return absf(rel.dot(u)) <= float(t.get("largura", 4.0)) * 0.5 and absf(rel.dot(Vector2(-u.y, u.x))) <= float(t.get("fundo", 4.0)) * 0.5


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
		o["encaixes"] = partes.get("encaixes", [])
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


func _troca_de(troca: Variant, mais := 0) -> PackedInt32Array:
	var arr := PackedInt32Array()
	arr.resize(64)
	if troca is Dictionary:
		for k: Variant in troca:
			var de := int(str(k))
			if de >= (1 - mais) and de < 64:
				arr[de] = int(troca[k]) + mais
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
			arr.resize(64)
			arr.fill(mat_p)
		for m: ShaderMaterial in par:
			m.set_shader_parameter("troca", arr)
			m.set_shader_parameter("tinta_troca", cor)
			if o.has("troca_t_arr"):
				m.set_shader_parameter("troca_tinta", o["troca_t_arr"])
		par[0].set_shader_parameter("realce", maxf(rl, o["realce"]))
		par[1].set_shader_parameter("realce", maxf(rl, o["realce"]) * 0.7)


## Prende peças nos encaixes do esqueleto (propriedade "equipar": encaixe -> peça). Só refaz quando muda.
func _equipar(o: Dictionary, equip: Variant) -> void:
	var chave := str(equip) if equip is Dictionary and not (equip as Dictionary).is_empty() else ""
	if str(o.get("equip", "")) == chave:
		return
	o["equip"] = chave
	for n: Node in o.get("equip_nos", []):
		n.queue_free()
	o["equip_nos"] = []
	if chave == "":
		return
	for enc: Dictionary in o.get("encaixes", []):
		var peca: Variant = (equip as Dictionary).get(enc["nome"])
		if not (peca is String) or peca == "":
			continue
		var mm := CowMalhas.da_peca(projeto, peca)
		var j: Node3D = o["juntas"].get(enc["chave_parte"])
		if mm.is_empty() or j == null:
			continue
		var no := Node3D.new()
		no.position = enc["pos"]
		var g: Vector3 = enc["giro"]
		no.rotation = Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z))
		j.add_child(no)
		_malhas_em(no, mm[0], o, "")
		(o["equip_nos"] as Array).append(no)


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
	_info_mod.clear()
	_raios.clear()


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
			peca = _aparencia_modelo(modelo)
		if peca != "@piso" or not (props.get("posicao") is Vector3):
			continue
		if _sobre_piso(_com_padroes(modelo, props), ep):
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
	fx.chao = chao_particula
	fx.montar(ef, dur)
	# o efeito pode distorcer a tela em volta dele (calor do fogo, portal, onda da explosão)
	var dz: Variant = ef.get("distorcao")
	if dz is Dictionary and str(dz.get("tipo", "")) != "" and distorcoes.size() < 8:
		var dd := fx.duracao if fx.duracao > 0.0 else 0.0
		distorcoes.append({"tipo": maxi(TIPOS_DISTORCAO.find(str(dz["tipo"])), 0), "onde": Vector3.ZERO, "seguir": fx, "raio": float(dz.get("raio", 2.0)),
			"forca": float(dz.get("forca", 1.0)), "dur": dd, "t": 0.0, "altura": float(ef.get("luz_altura", 0.6))})
	for c in fx.get_children():
		if c is GeometryInstance3D:
			c.layers = 1
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tela.add_child(fx)
	return fx


## O giro da coisa (em pé) e o "tombo" (deitada, rolando: graus em x, y, z no mundo).
func _base_giro(props: Dictionary, g: float) -> Basis:
	var tb: Variant = props.get("tombo")
	if tb is Vector3 and (tb as Vector3).length() > 0.01:
		return Basis(Quaternion.from_euler((tb as Vector3) * PI / 180.0)) * Basis(Vector3.UP, g)
	return Basis(Vector3.UP, g)


## O chão para as letras dos efeitos que batem: o terreno, ou o alto de uma peça com forma sólida
## (ponte, telhado de cubinhos, piso) que está embaixo de quem cai.
func chao_particula(x: float, z: float, y: float) -> float:
	var g := terreno.altura_em(x, z) if terreno else 0.0
	if _sim_visto and not _sim_visto._volumes.is_empty():
		for f: PackedFloat32Array in _sim_visto.faixas_em(x, z):
			for j in range(1, f.size(), 2):
				if f[j] <= y and f[j] > g:
					g = f[j]
	return g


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


## Distorce a tela em volta de um ponto do mundo (ou de uma entidade): onda de choque, calor, redemoinho,
## lente, tremor. "dur" 0 = até parar_distorcao.
func distorcer(tipo: Variant, onde: Vector3, raio := 3.0, forca := 1.0, dur := 0.6, seguir: Variant = null) -> void:
	var t := int(tipo) if (tipo is int or tipo is float) else maxi(TIPOS_DISTORCAO.find(str(tipo)), 0)
	if distorcoes.size() >= 8:
		distorcoes.pop_front()
	distorcoes.append({"tipo": t, "onde": onde, "seguir": seguir, "raio": raio, "forca": forca, "dur": dur, "t": 0.0})


## Tira as distorções sem fim (de uma entidade, ou todas).
func parar_distorcao(seguir: Variant = null) -> void:
	distorcoes = distorcoes.filter(func(d: Dictionary) -> bool: return not (float(d["dur"]) <= 0.0 and (seguir == null or d["seguir"] == seguir)))


func _passo_distorcoes(delta: float) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var vivas: Array = []
	for d: Dictionary in distorcoes:
		d["t"] = float(d["t"]) + delta
		if float(d["dur"]) > 0.0 and float(d["t"]) >= float(d["dur"]):
			continue
		var seg: Variant = d["seguir"]
		if seg is CowEntidade:
			if not (seg as CowEntidade).viva:
				continue
			var sp: Vector3 = (seg as CowEntidade).props.get("posicao", Vector3.ZERO)
			d["onde"] = Vector3(sp.x, (terreno.altura_em(sp.x, sp.z) if terreno else 0.0) + sp.y + 0.8, sp.z)
		elif seg != null:
			if not is_instance_valid(seg) or (seg as Node).is_queued_for_deletion():
				continue
			d["onde"] = (seg as Node3D).position + Vector3(0, float(d.get("altura", 0.6)), 0)
		vivas.append(d)
		var na_tela := posicao_na_tela(d["onde"]) / Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
		var px_m := size.y / maxf(zoom, 0.01)
		a.append(Vector4(na_tela.x, na_tela.y, float(d["raio"]) * px_m, float(d["forca"])))
		b.append(Vector4(float(d["tipo"]), float(d["t"]), float(d["dur"]), 0.0))
	distorcoes = vivas
	_m_letras.set_shader_parameter("dist_a", _completar(a, 8))
	_m_letras.set_shader_parameter("dist_b", _completar(b, 8))
	_m_letras.set_shader_parameter("n_dist", a.size())


var _versao_folha := 0


func _process(delta: float) -> void:
	if _versao_folha != Catalogo.versao_folha:
		_versao_folha = Catalogo.versao_folha
		_m_letras.set_shader_parameter("glifos", glifos())
		_m_letras.set_shader_parameter("tinta_glifo", Catalogo.tinta_glifos())
	if _camera == null:
		return
	# escondida (outro espaço aberto): não desenha nada, para não gastar a placa de vídeo
	if not is_visible_in_tree():
		_tela.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_luz.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if pausada:
		_tela.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_luz.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if quadros > 0.0:
		_t_quadro += delta
		if _t_quadro < 1.0 / quadros:
			_tela.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_luz.render_target_update_mode = SubViewport.UPDATE_DISABLED
			return
		_t_quadro = 0.0
	_tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_passo_distorcoes(minf(delta, 0.1))
	_passo_efeitos(delta)
	_usar_liquidos()
	_usar_ondulacoes()
	_usar_pisadas()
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
			alvo += (lado * d.x - frente * d.y / sin(deg_to_rad(clampf(inclinacao, 10.0, 89.9)))) * (zoom - z2) / size.y
		zoom = z2
	else:
		zoom = zoom_alvo
		ancora_zoom = null
	# nível de detalhe: de longe as peças dos lotes usam menos cubinhos (as letras ficam miúdas de qualquer jeito)
	var nivel := 0 if zoom < 45.0 else (1 if zoom < 100.0 else 2)
	var vf := CowMalhas.versao_fios()
	if vf != _fios_v:
		# os fios de algum material mudaram: as peças são refeitas (no jogo, tudo de novo no próximo quadro)
		_fios_v = vf
		_sim_visto = null
		pecas_mudaram.emit()
	if nivel != _lod:
		_lod = nivel
		for l: Dictionary in _lotes.values():
			if str(l["peca"]) != "":
				var m := _malha_lod(str(l["peca"]), _lod)
				if m:
					(l["mm"] as MultiMesh).mesh = m
	var inc := deg_to_rad(clampf(inclinacao, -85.0, 85.0) if (perspectiva and primeira_pessoa) else (clampf(inclinacao, -80.0, 89.9) if orbita_livre else clampf(inclinacao, 1.0, 89.9)))
	var dir := Vector3(sin(g) * cos(inc), sin(inc), cos(g) * cos(inc))
	_camera.size = zoom
	if perspectiva:
		# a distância em que a altura da tela mostra "zoom" metros no ponto olhado
		var dist := distancia_cam if distancia_cam > 0.01 else zoom * 0.5 / tan(deg_to_rad(fov * 0.5))
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = fov
		_camera.far = dist + 400.0
		_camera.near = 0.05 if (primeira_pessoa or dist < 3.0) else 0.1
		if primeira_pessoa:
			_camera.look_at_from_position(alvo, alvo - dir)
		else:
			_camera.look_at_from_position(alvo + dir * dist, alvo)
	else:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.near = 0.1
		_camera.far = 400.0
		_camera.look_at_from_position(alvo + dir * 120.0, alvo)
	# a luz do céu muda com a hora
	var sol_ang := (hora - 6.0) / 12.0 * PI  # 0 de manhã, PI no fim da tarde
	var de_dia := hora >= 6.0 and hora <= 18.0
	var claro := clampf(sin(sol_ang), 0.0, 1.0) if de_dia else 0.0
	var dia := smoothstep(0.0, 0.35, claro)
	_dia = dia
	_claro = claro
	var dir_sol := Vector3(-cos(sol_ang), maxf(sin(sol_ang), 0.25), 0.45).normalized() if de_dia else Vector3(-0.4, 0.7, 0.55).normalized()
	if luz_de_estudio and _camera:
		# prévia: a luz vem sempre da esquerda e um pouco da frente da câmera (a altura segue a hora),
		# para um lado ficar claro e o outro na sombra, girando a câmera ou não
		var b := _camera.global_transform.basis
		var lado := (-b.x * 0.85 + b.z * 0.4)
		lado.y = 0.0
		var alt := clampf(dir_sol.y, 0.35, 0.8)
		dir_sol = (lado.normalized() * sqrt(1.0 - alt * alt) + Vector3.UP * alt).normalized()
	var altura_no_g := qualidade != "simples" and letras
	var mats: Array = [_m_dado, _m_lote]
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
		m.set_shader_parameter("nevoa_ini", zoom * 1.6 * (1.0 - 0.55 * float(ar.get("nevoa", 0.0))))
		m.set_shader_parameter("nevoa_fim", zoom * 3.2 * (1.0 - 0.5 * float(ar.get("nevoa", 0.0))))
	_dentro_shaders(mats)
	_capim.usar_luz(dir_sol, lerpf(0.32, 0.78, dia), lerpf(0.10, 0.30, dia), _completar(_todas_luzes(), 8), _todas_luzes().size(), alvo,
		zoom * 1.6 * (1.0 - 0.55 * float(ar.get("nevoa", 0.0))), zoom * 3.2 * (1.0 - 0.5 * float(ar.get("nevoa", 0.0))), altura_no_g)
	_capim.atualizar(delta, terreno, alvo, zoom, size.y / maxf(zoom_grade(), 0.01))
	_m_letras.set_shader_parameter("dia", dia)
	_usar_ar(dia)
	_luz_de_verdade(dir_sol, dia, de_dia)
	# a grade de letras, presa ao mundo
	var nv := niveis(size.y / maxf(zoom_grade(), 0.01), config)
	var asp := 0.5  # as letras têm o dobro de altura da largura
	_m_letras.set_shader_parameter("cel_a", Vector2(nv["a"] * asp, nv["a"]))
	_m_letras.set_shader_parameter("cel_b", Vector2(nv["b"] * asp, nv["b"]))
	_m_letras.set_shader_parameter("mistura", nv["w"])
	_m_letras.set_shader_parameter("px_por_metro", size.y / maxf(zoom_grade(), 0.01))
	# a grade de letras presa a um ponto do mundo (com perspectiva, um ponto perto do que se olha); de perto
	# com perspectiva (terceira e primeira pessoa) a grade fica presa à tela: o mundo não fica parado nela
	if perspectiva and (primeira_pessoa or distancia_cam > 0.01):
		_m_letras.set_shader_parameter("ancora", Vector2.ZERO)
	else:
		var ponto_grade := Vector3.ZERO if not perspectiva else Vector3(snappedf(alvo.x, 32.0), alvo.y, snappedf(alvo.z, 32.0))
		_m_letras.set_shader_parameter("ancora", _camera.unproject_position(ponto_grade))
	_m_letras.set_shader_parameter("filtro", bool(config.get("filtro", true)))
	_m_letras.set_shader_parameter("separacao", float(config.get("separacao", 0.5)))
	_m_letras.set_shader_parameter("halo", float(config.get("halo", 0.6)))
	_m_letras.set_shader_parameter("transicao", float(config.get("transicao", 0.6)))
	celula_px = nv["a"] if nv["w"] < 0.5 else nv["b"]
	_m_letras.set_shader_parameter("modo", 1 if letras else 0)


## Um anel na água onde alguém andou (no máximo 16 ao mesmo tempo; cada um de 0,35 em 0,35 s).
func _ondular(chave: Variant, onde: Vector3) -> void:
	_pisou[chave] = [onde, Time.get_ticks_msec() / 1000.0]
	if terreno == null or terreno.tipo_em(onde.x, onde.z) != CowTerreno.AGUA:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - float(_ond_ultima.get(chave, -10.0)) < 0.35:
		return
	_ond_ultima[chave] = agora
	_ondulacoes.append(Vector4(onde.x, onde.z, agora, 1.0))
	if _ondulacoes.size() > 16:
		_ondulacoes.pop_front()
	if _ond_ultima.size() > 256:
		_ond_ultima.clear()


func _usar_ondulacoes() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	while not _ondulacoes.is_empty() and agora - float(_ondulacoes[0].z) > 2.5:
		_ondulacoes.pop_front()
	var arr := PackedVector4Array(_ondulacoes)
	var n := arr.size()
	arr.resize(16)
	for m: ShaderMaterial in [_m_dado, _m_lote, _m_luz, _m_lote_luz]:
		m.set_shader_parameter("ondulacoes", arr)
		m.set_shader_parameter("n_ondulacoes", n)
		m.set_shader_parameter("agora_s", agora)


## Os líquidos do projeto nos shaders (ondas, rapidez, correnteza, brilho, reflexo, espuma, pela tinta)
## e a cor deles no chão. Só refaz quando eles mudam.
func _usar_liquidos() -> void:
	if projeto == null:
		return
	var h := hash(projeto.liquidos)
	if h == _liq_hash:
		return
	_liq_hash = h
	CowLiquido.publicar(projeto)
	var par := CowLiquido.parametros(projeto)
	var com := not projeto.liquidos.is_empty()
	for m: ShaderMaterial in [_m_dado, _m_lote]:
		m.set_shader_parameter("com_liquidos", com)
		m.set_shader_parameter("liq_ondas", par["ondas"])
		m.set_shader_parameter("liq_rapidez", par["rapidez"])
		m.set_shader_parameter("liq_corrente", par["correnteza"])
		m.set_shader_parameter("liq_brilho", par["brilho"])
		m.set_shader_parameter("liq_fundo", par["fundo"])
	for ml: ShaderMaterial in [_m_luz, _m_lote_luz]:
		ml.set_shader_parameter("com_liquidos", com)
		ml.set_shader_parameter("liq_ondas", par["ondas"])
		ml.set_shader_parameter("liq_rapidez", par["rapidez"])
		ml.set_shader_parameter("liq_corrente", par["correnteza"])
		ml.set_shader_parameter("liq_brilho", par["brilho"])
		ml.set_shader_parameter("liq_fundo", par["fundo"])
	_m_letras.set_shader_parameter("com_liquidos", com)
	_m_letras.set_shader_parameter("liq_reflexo", par["reflexo"])
	_m_letras.set_shader_parameter("liq_espuma", par["espuma"])
	_m_letras.set_shader_parameter("liq_rapidez", par["rapidez"])
	_m_letras.set_shader_parameter("liq_corrente", par["correnteza"])
	if terreno:
		usar_terreno(terreno)  # a cor dos líquidos no chão


## Quem andou no chão há pouco (até 16, os mais perto do meio da tela): o capim em volta deita e escurece.
func _usar_pisadas() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	var lista: Array = []
	for k: Variant in _pisou.keys():
		var p: Array = _pisou[k]
		if agora - float(p[1]) > 2.5 or not _estado.has(k):
			_pisou.erase(k)
			continue
		var onde: Vector3 = (_estado[k] as Dictionary).get("onde", p[0])
		if _camera.is_position_behind(onde):
			continue
		var px := _camera.unproject_position(onde)
		lista.append([px.distance_squared_to(size * 0.5), Vector4(px.x, px.y, 0.8 * size.y / maxf(zoom, 0.01), 0.0)])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var arr: Array[Vector4] = []
	for i in mini(lista.size(), 16):
		arr.append(lista[i][1])
	var n := arr.size()
	while arr.size() < 16:
		arr.append(Vector4.ZERO)
	_m_letras.set_shader_parameter("pisadas", arr)
	_m_letras.set_shader_parameter("n_pisadas", n)
	# o capim de traços deita em volta de quem anda (no mundo, não na tela)
	if _capim:
		var pm: Array[Vector4] = []
		for k2: Variant in _pisou.keys():
			if pm.size() >= 16:
				break
			var onde2: Vector3 = (_estado[k2] as Dictionary).get("onde", (_pisou[k2] as Array)[0]) if _estado.has(k2) else (_pisou[k2] as Array)[0]
			pm.append(Vector4(onde2.x, onde2.z, 0.75, 0.0))
		var npm := pm.size()
		while pm.size() < 16:
			pm.append(Vector4.ZERO)
		_capim.usar_pisadas(pm, npm)
	_usar_grades_obj(agora)


## A grade presa a cada coisa que anda (até 16, as mais perto do meio da tela), e a densidade e o destaque
## das que pedem. Só onde a coisa cobre a tela (um círculo em volta dela).
func _usar_grades_obj(agora: float) -> void:
	var ppm := size.y / maxf(zoom, 0.01)
	var lista: Array = []
	var dest_j := float(config.get("destaque_jogador", 1.2))
	var chaves := {}
	for k: Variant in _pisou:
		chaves[k] = true
	for k: Variant in _dens_obj:
		chaves[k] = true
	for k: Variant in chaves:
		if not _estado.has(k):
			continue
		var e: Dictionary = _estado[k]
		var raio := float(e.get("raio", 0.0))
		if raio <= 0.05 or str(e.get("lote", "")) != "":
			continue
		var onde: Vector3 = e["onde"]
		if _camera.is_position_behind(onde):
			continue
		var p0 := _camera.unproject_position(onde)
		var meio := _camera.unproject_position(onde + Vector3.UP * raio * 0.8)
		var dd: Array = _dens_obj.get(k, [1.0, 1.0])
		var dest := float(dd[1])
		if foco_pos is Vector3 and Vector2(onde.x, onde.z).distance_to(Vector2((foco_pos as Vector3).x, (foco_pos as Vector3).z)) < 0.3:
			dest = maxf(dest, dest_j)
		lista.append([meio.distance_squared_to(size * 0.5), Vector4(p0.x, p0.y, meio.x, meio.y), Vector4(raio * 1.15 * ppm, float(dd[0]), dest, 0.0)])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var aa: Array[Vector4] = []
	var bb: Array[Vector4] = []
	for i in mini(lista.size(), 16):
		aa.append(lista[i][1])
		bb.append(lista[i][2])
	var n := aa.size()
	while aa.size() < 16:
		aa.append(Vector4.ZERO)
		bb.append(Vector4.ZERO)
	_m_letras.set_shader_parameter("obj_a", aa)
	_m_letras.set_shader_parameter("obj_b", bb)
	_m_letras.set_shader_parameter("n_obj", n)


## A cor da luz, a névoa e o efeito no ar (que anda junto com a câmera).
func _usar_ar(_dia: float) -> void:
	var a := ar if not ar.is_empty() else CowBioma.ar_normal()
	# o vento: a direção do mundo vira uma direção na tela (o capim deita para o lado certo ao girar a câmera)
	var vdir := deg_to_rad(float(a.get("vento_dir", 20.0)))
	var w := Vector3(cos(vdir), 0.0, sin(vdir))
	var bc := _camera.global_transform.basis if _camera else Basis.IDENTITY
	var sd := Vector2(w.dot(bc.x), -w.dot(bc.y))
	if sd.length() < 0.01:
		sd = Vector2(1.0, 0.0)
	sd = sd.normalized()
	_m_letras.set_shader_parameter("vento", Vector3(sd.x, sd.y, float(a.get("vento", 0.3))))
	if _capim:
		_capim.usar_vento(Vector2(w.x, w.z), float(a.get("vento", 0.3)))
	_m_letras.set_shader_parameter("chuva", float(a.get("chuva", 0.0)))
	# a cor da cena: a do lugar (bioma, clima, regras) mais a cor da hora (quente no nascer e no pôr do sol,
	# fria de noite), na força de "Cor da hora"
	var ch := clampf(float(config.get("cor_hora", 0.6)), 0.0, 1.0)
	var quente := exp(-pow((hora - 6.6) / 1.1, 2.0)) + exp(-pow((hora - 18.2) / 1.3, 2.0))
	var frio := 1.0 - _dia
	_m_letras.set_shader_parameter("temperatura", clampf(float(a.get("temperatura", 0.0)) + float(config.get("temperatura", 0.0)) + ch * (0.75 * quente - 0.35 * frio), -1.0, 1.0))
	_m_letras.set_shader_parameter("exposicao", float(a.get("exposicao", 1.0)) * float(config.get("exposicao", 1.0)))
	_m_letras.set_shader_parameter("saturacao_cena", float(a.get("saturacao", 1.0)) * float(config.get("saturacao", 1.0)))
	_m_letras.set_shader_parameter("contraste_cena", float(a.get("contraste", 1.0)) * float(config.get("contraste", 1.0)))
	_m_letras.set_shader_parameter("vinheta", clampf(float(a.get("vinheta", 0.15)) * float(config.get("vinheta", 1.0)), 0.0, 1.0))
	_m_letras.set_shader_parameter("nevoa_baixa", float(a.get("nevoa_baixa", 0.0)))
	# o céu atrás do mundo (só quando a câmera olha baixo: de cima, a borda do mundo continua no escuro)
	var inc_ceu := inclinacao if not (perspectiva and primeira_pessoa) else minf(inclinacao, 0.0) + 10.0
	var forca_ceu := (1.0 - smoothstep(18.0, 40.0, inc_ceu)) * (1.0 if bool(config.get("ceu", true)) else 0.0)
	_m_letras.set_shader_parameter("ceu_forca", forca_ceu)
	if forca_ceu > 0.0:
		var noite_alto := Vector3(0.012, 0.016, 0.045)
		var noite_baixo := Vector3(0.03, 0.035, 0.07)
		var dia_alto := Vector3(0.16, 0.3, 0.55)
		var dia_baixo := Vector3(0.52, 0.6, 0.68)
		var por := Vector3(0.78, 0.45, 0.28)
		var cn0: Color = a["cor_nevoa"]
		var nev := clampf(float(a["nevoa"]) * 1.5, 0.0, 0.8)
		var baixo := noite_baixo.lerp(dia_baixo, _dia).lerp(por, clampf(quente, 0.0, 1.0) * 0.6 * _dia)
		baixo = baixo.lerp(Vector3(cn0.r, cn0.g, cn0.b) * (0.25 + 0.6 * _dia), nev)
		var alto := noite_alto.lerp(dia_alto, _dia).lerp(baixo, nev * 0.7)
		_m_letras.set_shader_parameter("ceu_alto", alto)
		_m_letras.set_shader_parameter("ceu_baixo", baixo)
		# o horizonte: com perspectiva, onde a vista fica deitada; sem, o chão do ponto olhado
		var linha := 0.6
		if _camera and size.y > 0.0:
			var fh := -_camera.global_transform.basis.z
			fh.y = 0.0
			var ponto_h := (_camera.global_position + fh.normalized() * 2000.0) if (perspectiva and fh.length() > 0.001) else alvo
			if not _camera.is_position_behind(ponto_h):
				linha = clampf(_camera.unproject_position(ponto_h).y / size.y, -0.2, 1.2)
			elif perspectiva:
				linha = 1.2
		_m_letras.set_shader_parameter("ceu_linha", linha)
	_m_letras.set_shader_parameter("nevoa_baixa_alt", float(a.get("nevoa_baixa_altura", 1.5)))
	var stc := Color.from_string(str(config.get("sombra_cor", "#5266b3")), Color(0.32, 0.4, 0.7))
	_m_letras.set_shader_parameter("sombra_tom", Vector3(stc.r, stc.g, stc.b))
	_m_letras.set_shader_parameter("sombra_forca", float(config.get("sombra_forca", 0.3)))
	var c: Color = a["cor"]
	var cn: Color = a["cor_nevoa"]
	_m_letras.set_shader_parameter("ar_cor", Vector3(c.r, c.g, c.b))
	_m_letras.set_shader_parameter("ar_forca", float(a["forca"]))
	_m_letras.set_shader_parameter("nevoa_cor", Vector3(cn.r, cn.g, cn.b))
	_m_letras.set_shader_parameter("nevoa", float(a["nevoa"]))
	var id := str(a["efeito"])
	if id != _ar_efeito:
		_ar_efeito = id
		if _fx_ar != null:
			_fx_ar.parar = true  # o que já está no ar termina de cair
			_fx_soltos.append([_fx_ar, null])
			_fx_ar = null
		var ef := projeto.resolver_efeito(id) if projeto != null and id != "" else {}
		if not ef.is_empty():
			_fx_ar = _novo_fx(ef, 0.0)
			_fx_ar.duracao = 0.0  # no ar não acaba
	if _fx_ar != null:
		_fx_ar.position = Vector3(alvo.x, (terreno.altura_em(alvo.x, alvo.z) if terreno else 0.0), alvo.z)
		_fx_ar.passo(minf(get_process_delta_time(), 0.1))


## O passo de luz: câmera igual, sol ou lua, luzes das coisas, ambiente e qualidade.
func _luz_de_verdade(dir_sol: Vector3, dia: float, de_dia: bool) -> void:
	qualidade = str(config.get("qualidade", "alta"))
	# sem Vulkan (modo de compatibilidade) a luz de verdade não fica boa: usa a luz simples
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" or luz_visao == "simples":
		qualidade = "simples"
	var leve := luz_visao == "leve"
	var com := qualidade != "simples"
	_m_letras.set_shader_parameter("com_luz", com)
	_luz.render_target_update_mode = SubViewport.UPDATE_ALWAYS if com else SubViewport.UPDATE_DISABLED
	if not com:
		return
	_cam_luz.global_transform = _camera.global_transform
	_cam_luz.size = zoom
	_cam_luz.projection = _camera.projection
	_cam_luz.fov = _camera.fov
	_cam_luz.far = _camera.far
	_cam_luz.near = _camera.near
	var alta := qualidade == "alta" and not leve
	var perso := qualidade == "personalizada" and not leve
	var q := func(chave: String, padrao: bool) -> bool: return bool(config.get(chave, true)) if perso else padrao
	if leve:
		# a visão de câmera leve: sombra do sol, sem brilho, oclusão e reflexos, luz pela metade
		q = func(chave: String, padrao: bool) -> bool: return chave == "q_sombras"
	_sol.shadow_enabled = q.call("q_sombras", true)
	_env_luz.glow_enabled = q.call("q_brilho", true)
	_env_luz.glow_intensity = clampf(float(config.get("brilho", 0.9)), 0.0, 3.0)
	var escala_luz := clampf(float(config.get("q_resolucao", 1.0)), 0.35, 1.0) if perso else (0.75 if qualidade == "media" else 1.0)
	if leve:
		escala_luz = 0.5
	# resolução dinâmica: quando o quadro passa de ~18 ms, o passo de luz encolhe (até a metade); as letras
	# continuam do tamanho certo. Volta a crescer quando sobra tempo
	if bool(config.get("resolucao_dinamica", true)):
		_t_quadros += get_process_delta_time()
		_n_quadros += 1
		if _t_quadros >= 0.5:
			var ms := _t_quadros * 1000.0 / _n_quadros
			if ms > 18.5:
				_escala_din = maxf(_escala_din - 0.08, 0.5)
			elif ms < 14.0:
				_escala_din = minf(_escala_din + 0.05, 1.0)
			_t_quadros = 0.0
			_n_quadros = 0
		escala_luz *= _escala_din
	else:
		_escala_din = 1.0
	var tam_luz := Vector2i(maxi(int(_tela.size.x * escala_luz), 32), maxi(int(_tela.size.y * escala_luz), 32))
	if _luz.size != tam_luz:
		_luz.size = tam_luz
	_sol.global_transform = Transform3D(Basis.looking_at(-dir_sol), Vector3.ZERO)
	# o sol desenha a forma (lado claro × lado na sombra); o ambiente só segura o escuro
	_sol.light_energy = lerpf(0.3, 1.1, dia)
	# o sol baixo (nascer e pôr) é alaranjado; a pino, quase branco; de noite, a lua azulada
	_sol.light_color = Color(1.0, 0.68, 0.42).lerp(Color(1.0, 0.96, 0.88), smoothstep(0.0, 0.55, _claro)) if de_dia else Color(0.55, 0.65, 1.0)
	_sol.light_angular_distance = 1.5 if q.call("q_suaves", alta) else 0.0
	_sol.directional_shadow_max_distance = 120.0 + zoom * 1.6
	# preenchimento: do lado oposto ao sol, de cima, azulado como o céu
	var op := Vector3(-dir_sol.x, 0.0, -dir_sol.z)
	if op.length() < 0.01:
		op = Vector3(1, 0, 0)
	var dir_p := (op.normalized() * 0.75 + Vector3.UP * 0.66).normalized()
	_preench.global_transform = Transform3D(Basis.looking_at(-dir_p), Vector3.ZERO)
	_preench.light_energy = clampf(float(config.get("preenchimento", 0.3)), 0.0, 1.0) * lerpf(0.25, 0.6, dia)
	_preench.light_color = Color(0.62, 0.72, 0.95).lerp(Color(0.45, 0.55, 0.9), 1.0 - dia)
	_env_luz.ambient_light_color = Color(0.16, 0.2, 0.34).lerp(Color(0.62, 0.7, 0.85), dia)
	_env_luz.ambient_light_energy = lerpf(0.32, 0.42, dia)
	if luz_de_estudio:
		# prévia: uma luz forte de lado e pouco ambiente, para ver a rampa inteira (sombra até o sol)
		_env_luz.ambient_light_energy *= 0.8
		_sol.light_energy *= 1.15
	_env_luz.ssao_enabled = q.call("q_oclusao", alta)
	_env_luz.ssr_enabled = q.call("q_reflexos", alta)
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
			o.shadow_enabled = q.call("q_sombras_luzes", alta) and i < 2
		else:
			o.visible = false
	var mats_l: Array = [_m_luz, _m_lote_luz]
	for x: Dictionary in _objs.values():
		mats_l.append_array(x["mats_luz"])
	for m: ShaderMaterial in mats_l:
		m.set_shader_parameter("centro", alvo)
		m.set_shader_parameter("nevoa_ini", zoom * 1.6 * (1.0 - 0.55 * float(ar.get("nevoa", 0.0))))
		m.set_shader_parameter("nevoa_fim", zoom * 3.2 * (1.0 - 0.5 * float(ar.get("nevoa", 0.0))))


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


## Onde o mouse toca primeiro: o chão ou o alto de um volume (piso, escada, ponte, ilha, chão de caverna:
## coisas que dá para subir; veja CowVolume). Devolve [ponto do mundo, altura acima do chão do terreno]
## ou null. "coisas" são {"modelo", "props"} (as do editor).
func pisavel_em(p: Vector2, coisas: Array) -> Variant:
	var no_chao: Variant = chao_em(p)
	var o := _camera.project_ray_origin(p)
	var d := _camera.project_ray_normal(p)
	var t_max := o.distance_to(no_chao) if no_chao is Vector3 else 400.0
	var melhor_t := t_max
	var melhor: Variant = null
	for x: Variant in coisas:
		var modelo: String = x.modelo if x is CowEntidade else str(x.get("modelo", ""))
		var pr := _com_padroes(modelo, x.props if x is CowEntidade else x.get("props", {}))
		var ap := str(pr.get("aparencia", ""))
		if ap == "":
			ap = _aparencia_modelo(modelo)
		if not (pr.get("posicao") is Vector3) or not CowVolume.e_volume(ap, pr):
			continue
		var pos: Vector3 = pr["posicao"]
		var r := CowVolume.raio_de(projeto, ap, pr) + 0.2
		# o pedaço do raio que passa dentro do cilindro da coisa
		var oc := Vector2(o.x - pos.x, o.z - pos.z)
		var dd := Vector2(d.x, d.z)
		var a := dd.dot(dd)
		if a < 0.000001:
			continue
		var b := 2.0 * oc.dot(dd)
		var c := oc.dot(oc) - r * r
		var disc := b * b - 4.0 * a * c
		if disc < 0.0:
			continue
		var t0 := maxf((-b - sqrt(disc)) / (2.0 * a), 0.0)
		var t1 := minf((-b + sqrt(disc)) / (2.0 * a), melhor_t)
		var base := (terreno.altura_em(pos.x, pos.z) if terreno else 0.0) + pos.y
		var t := t0
		while t <= t1:
			var q := o + d * t
			var f := CowVolume.faixas(projeto, ap, pr, base, q.x, q.z)
			for j in range(0, f.size(), 2):
				if q.y >= f[j] - 0.02 and q.y <= f[j + 1] + 0.02:
					melhor_t = t
					var ch := terreno.altura_em(q.x, q.z) if terreno else 0.0
					melhor = [Vector3(q.x, f[j + 1], q.z), f[j + 1] - ch]
					break
			if melhor_t == t:
				break
			t += 0.05
	if melhor == null and no_chao is Vector3:
		return [no_chao, 0.0]
	return melhor


## A chave da entidade desenhada mais perto do mouse, ou null.
func entidade_em(p: Vector2) -> Variant:
	var melhor: Variant = null
	var md := 28.0
	for k: Variant in _estado:
		var est: Dictionary = _estado[k]
		var r: float = est["raio"]
		if r <= 0.0:
			continue
		var raio_tela := maxf(r / zoom * size.y, 14.0)
		var c := _camera.unproject_position((est["onde"] as Vector3) + Vector3(0, r, 0))
		var d := c.distance_to(p)
		if d < maxf(md, raio_tela) and d < md + raio_tela:
			md = d
			melhor = k
	return melhor


func posicao_na_tela(mundo: Vector3) -> Vector2:
	return _camera.unproject_position(mundo)
