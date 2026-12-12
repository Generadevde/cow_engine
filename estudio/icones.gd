class_name CowIcones
extends Node
## Os ícones das peças (casinhas do inventário, lojas, componentes): cada peça vira uma imagem
## pequena, feita uma vez fora da tela com a luz de estúdio, e fica guardada. Quem pede recebe null
## enquanto ela não fica pronta (a casinha mostra a letra) e a imagem alguns quadros depois.
##
## O jeito de cada peça fica no arquivo dela (Modelo.icone):
##   "modo": "auto" (a foto enquadrada sozinha), "manual" (a foto do ângulo e da distância que você
##           escolheu) ou "desenho" (o ícone desenhado à mão, 32 × 32);
##   "giro", "inclinacao", "perto", "rolar": o ângulo, a distância e quanto a peça deita na casinha
##           (a espada na diagonal) da foto manual;
##   "letras": a foto em letras (senão, em formas, que se leem melhor pequenas);
##   "desenho": o desenho à mão, um PNG em base64.
## Mudou o arquivo da peça, a foto se refaz sozinha (a chave leva a data do arquivo).

const LADO := 96  ## lado da imagem guardada, em pixels (a foto é feita com o dobro e reduzida)
const LADO_DESENHO := 32  ## o desenho à mão: 32 × 32 pontinhos
const GIRO_AUTO := 30.0
const INCLINACAO_AUTO := 24.0
const QUADROS := 6  ## quadros de espera até a foto sair (os passos de dados, luz e letras)

static var _feitas := {}  ## chave -> Texture2D (ou false: a peça não tem foto)
static var _datas := {}  ## caminho -> [quando olhou (s), data do arquivo]

var projeto: CowProjeto
var _fila: Array = []  ## pedidos: {"chave", "caminho" ou "malha", "ajustes", "pronto": Callable}
var _pedidas := {}  ## chave -> true (para não pedir duas vezes)
var _vp: SubViewport
var _vista: CowVistaMundo
var _atual := {}
var _quadros := 0
var _n := 0


## O jeito do ícone, completo (o que faltar vem do automático).
static func ajustes(icone: Variant) -> Dictionary:
	var d: Dictionary = icone if icone is Dictionary else {}
	var modo := str(d.get("modo", "auto"))
	return {"modo": modo if modo in ["auto", "manual", "desenho"] else "auto",
		"giro": float(d.get("giro", GIRO_AUTO)), "inclinacao": clampf(float(d.get("inclinacao", INCLINACAO_AUTO)), -80.0, 89.0),
		"perto": clampf(float(d.get("perto", 1.0)), 0.3, 4.0), "rolar": clampf(float(d.get("rolar", 0.0)), -180.0, 180.0), "letras": bool(d.get("letras", false)), "desenho": str(d.get("desenho", ""))}


## O desenho à mão de um ícone (null se não tem ou não abre).
static func desenho_de(icone: Variant) -> Image:
	var txt := str((icone as Dictionary).get("desenho", "")) if icone is Dictionary else ""
	if txt == "":
		return null
	var img := Image.new()
	if img.load_png_from_buffer(Marshalls.base64_to_raw(txt)) != OK:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Um desenho (Image) em texto para guardar no arquivo da peça.
static func desenho_para_texto(img: Image) -> String:
	return Marshalls.raw_to_base64(img.save_png_to_buffer())


## Esquece as fotos feitas (o projeto trocou, os materiais mudaram).
static func esquecer() -> void:
	_feitas.clear()
	_datas.clear()


## A data do arquivo da peça, olhada no máximo uma vez por segundo (muitas casinhas pedem por quadro).
static func _data(caminho: String) -> int:
	var agora := Time.get_ticks_msec() / 1000.0
	var d: Array = _datas.get(caminho, [])
	if d.is_empty() or agora - float(d[0]) > 1.0:
		d = [agora, FileAccess.get_modified_time(caminho)]
		_datas[caminho] = d
	return int(d[1])


## A foto de uma peça do projeto para um ícone: a textura, ou null (ainda fazendo, ou a peça não existe).
func foto(peca: String) -> Texture2D:
	if projeto == null or peca == "" or peca.begins_with("@"):
		return null
	var caminho := str(projeto.pecas.get(peca, ""))
	if caminho == "":
		return null
	var chave := "%s|%d" % [caminho, _data(caminho)]
	var f: Variant = _feitas.get(chave)
	if f is Texture2D:
		return f
	if f == null and not _pedidas.has(chave):
		_pedidas[chave] = true
		_fila.append({"chave": chave, "caminho": caminho, "peca": peca})
	return null


## Para o editor de peças: a foto de uma peça ainda não salva, com um jeito que ainda não foi guardado.
## "pronto" recebe a textura (ou null, sem placa de vídeo). Pedidos novos da mesma "vez" trocam o velho.
func foto_de(cubos: Dictionary, vox: float, lisa: int, icone: Dictionary, pronto: Callable, vez := "editor") -> void:
	for i in range(_fila.size() - 1, -1, -1):
		if str(_fila[i].get("vez", "")) == vez:
			_fila.remove_at(i)
	_fila.append({"chave": "", "vez": vez, "cubos": cubos, "vox": vox, "lisa": lisa, "ajustes": ajustes(icone), "pronto": pronto})


## Quantos pedidos esperam (para os testes).
func esperando() -> int:
	return _fila.size() + (0 if _atual.is_empty() else 1)


func _process(_d: float) -> void:
	if _atual.is_empty():
		if _fila.is_empty():
			if _vista and not _vista.pausada:
				_vista.pausada = true
				_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			return
		_comecar(_fila.pop_front())
		return
	_quadros += 1
	if _quadros >= QUADROS:
		_terminar()


func _comecar(p: Dictionary) -> void:
	var aj: Dictionary = p.get("ajustes", {})
	var malha: ArrayMesh = null
	if p.has("caminho"):
		var m := Modelo.abrir(str(p["caminho"]))
		if m == null:
			_guardar(p, null)
			return
		aj = ajustes(m.icone)
		if aj["modo"] != "desenho":
			var mm := CowMalhas.da_peca(projeto, str(p["peca"]))
			malha = mm[0] if not mm.is_empty() else null
	elif aj["modo"] != "desenho":
		malha = CowMalhas.de_cubos(p["cubos"], float(p["vox"]), 0.75, null, int(p["lisa"])) if not (p["cubos"] as Dictionary).is_empty() else null
	if aj["modo"] == "desenho":
		var img := desenho_de(aj)
		if img:
			img.resize(LADO, LADO, Image.INTERPOLATE_NEAREST)
			_guardar(p, ImageTexture.create_from_image(img))
		else:
			_guardar(p, null)
		return
	if malha == null or DisplayServer.get_name() == "headless":
		_guardar(p, null)
		return
	_montar()
	_n += 1
	_vista.pausada = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vista.letras = bool(aj["letras"])
	# as letras do projeto, mas sem o limite de zoom do jogo (uma maçã precisa de bem perto)
	var cfg: Dictionary = (projeto.letras if projeto else _vista.config).duplicate()
	cfg["perto"] = 0.02
	cfg["longe"] = 400.0
	_vista.config = cfg
	var g := float(aj["giro"]) if aj["modo"] == "manual" else GIRO_AUTO
	var inc := float(aj["inclinacao"]) if aj["modo"] == "manual" else INCLINACAO_AUTO
	var perto := float(aj["perto"]) if aj["modo"] == "manual" else 1.0
	# deitar na casinha: a peça gira em volta da linha da câmera (a espada comprida fica na diagonal)
	var caixa := malha.get_aabb()
	var rolar := float(aj["rolar"]) if aj["modo"] == "manual" else rolar_auto(caixa)
	var props := {"posicao": Vector3.ZERO}
	var b := Basis()
	if absf(rolar) > 0.01:
		var gr := deg_to_rad(g)
		var ir := deg_to_rad(inc)
		b = Basis(Vector3(sin(gr) * cos(ir), sin(ir), cos(gr) * cos(ir)).normalized(), deg_to_rad(rolar))
		props["tombo"] = b.get_euler() * 180.0 / PI
	_vista.sincronizar([{"chave": "icone%d" % _n, "modelo": "", "props": props, "malha": malha}])
	var enq := enquadrar(caixa, g, inc, b)
	_vista.giro = g
	_vista.inclinacao = inc
	_vista.alvo = enq[0]
	_vista.pular_zoom(float(enq[1]) / perto)
	_atual = p
	_quadros = 0


## Quanto a foto automática deita a peça: as compridas e finas (espada, cajado, flecha) na diagonal.
static func rolar_auto(caixa: AABB) -> float:
	var fino := maxf(maxf(caixa.size.x, caixa.size.z), 0.001)
	if caixa.size.y > fino * 2.4:
		return -45.0
	return 0.0


## Onde a câmera olha e quanto mostra (metros na altura da foto) para a caixa caber inteira, vista
## deste giro e desta inclinação, com a peça girada por "b": [alvo, zoom].
static func enquadrar(caixa: AABB, giro: float, inclinacao: float, b := Basis()) -> Array:
	var g := deg_to_rad(giro)
	var i := deg_to_rad(clampf(inclinacao, -80.0, 89.9))
	var z := Vector3(sin(g) * cos(i), sin(i), cos(g) * cos(i))
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x)
	var c := b * caixa.get_center()
	var u := Vector2(INF, -INF)
	var v := Vector2(INF, -INF)
	for k in 8:
		var d := b * caixa.get_endpoint(k) - c
		u = Vector2(minf(u.x, d.dot(x)), maxf(u.y, d.dot(x)))
		v = Vector2(minf(v.x, d.dot(y)), maxf(v.y, d.dot(y)))
	var alvo := c + x * (u.x + u.y) * 0.5 + y * (v.x + v.y) * 0.5
	return [alvo, maxf(maxf(u.y - u.x, v.y - v.x) * 1.14, 0.05)]


func _montar() -> void:
	if _vp:
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(LADO * 2, LADO * 2)
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_vista = CowVistaMundo.new()
	_vista.projeto = projeto
	_vista.luz_de_estudio = true
	_vista.orbita_livre = true
	_vista.hora = 11.0
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp.add_child(_vista)
	_vista.position = Vector2.ZERO
	_vista.size = Vector2(LADO * 2, LADO * 2)


func _terminar() -> void:
	var p := _atual
	_atual = {}
	var img := _vp.get_texture().get_image()
	var dados := _vista._tela.get_texture().get_image() if _vista._tela else null
	_vista.sincronizar([])
	if img == null or img.is_empty() or dados == null or dados.is_empty():
		_guardar(p, null)
		return
	img.convert(Image.FORMAT_RGBA8)
	dados.convert(Image.FORMAT_RGBA8)
	if dados.get_size() != img.get_size():
		dados.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_NEAREST)
	# o que não é a peça (o vermelho do passo de dados abaixo de 60: nenhum material) fica transparente
	var px := img.get_data()
	var dd := dados.get_data()
	for i in range(0, px.size(), 4):
		if dd[i] < 60:
			px[i] = 0
			px[i + 1] = 0
			px[i + 2] = 0
			px[i + 3] = 0
	var limpa := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px)
	limpa.resize(LADO, LADO, Image.INTERPOLATE_BILINEAR)
	_guardar(p, ImageTexture.create_from_image(limpa))


func _guardar(p: Dictionary, t: Texture2D) -> void:
	var chave := str(p.get("chave", ""))
	if chave != "":
		_feitas[chave] = t if t else false
		_pedidas.erase(chave)
	var pronto: Variant = p.get("pronto")
	if pronto is Callable and (pronto as Callable).is_valid():
		(pronto as Callable).call(t)
