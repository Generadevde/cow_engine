class_name CowEsqueleto
## O esqueleto de uma peça de cubinhos: as partes que se mexem (braço, perna, cabeça, cauda, roda,
## tampa...), cada uma com nome, pai e ponto de giro, e quais cubinhos são de cada parte.
## Os cubinhos que não estão em nenhuma parte são da raiz ("corpo").
##
## Formato (guardado no projeto, por peça):
##   {"partes": [{"nome", "pai", "pivo": [x, y, z]}], "cubos": {nome da parte: [x, y, z, x, y, z, ...]},
##    "encaixes": [{"nome", "parte", "pos": [x, y, z], "giro": [x, y, z], "previa"}]}
## Um encaixe é um lugar numa parte onde outra peça pode ser presa (espada na mão, elmo na cabeça):
## a peça presa acompanha a parte quando ela se mexe.
## O ponto de giro está em casas de cubinho (pode ter meio: 3.5 é a divisa entre a casa 3 e a 4).
## Nenhum nome de parte é especial além da raiz: o esqueleto pode ser de gente, bicho, máquina ou qualquer coisa.

const RAIZ := "corpo"


## Um esqueleto só com a raiz, girando no meio de baixo da peça.
static func novo(cubos: Dictionary) -> Dictionary:
	var c := _meio_de_baixo(cubos)
	return {"partes": [{"nome": RAIZ, "pai": "", "pivo": [c.x, c.y, c.z]}], "cubos": {}}


static func _meio_de_baixo(cubos: Dictionary) -> Vector3:
	if cubos.is_empty():
		return Vector3.ZERO
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := -mn
	for c: Vector3i in cubos:
		mn = mn.min(c)
		mx = mx.max(c)
	return Vector3((mn.x + mx.x + 1) * 0.5, mn.y, (mn.z + mx.z + 1) * 0.5)


## Os nomes das partes, a raiz primeiro e cada pai antes dos filhos.
static func ordem(esq: Dictionary) -> Array:
	var partes: Array = esq.get("partes", [])
	var feitos := {}
	var r: Array = []
	var voltas := 0
	while r.size() < partes.size() and voltas < partes.size() + 2:
		voltas += 1
		for p: Dictionary in partes:
			var n := str(p["nome"])
			if feitos.has(n):
				continue
			var pai := str(p.get("pai", ""))
			if pai == "" or feitos.has(pai) or parte(esq, pai).is_empty():
				feitos[n] = true
				r.append(n)
	return r


static func parte(esq: Dictionary, nome: String) -> Dictionary:
	for p: Dictionary in esq.get("partes", []):
		if str(p["nome"]) == nome:
			return p
	return {}


static func nomes(esq: Dictionary) -> Array:
	return esq.get("partes", []).map(func(p: Dictionary) -> String: return str(p["nome"]))


static func pivo(esq: Dictionary, nome: String) -> Vector3:
	var p := parte(esq, nome)
	var v: Array = p.get("pivo", [0, 0, 0])
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


static func mudar_pivo(esq: Dictionary, nome: String, onde: Vector3) -> void:
	var p := parte(esq, nome)
	if not p.is_empty():
		p["pivo"] = [snappedf(onde.x, 0.5), snappedf(onde.y, 0.5), snappedf(onde.z, 0.5)]


## Casa de cubinho -> nome da parte (só os que não são da raiz).
static func mapa(esq: Dictionary) -> Dictionary:
	var m := {}
	var cubos: Dictionary = esq.get("cubos", {})
	for nome: String in cubos:
		var l: Array = cubos[nome]
		@warning_ignore("integer_division")
		for i in l.size() / 3:
			m[Vector3i(int(l[i * 3]), int(l[i * 3 + 1]), int(l[i * 3 + 2]))] = nome
	return m


## Guarda de volta no esqueleto um mapa casa -> parte (a raiz não precisa ser guardada).
static func gravar_mapa(esq: Dictionary, m: Dictionary) -> void:
	var por := {}
	for c: Vector3i in m:
		var n: String = m[c]
		if n == RAIZ or parte(esq, n).is_empty():
			continue
		if not por.has(n):
			por[n] = []
		(por[n] as Array).append_array([c.x, c.y, c.z])
	esq["cubos"] = por


## Cria uma parte nova (nome sem repetir) presa ao pai. Devolve o nome usado.
static func adicionar(esq: Dictionary, nome: String, pai := RAIZ, onde := Vector3.ZERO) -> String:
	nome = nome.strip_edges()
	if nome == "":
		nome = "parte"
	var base := nome
	var n := 2
	while not parte(esq, nome).is_empty():
		nome = "%s %d" % [base, n]
		n += 1
	if parte(esq, pai).is_empty():
		pai = RAIZ
	(esq["partes"] as Array).append({"nome": nome, "pai": pai, "pivo": [onde.x, onde.y, onde.z]})
	return nome


## Troca o nome de uma parte (os filhos e os cubinhos acompanham). False se o nome já existe.
static func renomear(esq: Dictionary, de: String, para: String) -> bool:
	para = para.strip_edges()
	if para == "" or de == RAIZ or not parte(esq, para).is_empty():
		return false
	var p := parte(esq, de)
	if p.is_empty():
		return false
	p["nome"] = para
	for o: Dictionary in esq["partes"]:
		if str(o.get("pai", "")) == de:
			o["pai"] = para
	var cubos: Dictionary = esq.get("cubos", {})
	if cubos.has(de):
		cubos[para] = cubos[de]
		cubos.erase(de)
	for e: Dictionary in encaixes(esq):
		if str(e.get("parte", "")) == de:
			e["parte"] = para
	return true


## Apaga uma parte: os cubinhos e as partes filhas passam para o pai dela.
static func apagar(esq: Dictionary, nome: String) -> void:
	if nome == RAIZ:
		return
	var p := parte(esq, nome)
	if p.is_empty():
		return
	var pai := str(p.get("pai", RAIZ))
	for o: Dictionary in esq["partes"]:
		if str(o.get("pai", "")) == nome:
			o["pai"] = pai
	var cubos: Dictionary = esq.get("cubos", {})
	if cubos.has(nome):
		if pai != RAIZ:
			if not cubos.has(pai):
				cubos[pai] = []
			(cubos[pai] as Array).append_array(cubos[nome])
		cubos.erase(nome)
	(esq["partes"] as Array).erase(p)
	for e: Dictionary in encaixes(esq):
		if str(e.get("parte", "")) == nome:
			e["parte"] = pai


## Muda o pai de uma parte. Recusa (false) se isso fizer uma parte ser pai dela mesma.
static func mudar_pai(esq: Dictionary, nome: String, pai: String) -> bool:
	if nome == RAIZ or parte(esq, pai).is_empty():
		return false
	var x := pai
	var voltas := 0
	while x != "" and voltas < 1000:
		if x == nome:
			return false
		x = str(parte(esq, x).get("pai", ""))
		voltas += 1
	parte(esq, nome)["pai"] = pai
	return true


## Os cubinhos ligados à casa "de" (vizinhos de lado) que têm o mesmo valor (material e tinta)
## e estão na mesma parte. Para pintar uma parte inteira de uma vez.
static func ligados(cubos: Dictionary, m: Dictionary, de: Vector3i, limite := 40000) -> Array:
	if not cubos.has(de):
		return []
	var valor: int = cubos[de]
	var parte_de: String = m.get(de, RAIZ)
	var vistos := {de: true}
	var fila: Array[Vector3i] = [de]
	var i := 0
	while i < fila.size() and fila.size() < limite:
		var c := fila[i]
		i += 1
		for l: Vector3i in Modelo.LADOS:
			var v := c + l
			if vistos.has(v) or not cubos.has(v) or cubos[v] != valor or m.get(v, RAIZ) != parte_de:
				continue
			vistos[v] = true
			fila.append(v)
	return fila


## Os cubinhos dentro de uma bola de raio r (em casas) em volta de "c".
static func bola(cubos: Dictionary, c: Vector3i, r: float) -> Array:
	var res: Array = []
	var ri := int(ceilf(r))
	for x in range(-ri, ri + 1):
		for y in range(-ri, ri + 1):
			for z in range(-ri, ri + 1):
				if Vector3(x, y, z).length() <= r + 0.01:
					var v := c + Vector3i(x, y, z)
					if cubos.has(v):
						res.append(v)
	return res


## Copia uma parte para o lado espelhado em x (o braço esquerdo vira o direito): os cubinhos do
## outro lado passam a ser da parte nova, e o ponto de giro é espelhado. Devolve o nome da parte nova.
static func espelhar(esq: Dictionary, cubos: Dictionary, nome: String, novo_nome: String) -> String:
	var p := parte(esq, nome)
	if p.is_empty() or nome == RAIZ:
		return ""
	var meio := _meio_de_baixo(cubos).x
	var pv := pivo(esq, nome)
	var pai := str(p.get("pai", RAIZ))
	var nn := adicionar(esq, novo_nome, pai, Vector3(2.0 * meio - pv.x, pv.y, pv.z))
	var m := mapa(esq)
	for c: Vector3i in m.keys():
		if m[c] == nome:
			var o := Vector3i(int(roundf(2.0 * meio - c.x - 1.0)), c.y, c.z)
			if cubos.has(o) and m.get(o, RAIZ) == RAIZ:
				m[o] = nn
	gravar_mapa(esq, m)
	return nn


# --- encaixes -------------------------------------------------------------------------------

static func encaixes(esq: Dictionary) -> Array:
	if not esq.has("encaixes"):
		esq["encaixes"] = []
	return esq["encaixes"]


static func encaixe(esq: Dictionary, nome: String) -> Dictionary:
	for e: Dictionary in encaixes(esq):
		if str(e["nome"]) == nome:
			return e
	return {}


## Um encaixe novo numa parte (nome sem repetir). "onde" em casas de cubinho, como o ponto de giro.
static func adicionar_encaixe(esq: Dictionary, nome: String, parte_: String, onde: Vector3) -> String:
	nome = nome.strip_edges() if nome.strip_edges() != "" else "encaixe"
	var base := nome
	var n := 2
	while not encaixe(esq, nome).is_empty():
		nome = "%s %d" % [base, n]
		n += 1
	encaixes(esq).append({"nome": nome, "parte": parte_ if not parte(esq, parte_).is_empty() else RAIZ, "pos": [onde.x, onde.y, onde.z], "giro": [0.0, 0.0, 0.0], "previa": ""})
	return nome


static func apagar_encaixe(esq: Dictionary, nome: String) -> void:
	var e := encaixe(esq, nome)
	if not e.is_empty():
		encaixes(esq).erase(e)
