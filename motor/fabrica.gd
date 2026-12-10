class_name CowFabrica
## A Fábrica de caixinhas: pega caixinhas escolhidas num grafo e transforma numa caixinha nova.
## Os fios que entravam viram entradas; os que saíam viram saídas; o fluxo que passava continua passando.


## O que a caixinha nova teria, antes de fazer: para a Fábrica guiada mostrar e deixar escolher.
## {"entradas": [{nome, tipo}], "saidas": [{nome, tipo}], "caminhos": [nomes], "valores": [{no, porta, valor, tipo, onde}], "erro"}
static func analisar(p: CowProjeto, g: CowGrafo, escolhidos: Array) -> Dictionary:
	var copia := CowProjeto.new()
	copia.caixinhas = p.caixinhas.duplicate()
	copia.modelos = p.modelos
	var gc := g.copia()
	var r := agrupar(copia, gc, escolhidos, "teste")
	if not r["ok"]:
		return {"erro": r["erro"], "entradas": [], "saidas": [], "caminhos": [], "valores": []}
	var cx: CowGrafo = copia.caixinhas[r["caixinha"]]
	var valores := []
	for k in escolhidos:
		if not g.nos.has(k):
			continue
		var m := p.meta(g, g.nos[k])
		for e: Array in m["ent"]:
			var extra: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
			if extra.get("fixo", false) or not g.fonte(k, e[0]).is_empty():
				continue
			if not (e[1] in ["num", "texto", "sim_nao", "opcao"]):
				continue
			if not g.nos[k]["v"].has(e[0]):
				continue
			valores.append({"no": k, "porta": e[0], "valor": g.nos[k]["v"][e[0]], "tipo": e[1], "onde": m["nome"]})
	return {"erro": "", "entradas": cx.entradas, "saidas": cx.saidas, "caminhos": cx.fluxo_saidas, "valores": valores, "fluxo": cx.fluxo}


## Devolve {"ok": bool, "erro": texto, "caixinha": id, "no": id do nó novo no grafo}.
## promover: valores escritos lá dentro que viram entradas configuráveis: [{"no", "porta", "nome"}].
## extra: {"descricao", "categoria", "cor", "icone"}.
static func agrupar(p: CowProjeto, g: CowGrafo, escolhidos: Array, nome: String, promover: Array = [], extra: Dictionary = {}) -> Dictionary:
	var sel := {}
	for k in escolhidos:
		if g.nos.has(k):
			sel[k] = true
	if sel.is_empty():
		return {"ok": false, "erro": "Escolha as caixinhas que vão para dentro da nova."}
	for k in sel:
		var m := p.meta(g, g.nos[k])
		if m["evento"]:
			return {"ok": false, "erro": "Eventos (as caixinhas \"Ao ...\") não podem ir para dentro de uma caixinha. Deixe o evento de fora."}
		if g.nos[k]["op"] == "cx.entrada" or g.nos[k]["op"] == "cx.saida":
			return {"ok": false, "erro": "A Entrada e a Saída da caixinha não podem ir para dentro de outra."}
	if nome.strip_edges() == "":
		nome = "Caixinha nova"

	var cx := CowGrafo.new()
	cx.id = CowProjeto.id_de(nome, p.caixinhas)
	cx.nome = nome.strip_edges()
	cx.tipo = "caixinha"
	cx.descricao = ""
	cx.entradas = []
	cx.saidas = []
	cx.fluxo_saidas = []

	# onde fica: o canto de cima à esquerda do que foi escolhido
	var canto := Vector2(INF, INF)
	var tem_fluxo := false
	for k in sel:
		var pos: Array = g.nos[k]["pos"]
		canto = canto.min(Vector2(pos[0], pos[1]))
		cx.nos[k] = g.nos[k].duplicate(true)
		var m := p.meta(g, g.nos[k])
		if m["entra_fluxo"] or not m["fsai"].is_empty():
			tem_fluxo = true
	for k in cx.nos:
		var pos: Array = cx.nos[k]["pos"]
		cx.nos[k]["pos"] = [pos[0] - canto.x + 300.0, pos[1] - canto.y + 40.0]

	var dentro := []  # fios que ficam dentro
	var entram_dado := {}  # "no|porta de fora" -> nome da entrada
	var entram_dado_lista := []  # [no_fora, porta_fora, no_dentro, porta_dentro]
	var entram_fluxo := []  # [no_fora, porta_fora, no_dentro]
	var saem_dado := {}  # "no|porta de dentro" -> nome da saída
	var saem_dado_lista := []  # [no_dentro, porta_dentro, no_fora, porta_fora]
	var saem_fluxo := {}  # "no|porta de dentro" -> nome da saída de fluxo
	var saem_fluxo_lista := []  # [no_dentro, porta_dentro, no_fora]
	var nomes_usados := {}

	var unico := func(base: String) -> String:
		var n := base
		var i := 2
		while nomes_usados.has(n):
			n = "%s %d" % [base, i]
			i += 1
		nomes_usados[n] = true
		return n

	for f: Array in g.fios:
		var a: bool = sel.has(f[0])
		var b: bool = sel.has(f[2])
		if a and b:
			dentro.append(f.duplicate())
		elif b and not a:
			if f[3] == ">":
				entram_fluxo.append([f[0], f[1], f[2]])
			else:
				var k: String = f[0] + "|" + f[1]
				if not entram_dado.has(k):
					var mi := p.meta(g, g.nos[f[2]])
					var mf := p.meta(g, g.nos[f[0]])
					var tipo := _tipo_da(mi["ent"], f[3])
					if tipo == "qualquer":
						tipo = _tipo_da(mf["sai"], f[1])
					var nm: String = unico.call(f[1])
					entram_dado[k] = nm
					cx.entradas.append({"nome": nm, "tipo": tipo, "padrao": CowTipos.padrao(tipo)})
				entram_dado_lista.append([f[0], f[1], f[2], f[3]])
		elif a and not b:
			var k: String = f[0] + "|" + f[1]
			if f[3] == ">":
				if not saem_fluxo.has(k):
					saem_fluxo[k] = unico.call(f[1])
					cx.fluxo_saidas.append(saem_fluxo[k])
				saem_fluxo_lista.append([f[0], f[1], f[2]])
			else:
				if not saem_dado.has(k):
					var md := p.meta(g, g.nos[f[0]])
					var nm: String = unico.call(f[1])
					saem_dado[k] = nm
					cx.saidas.append({"nome": nm, "tipo": _tipo_da(md["sai"], f[1])})
				saem_dado_lista.append([f[0], f[1], f[2], f[3]])

	cx.fluxo = tem_fluxo
	if cx.fluxo and cx.fluxo_saidas.is_empty() and not saem_dado_lista.is_empty():
		cx.fluxo_saidas = ["depois"]
	if not cx.fluxo:
		cx.fluxo_saidas = []
	cx.fios = dentro
	cx.indexar()
	var en := cx.novo_no("cx.entrada", {}, Vector2(0, 40))
	for e: Array in entram_dado_lista:
		cx.ligar(en, entram_dado[e[0] + "|" + e[1]], e[2], e[3])
	var promovidos := {}
	for pr: Dictionary in promover:
		var k: String = pr["no"]
		if not cx.nos.has(k) or not cx.nos[k]["v"].has(pr["porta"]):
			continue
		var valor: Variant = cx.nos[k]["v"][pr["porta"]]
		var mi := p.meta(cx, cx.nos[k])
		var nm: String = unico.call(str(pr.get("nome", pr["porta"])).strip_edges() if str(pr.get("nome", "")).strip_edges() != "" else pr["porta"])
		cx.entradas.append({"nome": nm, "tipo": _tipo_da(mi["ent"], pr["porta"]), "padrao": valor})
		cx.nos[k]["v"].erase(pr["porta"])
		cx.ligar(en, nm, k, pr["porta"])
		promovidos[nm] = valor
	cx.descricao = str(extra.get("descricao", ""))
	if extra.has("categoria") and str(extra["categoria"]).strip_edges() != "":
		cx.categoria = str(extra["categoria"]).strip_edges()
	if extra.has("cor"):
		cx.cor = extra["cor"]
	cx.icone = str(extra.get("icone", ""))
	var ligados_comeco := {}
	for e: Array in entram_fluxo:
		if not ligados_comeco.has(e[2]):
			ligados_comeco[e[2]] = true
			cx.ligar(en, "começo", e[2], ">")
	# uma Saída para cada saída de fluxo (ou uma só, para caixinha de cálculo)
	var largura := 0.0
	for k in cx.nos:
		largura = maxf(largura, float(cx.nos[k]["pos"][0]))
	var saidas_nos := {}
	if cx.fluxo and cx.fluxo_saidas.is_empty():
		pass  # o fluxo termina dentro da caixinha: não precisa de Saída
	elif cx.fluxo:
		var y := 40.0
		for fs in cx.fluxo_saidas:
			saidas_nos[fs] = cx.novo_no("cx.saida", {"porta": fs}, Vector2(largura + 300.0, y))
			y += 200.0
		for e: Array in saem_fluxo_lista:
			cx.ligar(e[0], e[1], saidas_nos[saem_fluxo[e[0] + "|" + e[1]]], ">")
	else:
		saidas_nos["_"] = cx.novo_no("cx.saida", {}, Vector2(largura + 300.0, 40.0))
	for e: Array in saem_dado_lista:
		for sn in saidas_nos.values():
			cx.ligar(e[0], e[1], sn, saem_dado[e[0] + "|" + e[1]])
	p.caixinhas[cx.id] = cx

	# troca o que foi escolhido pela caixinha nova
	var novo := g.novo_no("cx:" + cx.id, promovidos, canto)
	var resto := []
	for f: Array in g.fios:
		if not sel.has(f[0]) and not sel.has(f[2]):
			resto.append(f)
	for k in sel:
		g.nos.erase(k)
	g.fios = resto
	g.indexar()
	var feitos := {}
	for e: Array in entram_dado_lista:
		var nm: String = entram_dado[e[0] + "|" + e[1]]
		if not feitos.has(nm):
			feitos[nm] = true
			g.ligar(e[0], e[1], novo, nm)
	var ja_fluxo := {}
	for e: Array in entram_fluxo:
		var k: String = e[0] + "|" + e[1]
		if not ja_fluxo.has(k):
			ja_fluxo[k] = true
			g.ligar(e[0], e[1], novo, ">")
	for e: Array in saem_fluxo_lista:
		g.ligar(novo, saem_fluxo[e[0] + "|" + e[1]], e[2], ">")
	for e: Array in saem_dado_lista:
		g.ligar(novo, saem_dado[e[0] + "|" + e[1]], e[2], e[3])
	return {"ok": true, "erro": "", "caixinha": cx.id, "no": novo}


static func _tipo_da(portas: Array, nome: String) -> String:
	for x: Array in portas:
		if x[0] == nome:
			return x[1]
	return "qualquer"
