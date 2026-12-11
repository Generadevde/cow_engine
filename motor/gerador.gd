class_name CowGerador
## Gera (ou regenera uma parte de) um mundo rodando as regras "Ao gerar o mundo" do projeto.
## As regras usam as caixinhas de Terreno (altura, ruído, pintar, pincel, carimbo, para cada casa) e
## de entidades (criar). O resultado volta para o mundo do editor; áreas protegidas não mudam.

## O sim que vai gerar (para quem quer acompanhar o progresso ou cancelar, gerando noutra linha).
static func novo_sim(projeto: CowProjeto, mundo_id: String, semente: int) -> CowSim:
	var w: Dictionary = projeto.mundos[mundo_id]
	var sim := CowSim.new(projeto, semente)
	sim.gerando = true
	sim.limite_passos = 5000000
	sim.terreno = CowTerreno.de_json(w.get("terreno"))
	sim.regioes = w.get("regioes", [])
	return sim


## Devolve {"terreno" (json), "entidades" (novas, para pôr no mundo), "apagar" (índices das antigas a tirar),
## "avisos", "ms", "cancelado"}. area = Rect2() para o mundo todo. Pode rodar noutra linha (Thread):
## não mexe no projeto, só lê; o resultado é aplicado por quem chamou.
static func gerar(projeto: CowProjeto, mundo_id: String, semente: int, area := Rect2(), protegidas: Array = [], sim: CowSim = null) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var w: Dictionary = projeto.mundos[mundo_id]
	if sim == null:
		sim = novo_sim(projeto, mundo_id, semente)
	var original := CowTerreno.de_json(w.get("terreno"))
	sim.gerar(semente, area)
	if sim.cancelar:
		return {"cancelado": true, "terreno": w.get("terreno"), "entidades": [], "apagar": [], "avisos": [], "ms": Time.get_ticks_msec() - t0, "abortado": true}
	var t := sim.terreno
	var toda := area.size == Vector2.ZERO
	# fora da área e dentro das protegidas o chão volta ao que era
	if not toda or not protegidas.is_empty():
		for j in t.n + 1:
			for i in t.n + 1:
				var p := Vector2(i * t.cel - t.meio(), j * t.cel - t.meio())
				if (not toda and not area.has_point(p)) or _protegido(protegidas, p):
					t.alturas[j * (t.n + 1) + i] = original.alturas[j * (t.n + 1) + i]
		for j in t.n:
			for i in t.n:
				var p2 := Vector2((i + 0.5) * t.cel - t.meio(), (j + 0.5) * t.cel - t.meio())
				if (not toda and not area.has_point(p2)) or _protegido(protegidas, p2):
					t.chao[j * t.n + i] = original.chao[j * t.n + i]
	var novas := []
	for e: CowEntidade in sim.entidades.values():
		var pos: Variant = e.props.get("posicao")
		if pos is Vector3:
			var p3 := Vector2(pos.x, pos.z)
			if (not toda and not area.has_point(p3)) or _protegido(protegidas, p3):
				continue
		var padroes := {}
		for pr: Dictionary in projeto.propriedades_de(e.modelo):
			padroes[pr["nome"]] = pr.get("inicial")
		var props := {}
		for k: String in e.props:
			if not padroes.has(k) or str(padroes[k]) != str(e.props[k]):
				props[k] = e.props[k]
		novas.append({"modelo": e.modelo, "nome": e.nome, "props": props})
	# na área regenerada, as coisas antigas saem (menos as das áreas protegidas)
	var apagar := []
	if not toda:
		var ents: Array = w.get("entidades", [])
		for i in ents.size():
			var pos2: Variant = ents[i].get("props", {}).get("posicao")
			if pos2 is Vector3 and area.has_point(Vector2(pos2.x, pos2.z)) and not _protegido(protegidas, Vector2(pos2.x, pos2.z)):
				apagar.append(i)
	return {"terreno": t.para_json(), "entidades": novas, "apagar": apagar, "avisos": sim.avisos, "ms": Time.get_ticks_msec() - t0, "abortado": sim.abortado, "cancelado": false}


static func _protegido(protegidas: Array, p: Vector2) -> bool:
	for r: Variant in protegidas:
		if r is Rect2 and r.has_point(p):
			return true
		if r is Dictionary and CowRegiao.contem(r, p):
			return true
	return false
