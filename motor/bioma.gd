class_name CowBioma
## Biomas: tipos de lugar que você inventa (floresta, deserto, pântano, Floresta Temporal...). Cada um tem
## chão, relevo, clima (temperatura e umidade), vegetação, criaturas que aparecem perto do jogador (de dia,
## de noite ou sempre), som de fundo e propriedades suas. Nada é fixo: as regras leem o bioma de um lugar
## ("Bioma em") e as propriedades dele ("Valor do bioma"), e "Ao entrar num bioma" avisa quem anda.
##
## Um bioma: {"id", "nome", "cor" (no mapa), "chao" (tipo de chão), "temperatura", "umidade" (0 a 1: onde ele
## nasce no clima), "relevo": {"altura", "variacao", "escala"}, "vegetacao": [{"modelo", "por_100m2", "chao"}],
## "criaturas": [{"modelo", "quantas", "quando": "sempre"|"dia"|"noite"}], "som", "propriedades": {nome: valor}}
##
## Gerar com biomas ("Gerar biomas", caixinha de Terreno): o clima muda devagar pelo mundo (dois ruídos);
## cada casa fica com o bioma de clima mais parecido; o relevo mistura o dos dois biomas mais perto (sem
## degrau na borda); a vegetação nasce pela chance de cada uma. Tudo pelo lugar no mundo: regiões de um
## mundo aberto geradas separadas se encaixam.

const QUANDO := ["sempre", "dia", "noite"]
const ESCALA_CLIMA := 160.0  ## de quantos em quantos metros o clima muda


static func novo(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "cor": "#4f8a4b", "chao": 0, "temperatura": 0.5, "umidade": 0.5,
		"relevo": {"altura": 0.0, "variacao": 1.5, "escala": 30.0}, "vegetacao": [], "criaturas": [], "som": "", "propriedades": {},
		"luz": "#ffffff", "luz_forca": 0.0, "nevoa": 0.0, "nevoa_cor": "#b8c4cc", "efeito_ar": ""}


## Biomas prontos para começar (você muda tudo depois).
static func exemplos() -> Array:
	var f := novo("floresta", "Floresta")
	f["temperatura"] = 0.55
	f["umidade"] = 0.7
	f["chao"] = 5
	f["cor"] = "#2f6b3a"
	f["relevo"] = {"altura": 0.5, "variacao": 2.5, "escala": 28.0}
	f["luz"] = "#c8eab0"
	f["luz_forca"] = 0.25
	f["nevoa"] = 0.08
	var c := novo("campo", "Campo")
	c["temperatura"] = 0.5
	c["umidade"] = 0.4
	c["chao"] = 0
	c["cor"] = "#7fb05a"
	c["relevo"] = {"altura": 0.0, "variacao": 1.0, "escala": 40.0}
	var d := novo("deserto", "Deserto")
	d["temperatura"] = 0.9
	d["umidade"] = 0.1
	d["chao"] = 2
	d["cor"] = "#d9c58c"
	d["relevo"] = {"altura": 0.3, "variacao": 1.8, "escala": 22.0}
	d["luz"] = "#ffd9a0"
	d["luz_forca"] = 0.3
	d["nevoa"] = 0.12
	d["nevoa_cor"] = "#e8d3a8"
	var m := novo("montanha", "Montanha")
	m["temperatura"] = 0.15
	m["umidade"] = 0.45
	m["chao"] = 3
	m["cor"] = "#7a8089"
	m["relevo"] = {"altura": 4.0, "variacao": 6.0, "escala": 24.0}
	m["nevoa"] = 0.18
	var n := novo("neve", "Neve")
	n["temperatura"] = 0.0
	n["umidade"] = 0.6
	n["chao"] = 6
	n["cor"] = "#e6ecf0"
	n["relevo"] = {"altura": 2.0, "variacao": 3.0, "escala": 30.0}
	n["luz"] = "#dfe9ff"
	n["luz_forca"] = 0.25
	n["nevoa"] = 0.25
	n["nevoa_cor"] = "#e6ecf0"
	return [f, c, d, m, n]


static func achar(projeto: CowProjeto, texto: String) -> String:
	if texto == "":
		return ""
	if projeto.biomas.has(texto):
		return texto
	for k: String in projeto.biomas:
		if Catalogo.simples(str(projeto.biomas[k].get("nome", ""))) == Catalogo.simples(texto):
			return k
	return ""


# --- clima e escolha ------------------------------------------------------------------------------

static var _ruidos := {}
static var _trava := Mutex.new()


static func _ruido(semente: int, escala: float) -> FastNoiseLite:
	var k := Vector2i(semente, int(escala * 10.0))
	_trava.lock()
	var r: FastNoiseLite = _ruidos.get(k)
	if r == null:
		r = FastNoiseLite.new()
		r.seed = semente
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.fractal_octaves = 3
		r.frequency = 1.0 / maxf(escala, 0.01)
		_ruidos[k] = r
	_trava.unlock()
	return r


## O clima num ponto: (temperatura, umidade), de 0 a 1.
static func clima(semente: int, x: float, z: float) -> Vector2:
	var t := _ruido(semente + 101, ESCALA_CLIMA).get_noise_2d(x, z) * 0.75 + 0.5
	var u := _ruido(semente + 202, ESCALA_CLIMA).get_noise_2d(x, z) * 0.75 + 0.5
	return Vector2(clampf(t, 0.0, 1.0), clampf(u, 0.0, 1.0))


## Os dois biomas de clima mais parecido: [id1, peso1, id2, peso2] (pesos somam 1).
static func escolher(lista: Array, c: Vector2) -> Array:
	var melhor := ""
	var d1 := INF
	var segundo := ""
	var d2 := INF
	for b: Dictionary in lista:
		var d := c.distance_squared_to(Vector2(float(b.get("temperatura", 0.5)), float(b.get("umidade", 0.5))))
		if d < d1:
			segundo = melhor
			d2 = d1
			melhor = str(b["id"])
			d1 = d
		elif d < d2:
			segundo = str(b["id"])
			d2 = d
	if segundo == "":
		return [melhor, 1.0, melhor, 0.0]
	var a := sqrt(d1)
	var b2 := sqrt(d2)
	# perto da borda (as duas distâncias parecidas) os dois pesam quase igual
	var w := clampf(0.5 + (b2 - a) / maxf(b2 + a, 0.0001) * 2.0, 0.5, 1.0)
	return [melhor, w, segundo, 1.0 - w]


# --- gerar ----------------------------------------------------------------------------------------

## Pinta o chão, o relevo e o bioma de cada casa da área e põe a vegetação. Devolve quantas coisas nasceram.
static func gerar(sim: CowSim, area: Rect2, semente: int) -> int:
	var t := sim.terreno
	var projeto := sim.projeto
	if t == null or projeto.biomas.is_empty():
		return 0
	var lista: Array = projeto.biomas.values()
	var por_id := projeto.biomas
	var ret := Rect2(t.canto, Vector2(t.lado(), t.lado()))
	if area.size != Vector2.ZERO:
		ret = ret.intersection(area)
	var i0 := clampi(floori((ret.position.x - t.canto.x) / t.cel), 0, t.n)
	var j0 := clampi(floori((ret.position.y - t.canto.y) / t.cel), 0, t.n)
	var i1 := clampi(ceili((ret.end.x - t.canto.x) / t.cel), 0, t.n)
	var j1 := clampi(ceili((ret.end.y - t.canto.y) / t.cel), 0, t.n)
	# relevo nos cantos (mistura dos dois biomas mais perto)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := t.ponto_de(i, j)
			var e := escolher(lista, clima(semente, p.x, p.y))
			t.alturas[j * (t.n + 1) + i] = _altura(por_id[e[0]], semente, p) * float(e[1]) + (_altura(por_id[e[2]], semente, p) * float(e[3]) if float(e[3]) > 0.0 else 0.0)
	# chão, bioma e vegetação nas casas
	var nasceram := 0
	for j in range(j0, j1):
		for i in range(i0, i1):
			if sim.cancelar:
				sim.abortado = true
				return nasceram
			var p2 := t.ponto_de(i + 0.5, j + 0.5)
			var e2 := escolher(lista, clima(semente, p2.x, p2.y))
			var b: Dictionary = por_id[e2[0]]
			var k := j * t.n + i
			t.chao[k] = clampi(int(b.get("chao", 0)), 0, CowTerreno.TIPOS.size() - 1)
			t.bioma[k] = t.codigo_bioma(str(b["id"]))
			if t.chao[k] == CowTerreno.AGUA:
				continue
			var veg: Array = b.get("vegetacao", [])
			for q in veg.size():
				var v: Dictionary = veg[q]
				var so := int(v.get("chao", -1))
				if so >= 0 and so != t.chao[k]:
					continue
				# sorteio preso ao lugar no mundo (regiões geradas separadas dão o mesmo)
				var cw := Vector2i(floori(p2.x / t.cel), floori(p2.y / t.cel))
				var rng := RandomNumberGenerator.new()
				rng.seed = hash([semente, cw.x, cw.y, q])
				if rng.randf() < float(v.get("por_100m2", 1.0)) / 100.0 * t.cel * t.cel:
					var mid := projeto.resolver_modelo(str(v.get("modelo", "")))
					if mid != "":
						var jit := Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * t.cel
						sim.criar(mid, {"posicao": Vector3(p2.x + jit.x, 0, p2.y + jit.y), "giro": rng.randf_range(0.0, 360.0)})
						nasceram += 1
	sim.terreno_versao += 1
	return nasceram


static func _altura(b: Dictionary, semente: int, p: Vector2) -> float:
	var r: Dictionary = b.get("relevo", {})
	var esc := maxf(float(r.get("escala", 30.0)), 1.0)
	return float(r.get("altura", 0.0)) + _ruido(semente + 303, esc).get_noise_2d(p.x, p.y) * float(r.get("variacao", 1.5))


## Pinta um bioma num círculo (o chão dele junto).
static func pintar(projeto: CowProjeto, t: CowTerreno, centro: Vector3, raio: float, id: String) -> void:
	var b: Dictionary = projeto.biomas.get(id, {})
	for j in t.n:
		for i in t.n:
			var p := t.ponto_de(i + 0.5, j + 0.5)
			if p.distance_to(Vector2(centro.x, centro.z)) <= raio:
				t.bioma[j * t.n + i] = t.codigo_bioma(id) if not b.is_empty() else 0
				if not b.is_empty():
					t.chao[j * t.n + i] = clampi(int(b.get("chao", 0)), 0, CowTerreno.TIPOS.size() - 1)


# --- no jogo: criaturas que aparecem perto do jogador ----------------------------------------------

## A cada poucos segundos: no bioma de quem a câmera segue, faz aparecer as criaturas que faltam (longe o
## bastante para não brotar na frente dele) e tira as que não são da hora (as da noite, de dia) ou que
## ficaram muito longe.
static func povoar(sim: CowSim) -> void:
	var t := sim.terreno
	var s: Variant = sim.camera.get("seguir")
	if t == null or sim.projeto.biomas.is_empty() or not (s is CowEntidade) or not (s.props.get("posicao") is Vector3):
		return
	var pos: Vector3 = s.props["posicao"]
	var aqui := t.bioma_em(pos.x, pos.z)
	var hora := sim.hora()
	var noite := hora < 6 or hora >= 19
	# quem já apareceu: tira o que não é da hora ou ficou longe
	var contagem := {}
	var tirar: Array = []
	for e: CowEntidade in sim.entidades.values():
		var de: Variant = e.props.get("do_bioma")
		if not (de is String) or de == "":
			continue
		var p: Variant = e.props.get("posicao")
		var longe: bool = p is Vector3 and (p as Vector3).distance_to(pos) > 70.0
		var b: Dictionary = sim.projeto.biomas.get(de, {})
		var hora_certa := true
		for c: Dictionary in b.get("criaturas", []):
			if sim.projeto.resolver_modelo(str(c.get("modelo", ""))) == e.modelo:
				hora_certa = _na_hora(str(c.get("quando", "sempre")), noite)
		if longe or not hora_certa:
			if not (p is Vector3) or (p as Vector3).distance_to(pos) > 25.0:  # some longe da vista
				tirar.append(e)
			continue
		var ch := str(de) + "|" + e.modelo
		contagem[ch] = int(contagem.get(ch, 0)) + 1
	if not tirar.is_empty():
		sim.adormecer_lista(tirar)
	if aqui == "":
		return
	var bio: Dictionary = sim.projeto.biomas.get(aqui, {})
	for c2: Dictionary in bio.get("criaturas", []):
		if not _na_hora(str(c2.get("quando", "sempre")), noite):
			continue
		var mid := sim.projeto.resolver_modelo(str(c2.get("modelo", "")))
		if mid == "":
			continue
		if int(contagem.get(aqui + "|" + mid, 0)) >= int(c2.get("quantas", 2)):
			continue
		# um lugar do mesmo bioma, entre 18 e 35 m (uma por vez)
		for tentativa in 8:
			var ang := sim.rng.randf() * TAU
			var dist := sim.rng.randf_range(18.0, 35.0)
			var pt := pos + Vector3(cos(ang), 0, sin(ang)) * dist
			if t.dentro(pt.x, pt.z) and t.bioma_em(pt.x, pt.z) == aqui and t.tipo_em(pt.x, pt.z) != CowTerreno.AGUA and sim.livre(null, pt):
				sim.criar(mid, {"posicao": Vector3(pt.x, 0, pt.z), "do_bioma": aqui, "giro": sim.rng.randf_range(0.0, 360.0)})
				break


static func _na_hora(quando: String, noite: bool) -> bool:
	match quando:
		"dia":
			return not noite
		"noite":
			return noite
	return true


# --- luz e ar ------------------------------------------------------------------------------------

## A luz e o ar sem nada: luz branca, sem névoa, sem efeito.
static func ar_normal(d: Dictionary = {}) -> Dictionary:
	return {
		"cor": Color.from_string(str(d.get("luz", "#ffffff")), Color.WHITE),
		"forca": clampf(float(d.get("luz_forca", 0.0)), 0.0, 1.0),
		"nevoa": clampf(float(d.get("nevoa", 0.0)), 0.0, 1.0),
		"cor_nevoa": Color.from_string(str(d.get("nevoa_cor", "#b8c4cc")), Color(0.72, 0.77, 0.8)),
		"efeito": str(d.get("efeito_ar", "")),
		"vento": clampf(float(d.get("vento", 0.3)), 0.0, 1.5),
		"vento_dir": float(d.get("vento_dir", 20.0)),
		"chuva": clampf(float(d.get("chuva", 0.0)), 0.0, 1.0),
		# a cor da cena (como num filme): exposição, temperatura (-1 frio, 1 quente), saturação, contraste,
		# vinheta (escurece os cantos) e névoa baixa (perto do chão, até "nevoa_baixa_altura" metros)
		"exposicao": clampf(float(d.get("exposicao", 1.0)), 0.2, 3.0),
		"temperatura": clampf(float(d.get("temperatura", 0.0)), -1.0, 1.0),
		"saturacao": clampf(float(d.get("saturacao", 1.0)), 0.0, 2.0),
		"contraste": clampf(float(d.get("contraste", 1.0)), 0.3, 2.0),
		"vinheta": clampf(float(d.get("vinheta", 0.15)), 0.0, 1.0),
		"nevoa_baixa": clampf(float(d.get("nevoa_baixa", 0.0)), 0.0, 1.0),
		"nevoa_baixa_altura": clampf(float(d.get("nevoa_baixa_altura", 1.5)), 0.2, 20.0),
	}


## A luz e o ar do bioma onde está quem a câmera segue ({} se não tem bioma).
static func ar_aqui(sim: CowSim) -> Dictionary:
	var s: Variant = sim.camera.get("seguir")
	if sim.terreno == null or sim.projeto.biomas.is_empty() or not (s is CowEntidade) or not (s.props.get("posicao") is Vector3):
		return {}
	var p: Vector3 = s.props["posicao"]
	return sim.projeto.biomas.get(sim.terreno.bioma_em(p.x, p.z), {})


## No meio do caminho entre duas (t de 0 a 1). O efeito troca na metade.
static func ar_misturar(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	return {
		"cor": (a["cor"] as Color).lerp(b["cor"], t),
		"forca": lerpf(a["forca"], b["forca"], t),
		"nevoa": lerpf(a["nevoa"], b["nevoa"], t),
		"cor_nevoa": (a["cor_nevoa"] as Color).lerp(b["cor_nevoa"], t),
		"efeito": b["efeito"] if t >= 0.5 else a["efeito"],
		"vento": lerpf(float(a.get("vento", 0.3)), float(b.get("vento", 0.3)), t),
		"vento_dir": rad_to_deg(lerp_angle(deg_to_rad(float(a.get("vento_dir", 20.0))), deg_to_rad(float(b.get("vento_dir", 20.0))), t)),
		"chuva": lerpf(float(a.get("chuva", 0.0)), float(b.get("chuva", 0.0)), t),
		"exposicao": lerpf(float(a.get("exposicao", 1.0)), float(b.get("exposicao", 1.0)), t),
		"temperatura": lerpf(float(a.get("temperatura", 0.0)), float(b.get("temperatura", 0.0)), t),
		"saturacao": lerpf(float(a.get("saturacao", 1.0)), float(b.get("saturacao", 1.0)), t),
		"contraste": lerpf(float(a.get("contraste", 1.0)), float(b.get("contraste", 1.0)), t),
		"vinheta": lerpf(float(a.get("vinheta", 0.15)), float(b.get("vinheta", 0.15)), t),
		"nevoa_baixa": lerpf(float(a.get("nevoa_baixa", 0.0)), float(b.get("nevoa_baixa", 0.0)), t),
		"nevoa_baixa_altura": lerpf(float(a.get("nevoa_baixa_altura", 1.5)), float(b.get("nevoa_baixa_altura", 1.5)), t),
	}


## Os campos da cor da cena (bioma, clima e a caixinha "Cor da cena"), com o padrão de cada um.
const COR_CENA := {"exposicao": 1.0, "temperatura": 0.0, "saturacao": 1.0, "contraste": 1.0, "vinheta": 0.15, "nevoa_baixa": 0.0, "nevoa_baixa_altura": 1.5}
