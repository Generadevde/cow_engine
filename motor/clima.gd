class_name CowClima
## Climas: chuva, neve, neblina, tempestade... Cada clima é luz e ar (cor da luz, névoa, efeito no ar), um
## som de fundo e quanto tempo dura (horas do jogo). Cada bioma diz quais acontecem nele e com que chance
## ("climas": [{"clima", "chance", "estacoes"}], clima "" = tempo limpo; "estacoes" = "Inverno, Outono": só
## nessas estações, vazio = em todas); nos lugares sem bioma vale a lista do Mundo.
## O jogo sorteia o próximo quando o de agora acaba, ou quando quem a câmera segue vai para onde ele
## não acontece. As regras mandam com "Mudar clima" e ficam sabendo com "Ao mudar o clima".
##
## Clima: {"id", "nome", "luz", "luz_forca", "nevoa", "nevoa_cor", "efeito_ar", "som", "horas_min", "horas_max",
## "propriedades", "vento", "chuva"} (vento: 0 calmo, 1 forte, 1.5 vendaval; balança o capim, as folhas e os
## panos. chuva: 0 a 1; o chão fica molhado e mais escuro, e a água ganha os anéis das gotas)

const HORAS_LIMPO := Vector2(2.0, 6.0)  ## quanto dura o tempo limpo (horas do jogo)


static func novo(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "luz": "#ffffff", "luz_forca": 0.0, "nevoa": 0.0, "nevoa_cor": "#b8c4cc", "efeito_ar": "", "som": "",
		"horas_min": 1.0, "horas_max": 4.0, "propriedades": {}}


## Climas para começar. "efeito" é o efeito pronto (CowEfeito.PRONTOS) que combina com ele, se houver.
static func exemplos() -> Array:
	var c := novo("chuva", "Chuva")
	c.merge({"luz": "#8fa0b8", "luz_forca": 0.35, "nevoa": 0.25, "nevoa_cor": "#7d8a99", "efeito_ar": "Chuva", "horas_min": 1.0, "horas_max": 3.0, "vento": 0.6, "chuva": 0.7}, true)
	var n := novo("neve", "Neve caindo")
	n.merge({"luz": "#e8f0ff", "luz_forca": 0.2, "nevoa": 0.35, "nevoa_cor": "#dfe6ee", "horas_min": 2.0, "horas_max": 5.0, "vento": 0.4}, true)
	var b := novo("neblina", "Neblina")
	b.merge({"nevoa": 0.6, "nevoa_cor": "#c8ced4", "horas_min": 1.0, "horas_max": 2.0, "nevoa_baixa": 0.45, "saturacao": 0.8}, true)
	var t := novo("tempestade", "Tempestade")
	t.merge({"luz": "#5a6680", "luz_forca": 0.5, "nevoa": 0.35, "nevoa_cor": "#56606e", "efeito_ar": "Chuva", "horas_min": 0.5, "horas_max": 1.5, "vento": 1.2, "chuva": 1.0, "saturacao": 0.7, "contraste": 1.15, "temperatura": -0.3, "vinheta": 0.35}, true)
	return [c, n, b, t]


## O id de um clima pelo id ou pelo nome ("" se não achou).
static func achar(projeto: CowProjeto, texto: String) -> String:
	if texto == "":
		return ""
	if projeto.climas.has(texto):
		return texto
	var s := Catalogo.simples(texto)
	for k: String in projeto.climas:
		if Catalogo.simples(str(projeto.climas[k].get("nome", ""))) == s:
			return k
	return ""


static func nome(projeto: CowProjeto, id: String) -> String:
	return str(projeto.climas.get(id, {}).get("nome", "limpo" if id == "" else id))


## Os climas possíveis onde está quem a câmera segue: os do bioma de lá, ou os do Mundo.
static func chances_aqui(sim: CowSim) -> Array:
	var s: Variant = sim.camera.get("seguir")
	if sim.terreno != null and s is CowEntidade and (s.props.get("posicao") is Vector3):
		var p: Vector3 = s.props["posicao"]
		var b: Dictionary = sim.projeto.biomas.get(sim.terreno.bioma_em(p.x, p.z), {})
		if not b.is_empty() and not (b.get("climas", []) as Array).is_empty():
			return b["climas"]
	return sim.projeto.mundos.get(sim.mundo_id, {}).get("climas", [])


## Se esta linha da lista vale na estação de agora ("estacoes" vazio = todas).
static func na_estacao(sim: CowSim, c: Dictionary) -> bool:
	var est := str(c.get("estacoes", "")).strip_edges()
	if est == "":
		return true
	var agora := Catalogo.simples(sim.estacao())
	for e: String in est.split(","):
		if Catalogo.simples(e.strip_edges()) == agora:
			return true
	return false


## Um clima da lista, pela chance de cada um ("" = limpo), só os desta estação.
static func sortear(sim: CowSim, lista: Array) -> String:
	var total := 0.0
	for c: Dictionary in lista:
		if na_estacao(sim, c):
			total += maxf(float(c.get("chance", 1.0)), 0.0)
	if total <= 0.0:
		return ""
	var x := sim.rng.randf() * total
	for c2: Dictionary in lista:
		if not na_estacao(sim, c2):
			continue
		x -= maxf(float(c2.get("chance", 1.0)), 0.0)
		if x <= 0.0:
			return achar(sim.projeto, str(c2.get("clima", "")))
	return ""


## Pode acontecer aqui?
static func pode(sim: CowSim, lista: Array, id: String) -> bool:
	if id == "":
		return true
	for c: Dictionary in lista:
		if achar(sim.projeto, str(c.get("clima", ""))) == id and float(c.get("chance", 1.0)) > 0.0 and na_estacao(sim, c):
			return true
	return false


## Uma vez por segundo: troca quando acaba, ou quando o de agora não acontece aqui (se não foi uma regra).
static func passo(sim: CowSim) -> void:
	var lista := chances_aqui(sim)
	var acabou := sim.tempo >= sim.clima_ate
	if not acabou and not sim.clima_regra and not pode(sim, lista, sim.clima):
		acabou = true
	if not acabou:
		return
	var novo_id := sortear(sim, lista) if not lista.is_empty() else ""
	sim.mudar_clima(novo_id, duracao(sim, novo_id), false)


## Quanto dura (segundos do jogo), sorteado entre o mínimo e o máximo do clima.
static func duracao(sim: CowSim, id: String) -> float:
	var sph := float(sim.projeto.calendario["segundos_por_hora"])
	var c: Dictionary = sim.projeto.climas.get(id, {})
	var a := float(c.get("horas_min", HORAS_LIMPO.x)) if not c.is_empty() else HORAS_LIMPO.x
	var b := float(c.get("horas_max", HORAS_LIMPO.y)) if not c.is_empty() else HORAS_LIMPO.y
	return sim.rng.randf_range(minf(a, b), maxf(a, b)) * sph


## A luz e o ar de um lugar com um clima por cima (no formato do bioma, para CowBioma.ar_normal):
## a cor da luz do clima manda se ele tem força; a névoa maior ganha; o efeito do clima, se tiver.
static func juntar(lugar: Dictionary, clima: Dictionary) -> Dictionary:
	if clima.is_empty():
		return lugar
	var r := lugar.duplicate()
	if float(clima.get("luz_forca", 0.0)) > 0.0:
		r["luz"] = clima.get("luz", "#ffffff")
		r["luz_forca"] = clima["luz_forca"]
	if float(clima.get("nevoa", 0.0)) >= float(lugar.get("nevoa", 0.0)):
		r["nevoa"] = clima.get("nevoa", 0.0)
		r["nevoa_cor"] = clima.get("nevoa_cor", "#b8c4cc")
	if str(clima.get("efeito_ar", "")) != "":
		r["efeito_ar"] = clima["efeito_ar"]
	if clima.has("vento") and float(clima["vento"]) >= float(lugar.get("vento", 0.0)):
		r["vento"] = clima["vento"]
	if clima.has("chuva"):
		r["chuva"] = clima["chuva"]
	for k: String in CowBioma.COR_CENA:
		if clima.has(k):
			r[k] = clima[k]
	return r
