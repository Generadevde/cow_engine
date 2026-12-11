class_name CowBiblioteca
## A biblioteca: levar qualquer coisa de um projeto para outro, junto com tudo de que ela depende.
## Um modelo leva o modelo de quem herda, as regras, as caixinhas, a peça (com o esqueleto), as
## animações que tocam sozinhas, os efeitos e sons das propriedades e os modelos que as regras criam.
## Assim um sistema inteiro (combate, sobrevivência, clima) vai de um jogo para o outro.
##
## Um pacote: {"formato": 1, "nome", "descricao", "itens": [[tipo, id]] (os escolhidos),
##             "recursos": {tipo: {id: dados}}}
## Tipos: modelo, regra, caixinha, peca, esqueleto, animacao, som, musica, efeito, tela, conversa,
##        pincel, carimbo, material, mente, cena.

const TIPOS := ["modelo", "mente", "banco", "missao", "peca", "animacao", "som", "musica", "efeito", "tela", "componente", "conversa", "cena", "pincel", "carimbo", "caixinha", "regra", "material", "bioma", "clima", "liquido"]
const NOMES := {"modelo": "Modelos (com regras e tudo)", "peca": "Peças", "animacao": "Animações", "som": "Sons", "musica": "Músicas",
	"efeito": "Efeitos", "tela": "Telas", "componente": "Componentes de interface", "conversa": "Conversas", "pincel": "Pincéis", "carimbo": "Carimbos",
	"caixinha": "Caixinhas", "regra": "Regras", "material": "Materiais", "esqueleto": "Esqueletos", "mente": "Mentes (IA)", "cena": "Cenas", "banco": "Bancos de dados", "missao": "Missões", "bioma": "Biomas", "clima": "Climas", "liquido": "Líquidos"}
const CONTAGEM := {"modelo": ["modelo", "modelos"], "regra": ["regra", "regras"], "caixinha": ["caixinha", "caixinhas"], "peca": ["peça", "peças"],
	"esqueleto": ["esqueleto", "esqueletos"], "animacao": ["animação", "animações"], "som": ["som", "sons"], "musica": ["música", "músicas"],
	"efeito": ["efeito", "efeitos"], "tela": ["tela", "telas"], "componente": ["componente", "componentes"], "conversa": ["conversa", "conversas"], "pincel": ["pincel", "pincéis"],
	"carimbo": ["carimbo", "carimbos"], "material": ["material", "materiais"], "mente": ["mente", "mentes"], "cena": ["cena", "cenas"], "banco": ["banco de dados", "bancos de dados"], "missao": ["missão", "missões"], "bioma": ["bioma", "biomas"], "clima": ["clima", "climas"], "liquido": ["líquido", "líquidos"]}


## "3 regras, 1 peça..." do que tem num pacote.
static func resumo(pac: Dictionary) -> String:
	var partes: Array = []
	for t: String in pac.get("recursos", {}):
		var n := (pac["recursos"][t] as Dictionary).size()
		var nomes: Array = CONTAGEM.get(t, [t, t])
		partes.append("%d %s" % [n, nomes[0] if n == 1 else nomes[1]])
	return ", ".join(partes)


## Entradas de caixinha que apontam para outros recursos (pela dica delas).
const DICAS := {"modelo": "modelo", "animacao": "animacao", "som": "som", "musica": "musica", "efeito": "efeito",
	"tela": "tela", "conversa": "conversa", "pincel": "pincel", "carimbo": "carimbo", "peca": "peca", "cena": "cena", "banco": "banco", "missao": "missao",
	"bioma": "bioma", "clima": "clima", "liquido": "liquido"}


## O que existe no projeto de um tipo: [[id, nome]], em ordem de nome.
static func itens(projeto: CowProjeto, tipo: String) -> Array:
	var r: Array = []
	match tipo:
		"modelo":
			for k: String in projeto.modelos:
				if k != CowProjeto.MUNDO:
					r.append([k, str(projeto.modelos[k]["nome"])])
		"peca":
			for k: String in projeto.pecas:
				r.append([k, k])
		"regra":
			for k: String in projeto.regras:
				r.append([k, (projeto.regras[k] as CowGrafo).nome])
		"caixinha":
			for k: String in projeto.caixinhas:
				r.append([k, (projeto.caixinhas[k] as CowGrafo).nome])
		"material":
			for k: int in projeto.materiais:
				r.append([str(k), str(projeto.materiais[k].get("nome", k))])
		_:
			var d := _dic(projeto, tipo)
			for k: String in d:
				r.append([k, str(d[k].get("nome", k))])
	r.sort_custom(func(a: Array, b: Array) -> bool: return str(a[1]).naturalnocasecmp_to(str(b[1])) < 0)
	return r


static func _dic(projeto: CowProjeto, tipo: String) -> Dictionary:
	match tipo:
		"animacao":
			return projeto.animacoes
		"som":
			return projeto.sons
		"musica":
			return projeto.musicas
		"efeito":
			return projeto.efeitos
		"tela":
			return projeto.telas
		"componente":
			return projeto.componentes
		"conversa":
			return projeto.conversas
		"pincel":
			return projeto.pinceis
		"carimbo":
			return projeto.carimbos
		"esqueleto":
			return projeto.esqueletos
		"mente":
			return projeto.mentes
		"cena":
			return projeto.cenas
		"banco":
			return projeto.bancos
		"missao":
			return projeto.missoes
		"bioma":
			return projeto.biomas
		"clima":
			return projeto.climas
		"liquido":
			return projeto.liquidos
	return {}


## Acha o id de um recurso pelo id ou pelo nome ("" se não existe).
static func achar(projeto: CowProjeto, tipo: String, texto: String) -> String:
	if texto == "":
		return ""
	match tipo:
		"modelo":
			return projeto.resolver_modelo(texto)
		"peca":
			return texto if projeto.pecas.has(texto) else ""
		"caixinha":
			return texto if projeto.caixinhas.has(texto) else ""
		"regra":
			return texto if projeto.regras.has(texto) else ""
	var d := _dic(projeto, tipo)
	if d.has(texto):
		return texto
	var alvo := CowProjeto.id_de(texto, {})
	for k: String in d:
		if k == alvo or CowProjeto.id_de(str(d[k].get("nome", "")), {}) == alvo:
			return k
	return ""


## Junta os escolhidos e tudo de que eles dependem num pacote.
static func pacote(projeto: CowProjeto, escolhidos: Array, nome := "", descricao := "") -> Dictionary:
	var rec := {}
	var fila: Array = escolhidos.duplicate()
	var vistos := {}
	while not fila.is_empty():
		var it: Array = fila.pop_front()
		var tipo: String = it[0]
		var id: String = str(it[1])
		var chave := tipo + ":" + id
		if id == "" or vistos.has(chave):
			continue
		vistos[chave] = true
		var dados: Variant = _dados(projeto, tipo, id)
		if dados == null:
			continue
		if not rec.has(tipo):
			rec[tipo] = {}
		rec[tipo][id] = dados
		fila.append_array(_dependencias(projeto, tipo, id))
	if nome == "" and not escolhidos.is_empty():
		var p0: Array = escolhidos[0]
		nome = _nome_de(projeto, p0[0], str(p0[1]))
	return {"formato": 1, "nome": nome, "descricao": descricao, "itens": escolhidos, "recursos": rec}


static func _nome_de(projeto: CowProjeto, tipo: String, id: String) -> String:
	for x: Array in itens(projeto, tipo):
		if str(x[0]) == id:
			return str(x[1])
	return id


static func _dados(projeto: CowProjeto, tipo: String, id: String) -> Variant:
	match tipo:
		"modelo":
			return CowTipos.para_json(projeto.modelos[id]) if projeto.modelos.has(id) and id != CowProjeto.MUNDO else null
		"regra":
			return (projeto.regras[id] as CowGrafo).para_json() if projeto.regras.has(id) else null
		"caixinha":
			return (projeto.caixinhas[id] as CowGrafo).para_json() if projeto.caixinhas.has(id) else null
		"peca":
			if not projeto.pecas.has(id):
				return null
			var f := FileAccess.open(projeto.pecas[id], FileAccess.READ)
			if f == null:
				return null
			var d: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			return d
		"material":
			return projeto.materiais.get(int(id))
		"carimbo":
			return CowTipos.para_json(projeto.carimbos[id]) if projeto.carimbos.has(id) else null
	var dd := _dic(projeto, tipo)
	if not dd.has(id):
		return null
	var c: Dictionary = (dd[id] as Dictionary).duplicate(true)
	# som ou música gravados: o arquivo vai dentro do pacote
	if tipo in ["som", "musica"] and CowSom.e_arquivo(c) and projeto.pasta != "":
		var cam := projeto.pasta.path_join(str(c["arquivo"]))
		if FileAccess.file_exists(cam):
			c["_arquivo_dados"] = Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(cam))
	return c


## Do que um recurso depende: [[tipo, id]].
static func _dependencias(projeto: CowProjeto, tipo: String, id: String) -> Array:
	var r: Array = []
	match tipo:
		"modelo":
			var m: Dictionary = projeto.modelos[id]
			r.append(["modelo", str(m.get("herda", ""))])
			for rid: String in m.get("regras", []):
				r.append(["regra", rid])
			r.append(["peca", str(m.get("aparencia", ""))])
			r.append(["mente", achar(projeto, "mente", str(m.get("mente", "")))])
			for mv: Dictionary in m.get("movimentos", []):
				r.append(["animacao", achar(projeto, "animacao", str(mv.get("animacao", "")))])
			for pr: Dictionary in m.get("propriedades", []):
				var v: Variant = pr.get("inicial")
				if not (v is String) or v == "":
					continue
				match str(pr["nome"]):
					"efeito":
						r.append(["efeito", achar(projeto, "efeito", v)])
					"som":
						r.append(["som", achar(projeto, "som", v)])
					"aparencia":
						r.append(["peca", v])
		"regra", "caixinha":
			var g: CowGrafo = projeto.regras.get(id) if tipo == "regra" else projeto.caixinhas.get(id)
			for u: String in g.usa():
				r.append(["caixinha", u])
			for no: Dictionary in g.nos.values():
				var meta: Dictionary = CowOps.lista().get(no["op"], {})
				for e: Array in meta.get("ent", []):
					var extra: Variant = e[3]
					if not (extra is Dictionary) or not extra.has("dica"):
						continue
					var dica := str(extra["dica"])
					for t: String in DICAS:
						if DICAS[t] == dica:
							var val: Variant = no["v"].get(e[0])
							if val is String and val != "":
								r.append([t, achar(projeto, t, val)])
		"peca":
			if projeto.esqueletos.has(id):
				r.append(["esqueleto", id])
		"animacao":
			for mc: Dictionary in projeto.animacoes[id].get("marcas", []):
				r.append(["som", achar(projeto, "som", str(mc.get("som", "")))])
		"musica":
			for p: Dictionary in projeto.musicas[id].get("pistas", []):
				r.append(["som", achar(projeto, "som", str(p.get("som", "")))])
		"tela", "componente":
			for el: Dictionary in _dic(projeto, tipo)[id].get("elementos", []):
				r.append(["som", achar(projeto, "som", str(el.get("clique", {}).get("som", "")))])
				if str(el.get("tipo", "")) == "componente":
					r.append(["componente", CowTela.achar_componente(projeto, str(el.get("componente", "")))])
				r.append(["componente", CowTela.achar_componente(projeto, str(el.get("celula", "")))])
		"pincel":
			var pc: Dictionary = projeto.pinceis[id]
			for el2: Dictionary in pc.get("elementos", []):
				r.append(["modelo", projeto.resolver_modelo(str(el2.get("modelo", "")))])
			r.append(["caixinha", str(pc.get("caixinha", ""))])
		"mente":
			for b: Dictionary in projeto.mentes[id].get("comportamentos", []):
				for c: Dictionary in b.get("consideracoes", []):
					if str(c.get("entrada", "")) == "caixinha":
						r.append(["caixinha", CowIA._caixinha_em(projeto, str(c.get("caixinha", "")))])
		"missao":
			var mi: Dictionary = projeto.missoes[id]
			r.append(["missao", achar(projeto, "missao", str(mi.get("proxima", "")))])
			for o: Dictionary in mi.get("objetivos", []) + mi.get("falha", []):
				match str(o.get("tipo", "")):
					"conversa":
						r.append(["conversa", achar(projeto, "conversa", str(o.get("nome", "")))])
					"caixinha":
						r.append(["caixinha", CowIA._caixinha_em(projeto, str(o.get("nome", "")))])
		"conversa":
			for fl: Dictionary in projeto.conversas[id].get("falas", {}).values():
				for rp: Dictionary in fl.get("respostas", []):
					for k: String in ["missao", "se_missao"]:
						var x: Variant = rp.get(k)
						if x is Dictionary and str(x.get("nome", "")) != "":
							r.append(["missao", achar(projeto, "missao", str(x["nome"]))])
		"cena":
			for a: Dictionary in projeto.cenas[id].get("acoes", []):
				for par: Array in [["animacao", "animacao"], ["som", "som"], ["musica", "musica"], ["efeito", "efeito"], ["conversa", "conversa"]]:
					var v: String = str(a.get(par[1], "")) if a.get("tipo") == par[0] or (par[0] == "animacao" and a.get("tipo") == "andar") else ""
					if v != "":
						r.append([par[0], achar(projeto, par[0], v)])
		"carimbo":
			for e2: Dictionary in projeto.carimbos[id].get("entidades", []):
				r.append(["modelo", projeto.resolver_modelo(str(e2.get("modelo", "")))])
		"bioma":
			var bi: Dictionary = projeto.biomas[id]
			for v: Dictionary in bi.get("vegetacao", []) + bi.get("criaturas", []):
				r.append(["modelo", projeto.resolver_modelo(str(v.get("modelo", "")))])
			r.append(["som", achar(projeto, "som", str(bi.get("som", "")))])
			r.append(["efeito", achar(projeto, "efeito", str(bi.get("efeito_ar", "")))])
			for c: Dictionary in bi.get("climas", []):
				r.append(["clima", achar(projeto, "clima", str(c.get("clima", "")))])
		"clima":
			var cl: Dictionary = projeto.climas[id]
			r.append(["som", achar(projeto, "som", str(cl.get("som", "")))])
			r.append(["efeito", achar(projeto, "efeito", str(cl.get("efeito_ar", "")))])
	return r.filter(func(x: Array) -> bool: return str(x[1]) != "")


# --- arquivos -------------------------------------------------------------------------------

static func salvar(pac: Dictionary, pasta: String) -> String:
	DirAccess.make_dir_recursive_absolute(pasta)
	var base := CowProjeto.id_de(str(pac.get("nome", "pacote")), {})
	var caminho := pasta.path_join(base + ".cowpack.json")
	var n := 2
	while FileAccess.file_exists(caminho):
		caminho = pasta.path_join("%s_%d.cowpack.json" % [base, n])
		n += 1
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(pac, "\t"))
	f.close()
	return caminho


static func ler(caminho: String) -> Dictionary:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary and d.has("recursos") else {}


## Os pacotes guardados numa pasta: [{"caminho", "nome", "descricao", "quantos", "data"}].
static func pacotes(pasta: String) -> Array:
	var r: Array = []
	var dir := DirAccess.open(pasta)
	if dir == null:
		return r
	for f: String in dir.get_files():
		if not f.ends_with(".cowpack.json"):
			continue
		var c := pasta.path_join(f)
		var d := ler(c)
		if d.is_empty():
			continue
		var n := 0
		for t: String in d["recursos"]:
			n += (d["recursos"][t] as Dictionary).size()
		r.append({"caminho": c, "nome": str(d.get("nome", f)), "descricao": str(d.get("descricao", "")), "quantos": n, "data": FileAccess.get_modified_time(c)})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["data"]) > int(b["data"]))
	return r


# --- trazer para o projeto ---------------------------------------------------------------------

## O que o pacote traria e já existe diferente no projeto: [[tipo, id, nome]].
static func conflitos(projeto: CowProjeto, pac: Dictionary) -> Array:
	var r: Array = []
	for tipo: String in pac.get("recursos", {}):
		for id: String in pac["recursos"][tipo]:
			var atual: Variant = _dados(projeto, tipo, id)
			if atual == null:
				continue
			if not _igual(atual, pac["recursos"][tipo][id]):
				r.append([tipo, id, _nome_de(projeto, tipo, id)])
	return r


## Traz o pacote. Os que já existem iguais ficam; os que existem diferentes ficam como estão, a não
## ser com "substituir", ou entram com outro nome com "renomear" (ficam os dois: "Árvore (2)", e o que
## veio junto passa a apontar para o novo). Devolve {"novos", "iguais", "substituidos", "mantidos",
## "renomeados"} (listas de "tipo:id"; renomeados: "tipo:id -> id novo").
static func importar(projeto: CowProjeto, pac: Dictionary, substituir := false, renomear := false) -> Dictionary:
	var rel := {"novos": [], "iguais": [], "substituidos": [], "mantidos": [], "renomeados": []}
	if renomear:
		pac = _com_nomes_novos(projeto, pac, rel)
	var rec: Dictionary = pac.get("recursos", {})
	for tipo: String in rec:
		for id: String in rec[tipo]:
			var dados: Variant = rec[tipo][id]
			var atual: Variant = _dados(projeto, tipo, id)
			var chave := tipo + ":" + id
			if atual != null:
				if _igual(atual, dados):
					rel["iguais"].append(chave)
					continue
				if not substituir:
					rel["mantidos"].append(chave)
					continue
				rel["substituidos"].append(chave)
			else:
				rel["novos"].append(chave)
			_por(projeto, tipo, id, dados)
	projeto.aplicar_catalogo()
	return rel


## Uma cópia do pacote em que o que bate de frente com o projeto (mesmo id, conteúdo diferente) ganha
## id e nome novos, e todas as referências dentro do pacote apontam para os novos.
static func _com_nomes_novos(projeto: CowProjeto, pac: Dictionary, rel: Dictionary) -> Dictionary:
	var novo: Dictionary = pac.duplicate(true)
	var rec: Dictionary = novo.get("recursos", {})
	var ids := {}  # tipo -> {id velho: id novo}
	var nomes := {}  # tipo -> {nome velho: nome novo}
	for c: Array in conflitos(projeto, pac):
		var tipo: String = c[0]
		var id: String = c[1]
		if tipo in ["material", "esqueleto"]:
			continue  # material é um número de 0 a 31 e o esqueleto segue a peça
		var dados: Variant = rec[tipo][id]
		var nome_velho := _nome_rec(tipo, id, dados)
		var n := 2
		var id_novo := "%s_%d" % [id, n]
		while _dados(projeto, tipo, id_novo) != null or (rec[tipo] as Dictionary).has(id_novo):
			n += 1
			id_novo = "%s_%d" % [id, n]
		var nome_novo := "%s (%d)" % [nome_velho, n] if tipo != "peca" else id_novo
		if not ids.has(tipo):
			ids[tipo] = {}
			nomes[tipo] = {}
		ids[tipo][id] = id_novo
		nomes[tipo][nome_velho] = nome_novo
		rel["renomeados"].append("%s:%s -> %s" % [tipo, id, id_novo])
	if ids.is_empty():
		return novo
	# a peça renomeada leva o esqueleto dela
	if ids.has("peca") and rec.has("esqueleto"):
		for velho: String in ids["peca"]:
			if (rec["esqueleto"] as Dictionary).has(velho):
				rec["esqueleto"][ids["peca"][velho]] = rec["esqueleto"][velho]
				rec["esqueleto"].erase(velho)
	var troca := func(tipo: String, v: Variant) -> Variant:
		if not (v is String) or not ids.has(tipo):
			return v
		if ids[tipo].has(v):
			return ids[tipo][v]
		if nomes[tipo].has(v):
			return nomes[tipo][v]
		return v
	for tipo: String in rec:
		var lista: Dictionary = rec[tipo]
		for id: String in lista.keys():
			var d: Variant = lista[id]
			_trocar_refs(tipo, d, troca)
			if ids.has(tipo) and ids[tipo].has(id):
				if d is Dictionary:
					if (d as Dictionary).has("id"):
						d["id"] = ids[tipo][id]
					if (d as Dictionary).has("nome") and tipo != "peca":
						d["nome"] = nomes[tipo].get(str(d["nome"]), str(d["nome"]))
				lista[ids[tipo][id]] = d
				lista.erase(id)
	return novo


static func _nome_rec(tipo: String, id: String, dados: Variant) -> String:
	if dados is Dictionary and (dados as Dictionary).has("nome") and tipo != "peca":
		return str(dados["nome"])
	return id


## Troca as referências de um recurso (no formato do pacote) pelo que "troca" devolver.
static func _trocar_refs(tipo: String, d: Variant, troca: Callable) -> void:
	if not (d is Dictionary):
		return
	match tipo:
		"bioma":
			for v: Dictionary in d.get("vegetacao", []) + d.get("criaturas", []):
				v["modelo"] = troca.call("modelo", v.get("modelo", ""))
			d["som"] = troca.call("som", d.get("som", ""))
			d["efeito_ar"] = troca.call("efeito", d.get("efeito_ar", ""))
			for c: Dictionary in d.get("climas", []):
				c["clima"] = troca.call("clima", c.get("clima", ""))
		"clima":
			d["som"] = troca.call("som", d.get("som", ""))
			d["efeito_ar"] = troca.call("efeito", d.get("efeito_ar", ""))
		"modelo":
			d["herda"] = troca.call("modelo", d.get("herda", ""))
			d["regras"] = (d.get("regras", []) as Array).map(func(r: Variant) -> Variant: return troca.call("regra", r))
			d["aparencia"] = troca.call("peca", d.get("aparencia", ""))
			if d.has("mente"):
				d["mente"] = troca.call("mente", d["mente"])
			for mv: Dictionary in d.get("movimentos", []):
				mv["animacao"] = troca.call("animacao", mv.get("animacao", ""))
			for pr: Dictionary in d.get("propriedades", []):
				match str(pr.get("nome", "")):
					"efeito":
						pr["inicial"] = troca.call("efeito", pr.get("inicial"))
					"som":
						pr["inicial"] = troca.call("som", pr.get("inicial"))
					"aparencia":
						pr["inicial"] = troca.call("peca", pr.get("inicial"))
		"regra", "caixinha":
			for no: Dictionary in (d.get("nos", {}) as Dictionary).values():
				var op := str(no.get("op", ""))
				if op.begins_with("cx:"):
					no["op"] = "cx:" + str(troca.call("caixinha", op.substr(3)))
				var meta: Dictionary = CowOps.lista().get(op, {})
				var v: Dictionary = no.get("v", {})
				for e: Array in meta.get("ent", []):
					var extra: Variant = e[3]
					if extra is Dictionary and extra.has("dica") and v.has(e[0]):
						for t: String in DICAS:
							if DICAS[t] == str(extra["dica"]):
								v[e[0]] = troca.call(t, v[e[0]])
		"animacao":
			for mc: Dictionary in d.get("marcas", []):
				mc["som"] = troca.call("som", mc.get("som", ""))
		"musica":
			for pi: Dictionary in d.get("pistas", []):
				pi["som"] = troca.call("som", pi.get("som", ""))
		"tela", "componente":
			for el: Dictionary in d.get("elementos", []):
				var cl: Variant = el.get("clique")
				if cl is Dictionary and cl.has("som"):
					cl["som"] = troca.call("som", cl["som"])
				if el.has("componente"):
					el["componente"] = troca.call("componente", el["componente"])
				if el.has("celula"):
					el["celula"] = troca.call("componente", el["celula"])
		"pincel":
			for el2: Dictionary in d.get("elementos", []):
				el2["modelo"] = troca.call("modelo", el2.get("modelo", ""))
			d["caixinha"] = troca.call("caixinha", d.get("caixinha", ""))
		"carimbo":
			for e2: Dictionary in d.get("entidades", []):
				e2["modelo"] = troca.call("modelo", e2.get("modelo", ""))
		"mente":
			for b: Dictionary in d.get("comportamentos", []):
				for c: Dictionary in b.get("consideracoes", []):
					c["caixinha"] = troca.call("caixinha", c.get("caixinha", ""))
					c["modelo"] = troca.call("modelo", c.get("modelo", ""))
		"cena":
			for a: Dictionary in d.get("acoes", []):
				for par: Array in [["animacao", "animacao"], ["som", "som"], ["musica", "musica"], ["efeito", "efeito"], ["conversa", "conversa"]]:
					if a.has(par[1]):
						a[par[1]] = troca.call(par[0], a[par[1]])
		"missao":
			d["proxima"] = troca.call("missao", d.get("proxima", ""))
			for o: Dictionary in (d.get("objetivos", []) as Array) + (d.get("falha", []) as Array):
				match str(o.get("tipo", "")):
					"conversa":
						o["nome"] = troca.call("conversa", o.get("nome", ""))
					"caixinha":
						o["nome"] = troca.call("caixinha", o.get("nome", ""))
		"conversa":
			for fl: Dictionary in (d.get("falas", {}) as Dictionary).values():
				for rp: Dictionary in fl.get("respostas", []):
					for k: String in ["missao", "se_missao"]:
						var x: Variant = rp.get(k)
						if x is Dictionary and x.has("nome"):
							x["nome"] = troca.call("missao", x["nome"])


## Iguais depois de passar pelo JSON (no arquivo os números inteiros viram decimais).
static func _igual(a: Variant, b: Variant) -> bool:
	return JSON.stringify(JSON.parse_string(JSON.stringify(a))) == JSON.stringify(JSON.parse_string(JSON.stringify(b)))


static func _por(projeto: CowProjeto, tipo: String, id: String, dados: Variant) -> void:
	match tipo:
		"modelo":
			var m := CowProjeto._modelo_limpo(CowTipos.de_json(dados))
			m["id"] = id
			projeto.modelos[id] = m
		"regra":
			var g := CowGrafo.de_json(dados)
			g.tipo = "regra"
			projeto.regras[id] = g
		"caixinha":
			var g2 := CowGrafo.de_json(dados)
			g2.tipo = "caixinha"
			projeto.caixinhas[id] = g2
		"peca":
			if projeto.pasta == "":
				return
			var pasta := projeto.pasta.path_join("pecas")
			DirAccess.make_dir_recursive_absolute(pasta)
			var caminho := pasta.path_join(id + ".cow.json")
			var f := FileAccess.open(caminho, FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(dados))
				f.close()
				projeto.pecas[id] = caminho
		"material":
			projeto.materiais[int(id)] = dados
		"carimbo":
			projeto.carimbos[id] = CowTipos.de_json(dados)
		"esqueleto":
			projeto.esqueletos[id] = dados
			projeto.esqueleto_mudou(id)
		"som", "musica":
			var d: Dictionary = (dados as Dictionary).duplicate(true)
			if d.has("_arquivo_dados"):
				var bytes := Marshalls.base64_to_raw(str(d["_arquivo_dados"]))
				d.erase("_arquivo_dados")
				if projeto.pasta != "":
					var ext := str(d.get("arquivo", "x.ogg")).get_extension()
					DirAccess.make_dir_recursive_absolute(projeto.pasta.path_join("sons"))
					var rel := "sons/%s.%s" % [id, ext]
					var f := FileAccess.open(projeto.pasta.path_join(rel), FileAccess.WRITE)
					if f:
						f.store_buffer(bytes)
						f.close()
						d["arquivo"] = rel
			_dic(projeto, tipo)[id] = d
		_:
			_dic(projeto, tipo)[id] = dados
