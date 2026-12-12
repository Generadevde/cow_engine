class_name Vista
extends Control
## A janela do meio: mostra o modelo (em letras ou em formas) e é onde se
## põe, tira e pinta cubinho com o mouse.
## O mundo 3D é desenhado num passo de dados (material, tinta, luz) e o
## shader das letras transforma cada casinha da tela num glifo.

signal pegou(material: int, tinta: int)  ## o conta-gotas leu um cubinho
signal alterou  ## o modelo mudou
signal apontou(texto: String)  ## onde o mouse está, para a barra de baixo
signal aviso(texto: String)  ## a ferramenta não fez nada, e por quê

enum F { POR, TIRAR, PINTAR, PEGAR, BALDE }

const DADO := preload("res://shaders/dado.gdshader")
const LETRAS := preload("res://shaders/letras.gdshader")
const LONGE := 30.0

var modelo := Modelo.new()
var ferramenta: int = F.POR
var pincel := 1
var bola := false
var espelho := true
var espelho_z := false  ## espelho da frente para trás
var radial := 0  ## simetria em volta do eixo de pé: 0 = não; 3 a 8 = tantas cópias (flor, estrela, criatura)
var camada := 0  ## altura do chão de trabalho, em cubinhos
var mat := 1  ## material escolhido (1 = o primeiro do catálogo)
var tinta := 5
var letras := true
var palco := false
var mostrar_pessoa := true  ## uma pessoa de 1,8 m do lado da peça, para comparar o tamanho

var _tela: SubViewport
var _camera: Camera3D
var _no_modelo: MeshInstance3D
var _chao: MeshInstance3D
var _plano: MeshInstance3D
var _cursores: Array[MeshInstance3D] = []
var _pessoa: Node3D
var _m_pessoa: ShaderMaterial
var _m_modelo: ShaderMaterial
var _m_chao: ShaderMaterial
var _m_plano: ShaderMaterial
var _m_cursor: ShaderMaterial
var _m_letras: ShaderMaterial
var _foto: TextureRect

var _giro := 0.7
var _queda := 0.45
var _zoom := 2.6
var _alvo := Vector3(0, 0.75, 0)
var _suja := true

var _tracando := false
var _base := {}  ## os cubinhos como estavam no começo do traço
var _trava_eixo := 1
var _trava_valor := 0
var _trava_normal := Vector3i(0, 1, 0)
var _ultima := Vector3i(9999, 0, 0)
var _t := 0.0


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	_tela = SubViewport.new()
	_tela.own_world_3d = true
	# a tela de dados guarda números (material, tinta, luz): 16 bits e sem conversão de cor, para chegarem exatos
	_tela.use_hdr_2d = true
	_tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_tela)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color.BLACK
	_tela.add_child(amb)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = 200.0
	_tela.add_child(_camera)

	_m_modelo = _mat_dado(0)
	_m_chao = _mat_dado(1)
	_m_plano = _mat_dado(2)
	_m_cursor = _mat_dado(3)
	_no_modelo = MeshInstance3D.new()
	_no_modelo.material_override = _m_modelo
	_tela.add_child(_no_modelo)
	_chao = MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80, 80)
	_chao.mesh = pl
	_chao.material_override = _m_chao
	_tela.add_child(_chao)
	_plano = MeshInstance3D.new()
	_plano.mesh = pl
	_plano.material_override = _m_plano
	_plano.visible = false
	_tela.add_child(_plano)
	for i in 2:
		var c := MeshInstance3D.new()
		c.mesh = BoxMesh.new()
		c.material_override = _m_cursor
		c.visible = false
		_tela.add_child(c)
		_cursores.append(c)
	# a pessoa de 1,8 m (de pé no chão, olhando para a frente): só para comparar o tamanho
	_m_pessoa = _mat_dado(4)
	_pessoa = Node3D.new()
	for parte: Array in [[Vector3(-0.09, 0.42, 0), Vector3(0.13, 0.84, 0.16)], [Vector3(0.09, 0.42, 0), Vector3(0.13, 0.84, 0.16)],
			[Vector3(0, 1.17, 0), Vector3(0.40, 0.66, 0.22)], [Vector3(-0.26, 1.13, 0), Vector3(0.10, 0.62, 0.12)],
			[Vector3(0.26, 1.13, 0), Vector3(0.10, 0.62, 0.12)], [Vector3(0, 1.66, 0), Vector3(0.22, 0.28, 0.24)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = parte[1]
		mi.mesh = bm
		mi.position = parte[0]
		mi.material_override = _m_pessoa
		_pessoa.add_child(mi)
	_tela.add_child(_pessoa)

	var quadro := ColorRect.new()
	quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m_letras = ShaderMaterial.new()
	_m_letras.shader = LETRAS
	_m_letras.set_shader_parameter("dados", _tela.get_texture())
	_m_letras.set_shader_parameter("glifos", Catalogo.folha_letras())
	_m_letras.set_shader_parameter("tinta_glifo", Catalogo.tinta_glifos())
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
	quadro.material = _m_letras
	add_child(quadro)

	_foto = TextureRect.new()
	_foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_foto.modulate.a = 0.4
	_foto.visible = false
	add_child(_foto)

	resized.connect(_ajustar)
	mouse_exited.connect(func() -> void: _esconder_cursor())
	_ajustar()
	trocar_modelo(modelo)


func _mat_dado(tipo: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DADO
	m.set_shader_parameter("tipo", tipo)
	m.set_shader_parameter("limite", float(Modelo.LIMITE))
	return m


func _ajustar() -> void:
	var t := Vector2i(maxi(int(size.x), 64), maxi(int(size.y), 64))
	_tela.size = t
	_m_letras.set_shader_parameter("tam", Vector2(t))


# --- o que o resto do programa pede ---------------------------------------------------

func trocar_modelo(m: Modelo) -> void:
	modelo = m
	_tracando = false
	camada = 0
	for mm: ShaderMaterial in [_m_modelo, _m_chao, _m_plano, _m_cursor]:
		mm.set_shader_parameter("vox", modelo.vox)
	enquadrar()
	_suja = true


## Põe a câmera de um jeito que o modelo (ou o espaço vazio) caiba na tela.
func enquadrar() -> void:
	var cx := modelo.caixa()
	if cx.size == Vector3.ZERO:
		_alvo = Vector3(0, modelo.vox * 12.0, 0)
		_zoom = modelo.vox * 40.0
	else:
		_alvo = cx.get_center()
		_zoom = maxf(cx.size.length() * 1.05, modelo.vox * 20.0)


func olhar(giro: float, queda: float) -> void:
	_giro = giro
	_queda = queda


func redesenhar() -> void:
	_suja = true


func foto(caminho: String) -> bool:
	if caminho == "":
		_foto.visible = false
		_foto.texture = null
		return true
	var im := Image.load_from_file(caminho)
	if im == null:
		return false
	_foto.texture = ImageTexture.create_from_image(im)
	_foto.visible = true
	return true


func tem_foto() -> bool:
	return _foto.visible


func foto_opacidade(a: float) -> void:
	_foto.modulate.a = a


# --- cada quadro -----------------------------------------------------------------------

var _versao_folha := 0


func _process(delta: float) -> void:
	if _versao_folha != Catalogo.versao_folha and _m_letras:
		_versao_folha = Catalogo.versao_folha
		_m_letras.set_shader_parameter("glifos", Catalogo.folha_letras())
		_m_letras.set_shader_parameter("tinta_glifo", Catalogo.tinta_glifos())
	_t += delta
	if _suja:
		_suja = false
		# no Palco, a peça lisa aparece como fica no jogo (para editar, sempre os cubinhos)
		_no_modelo.mesh = CowMalhas.de_cubos(modelo.cubos, modelo.vox, 0.75, Vector3.ZERO, modelo.lisa) if (palco and modelo.lisa > 0 and not modelo.cubos.is_empty()) else modelo.malha()
	var formas := not letras
	_m_letras.set_shader_parameter("modo", 1 if letras else 0)
	_m_letras.set_shader_parameter("palco", palco)
	for mm: ShaderMaterial in [_m_modelo, _m_chao]:
		mm.set_shader_parameter("palco", palco)
		mm.set_shader_parameter("quadricula", formas and not palco)
	_m_chao.set_shader_parameter("espelho", espelho)
	_plano.visible = camada > 0 and not palco
	_plano.position.y = camada * modelo.vox
	_pessoa.visible = mostrar_pessoa and not palco
	if _pessoa.visible:
		var cxp := modelo.caixa()
		var esq := minf(cxp.position.x, 0.0) if not modelo.cubos.is_empty() else 0.0
		_pessoa.position = Vector3(esq - 0.45, 0.0, cxp.get_center().z if not modelo.cubos.is_empty() else 0.0)
	if palco:
		var cx := modelo.caixa()
		var raio := maxf(maxf(cx.size.x, cx.size.z) * 0.9, modelo.vox * 6.0)
		var c := cx.get_center()
		_no_modelo.rotation.y += delta * 0.6
		# gira em volta do próprio meio, não do zero da grade
		_no_modelo.position = Vector3(c.x, 0, c.z) - Vector3(c.x, 0, c.z).rotated(Vector3.UP, _no_modelo.rotation.y)
		var fogo := Vector4(c.x + raio * 1.6, cx.size.y * 0.45, c.z + raio * 1.2, 1.0 + 0.12 * sin(_t * 9.0) * sin(_t * 5.3))
		for mm: ShaderMaterial in [_m_modelo, _m_chao]:
			mm.set_shader_parameter("fogo", fogo)
		_m_chao.set_shader_parameter("centro", Vector3(c.x, c.z, raio))
		_esconder_cursor()
	else:
		_no_modelo.rotation.y = 0.0
		_no_modelo.position = Vector3.ZERO
	var dir := Vector3(sin(_giro) * cos(_queda), sin(_queda), cos(_giro) * cos(_queda))
	_camera.size = _zoom
	_camera.position = _alvo + dir * LONGE
	var cima := Vector3.UP if absf(dir.y) < 0.995 else Vector3(-sin(_giro), 0, -cos(_giro))
	_camera.look_at(_alvo, cima)


# --- mouse -----------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP and b.pressed:
			_zoom = maxf(_zoom * 0.9, modelo.vox * 6.0)
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN and b.pressed:
			_zoom = minf(_zoom * 1.1, 12.0)
		elif b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				comecar_traco(b.position, b.alt_pressed)
			else:
				soltar_traco()
	elif e is InputEventMouseMotion:
		var mv := e as InputEventMouseMotion
		if mv.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_giro -= mv.relative.x * 0.008
			_queda = clampf(_queda + mv.relative.y * 0.008, -1.5, 1.5)
		elif mv.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var k := _zoom / maxf(size.y, 1.0)
			_alvo += -_camera.global_transform.basis.x * mv.relative.x * k + _camera.global_transform.basis.y * mv.relative.y * k
		elif _tracando:
			arrastar_traco(mv.position)
		else:
			_mostrar_cursor(mv.position)


## Começa um traço no ponto da tela. Com Alt, pega o material em vez de usar a ferramenta.
func comecar_traco(p: Vector2, pegar := false) -> void:
	if palco:
		return
	var f := F.PEGAR if pegar else ferramenta
	var r := _raio(p, modelo.cubos)
	if not r["ok"]:
		return
	if f == F.PEGAR:
		if not r["plano"]:
			var v: int = modelo.cubos[r["cel"]]
			@warning_ignore("integer_division")
			pegou.emit(v / 64, v % 64)
		else:
			aviso.emit("O conta-gotas pega a cor de um cubinho: clique em cima de um.")
		return
	if f != F.POR and r["plano"]:
		match f:
			F.PINTAR:
				aviso.emit("Pintar só muda a cor de cubinhos que já existem. Para pôr cubinhos, use o Lápis (1).")
			F.BALDE:
				aviso.emit("O balde troca a cor de um grupo de cubinhos iguais e encostados: clique em cima de um cubinho.")
			F.TIRAR:
				aviso.emit("A borracha tira cubinhos: clique em cima de um.")
		return
	if f == F.BALDE and int(modelo.cubos.get(r["cel"], -1)) == Modelo.valor(mat, tinta):
		aviso.emit("Esses cubinhos já são desse material e dessa cor. Escolha outra cor à direita e clique de novo.")
		return
	modelo.comecar_traco()
	_tracando = true
	_base = modelo.cubos.duplicate()
	_ultima = Vector3i(9999, 0, 0)
	if f == F.BALDE:
		_balde(r["cel"])
		soltar_traco()
		return
	if f == F.POR:
		var n: Vector3i = r["normal"]
		var casa: Vector3i = r["cel"] if r["plano"] else r["cel"] + n
		_trava_normal = n
		_trava_eixo = 0 if n.x != 0 else (1 if n.y != 0 else 2)
		_trava_valor = casa[_trava_eixo]
		_usar(F.POR, casa)
	else:
		_usar(f, r["cel"])


func arrastar_traco(p: Vector2) -> void:
	if not _tracando:
		return
	if ferramenta == F.POR:
		# o traço fica preso na camada onde começou, senão empilha na direção da câmera
		var o: Vector3 = _camera.project_ray_origin(p) / modelo.vox
		var d: Vector3 = _camera.project_ray_normal(p)
		if absf(d[_trava_eixo]) < 1e-5:
			return
		var t := (float(_trava_valor) + 0.5 - o[_trava_eixo]) / d[_trava_eixo]
		var q := o + d * t
		var casa := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		casa[_trava_eixo] = _trava_valor
		_usar(F.POR, casa)
	elif ferramenta == F.TIRAR:
		var r := _raio(p, _base)
		if r["ok"] and not r["plano"]:
			_usar(F.TIRAR, r["cel"])
	elif ferramenta == F.PINTAR:
		var r := _raio(p, modelo.cubos)
		if r["ok"] and not r["plano"]:
			_usar(F.PINTAR, r["cel"])


func soltar_traco() -> void:
	if not _tracando:
		return
	_tracando = false
	_base = {}
	if modelo.fechar_traco():
		alterou.emit()
	_suja = true


func _usar(f: int, casa: Vector3i) -> void:
	if casa == _ultima:
		return
	_ultima = casa
	var v := Modelo.valor(mat, tinta)
	var centro := casa
	if f == F.POR:
		@warning_ignore("integer_division")
		centro = casa + _trava_normal * ((pincel - 1) / 2)
	for c in _casas(centro):
		match f:
			F.POR:
				if not modelo.cubos.has(c):
					modelo.por(c, v)
			F.TIRAR:
				modelo.tirar(c)
			F.PINTAR:
				if modelo.cubos.has(c):
					modelo.por(c, v)
	_suja = true


## As casas que o pincel cobre em volta de um centro (com o lado espelhado, se ligado).
func _casas(centro: Vector3i) -> Array[Vector3i]:
	var r: Array[Vector3i] = []
	@warning_ignore("integer_division")
	var a := -((pincel - 1) / 2)
	@warning_ignore("integer_division")
	var b := pincel / 2
	var meio := (a + b) * 0.5
	var raio := pincel * 0.5 + 0.1
	for dx in range(a, b + 1):
		for dy in range(a, b + 1):
			for dz in range(a, b + 1):
				if bola and pincel > 2 and Vector3(dx - meio, dy - meio, dz - meio).length() > raio:
					continue
				var c := centro + Vector3i(dx, dy, dz)
				r.append_array(simetricas(c))
	return r


## A casa e as cópias dela pela simetria ligada (espelho de lado, espelho de frente, em volta).
func simetricas(c: Vector3i) -> Array[Vector3i]:
	var r: Array[Vector3i] = [c]
	if espelho:
		for x: Vector3i in r.duplicate():
			var e := Vector3i(-x.x - 1, x.y, x.z)
			if not r.has(e):
				r.append(e)
	if espelho_z:
		for x: Vector3i in r.duplicate():
			var e2 := Vector3i(x.x, x.y, -x.z - 1)
			if not r.has(e2):
				r.append(e2)
	if radial > 1:
		for x: Vector3i in r.duplicate():
			for k in range(1, radial):
				var q := Vector2(x.x + 0.5, x.z + 0.5).rotated(TAU * k / radial)
				var n := Vector3i(floori(q.x), x.y, floori(q.y))
				if not r.has(n):
					r.append(n)
	return r


## Troca material e tinta de todos os cubinhos iguais e encostados no clicado.
func _balde(inicio: Vector3i) -> void:
	var novo := Modelo.valor(mat, tinta)
	var pontos: Array[Vector3i] = simetricas(inicio)
	for p0 in pontos:
		if not modelo.cubos.has(p0):
			continue
		var velho: int = modelo.cubos[p0]
		if velho == novo:
			continue
		var fila: Array[Vector3i] = [p0]
		modelo.por(p0, novo)
		var n := 0
		while not fila.is_empty() and n < 200000:
			var c: Vector3i = fila.pop_back()
			n += 1
			for l: Vector3i in Modelo.LADOS:
				var v := c + l
				if modelo.cubos.get(v, -1) == velho:
					modelo.por(v, novo)
					fila.append(v)
	_suja = true


# --- cursor ----------------------------------------------------------------------------

func _esconder_cursor() -> void:
	for c in _cursores:
		c.visible = false


func _mostrar_cursor(p: Vector2) -> void:
	if palco:
		return
	var r := _raio(p, modelo.cubos)
	if not r["ok"]:
		_esconder_cursor()
		apontou.emit("")
		return
	var casa: Vector3i = r["cel"]
	var n: Vector3i = r["normal"]
	var centro := casa
	if ferramenta == F.POR:
		if not r["plano"]:
			casa += n
		@warning_ignore("integer_division")
		centro = casa + n * ((pincel - 1) / 2)
	elif r["plano"]:
		_esconder_cursor()
		apontou.emit("")
		return
	var so_um := ferramenta == F.PEGAR or ferramenta == F.BALDE
	@warning_ignore("integer_division")
	var a := 0 if so_um else -((pincel - 1) / 2)
	@warning_ignore("integer_division")
	var b := 0 if so_um else pincel / 2
	var tam := Vector3.ONE * float(b - a + 1) * modelo.vox
	var meio := (Vector3(centro) + Vector3.ONE * (a + b + 1) * 0.5) * modelo.vox
	var gordo := tam + Vector3.ONE * modelo.vox * 0.12
	_m_cursor.set_shader_parameter("meia", gordo * 0.5)
	(_cursores[0].mesh as BoxMesh).size = gordo
	_cursores[0].position = meio
	_cursores[0].visible = true
	(_cursores[1].mesh as BoxMesh).size = gordo
	_cursores[1].position = Vector3(-meio.x, meio.y, meio.z)
	_cursores[1].visible = espelho and absf(meio.x) > 0.001
	apontou.emit("casa %d, %d, %d" % [casa.x, casa.y, casa.z])


# --- raio do mouse pelos cubinhos ---------------------------------------------------------

## Anda pelo raio do mouse, casa por casa, até bater num cubinho; se não
## bater, vê onde ele fura o chão de trabalho.
## Devolve {"ok", "cel", "normal", "plano"}: plano = true quando caiu no chão de trabalho.
func _raio(p: Vector2, cubos: Dictionary) -> Dictionary:
	var o: Vector3 = _camera.project_ray_origin(p) / modelo.vox
	var d: Vector3 = _camera.project_ray_normal(p)
	var res := {"ok": false, "cel": Vector3i.ZERO, "normal": Vector3i(0, 1, 0), "plano": false}
	var tp := INF
	if d.y < -1e-5:
		tp = (float(camada) - o.y) / d.y
	var mn := Vector3(-Modelo.LIMITE, 0, -Modelo.LIMITE)
	var mx := Vector3(Modelo.LIMITE, Modelo.ALTURA, Modelo.LIMITE)
	var t0 := 0.0
	var t1 := 1.0e9
	var entrou := -1
	for i in 3:
		if absf(d[i]) < 1e-9:
			if o[i] < mn[i] or o[i] > mx[i]:
				t1 = -1.0
		else:
			var ta := (mn[i] - o[i]) / d[i]
			var tb := (mx[i] - o[i]) / d[i]
			if minf(ta, tb) > t0:
				t0 = minf(ta, tb)
				entrou = i
			t1 = minf(t1, maxf(ta, tb))
	if t1 >= t0 and not cubos.is_empty():
		var q := o + d * (t0 + 1e-4)
		var c := Vector3i(floori(q.x), floori(q.y), floori(q.z))
		var passo := Vector3i(signi(int(signf(d.x))), signi(int(signf(d.y))), signi(int(signf(d.z))))
		var tmax := Vector3(INF, INF, INF)
		var tdel := Vector3(INF, INF, INF)
		for i in 3:
			if absf(d[i]) > 1e-9:
				var borda := float(c[i] + (1 if d[i] > 0.0 else 0))
				tmax[i] = (borda - o[i]) / d[i]
				tdel[i] = absf(1.0 / d[i])
		var ultimo := entrou
		var t := t0
		var fim := minf(t1, tp)
		var n := 0
		while t <= fim and n < 1200:
			n += 1
			if cubos.has(c):
				var normal := Vector3i(0, 1, 0)
				if ultimo >= 0:
					normal = Vector3i.ZERO
					normal[ultimo] = -passo[ultimo]
				res["ok"] = true
				res["cel"] = c
				res["normal"] = normal
				return res
			var eixo := 0
			if tmax.y < tmax.x and tmax.y <= tmax.z:
				eixo = 1
			elif tmax.z < tmax.x and tmax.z < tmax.y:
				eixo = 2
			t = tmax[eixo]
			tmax[eixo] += tdel[eixo]
			c[eixo] += passo[eixo]
			ultimo = eixo
	if tp < INF and tp > 0.0:
		var q := o + d * tp
		var casa := Vector3i(floori(q.x), camada, floori(q.z))
		if modelo.cabe(casa):
			res["ok"] = true
			res["cel"] = casa
			res["plano"] = true
	return res


## Lê de novo as letras e as cores do catálogo (o projeto mudou materiais ou cores).
func atualizar_letras() -> void:
	_m_letras.set_shader_parameter("paleta", Catalogo.paleta())
	_m_letras.set_shader_parameter("rampas", Catalogo.rampas())
