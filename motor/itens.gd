class_name CowItens
## Ferramentas de inventário (não um inventário pronto): guardar com pilhas, casas e peso, tirar,
## contar, pesar, passar de um para outro, dividir pilhas, ordenar, filtrar e receitas.
## Um item é uma tabela {"nome", "quantidade", ...as suas propriedades (peso, raridade, icone...)} ou uma
## entidade (o nome dela ou do modelo; "quantidade" nas propriedades). A lista fica numa propriedade da
## entidade (o inventário do jogador, de um baú, de uma loja, de uma cidade). As regras montam o resto.


## O nome de um item (tabela, entidade ou texto).
static func nome_de(sim: CowSim, x: Variant) -> String:
	if x is CowEntidade:
		var e := x as CowEntidade
		return e.nome if e.nome != "" else str(sim.projeto.modelos.get(e.modelo, {}).get("nome", e.modelo))
	if x is Dictionary:
		return str(x.get("nome", ""))
	return CowTipos.texto(x)


static func qtd_de(x: Variant) -> float:
	if x is CowEntidade:
		return float((x as CowEntidade).props.get("quantidade", 1.0))
	if x is Dictionary:
		return float(x.get("quantidade", x.get("qtd", 1.0)))
	return 1.0


static func _por_qtd(x: Variant, q: float) -> void:
	if x is CowEntidade:
		(x as CowEntidade).props["quantidade"] = q
	elif x is Dictionary:
		x.erase("qtd")
		x["quantidade"] = q


static func _valor(sim: CowSim, x: Variant, campo: String) -> Variant:
	if campo == "nome":
		return nome_de(sim, x)
	if campo == "quantidade":
		return qtd_de(x)
	if x is CowEntidade:
		return sim.ler(x, campo)
	if x is Dictionary:
		return x.get(campo)
	return null


## O peso de toda a lista (peso de cada item vezes a quantidade).
static func peso(sim: CowSim, lista: Array, campo := "peso") -> float:
	var t := 0.0
	for x: Variant in lista:
		var v: Variant = _valor(sim, x, campo)
		if v is float or v is int:
			t += float(v) * qtd_de(x)
	return t


## Quantos daquele nome a lista tem (somando as pilhas).
static func quantos(sim: CowSim, lista: Array, nome: String) -> float:
	var t := 0.0
	var s := Catalogo.simples(nome)
	for x: Variant in lista:
		if Catalogo.simples(nome_de(sim, x)) == s:
			t += qtd_de(x)
	return t


## Guarda "qtd" de um item na lista: completa as pilhas que já existem (até "pilha"; 0 = sem limite),
## depois abre casas novas (até "casas"; 0 = sem limite), sem passar do peso máximo (0 = sem limite).
## Devolve {"lista": nova, "guardou", "sobrou"}. Entidade não empilha: entra inteira ou não entra.
static func guardar(sim: CowSim, lista: Array, item: Variant, qtd: float, pilha := 0.0, casas := 0.0, peso_max := 0.0, campo_peso := "peso") -> Dictionary:
	var r := lista.duplicate()
	var nome := nome_de(sim, item)
	var s := Catalogo.simples(nome)
	var p_un := 0.0
	var pv: Variant = _valor(sim, item, campo_peso)
	if pv is float or pv is int:
		p_un = float(pv)
	var cabe_peso := INF
	if peso_max > 0.0 and p_un > 0.0:
		cabe_peso = floorf(maxf(peso_max - peso(sim, r, campo_peso), 0.0) / p_un + 0.0001)
	var falta := minf(qtd, cabe_peso)
	if item is CowEntidade:
		var q0 := qtd_de(item)
		if (casas > 0.0 and r.size() >= int(casas)) or q0 > cabe_peso:
			return {"lista": lista, "guardou": 0.0, "sobrou": q0}
		r.append(item)
		return {"lista": r, "guardou": q0, "sobrou": 0.0}
	var guardou := 0.0
	# completa as pilhas
	for x: Variant in r:
		if falta <= 0.0:
			break
		if x is Dictionary and Catalogo.simples(nome_de(sim, x)) == s:
			var q := qtd_de(x)
			var cabe := (pilha - q) if pilha > 0.0 else falta
			var pos := minf(maxf(cabe, 0.0), falta)
			if pos > 0.0:
				_por_qtd(x, q + pos)
				falta -= pos
				guardou += pos
	# casas novas
	while falta > 0.0 and (casas <= 0.0 or r.size() < int(casas)):
		var novo: Dictionary = (item as Dictionary).duplicate(true) if item is Dictionary else {"nome": nome}
		var q2 := minf(falta, pilha) if pilha > 0.0 else falta
		_por_qtd(novo, q2)
		r.append(novo)
		falta -= q2
		guardou += q2
	return {"lista": r, "guardou": guardou, "sobrou": qtd - guardou}


## Tira "qtd" daquele nome (das últimas pilhas primeiro); pilhas vazias somem.
## Devolve {"lista", "tirou", "itens": [o que saiu, cada um com a quantidade que saiu]}.
static func tirar(sim: CowSim, lista: Array, nome: String, qtd: float) -> Dictionary:
	var r := lista.duplicate()
	var s := Catalogo.simples(nome)
	var falta := qtd
	var saiu: Array = []
	var i := r.size() - 1
	while i >= 0 and falta > 0.0:
		var x: Variant = r[i]
		if Catalogo.simples(nome_de(sim, x)) == s:
			var q := qtd_de(x)
			var tira := minf(q, falta)
			if x is Dictionary:
				var parte: Dictionary = (x as Dictionary).duplicate(true)
				_por_qtd(parte, tira)
				saiu.append(parte)
				if tira >= q:
					r.remove_at(i)
				else:
					var resto: Dictionary = (x as Dictionary).duplicate(true)
					_por_qtd(resto, q - tira)
					r[i] = resto
			else:
				saiu.append(x)
				r.remove_at(i)
				tira = q
			falta -= tira
		i -= 1
	return {"lista": r, "tirou": qtd - maxf(falta, 0.0), "itens": saiu}


## Divide a pilha da posição (1 = a primeira): "qtd" vai para uma casa nova no fim.
static func dividir(lista: Array, posicao: int, qtd: float) -> Array:
	var r := lista.duplicate()
	var i := posicao - 1
	if i < 0 or i >= r.size() or not (r[i] is Dictionary):
		return r
	var q := qtd_de(r[i])
	if qtd <= 0.0 or qtd >= q:
		return r
	var a: Dictionary = (r[i] as Dictionary).duplicate(true)
	_por_qtd(a, q - qtd)
	var b: Dictionary = (r[i] as Dictionary).duplicate(true)
	_por_qtd(b, qtd)
	r[i] = a
	r.append(b)
	return r


## A lista em ordem de um campo (nome, quantidade, peso, raridade...). Quem não tem o campo vai no fim.
static func ordenar(sim: CowSim, lista: Array, campo: String, decrescente := false) -> Array:
	var com: Array = []
	var sem: Array = []
	for x: Variant in lista:
		var v: Variant = _valor(sim, x, campo)
		if v == null or (v is String and v == ""):
			sem.append(x)
		else:
			com.append([v, x])
	var numeros := com.all(func(a: Array) -> bool: return a[0] is float or a[0] is int)
	com.sort_custom(func(a: Array, b: Array) -> bool:
		if numeros:
			return float(a[0]) < float(b[0])
		return CowTipos.texto(a[0]).naturalnocasecmp_to(CowTipos.texto(b[0])) < 0)
	if decrescente:
		com.reverse()
	return com.map(func(a: Array) -> Variant: return a[1]) + sem


## Só os itens em que o campo compara com o valor ("=", "≠", ">", "<", "≥", "≤").
static func filtrar(sim: CowSim, lista: Array, campo: String, comparacao: String, valor: Variant) -> Array:
	return lista.filter(func(x: Variant) -> bool: return CowOps.comparar(_valor(sim, x, campo), comparacao, valor))


## Ingredientes de uma receita: texto ("Madeira x2, Pedra") ou lista de tabelas {"nome", "quantidade"}
## (uma linha de banco de dados). Devolve [[nome, quantidade]].
static func ingredientes(v: Variant) -> Array:
	var r: Array = []
	if v is Array:
		for x: Variant in v:
			if x is Dictionary:
				r.append([str(x.get("nome", "")), float(x.get("quantidade", x.get("qtd", 1.0)))])
			elif x is String:
				r.append_array(ingredientes(x))
		return r
	for parte: String in CowTipos.texto(v).split(","):
		var p := parte.strip_edges()
		if p == "":
			continue
		var q := 1.0
		var m := RegEx.create_from_string("^(.*?)\\s*[xX×]\\s*([0-9.]+)$").search(p)
		if m:
			p = m.get_string(1).strip_edges()
			q = m.get_string(2).to_float()
		r.append([p, q])
	return r


## O que falta para a receita (texto; vazio = tem tudo).
static func falta(sim: CowSim, lista: Array, receita: Variant) -> String:
	var f: Array = []
	for ing: Array in ingredientes(receita):
		var tem := quantos(sim, lista, ing[0])
		if tem < float(ing[1]):
			f.append("%s x%s" % [ing[0], CowTipos.texto(float(ing[1]) - tem)])
	return ", ".join(f)
