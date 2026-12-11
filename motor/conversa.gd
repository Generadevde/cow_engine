class_name CowConversa
## Conversas ramificadas sem montar caixinhas: falas com respostas que levam a outras falas, com
## condições (só aparece se...), consequências (muda uma propriedade, avisa um evento) e textos que
## variam ao acaso ("Olá!|Oi, viajante!"). Funcionam offline, sem IA.
##
## Conversa: {"id", "nome", "inicio", "falas": {id: fala}}
## Fala: {"id", "quem": "npc"|"jogador"|"narrador"|um nome, "texto", "respostas": [resposta], "depois", "evento"}
## Resposta: {"texto", "vai", "se": {"de": "jogador"|"npc", "propriedade", "comparacao", "valor"},
##            "evento", "muda": {"de", "propriedade", "soma"},
##            "se_missao": {"nome", "estado": nenhum|ativa|concluída|falhou} (só aparece nesse estado),
##            "missao": {"acao": "comecar"|"concluir"|"falhar", "nome"}}

static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "inicio": "f1", "falas": {"f1": fala("f1", "npc", "Olá, {nome}!")}}


static func fala(id: String, quem: String, texto: String) -> Dictionary:
	return {"id": id, "quem": quem, "texto": texto, "respostas": [], "depois": "", "evento": ""}


static func resposta(texto: String, vai := "") -> Dictionary:
	return {"texto": texto, "vai": vai, "se": {}, "evento": "", "muda": {}}


static func achar(projeto: CowProjeto, nome: String) -> Dictionary:
	if projeto.conversas.has(nome):
		return projeto.conversas[nome]
	var a := Catalogo.simples(nome)
	for c: Dictionary in projeto.conversas.values():
		if Catalogo.simples(str(c.get("nome", ""))) == a:
			return c
	return {}


## Começa uma conversa entre o npc e o jogador.
static func comecar(sim: CowSim, c: Dictionary, npc: CowEntidade, jogador: CowEntidade) -> void:
	sim.conversa = {"id": c["id"], "npc": npc, "jogador": jogador, "fala": ""}
	_ir(sim, str(c.get("inicio", "")))


static func _conv(sim: CowSim) -> Dictionary:
	return sim.projeto.conversas.get(str(sim.conversa.get("id", "")), {})


static func _ir(sim: CowSim, fala_id: String) -> void:
	var c := _conv(sim)
	var f: Dictionary = c.get("falas", {}).get(fala_id, {})
	if f.is_empty():
		terminar(sim)
		return
	sim.conversa["fala"] = fala_id
	var variantes := str(f.get("texto", "")).split("|", false)
	sim.conversa["texto"] = variantes[sim.rng.randi() % variantes.size()].strip_edges() if variantes.size() > 0 else ""
	if str(f.get("evento", "")) != "":
		sim.emitir(str(f["evento"]), null, {}, null, 0.0, sim.conversa.get("npc"))


static func terminar(sim: CowSim) -> void:
	var npc: Variant = sim.conversa.get("npc")
	sim.conversas_feitas.append([str(sim.conversa.get("id", "")), sim.tempo])
	if sim.conversas_feitas.size() > 1000:
		sim.conversas_feitas.pop_front()
	sim.conversa = {}
	sim.conversa_acabou = sim.tempo
	sim.emitir("fim da conversa", null, {}, null, 0.0, npc if npc is CowEntidade else null)


## O que está sendo dito agora: {"quem" (nome), "texto", "respostas": [texto...], "continua"} ou {}.
static func agora(sim: CowSim) -> Dictionary:
	if sim.conversa.is_empty():
		return {}
	var f: Dictionary = _conv(sim).get("falas", {}).get(str(sim.conversa.get("fala", "")), {})
	var npc: CowEntidade = sim.conversa.get("npc")
	var jog: CowEntidade = sim.conversa.get("jogador")
	var quem := str(f.get("quem", "npc"))
	var falante: CowEntidade = npc if quem == "npc" else (jog if quem == "jogador" else null)
	var nome := quem if falante == null else (falante.nome if falante.nome != "" else str(sim.projeto.modelos.get(falante.modelo, {}).get("nome", "")))
	if quem == "narrador":
		nome = ""
	var r := []
	for x: Dictionary in respostas(sim):
		r.append(CowTela.preencher(str(x.get("texto", "")), jog, sim))
	return {"quem": nome, "texto": CowTela.preencher(str(sim.conversa.get("texto", "")), npc if npc else jog, sim), "respostas": r, "falante": falante}


## As respostas que podem aparecer agora (as que passam na condição).
static func respostas(sim: CowSim) -> Array:
	var f: Dictionary = _conv(sim).get("falas", {}).get(str(sim.conversa.get("fala", "")), {})
	var r := []
	for x: Dictionary in f.get("respostas", []):
		var se: Dictionary = x.get("se", {})
		if not se.is_empty() and str(se.get("propriedade", "")) != "":
			var e: CowEntidade = sim.conversa.get("npc") if str(se.get("de", "jogador")) == "npc" else sim.conversa.get("jogador")
			if not CowOps.comparar(sim.ler(e, str(se["propriedade"])), str(se.get("comparacao", ">")), se.get("valor", 0.0)):
				continue
		var sm: Dictionary = x.get("se_missao", {})
		if not sm.is_empty() and str(sm.get("nome", "")) != "":
			var mi := CowMissao.achar(sim.projeto.missoes, str(sm["nome"]))
			if CowMissao.estado(sim, mi) != str(sm.get("estado", "ativa")):
				continue
		r.append(x)
	return r


## Os ids das telas que servem de caixa de conversa (elas não aparecem como telas comuns).
static func ids_telas(projeto: CowProjeto) -> Dictionary:
	var r := {}
	var nomes: Array = [projeto.conversa_tela]
	for c: Dictionary in projeto.conversas.values():
		nomes.append(str(c.get("tela", "")))
	for nome: String in nomes:
		if nome == "":
			continue
		if projeto.telas.has(nome):
			r[nome] = true
			continue
		var s := Catalogo.simples(nome)
		for t: Dictionary in projeto.telas.values():
			if Catalogo.simples(str(t.get("nome", ""))) == s:
				r[str(t["id"])] = true
	return r


## A tela que serve de caixa para esta conversa (a dela, ou a do projeto), ou {} para a caixa padrão.
static func tela(sim: CowSim) -> Dictionary:
	var c := _conv(sim)
	var nome := str(c.get("tela", "")) if str(c.get("tela", "")) != "" else sim.projeto.conversa_tela
	if nome == "":
		return {}
	if sim.projeto.telas.has(nome):
		return sim.projeto.telas[nome]
	var s := Catalogo.simples(nome)
	for t: Dictionary in sim.projeto.telas.values():
		if Catalogo.simples(str(t.get("nome", ""))) == s:
			return t
	return {}


## O jogador escolheu a resposta i (das que aparecem). Sem respostas, i é ignorado e a conversa segue.
## Se o texto ainda está aparecendo letra por letra, continuar só mostra o texto inteiro.
static func escolher(sim: CowSim, i: int) -> void:
	if sim.conversa.is_empty():
		return
	var rs := respostas(sim)
	if bool(sim.conversa.get("digitando", false)):
		sim.conversa["pular_digitar"] = true
		if rs.is_empty():
			return
	if rs.is_empty():
		var f: Dictionary = _conv(sim).get("falas", {}).get(str(sim.conversa.get("fala", "")), {})
		_ir(sim, str(f.get("depois", "")))
		return
	if i < 0 or i >= rs.size():
		return
	var x: Dictionary = rs[i]
	var m: Dictionary = x.get("muda", {})
	if not m.is_empty() and str(m.get("propriedade", "")) != "":
		var e: CowEntidade = sim.conversa.get("npc") if str(m.get("de", "jogador")) == "npc" else sim.conversa.get("jogador")
		var v: Variant = sim.ler(e, str(m["propriedade"]))
		sim.mudar(e, str(m["propriedade"]), (float(v) if v is float else 0.0) + float(m.get("soma", 0.0)))
	var mc: Dictionary = x.get("missao", {})
	if not mc.is_empty() and str(mc.get("nome", "")) != "":
		var mi := CowMissao.achar(sim.projeto.missoes, str(mc["nome"]))
		match str(mc.get("acao", "comecar")):
			"comecar":
				CowMissao.comecar(sim, mi)
			"concluir":
				CowMissao.terminar(sim, mi, true)
			"falhar":
				CowMissao.terminar(sim, mi, false)
	if str(x.get("evento", "")) != "":
		sim.emitir(str(x["evento"]), null, {}, null, 0.0, sim.conversa.get("npc"))
	_ir(sim, str(x.get("vai", "")))
