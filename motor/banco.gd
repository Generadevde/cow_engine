class_name CowBanco
extends RefCounted
## Bancos de dados do projeto: tabelas que ele preenche no Studio (itens com preço e peso, inimigos,
## receitas, falas, tesouros) e que as regras leem. Não mudam durante o jogo: o que muda fica nas
## entidades e no Mundo.
##
## banco = {"id", "nome", "descricao", "colunas": [{"nome", "tipo": "texto"|"num"|"sim_nao"}],
##          "linhas": [{coluna: valor}]}
## A primeira coluna é o nome da linha (por ela "Valor do banco" acha a linha).

const TIPOS := ["texto", "num", "sim_nao"]
const NOME_TIPO := {"texto": "texto", "num": "número", "sim_nao": "sim ou não"}


static func novo(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "descricao": "", "colunas": [{"nome": "nome", "tipo": "texto"}], "linhas": []}


static func achar(bancos: Dictionary, texto: String) -> Dictionary:
	if bancos.has(texto):
		return bancos[texto]
	var s := Catalogo.simples(texto)
	for b: Dictionary in bancos.values():
		if Catalogo.simples(str(b.get("nome", ""))) == s:
			return b
	return {}


static func colunas(b: Dictionary) -> Array:
	return b.get("colunas", []).map(func(c: Dictionary) -> String: return str(c.get("nome", "")))


static func tipo(b: Dictionary, coluna: String) -> String:
	for c: Dictionary in b.get("colunas", []):
		if c.get("nome") == coluna:
			return str(c.get("tipo", "texto"))
	return "texto"


## Um valor escrito na tabela, no tipo da coluna.
static func converter(t: String, v: Variant) -> Variant:
	match t:
		"num":
			if v is float or v is int:
				return float(v)
			var tx := str(v).strip_edges().replace(",", ".")
			return float(tx) if tx.is_valid_float() else 0.0
		"sim_nao":
			if v is bool:
				return v
			return str(v).strip_edges().to_lower() in ["sim", "s", "1", "true", "verdadeiro", "x"]
	return "" if v == null else str(v)


## A linha como tabela (todas as colunas, mesmo as vazias, já no tipo certo).
static func linha(b: Dictionary, i: int) -> Dictionary:
	var ls: Array = b.get("linhas", [])
	if i < 0 or i >= ls.size():
		return {}
	var r := {}
	for c: Dictionary in b.get("colunas", []):
		r[c["nome"]] = converter(str(c.get("tipo", "texto")), (ls[i] as Dictionary).get(c["nome"], null))
	return r


static func todas(b: Dictionary) -> Array:
	var r: Array = []
	for i in (b.get("linhas", []) as Array).size():
		r.append(linha(b, i))
	return r


## A primeira linha em que a coluna é igual ao valor (sem ligar para maiúsculas). Coluna vazia = a primeira.
static func achar_linha(b: Dictionary, coluna: String, valor: Variant) -> Dictionary:
	var cols := colunas(b)
	if cols.is_empty():
		return {}
	if coluna == "":
		coluna = cols[0]
	var t := tipo(b, coluna)
	for l: Dictionary in todas(b):
		var x: Variant = l.get(coluna)
		if t == "num":
			if is_equal_approx(float(x), float(converter("num", valor))):
				return l
		elif t == "sim_nao":
			if bool(x) == bool(converter("sim_nao", valor)):
				return l
		elif str(x).to_lower() == str(valor).to_lower():
			return l
	return {}


## Renomeia uma coluna (as linhas acompanham).
static func renomear_coluna(b: Dictionary, antes: String, depois: String) -> void:
	if antes == depois or depois == "" or colunas(b).has(depois):
		return
	for c: Dictionary in b.get("colunas", []):
		if c.get("nome") == antes:
			c["nome"] = depois
	for l: Dictionary in b.get("linhas", []):
		if l.has(antes):
			l[depois] = l[antes]
			l.erase(antes)


static func apagar_coluna(b: Dictionary, nome: String) -> void:
	b["colunas"] = (b.get("colunas", []) as Array).filter(func(c: Dictionary) -> bool: return c.get("nome") != nome)
	for l: Dictionary in b.get("linhas", []):
		l.erase(nome)


## Lê um texto separado por tabulação ou ponto e vírgula (colado de uma planilha): a primeira linha
## são os nomes das colunas. Troca o que o banco tinha. Devolve quantas linhas entraram.
static func colar(b: Dictionary, texto: String) -> int:
	var linhas := texto.strip_edges().split("\n", false)
	if linhas.is_empty():
		return 0
	var sep := "\t" if linhas[0].contains("\t") else (";" if linhas[0].contains(";") else ",")
	var cab: Array = Array(linhas[0].split(sep)).map(func(x: String) -> String: return x.strip_edges())
	var cols: Array = []
	for nm: String in cab:
		cols.append({"nome": nm, "tipo": "texto"})
	var rows: Array = []
	for i in range(1, linhas.size()):
		var cel := linhas[i].split(sep)
		var r := {}
		for j in cab.size():
			r[cab[j]] = cel[j].strip_edges() if j < cel.size() else ""
		rows.append(r)
	# coluna em que tudo é número vira número
	for c: Dictionary in cols:
		var tudo_num := not rows.is_empty()
		for r: Dictionary in rows:
			var tx := str(r.get(c["nome"], "")).replace(",", ".")
			if tx != "" and not tx.is_valid_float():
				tudo_num = false
				break
		if tudo_num:
			c["tipo"] = "num"
			for r: Dictionary in rows:
				r[c["nome"]] = converter("num", r.get(c["nome"], ""))
	b["colunas"] = cols
	b["linhas"] = rows
	return rows.size()
