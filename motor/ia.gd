class_name CowIA
extends RefCounted
## A parte das mentes que roda no jogo (veja CowMente): necessidades e emoções mudando com o tempo,
## percepção (ver e ouvir), decisão (pontuação aqui; árvore, estados e plano em CowDecisao), memórias
## e crenças, relações, reputação, grupos, ordens e aprendizado.
## Tudo fica em e.ia (de qualquer entidade, com mente ou não):
##   {"prox", "ult", "desde", "ligada", "pts": {comportamento: nota}, "vistos": {id: ent},
##    "mem": {assunto: {"valor", "quando", "ate", "imp" (importância), "cert" (certeza: 1 = viu, menos =
##    ouviu dizer), "fonte" (id de quem contou, -1 = ela mesma)}}, "rel": {id: {tipo: valor}},
##    "grupos": {nome: true}, "apr": {comportamento: quanto aprendeu}, "sinais": {nome: quando},
##    "hist": [[quando, o que decidiu e por quê]], "acao", "bt", "vis", "fsm", "gp" (CowDecisao)}

const REL_MIN := -100.0
const REL_MAX := 100.0


static func dados(e: CowEntidade) -> Dictionary:
	if e.ia.is_empty():
		e.ia = {"prox": 0.0, "ult": 0.0, "desde": 0.0, "ligada": true, "pts": {}, "vistos": {}, "mem": {}, "rel": {}, "grupos": {}, "apr": {},
			"sinais": {}, "hist": [], "bt": {}, "vis": {}}
	return e.ia


## Uma entidade com mente nasceu: as propriedades da mente ganham o valor do começo (traços ao acaso
## entre "de" e "até"). O que veio escrito na entidade (no mundo ou na criação) continua valendo.
static func nascer(sim: CowSim, e: CowEntidade, m: Dictionary, escritas: Dictionary) -> void:
	var d := dados(e)
	for x: Dictionary in m.get("necessidades", []):
		if not escritas.has(x["nome"]):
			e.props[x["nome"]] = float(x.get("inicio", 0.0))
	for x: Dictionary in m.get("tracos", []):
		if not escritas.has(x["nome"]):
			e.props[x["nome"]] = snappedf(sim.rng.randf_range(float(x.get("de", 0.0)), float(x.get("ate", 100.0))), 0.1)
	for x: Dictionary in m.get("emocoes", []):
		if not escritas.has(x["nome"]):
			e.props[x["nome"]] = float(x.get("repouso", 0.0))
	# cada uma pensa num instante diferente, para não pensarem todas no mesmo quadro
	d["prox"] = sim.tempo + sim.rng.randf() * maxf(float(m.get("pensar", 0.5)), 0.05)
	d["ult"] = sim.tempo
	d["desde"] = sim.tempo


static func passo(sim: CowSim) -> void:
	var sph := float(sim.projeto.calendario["segundos_por_hora"])
	var feitas := 0
	for e: CowEntidade in sim._mentes.values():
		var d: Dictionary = e.ia
		if sim.tempo < float(d["prox"]) or not e.viva or sim.pausados.has(e.id):
			continue
		# orçamento: passou do limite deste quadro, ela pensa no próximo
		if sim.ia_por_quadro > 0 and feitas >= sim.ia_por_quadro:
			break
		feitas += 1
		d["_n"] = int(d.get("_n", 0)) + 1  # quantas vezes ela pensou (para medir)
		var m := sim.mente_do(e)
		if m.is_empty():
			continue
		var intervalo := maxf(float(m.get("pensar", 0.5)), 0.05)
		var lv := sim._longe(e)
		d["prox"] = sim.tempo + intervalo * (lv if lv > 1 else 1)
		if lv < 0:  # longe e o modelo diz para parar: nem o tempo passa para ela
			d["ult"] = sim.tempo
			continue
		var horas := (sim.tempo - float(d["ult"])) / sph
		d["ult"] = sim.tempo
		_taxas(sim, e, m, horas)
		perceber(sim, e, m)
		if bool(d.get("ligada", true)) and not _na_cena(sim, e):
			decidir(sim, e, m)


static func _taxas(sim: CowSim, e: CowEntidade, m: Dictionary, horas: float) -> void:
	if horas <= 0.0:
		return
	# no F3 os números que sobem a cada mudança ficam só para o que as regras mudam (senão a fome
	# de todo mundo pisca "+0" o tempo todo)
	var dep := sim.depurar
	sim.depurar = false
	for x: Dictionary in m.get("necessidades", []):
		var v: Variant = e.props.get(x["nome"])
		var atual := float(v) if (v is float or v is int) else float(x.get("inicio", 0.0))
		sim.mudar(e, x["nome"], clampf(atual + float(x.get("por_hora", 0.0)) * horas, float(x.get("min", 0.0)), float(x.get("max", 100.0))))
	for x: Dictionary in m.get("emocoes", []):
		var v2: Variant = e.props.get(x["nome"])
		if v2 is float or v2 is int:
			sim.mudar(e, x["nome"], move_toward(float(v2), float(x.get("repouso", 0.0)), float(x.get("volta_por_hora", 0.0)) * horas))
	sim.depurar = dep
	# esquecer: a importância das lembranças cai com as horas; a de importância 0 some
	var mm: Dictionary = m.get("memoria", {})
	var cai := float(mm.get("esquece_por_hora", 0.0))
	if cai > 0.0 and not e.ia.is_empty():
		var mem: Dictionary = e.ia["mem"]
		for k: String in mem.keys():
			var l: Dictionary = mem[k]
			l["imp"] = float(l.get("imp", 1.0)) - cai * horas
			if float(l["imp"]) <= 0.0:
				mem.erase(k)


## Um ator da cena que está tocando não decide sozinho (a cena manda nele).
static func _na_cena(sim: CowSim, e: CowEntidade) -> bool:
	if sim.cena.is_empty():
		return false
	if not sim.cena.has("_atores"):
		var at := {}
		for a: Dictionary in sim.projeto.cenas.get(sim.cena.get("id", ""), {}).get("acoes", []):
			if str(a.get("quem", "")) != "":
				at[str(a["quem"])] = true
		sim.cena["_atores"] = at
	var atores: Dictionary = sim.cena["_atores"]
	return (e.nome != "" and atores.has(e.nome)) or (atores.has("jogador") and sim.camera.get("seguir") == e)


# --- percepção ---------------------------------------------------------------------------------

## Quem ela vê (no cone da visão, sem parede no meio) ou ouve (perto, de qualquer lado). Dispara
## "Ao perceber alguém" e "Ao perder de vista" nela.
static func perceber(sim: CowSim, e: CowEntidade, m: Dictionary) -> void:
	var d := dados(e)
	var pos: Variant = e.props.get("posicao")
	if not (pos is Vector3):
		return
	var pc: Dictionary = m.get("percepcao", {})
	var ver := float(pc.get("ver", 12.0))
	var ouvir := float(pc.get("ouvir", 4.0))
	var ang := float(pc.get("angulo", 140.0))
	var paredes := bool(pc.get("paredes", true))
	var raio := maxf(ver, ouvir)
	var lista: Array = []
	var modelos: Array = pc.get("percebe", [])
	if modelos.is_empty():
		# sem lista: só quem tem mente e o jogador (árvores e pedras não interessam)
		var jog: Variant = sim.camera.get("seguir")
		for o: CowEntidade in sim.perto(pos, raio, "", e):
			if sim._mentes.has(o.id) or o == jog:
				lista.append(o)
	else:
		var vistos_m := {}
		for md: Variant in modelos:
			var mid := sim.projeto.resolver_modelo(str(md))
			if mid != "" and not vistos_m.has(mid):
				vistos_m[mid] = true
				lista.append_array(sim.perto(pos, raio, mid, e))
	var frente3 := CowOps._frente(e)
	var frente := Vector2(frente3.x, frente3.z)
	var lembra := bool(pc.get("lembrar", false))
	var agora := {}
	var antes: Dictionary = d["vistos"]
	var solidos: Array = []  # os sólidos por perto, juntados uma vez só (não para cada um que ela vê)
	if paredes and ver > ouvir and not lista.is_empty():
		solidos = sim.perto_solidos(pos, ver + 12.0, e)
	for o: CowEntidade in lista:
		if agora.has(o.id):
			continue
		var p: Vector3 = o.props["posicao"]
		var v := Vector2(p.x - pos.x, p.z - pos.z)
		var dist := v.length()
		var sentido := ""
		if dist <= ouvir:
			sentido = "ouvir"
		elif dist <= ver and (ang >= 359.0 or dist < 0.01 or absf(rad_to_deg(frente.angle_to(v))) <= ang * 0.5):
			if solidos.is_empty() or _livre_entre(sim, solidos, o, pos, p):
				sentido = "ver"
		if sentido == "":
			continue
		agora[o.id] = o
		if lembra:
			# o que ela viu: onde e quando (o lugar é o daquela hora; ele pode ter saído de lá)
			var nm := str(sim.projeto.modelos.get(o.modelo, {}).get("nome", o.modelo))
			lembrar(sim, e, "viu " + nm, p, float(pc.get("lembrar_por", 0.0)), float(pc.get("lembrar_imp", 1.0)))
			(d["mem"]["viu " + nm] as Dictionary)["quem"] = o
		if not antes.has(o.id):
			if bool(pc.get("reagir", true)):
				d["prox"] = minf(float(d["prox"]), sim.tempo)  # alguém novo: pensa já, sem esperar a vez
			if e.ouvintes.has("_perceber"):
				sim._fila.append(["_perceber", {"quem": o, "sentido": sentido, "metros": dist}, e, sim._geracao + 1])
	for id: int in antes:
		if not agora.has(id) and e.ouvintes.has("_perder"):
			sim._fila.append(["_perder", {"quem": antes[id]}, e, sim._geracao + 1])
	d["vistos"] = agora


## Nenhum sólido (parede, porta fechada, coisa "solido") entre os olhos dela e o outro.
static func linha_livre(sim: CowSim, e: CowEntidade, alvo: CowEntidade, a: Vector3, b: Vector3) -> bool:
	var solidos: Array = []
	solidos = sim.perto_solidos((a + b) * 0.5, a.distance_to(b) * 0.5 + 12.0, e)
	return solidos.is_empty() or _livre_entre(sim, solidos, alvo, a, b)


static func _livre_entre(sim: CowSim, solidos: Array, alvo: CowEntidade, a: Vector3, b: Vector3) -> bool:
	var olhos := 1.2
	var n := int(ceil(a.distance_to(b) / 0.25))
	for k in range(1, n):
		var pt := a.lerp(b, float(k) / n)
		for o: CowEntidade in solidos:
			if o == alvo:
				continue
			if sim._volumes.has(o.id):  # parede de caverna, ponte, ilha: pelos cubinhos
				var ch := sim.terreno.altura_em(pt.x, pt.z) if sim.terreno else 0.0
				if CowVolume.bate_entre([sim._faixas_de(o, pt.x, pt.z)], ch + pt.y + olhos, 0.05, 0.0):
					return false
			elif CowConstrucao.bate(o.props, sim.aparencia_de(o), Vector2(pt.x, pt.z), 0.05, pt.y + olhos):
				return false
	return true


static func percebe(e: CowEntidade, alvo: CowEntidade) -> bool:
	return alvo != null and not e.ia.is_empty() and (e.ia["vistos"] as Dictionary).has(alvo.id) and alvo.viva


static func percebidos(sim: CowSim, e: CowEntidade, modelo := "") -> Array:
	if e.ia.is_empty():
		return []
	var mid := sim.projeto.resolver_modelo(modelo) if modelo != "" else ""
	var r: Array = []
	for o: CowEntidade in (e.ia["vistos"] as Dictionary).values():
		if o.viva and (mid == "" or sim.projeto.herda_de(o.modelo, mid)):
			r.append(o)
	return r


# --- decisão -----------------------------------------------------------------------------------

## Dá nota a todos os comportamentos e põe a entidade no estado do melhor. Devolve o escolhido.
static func decidir(sim: CowSim, e: CowEntidade, m: Dictionary) -> String:
	var d := dados(e)
	var atual := str(e.props.get("estado", ""))
	var medidas := {}  # a mesma medida (a distância até o lobo) usada por vários comportamentos: mede uma vez
	if str(m.get("decisao", "pontuacao")) != "pontuacao":
		return CowDecisao.decidir(sim, e, m, medidas)
	var pts := CowMente.pontuar(m, func(c: Dictionary, nome: String) -> float: return _medida(sim, e, c, nome, medidas), d["apr"], atual, sim.rng)
	d["pts"] = pts
	var esc := CowMente.escolher(pts)
	if esc != "" and esc != atual:
		d["desde"] = sim.tempo
		sim.mudar_estado(e, esc)
		if d.has("hist"):
			var nt := float(pts[esc])
			(d["hist"] as Array).append([sim.tempo, "%s (nota %.2f%s)" % [esc, nt, (", antes " + atual) if atual != "" else ""]])
			if (d["hist"] as Array).size() > CowDecisao.HIST_MAX:
				(d["hist"] as Array).pop_front()
	return esc if esc != "" else atual


static func _medida(sim: CowSim, e: CowEntidade, c: Dictionary, nome: String, medidas: Dictionary) -> float:
	var en := str(c.get("entrada", ""))
	if en in ["acaso", "tempo_nele", "sinal", "fim"]:
		return medir(sim, e, c, nome)
	var k := CowMente.chave(c)
	if en == "distancia":
		k += ":%s" % maxf(float(c.get("ate", 15.0)), float(c.get("de", 0.0)))  # o raio da busca vem do "até"
	if not medidas.has(k):
		medidas[k] = medir(sim, e, c, nome)
	return medidas[k]


## O número que uma consideração mede para esta entidade agora.
static func medir(sim: CowSim, e: CowEntidade, c: Dictionary, comportamento := "") -> float:
	var pos: Vector3 = e.props.get("posicao", Vector3.ZERO) if e.props.get("posicao") is Vector3 else Vector3.ZERO
	match str(c.get("entrada", "")):
		"propriedade":
			return _num(sim.ler(e, str(c.get("prop", ""))))
		"distancia":
			var mid := sim.projeto.resolver_modelo(str(c.get("modelo", "")))
			var longe := maxf(float(c.get("ate", 15.0)), float(c.get("de", 0.0)))
			if mid == "":
				return longe
			var o := _mais_perto(sim, e, pos, maxf(longe, 1.0), mid)
			return pos.distance_to(o.props["posicao"]) if o else longe
		"quantos":
			var mid2 := sim.projeto.resolver_modelo(str(c.get("modelo", "")))
			return float(sim.perto(pos, float(c.get("raio", 10.0)), mid2, e).size()) if mid2 != "" else 0.0
		"percebidos":
			return float(percebidos(sim, e, str(c.get("modelo", ""))).size())
		"hora":
			var sph := float(sim.projeto.calendario["segundos_por_hora"])
			return fmod(sim.tempo / sph, float(sim.projeto.calendario["horas_por_dia"]))
		"relacao":
			var mid3 := sim.projeto.resolver_modelo(str(c.get("modelo", "")))
			var o2 := _mais_perto(sim, e, pos, float(c.get("raio", 10.0)), mid3) if mid3 != "" else null
			return relacao(e, o2, str(c.get("tipo", "amizade"))) if o2 else 0.0
		"lembranca":
			var l := lembranca(sim, e, str(c.get("assunto", "")))
			match str(c.get("medida", "há quanto tempo")):
				"valor":
					return _num(l.get("valor")) if not l.is_empty() else 0.0
				"tem":
					return 0.0 if l.is_empty() else 1.0
			return sim.tempo - float(l["quando"]) if not l.is_empty() else 1e9
		"tempo_nele":
			return sim.tempo - float(dados(e)["desde"]) if str(e.props.get("estado", "")) == comportamento else 0.0
		"caixinha":
			var cx := _caixinha(sim, str(c.get("caixinha", "")))
			return _num(sim._calcular_caixinha(cx, e)) if cx != "" else 0.0
		"acaso":
			return sim.rng.randf()
		"sinal":
			var q: Variant = (dados(e)["sinais"] as Dictionary).get(str(c.get("assunto", "")))
			return sim.tempo - float(q) if q != null else 1e9
		"ordem":
			return 1.0 if str(ordem_de(sim, e).get("ordem", "")) == str(c.get("assunto", "")) else 0.0
		"fim":
			var uf: Array = dados(e).get("ult_fim", [])
			if uf.is_empty():
				return 0.0
			var desde := float((dados(e).get("fsm", {}) as Dictionary).get("desde", -INF))
			var quer := str(c.get("assunto", ""))
			var res := "sucesso" if str(uf[1]) == CowDecisao.CERTO else "falha"
			return 1.0 if float(uf[2]) >= desde and (quer == "" or quer == "qualquer" or quer == res) else 0.0
	return 0.0


static func _num(v: Variant) -> float:
	if v is float or v is int:
		return float(v)
	if v is bool:
		return 1.0 if v else 0.0
	return 0.0


static func _caixinha(sim: CowSim, texto: String) -> String:
	return _caixinha_em(sim.projeto, texto)


## O id de uma caixinha pelo id ou pelo nome ("" se não existe).
static func _caixinha_em(projeto: CowProjeto, texto: String) -> String:
	if projeto.caixinhas.has(texto):
		return texto
	var s := Catalogo.simples(texto)
	for k: String in projeto.caixinhas:
		if Catalogo.simples(projeto.caixinhas[k].nome) == s:
			return k
	return ""


static func _mais_perto(sim: CowSim, e: CowEntidade, pos: Vector3, raio: float, mid: String) -> CowEntidade:
	var melhor: CowEntidade = null
	var md := INF
	for o: CowEntidade in sim.perto(pos, raio, mid, e):
		var dd := pos.distance_squared_to(o.props["posicao"])
		if dd < md:
			md = dd
			melhor = o
	return melhor


# --- memória -----------------------------------------------------------------------------------

## Guarda uma lembrança. "por" segundos (0 = para sempre). "imp": importância (as menos importantes
## são esquecidas primeiro quando passa do limite da mente). "cert": certeza (1 = viu com os olhos;
## quem ouviu dizer acredita menos). "fonte": quem contou (null = ela mesma).
static func lembrar(sim: CowSim, e: CowEntidade, assunto: String, valor: Variant, por := 0.0, imp := 1.0, cert := 1.0, fonte: CowEntidade = null) -> void:
	if e == null or assunto == "":
		return
	var mem: Dictionary = dados(e)["mem"]
	mem[assunto] = {"valor": valor, "quando": sim.tempo, "ate": sim.tempo + por if por > 0.0 else INF, "imp": imp, "cert": clampf(cert, 0.0, 1.0), "fonte": fonte.id if fonte else -1}
	var limite := int(float(sim.mente_do(e).get("memoria", {}).get("limite", 0.0))) if sim._mentes.has(e.id) else 0
	if limite > 0 and mem.size() > limite:
		# esquece a menos importante (e, entre iguais, a mais antiga)
		var pior := ""
		var pv := INF
		for k: String in mem:
			if k == assunto:
				continue
			var l: Dictionary = mem[k]
			var v := float(l.get("imp", 1.0)) * 1e6 + float(l["quando"])
			if v < pv:
				pv = v
				pior = k
		mem.erase(pior)


## A lembrança (vazia se não tem ou se já passou).
static func lembranca(sim: CowSim, e: CowEntidade, assunto: String) -> Dictionary:
	if e == null or e.ia.is_empty():
		return {}
	var mem: Dictionary = e.ia["mem"]
	var l: Dictionary = mem.get(assunto, {})
	if l.is_empty():
		return {}
	if sim.tempo > float(l["ate"]):
		mem.erase(assunto)
		return {}
	return l


## Conta uma lembrança para quem está perto (com mente, ou do modelo dado). Cada um passa a lembrar
## (pelo tempo que ainda faltava) e recebe "Ao ficar sabendo". Devolve quantos ouviram.
static func contar(sim: CowSim, quem: CowEntidade, assunto: String, raio: float, modelo := "", confianca := 0.7) -> int:
	var l := lembranca(sim, quem, assunto)
	var pos: Variant = quem.props.get("posicao") if quem else null
	if l.is_empty() or not (pos is Vector3):
		return 0
	var mid := sim.projeto.resolver_modelo(modelo) if modelo != "" else ""
	var n := 0
	for o: CowEntidade in sim.perto(pos, raio, mid, quem):
		if mid == "" and not sim._mentes.has(o.id):
			continue
		var resta := float(l["ate"]) - sim.tempo
		# quem ouve acredita, mas um pouco menos (o que aconteceu × o que ela acha que aconteceu)
		var ja := lembranca(sim, o, assunto)
		if not ja.is_empty() and float(ja.get("cert", 1.0)) > float(l.get("cert", 1.0)) * confianca:
			continue  # ela já sabia melhor
		lembrar(sim, o, assunto, l["valor"], resta if resta < INF else 0.0, float(l.get("imp", 1.0)), float(l.get("cert", 1.0)) * confianca, quem)
		n += 1
		if o.ouvintes.has("_saber"):
			sim._fila.append(["_saber", {"assunto": assunto, "valor": l["valor"], "quem": quem}, o, sim._geracao + 1])
	return n


# --- relações e grupos -------------------------------------------------------------------------

static func relacao(a: CowEntidade, b: CowEntidade, tipo: String) -> float:
	if a == null or b == null or a.ia.is_empty():
		return 0.0
	return float((a.ia["rel"] as Dictionary).get(b.id, {}).get(tipo, 0.0))


static func mudar_relacao(a: CowEntidade, b: CowEntidade, tipo: String, quanto: float, os_dois := false) -> void:
	if a == null or b == null or a == b:
		return
	for par: Array in ([[a, b], [b, a]] if os_dois else [[a, b]]):
		var rel: Dictionary = dados(par[0])["rel"]
		if not rel.has(par[1].id):
			rel[par[1].id] = {}
		rel[par[1].id][tipo] = clampf(float(rel[par[1].id].get(tipo, 0.0)) + quanto, REL_MIN, REL_MAX)


## Quem ela conhece com a relação maior ("mais") ou menor ("menos") neste tipo.
static func preferido(sim: CowSim, e: CowEntidade, tipo: String, mais := true) -> CowEntidade:
	if e == null or e.ia.is_empty():
		return null
	var melhor: CowEntidade = null
	var mv := -INF if mais else INF
	var rel: Dictionary = e.ia["rel"]
	for id: int in rel:
		var o := sim.achar(id)
		if o == null or not (rel[id] as Dictionary).has(tipo):
			continue
		var v := float(rel[id][tipo])
		if (mais and v > mv) or (not mais and v < mv):
			mv = v
			melhor = o
	return melhor


static func entrar_grupo(sim: CowSim, e: CowEntidade, grupo: String) -> void:
	if e == null or grupo == "":
		return
	dados(e)["grupos"][grupo] = true
	if not sim.grupos.has(grupo):
		sim.grupos[grupo] = {}
	sim.grupos[grupo][e.id] = e


static func sair_grupo(sim: CowSim, e: CowEntidade, grupo: String) -> void:
	if e == null:
		return
	if not e.ia.is_empty():
		(e.ia["grupos"] as Dictionary).erase(grupo)
	if sim.grupos.has(grupo):
		sim.grupos[grupo].erase(e.id)
		if sim.grupos[grupo].is_empty():
			sim.grupos.erase(grupo)


static func membros(sim: CowSim, grupo: String) -> Array:
	return (sim.grupos.get(grupo, {}) as Dictionary).values()


## Um passo de bando: junta com o grupo, não encosta nos outros, vira para onde o grupo vira e,
## com alvo, vai para lá junto.
static func bando(sim: CowSim, e: CowEntidade, grupo: String, passo: float, vizinhos: float, separacao: float, alvo: Variant) -> bool:
	var pos: Variant = e.props.get("posicao")
	if not (pos is Vector3):
		return false
	var centro := Vector3.ZERO
	var alinha := Vector3.ZERO
	var afasta := Vector3.ZERO
	var n := 0
	for o: CowEntidade in membros(sim, grupo):
		if o == e or not (o.props.get("posicao") is Vector3):
			continue
		var p: Vector3 = o.props["posicao"]
		var dd := Vector2(p.x - pos.x, p.z - pos.z).length()
		if dd > vizinhos:
			continue
		n += 1
		centro += p
		alinha += CowOps._frente(o)
		if dd < separacao:
			var fora := Vector3(pos.x - p.x, 0, pos.z - p.z)
			afasta += (fora.normalized() if fora.length() > 0.001 else Vector3(sim.rng.randf() - 0.5, 0, sim.rng.randf() - 0.5).normalized()) * (separacao - dd) / maxf(separacao, 0.01)
	var dir := Vector3.ZERO
	if n > 0:
		centro /= n
		var junta := Vector3(centro.x - pos.x, 0, centro.z - pos.z)
		if junta.length() > separacao:
			dir += junta.normalized()
		dir += Vector3(alinha.x, 0, alinha.z).normalized() * 0.5
		dir += afasta * 2.0
	if alvo is Vector3 or alvo is CowEntidade:
		var ap: Vector3 = alvo if alvo is Vector3 else (alvo as CowEntidade).props.get("posicao", pos)
		var va := Vector3(ap.x - pos.x, 0, ap.z - pos.z)
		if va.length() > 0.3:
			dir += va.normalized() * 1.5
	if dir.length() < 0.05:
		return false
	dir = dir.normalized()
	sim.mudar(e, "posicao", sim.mover_sem_atravessar(e, pos, pos + dir * passo))
	sim.mudar(e, "giro", rad_to_deg(atan2(dir.x, dir.z)))
	return true



# --- sinais, ordens, líderes e reputação ---------------------------------------------------------

## Avisa a mente de algo (barulho, foi atacada, ordem): as condições "sinal" veem há quanto tempo, e
## ela pensa já.
static func sinal(sim: CowSim, e: CowEntidade, nome: String) -> void:
	if e == null or nome == "":
		return
	var d := dados(e)
	(d["sinais"] as Dictionary)[nome] = sim.tempo
	d["prox"] = minf(float(d.get("prox", 0.0)), sim.tempo)


## Uma ordem para o grupo todo (atacar, voltar, colher): fica valendo até outra. Cada membro recebe o
## sinal "ordem" e pensa já.
static func dar_ordem(sim: CowSim, grupo: String, ordem: String, alvo: Variant = null, de: CowEntidade = null) -> int:
	if grupo == "":
		return 0
	sim.ordens[grupo] = {"ordem": ordem, "alvo": alvo, "de": de.id if de else -1, "quando": sim.tempo}
	var n := 0
	for o: CowEntidade in membros(sim, grupo):
		sinal(sim, o, "ordem")
		n += 1
	return n


## A ordem que vale para ela (do grupo mais recente que deu ordem). Vazio se nenhuma.
static func ordem_de(sim: CowSim, e: CowEntidade) -> Dictionary:
	if e == null or e.ia.is_empty():
		return {}
	var melhor := {}
	for g: String in e.ia["grupos"]:
		var o: Dictionary = sim.ordens.get(g, {})
		if not o.is_empty() and (melhor.is_empty() or float(o["quando"]) > float(melhor["quando"])):
			melhor = o.duplicate()
			melhor["grupo"] = g
	return melhor


## Quem manda no grupo: o escolhido, ou (sem escolha) o primeiro membro.
static func lider(sim: CowSim, grupo: String) -> CowEntidade:
	var id: Variant = sim.lideres.get(grupo)
	if id != null:
		var e := sim.achar(int(id))
		if e and e.viva and (sim.grupos.get(grupo, {}) as Dictionary).has(e.id):
			return e
	var ms := membros(sim, grupo)
	return ms[0] if not ms.is_empty() else null


## A reputação de alguém num grupo: a média do que os membros sentem por ele (num tipo de relação).
static func reputacao(sim: CowSim, alvo: CowEntidade, grupo: String, tipo: String) -> float:
	var soma := 0.0
	var n := 0
	for o: CowEntidade in membros(sim, grupo):
		if o == alvo:
			continue
		soma += relacao(o, alvo, tipo)
		n += 1
	return soma / n if n > 0 else 0.0
