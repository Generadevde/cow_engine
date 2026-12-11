class_name CowManualPaginas
## As páginas do Manual (pasta res://manual, uma página por arquivo .md) e a referência feita na hora
## a partir do próprio motor (as caixinhas vêm de CowOps: o Manual não fica desatualizado).
##
## Formato de uma página:
##   # Título
##   > Resumo de uma linha (aparece nas listas e na busca)
##   @grupo Comece aqui | Objetivos | Ferramentas | Referência | Limites
##   @ordem 3
##   @palavras palavras, que, a, busca, acha
##   @espaco Efeitos            (a ajuda do espaço Efeitos abre esta página)
##   texto com ## Seção, ### Subseção, - lista, 1. passos, **negrito**, `nome`, e:
##   [[pagina]] ou [[pagina|texto]]   link para outra página
##   {abrir:Mundo}                    botão que abre o espaço
##   {caixinha:cmb.lancar}            a caixinha pelo nome, com a ficha dela
##   {demo:caverna}                   abre a demonstração (um projeto à parte, para mexer à vontade)
##   {tutorial}                       abre os Primeiros passos
##   ![legenda](img/arquivo.png)      ilustração
##   ## Avançado: ...                 seção que só aparece com "Mostrar o avançado"

const PASTA := "res://manual"
const GRUPOS := ["Comece aqui", "Objetivos", "Ferramentas", "Referência", "Limites"]
const ESPACOS := ["Peças", "Materiais", "Efeitos", "Animação", "Som", "Mundo", "Lógica", "IA", "Telas", "Jogar"]
## As demonstrações que {demo:id} abre (CowDemos faz cada uma).
const DEMOS := {"caverna": "Caverna, ponte e andares", "combate": "Combate e barra de vida", "conversa": "Conversa que dá missão", "cameras": "Câmeras e interiores", "mecanismos": "Mecanismos e ligações", "turnos": "Combate por turnos", "criacao": "Criação de personagem", "ia": "Mentes de exemplo"}

const COR_TITULO := "#f2b84b"
const COR_LINK := "#7ec8ff"
const COR_BOTAO := "#8fe39a"
const COR_CODIGO := "#e0c48a"

static var _paginas := {}  ## id -> {"id", "titulo", "resumo", "grupo", "ordem", "palavras", "espaco", "corpo"}


## Todas as páginas (lidas uma vez).
static func todas() -> Dictionary:
	if _paginas.is_empty():
		recarregar()
	return _paginas


static func recarregar() -> void:
	_paginas.clear()
	var dir := DirAccess.open(PASTA)
	if dir == null:
		return
	for arq in dir.get_files():
		if arq.ends_with(".md"):
			var id := arq.trim_suffix(".md")
			_paginas[id] = ler(id, FileAccess.get_file_as_string(PASTA.path_join(arq)))
	_paginas["caixinhas"] = {"id": "caixinhas", "titulo": "Todas as caixinhas", "resumo": "As caixinhas do motor por grupo, feitas na hora a partir dele (sempre em dia).",
		"grupo": "Referência", "ordem": 99, "palavras": "caixinha, referência, lista, todas", "espaco": "", "corpo": "", "indice": true}
	for cat: String in CowOps.CATEGORIAS:
		var rid := "ref_" + CowBusca.sem_acento(cat).replace(" ", "_")
		_paginas[rid] = {"id": rid, "titulo": "Caixinhas: " + cat, "resumo": "Todas as caixinhas do grupo %s, com o que recebem e o que devolvem." % cat,
			"grupo": "Referência", "ordem": 100 + CowOps.CATEGORIAS.find(cat), "palavras": "", "espaco": "", "corpo": "", "categoria": cat}


## Lê o texto de uma página.
static func ler(id: String, texto: String) -> Dictionary:
	var p := {"id": id, "titulo": id, "resumo": "", "grupo": "Objetivos", "ordem": 50, "palavras": "", "espaco": "", "corpo": ""}
	var corpo: PackedStringArray = []
	var no_topo := true
	for linha in texto.split("\n"):
		var l := linha.strip_edges(false, true)
		if no_topo:
			if l.begins_with("# "):
				p["titulo"] = l.substr(2).strip_edges()
				continue
			if l.begins_with("> "):
				p["resumo"] = l.substr(2).strip_edges()
				continue
			if l.begins_with("@"):
				var i := l.find(" ")
				var k := l.substr(1, i - 1) if i > 0 else l.substr(1)
				var v := l.substr(i + 1).strip_edges() if i > 0 else ""
				if k == "ordem":
					p["ordem"] = int(v)
				else:
					p[k] = v
				continue
			if l == "":
				continue
			no_topo = false
		corpo.append(l)
	p["corpo"] = "\n".join(corpo)
	return p


## As páginas de um grupo, na ordem.
static func do_grupo(grupo: String) -> Array:
	var r: Array = []
	for p: Dictionary in todas().values():
		if p["grupo"] == grupo:
			r.append(p)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ordem"] < b["ordem"] if a["ordem"] != b["ordem"] else str(a["titulo"]) < str(b["titulo"]))
	return r


## A página que ajuda no espaço aberto ("" se nenhuma diz que é dele).
static func do_espaco(espaco: String) -> String:
	for p: Dictionary in todas().values():
		if p["espaco"] == espaco:
			return p["id"]
	return ""


# --- desenhar ----------------------------------------------------------------------------------

## A página em BBCode para o RichTextLabel. Os links são metas: pagina:id, abrir:Espaço, caixinha:op,
## demo:id, tutorial, por:op.
static func bbcode(id: String, avancado: bool) -> String:
	if id == "inicio":
		return _inicio()
	if id.begins_with("caixinha:"):
		return _ficha_caixinha(id.substr(9))
	var p: Dictionary = todas().get(id, {})
	if p.is_empty():
		return "[color=#e08080]Esta página não existe: %s[/color]" % _esc(id)
	var r := "[font_size=22][b]%s[/b][/font_size]\n" % _esc(p["titulo"])
	if p["resumo"] != "":
		r += "[color=#a9a9a9][i]%s[/i][/color]\n" % _inline(p["resumo"])
	r += "\n"
	if p.has("categoria"):
		return r + _ref_categoria(p["categoria"])
	if p.has("indice"):
		return r + _indice_caixinhas()
	var escondida := false
	var tem_avancado := false
	for l: String in (p["corpo"] as String).split("\n"):
		if l.begins_with("## "):
			escondida = l.substr(3).begins_with("Avançado") and not avancado
			if l.substr(3).begins_with("Avançado"):
				tem_avancado = true
		if escondida:
			continue
		r += _linha(l) + "\n"
	if tem_avancado and not avancado:
		r += "\n[color=#a9a9a9][i]Esta página tem uma parte avançada: marque \"Mostrar o avançado\" em cima.[/i][/color]\n"
	return r


static func _linha(l: String) -> String:
	if l.begins_with("### "):
		return "[b]%s[/b]" % _inline(l.substr(4))
	if l.begins_with("## "):
		return "[font_size=17][b][color=%s]%s[/color][/b][/font_size]" % [COR_TITULO, _inline(l.substr(3))]
	if l.begins_with("- "):
		return "[indent]•  %s[/indent]" % _inline(l.substr(2))
	if l.begins_with("  - "):
		return "[indent][indent]◦  %s[/indent][/indent]" % _inline(l.substr(4))
	var m := RegEx.create_from_string("^(\\d+)\\. (.*)$").search(l)
	if m:
		return "[indent][b]%s.[/b]  %s[/indent]" % [m.get_string(1), _inline(m.get_string(2))]
	if l.begins_with("!["):
		var mi := RegEx.create_from_string("^!\\[(.*)\\]\\((.*)\\)$").search(l)
		if mi:
			var cam := PASTA.path_join(mi.get_string(2))
			if ResourceLoader.exists(cam) or FileAccess.file_exists(cam):
				return "[center][img=430]%s[/img]\n[color=#a9a9a9][i]%s[/i][/color][/center]" % [cam, _esc(mi.get_string(1))]
			return "[color=#a9a9a9][i](%s)[/i][/color]" % _esc(mi.get_string(1))
	return _inline(l)


## Negrito, código, links e botões dentro de uma linha; o resto é texto (os colchetes não viram BBCode).
static func _inline(t: String) -> String:
	var re := RegEx.create_from_string("\\[\\[([^\\]|]+)(?:\\|([^\\]]+))?\\]\\]|\\{(abrir|caixinha|demo|tutorial)(?::([^}]+))?\\}|\\*\\*([^*]+)\\*\\*|`([^`]+)`")
	var r := ""
	var i := 0
	for m in re.search_all(t):
		r += _esc(t.substr(i, m.get_start() - i))
		i = m.get_end()
		if m.get_string(1) != "":
			var alvo := m.get_string(1).strip_edges()
			var texto := m.get_string(2) if m.get_string(2) != "" else str(todas().get(alvo, {}).get("titulo", alvo))
			r += "[url=pagina:%s][color=%s]%s[/color][/url]" % [alvo, COR_LINK, _esc(texto)]
		elif m.get_string(3) != "":
			var tipo := m.get_string(3)
			var arg := m.get_string(4).strip_edges()
			match tipo:
				"abrir":
					r += "[url=abrir:%s][color=%s][b]▸ Abrir %s[/b][/color][/url]" % [arg, COR_BOTAO, _esc(arg)]
				"caixinha":
					var op: Dictionary = CowOps.lista().get(arg, {})
					r += "[url=caixinha:%s][color=%s]%s[/color][/url]" % [arg, COR_LINK, _esc(str(op.get("nome", arg)))]
				"demo":
					r += "[url=demo:%s][color=%s][b]▸ Abrir a demonstração \"%s\"[/b][/color][/url]" % [arg, COR_BOTAO, _esc(str(DEMOS.get(arg, arg)))]
				"tutorial":
					r += "[url=tutorial][color=%s][b]▸ Primeiros passos[/b][/color][/url]" % COR_BOTAO
		elif m.get_string(5) != "":
			r += "[b]%s[/b]" % _esc(m.get_string(5))
		elif m.get_string(6) != "":
			r += "[color=%s][code]%s[/code][/color]" % [COR_CODIGO, _esc(m.get_string(6))]
	r += _esc(t.substr(i))
	return r


static func _esc(t: String) -> String:
	return t.replace("[", "[lb]")


static func _inicio() -> String:
	var r := "[font_size=22][b]Manual do Cow Studio[/b][/font_size]\n"
	r += "[color=#a9a9a9]Tudo aqui funciona sem internet. Procure em cima por palavras (\"pular\", \"vida em cima da cabeça\", \"chuva\") ou escolha pelo que quer fazer. F1 abre a página do espaço aberto.[/color]\n\n"
	r += "Novo por aqui? [url=tutorial][color=%s][b]▸ Primeiros passos[/b][/color][/url] [color=#a9a9a9](desafios curtos que ensinam criando: uma galinha com fome, que procura comida, bota ovos…)[/color]\n" % COR_BOTAO
	for g: String in GRUPOS:
		var lista := do_grupo(g)
		if lista.is_empty():
			continue
		r += "\n[font_size=17][b][color=%s]%s[/color][/b][/font_size]\n" % [COR_TITULO, g]
		if g == "Referência":
			r += "[indent]•  [url=pagina:caixinhas][color=%s]Todas as caixinhas, por grupo[/color][/url][/indent]\n" % COR_LINK
			for p: Dictionary in lista:
				if not p.has("categoria") and p["id"] != "caixinhas":
					r += "[indent]•  [url=pagina:%s][color=%s]%s[/color][/url]  [color=#a9a9a9]%s[/color][/indent]\n" % [p["id"], COR_LINK, _esc(p["titulo"]), _inline(p["resumo"])]
			continue
		for p: Dictionary in lista:
			r += "[indent]•  [url=pagina:%s][color=%s]%s[/color][/url]  [color=#a9a9a9]%s[/color][/indent]\n" % [p["id"], COR_LINK, _esc(p["titulo"]), _inline(p["resumo"])]
	return r


# --- referência das caixinhas (feita do motor) ---------------------------------------------------

static func _indice_caixinhas() -> String:
	var conta := {}
	for op: Dictionary in CowOps.lista().values():
		if not str(op["id"]).begins_with("cx."):
			conta[op["cat"]] = int(conta.get(op["cat"], 0)) + 1
	var total := 0
	var r := ""
	for cat: String in CowOps.CATEGORIAS:
		total += int(conta.get(cat, 0))
		r += "[indent]•  [url=pagina:%s][color=%s]%s[/color][/url]  [color=#a9a9a9]%d[/color][/indent]\n" % ["ref_" + CowBusca.sem_acento(cat).replace(" ", "_"), COR_LINK, cat, int(conta.get(cat, 0))]
	return "[color=#a9a9a9]%d caixinhas no motor desta versão. Procurar em cima também acha caixinhas pelo que você quer fazer.[/color]\n\n" % total + r


static func _ref_categoria(cat: String) -> String:
	var r := ""
	var ops: Array = []
	for op: Dictionary in CowOps.lista().values():
		if op["cat"] == cat and not str(op["id"]).begins_with("cx."):
			ops.append(op)
	ops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["nome"]) < str(b["nome"]))
	r += "[color=#a9a9a9]%d caixinhas. Para pôr uma: abra uma regra na Lógica e clique no nome (ou \"+ Pôr caixinha\" e procure).[/color]\n\n" % ops.size()
	for op: Dictionary in ops:
		r += _resumo_op(op) + "\n"
	return r


static func _resumo_op(op: Dictionary) -> String:
	var r := "[url=caixinha:%s][color=%s][b]%s[/b][/color][/url]" % [op["id"], COR_LINK, _esc(op["nome"])]
	if op["evento"]:
		r += "  [color=#a9a9a9](evento)[/color]"
	r += "\n[indent]%s[/indent]" % _esc(op["desc"])
	return r


static func _ficha_caixinha(id: String) -> String:
	var op: Dictionary = CowOps.lista().get(id, {})
	if op.is_empty():
		return "[color=#e08080]Esta caixinha não existe: %s[/color]" % _esc(id)
	var r := "[font_size=22][b]%s[/b][/font_size]\n" % _esc(op["nome"])
	r += "[color=#a9a9a9]Caixinha do grupo [url=pagina:%s][color=%s]%s[/color][/url]%s.[/color]\n\n" % ["ref_" + CowBusca.sem_acento(op["cat"]).replace(" ", "_"), COR_LINK, _esc(op["cat"]), " · é um evento (começa uma regra)" if op["evento"] else ""]
	r += _esc(op["desc"]) + "\n"
	var ex := str(CowBusca.EXEMPLOS.get(id, ""))
	if ex != "":
		r += "\n[b]Exemplo:[/b] %s\n" % _esc(ex)
	var ents: Array = op["ent"]
	if not ents.is_empty():
		r += "\n[font_size=17][b][color=%s]%s[/color][/b][/font_size]\n" % [COR_TITULO, "Você escreve na caixinha" if op["evento"] else "Recebe"]
		for e: Array in ents:
			var padrao := "" if e[2] == null else "  (se não ligar: %s)" % str(e[2])
			r += "[indent]•  [b]%s[/b] [color=#a9a9a9]%s%s[/color][/indent]\n" % [_esc(str(e[0])), _tipo(str(e[1])), _esc(padrao)]
	var sai: Array = op["sai"]
	if not sai.is_empty():
		r += "\n[font_size=17][b][color=%s]%s[/color][/b][/font_size]\n" % [COR_TITULO, "Traz" if op["evento"] else "Devolve"]
		for s: Array in sai:
			r += "[indent]•  [b]%s[/b] [color=#a9a9a9]%s[/color][/indent]\n" % [_esc(str(s[0])), _tipo(str(s[1]))]
	if not (op["fsai"] as Array).is_empty():
		r += "\n[font_size=17][b][color=%s]Depois segue por[/color][/b][/font_size]\n" % COR_TITULO
		r += "[indent]%s[/indent]\n" % _esc(", ".join(op["fsai"]))
	r += "\n[url=por:%s][color=%s][b]▸ Pôr no quadro aberto da Lógica[/b][/color][/url]\n" % [id, COR_BOTAO]
	return r


static func _tipo(t: String) -> String:
	var nomes := {"num": "número", "texto": "texto", "sim_nao": "sim ou não", "ponto": "ponto (x, y, z)", "entidade": "uma coisa do mundo",
		"lista": "lista", "tabela": "tabela", "opcao": "escolha", "qualquer": "qualquer valor", "cor": "cor"}
	return "(%s)" % nomes.get(t, t)


# --- busca ----------------------------------------------------------------------------------------

## Procura páginas e caixinhas por palavras e intenções. Devolve [{"tipo": "pagina"|"caixinha", "id", "titulo", "resumo"}].
static func buscar(texto: String) -> Array:
	var q := CowBusca.sem_acento(texto.strip_edges())
	if q.length() < 2:
		return []
	var palavras: Array = []
	for w in q.split(" ", false):
		if w.length() >= 2 and not w in ["de", "da", "do", "um", "uma", "que", "eu", "como", "para", "com", "no", "na", "os", "as", "em", "quero", "fazer"]:
			palavras.append(w)
	if palavras.is_empty():
		palavras = [q]
	var notas := {}
	for p: Dictionary in todas().values():
		var tit := CowBusca.sem_acento(p["titulo"])
		var pal := CowBusca.sem_acento(p["palavras"])
		var res := CowBusca.sem_acento(p["resumo"])
		var cor := CowBusca.sem_acento(p["corpo"])
		var n := 0.0
		if tit.contains(q):
			n += 25
		for w: String in palavras:
			if tit.contains(w):
				n += 10
			if pal.contains(w):
				n += 8
			if res.contains(w):
				n += 4
			n += mini(cor.count(w), 5)
		if n > 0:
			notas["p:" + p["id"]] = n
	var frase := " " + q + " "
	for chave: String in CowBusca.INTENCOES:
		if frase.contains(chave):
			for op: String in CowBusca.INTENCOES[chave]:
				notas["c:" + op] = float(notas.get("c:" + op, 0.0)) + 7.0
	for op: Dictionary in CowOps.lista().values():
		if str(op["id"]).begins_with("cx."):
			continue
		var nome := CowBusca.sem_acento(op["nome"])
		var desc := CowBusca.sem_acento(op["desc"])
		var n2 := 0.0
		if nome.contains(q):
			n2 += 12
		for w: String in palavras:
			if nome.contains(w):
				n2 += 5
			if desc.contains(w):
				n2 += 1
		if n2 > 0:
			notas["c:" + op["id"]] = float(notas.get("c:" + op["id"], 0.0)) + n2
	var chaves := notas.keys()
	chaves.sort_custom(func(a: String, b: String) -> bool:
		var pa := 1.6 if a.begins_with("p:") else 1.0  # páginas primeiro quando empatam
		var pb := 1.6 if b.begins_with("p:") else 1.0
		return notas[a] * pa > notas[b] * pb)
	var r: Array = []
	var n_p := 0
	var n_c := 0
	for k: String in chaves:
		if k.begins_with("p:") and n_p < 8:
			var pg: Dictionary = todas()[k.substr(2)]
			r.append({"tipo": "pagina", "id": pg["id"], "titulo": pg["titulo"], "resumo": pg["resumo"]})
			n_p += 1
		elif k.begins_with("c:") and n_c < 8:
			var op2: Dictionary = CowOps.lista().get(k.substr(2), {})
			if not op2.is_empty():
				r.append({"tipo": "caixinha", "id": op2["id"], "titulo": op2["nome"], "resumo": op2["desc"]})
				n_c += 1
	return r


## Os resultados da busca em BBCode.
static func bbcode_busca(texto: String) -> String:
	var res := buscar(texto)
	if res.is_empty():
		return "[color=#a9a9a9]Nada achado para \"%s\". Tente outra palavra (\"vida\", \"pular\", \"loja\", \"chuva\") ou volte ao começo.[/color]" % _esc(texto)
	var r := "[font_size=17][b][color=%s]Páginas[/color][/b][/font_size]\n" % COR_TITULO
	var tem_p := false
	for x: Dictionary in res:
		if x["tipo"] == "pagina":
			tem_p = true
			r += "[indent]•  [url=pagina:%s][color=%s]%s[/color][/url]  [color=#a9a9a9]%s[/color][/indent]\n" % [x["id"], COR_LINK, _esc(x["titulo"]), _inline(x["resumo"])]
	if not tem_p:
		r += "[indent][color=#a9a9a9]nenhuma[/color][/indent]\n"
	r += "\n[font_size=17][b][color=%s]Caixinhas[/color][/b][/font_size]\n" % COR_TITULO
	for x: Dictionary in res:
		if x["tipo"] == "caixinha":
			r += "[indent]•  [url=caixinha:%s][color=%s]%s[/color][/url]  [color=#a9a9a9]%s[/color][/indent]\n" % [x["id"], COR_LINK, _esc(x["titulo"]), _esc(x["resumo"])]
	return r


# --- conferência (os testes usam) ------------------------------------------------------------------

## Problemas nas páginas: link para página que não existe, caixinha que não existe, espaço errado, demo
## que não existe, imagem que falta.
static func problemas() -> Array:
	var r: Array = []
	var re := RegEx.create_from_string("\\[\\[([^\\]|]+)(?:\\|[^\\]]+)?\\]\\]|\\{(abrir|caixinha|demo)(?::([^}]+))?\\}|!\\[[^\\]]*\\]\\(([^)]+)\\)")
	for p: Dictionary in todas().values():
		if p.has("categoria"):
			continue
		if not p["grupo"] in GRUPOS:
			r.append("%s: grupo \"%s\" não existe" % [p["id"], p["grupo"]])
		for m in re.search_all(str(p["corpo"]) + "\n" + str(p["resumo"])):
			if m.get_string(1) != "" and not todas().has(m.get_string(1).strip_edges()):
				r.append("%s: link para a página \"%s\", que não existe" % [p["id"], m.get_string(1)])
			match m.get_string(2):
				"abrir":
					if not m.get_string(3).strip_edges() in ESPACOS:
						r.append("%s: espaço \"%s\" não existe" % [p["id"], m.get_string(3)])
				"caixinha":
					if not CowOps.lista().has(m.get_string(3).strip_edges()):
						r.append("%s: caixinha \"%s\" não existe" % [p["id"], m.get_string(3)])
				"demo":
					if not DEMOS.has(m.get_string(3).strip_edges()):
						r.append("%s: demonstração \"%s\" não existe" % [p["id"], m.get_string(3)])
			if m.get_string(4) != "" and not FileAccess.file_exists(PASTA.path_join(m.get_string(4))):
				r.append("%s: imagem \"%s\" não existe" % [p["id"], m.get_string(4)])
	return r
