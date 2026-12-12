class_name CowCarimbo
## Carimbos: um conjunto de coisas (e, se quiser, o chão) guardado de uma área do mundo para pôr
## de uma vez em outro lugar: uma casa mobiliada, uma vila, um acampamento, uma ponte.
## Ao pôr, pode girar, mudar de tamanho e variar (girar ao acaso, faltar coisas, tamanhos diferentes),
## então cada carimbada pode sair diferente.
##
## Carimbo: {"id", "nome", "tam": [largura, fundo], "entidades": [{modelo, nome, props (posicao relativa ao canto)}],
##           "terreno": {} ou a região copiada, "variar": {"girar_tudo", "faltar", "tamanho"}}
##
## Carimbo ligado (como o prefab de outros motores): cada coisa posta leva {"carimbo": {"id", "copia", "i"}}
## (i = qual coisa do carimbo ela é) e o mundo guarda cada cópia em w["copias_carimbo"][copia] =
## {"carimbo", "centro": [x, z], "giro", "escala", "semente"}. Mudou o carimbo (guardando uma cópia
## mexida), as outras cópias se refazem. O que foi solto ("Soltar") não muda mais.

static func novo(id: String, nome: String, entidades: Array, tam: Vector2, terreno := {}) -> Dictionary:
	return {"id": id, "nome": nome, "tam": [tam.x, tam.y], "entidades": entidades, "terreno": terreno,
		"variar": {"girar_tudo": false, "faltar": 0.0, "tamanho": 0.0}}


## As coisas que o carimbo põe com o meio em "centro" (x, z), girado "giro" graus e com "escala".
## semente decide as variações (a mesma semente dá o mesmo resultado, para a prévia bater).
static func planejar(c: Dictionary, centro: Vector2, giro: float, escala := 1.0, semente := 1, com_indice := false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var var_: Dictionary = c.get("variar", {})
	if bool(var_.get("girar_tudo", false)):
		giro += rng.randi_range(0, 3) * 90.0
	var t: Array = c.get("tam", [1.0, 1.0])
	var meio := Vector2(float(t[0]), float(t[1])) * 0.5
	var a := deg_to_rad(giro)
	var r := []
	var todas: Array = c.get("entidades", [])
	for idx in todas.size():
		var e0: Dictionary = todas[idx]
		if rng.randf() < float(var_.get("faltar", 0.0)):
			continue
		var e: Dictionary = CowTipos.de_json(CowTipos.para_json(e0))
		e.erase("carimbo")
		var props: Dictionary = e.get("props", {})
		var p: Vector3 = props.get("posicao", Vector3.ZERO)
		var rel := (Vector2(p.x, p.z) - meio) * escala
		var rot := Vector2(rel.x * cos(a) + rel.y * sin(a), -rel.x * sin(a) + rel.y * cos(a))
		props["posicao"] = Vector3(centro.x + rot.x, p.y * escala, centro.y + rot.y)
		props["giro"] = fposmod(float(props.get("giro", 0.0)) + giro, 360.0)
		var tam := float(props.get("tamanho", 1.0)) * escala * (1.0 + rng.randf_range(-1.0, 1.0) * float(var_.get("tamanho", 0.0)))
		if not is_equal_approx(tam, 1.0):
			props["tamanho"] = snappedf(tam, 0.01)
		e["props"] = props
		if com_indice:
			e["_i"] = idx
		r.append(e)
	return r


## Os 4 cantos (x, z) do carimbo posto, para desenhar o contorno.
static func cantos(c: Dictionary, centro: Vector2, giro: float, escala := 1.0) -> Array:
	var t: Array = c.get("tam", [1.0, 1.0])
	var meio := Vector2(float(t[0]), float(t[1])) * 0.5 * escala
	var a := deg_to_rad(giro)
	var r := []
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var rel := k * meio
		r.append(centro + Vector2(rel.x * cos(a) + rel.y * sin(a), -rel.x * sin(a) + rel.y * cos(a)))
	return r


# --- carimbo ligado ------------------------------------------------------------------------------

## As cópias de carimbo de um mundo (cria o lugar se não tem).
static func copias_de(w: Dictionary) -> Dictionary:
	if not (w.get("copias_carimbo") is Dictionary):
		w["copias_carimbo"] = {}
	return w["copias_carimbo"]


## Põe o carimbo ligado: devolve as coisas (com a marca da cópia) e guarda a cópia no mundo.
static func por_ligado(w: Dictionary, c: Dictionary, centro: Vector2, giro: float, escala := 1.0, semente := 1) -> Array:
	var copias := copias_de(w)
	var n := int(w.get("prox_copia", 0)) + 1
	while copias.has("c%d" % n):
		n += 1
	w["prox_copia"] = n
	var cid := "c%d" % n
	copias[cid] = {"carimbo": str(c.get("id", "")), "centro": [centro.x, centro.y], "giro": giro, "escala": escala, "semente": semente}
	return _ligar(planejar(c, centro, giro, escala, semente, true), str(c.get("id", "")), cid)


static func _ligar(lista: Array, id: String, cid: String) -> Array:
	for e: Dictionary in lista:
		e["carimbo"] = {"id": id, "copia": cid, "i": int(e.get("_i", -1))}
		e.erase("_i")
	return lista


## As listas de coisas de um mundo: as de agora e as das regiões guardadas (mundo aberto).
static func listas_do_mundo(w: Dictionary) -> Array:
	var r: Array = [w.get("entidades", [])]
	var g: Variant = w.get("guardadas")
	if g is Dictionary:
		for k: String in g:
			var reg: Variant = (g as Dictionary)[k]
			if reg is Dictionary and (reg as Dictionary).get("entidades") is Array:
				r.append(reg["entidades"])
	return r


## A cópia de que uma coisa faz parte ("" se nenhuma, ou se foi solta).
static func copia_de(e: Dictionary) -> String:
	var l: Variant = e.get("carimbo")
	return str((l as Dictionary).get("copia", "")) if l is Dictionary else ""


## Quantas cópias de um carimbo há no mundo.
static func quantas_copias(w: Dictionary, id: String) -> int:
	var n := 0
	for k: String in copias_de(w):
		if str(copias_de(w)[k].get("carimbo", "")) == id:
			n += 1
	return n


## O giro de verdade de uma cópia (com o "girar o carimbo todo ao acaso", que a semente decide).
static func giro_efetivo(c: Dictionary, giro: float, semente: int) -> float:
	if bool(c.get("variar", {}).get("girar_tudo", false)):
		var rng := RandomNumberGenerator.new()
		rng.seed = semente
		return giro + rng.randi_range(0, 3) * 90.0
	return giro


## A cópia de carimbo cujo contorno tem o ponto (x, z) ("" se nenhuma): para o que é posto dentro dela.
static func copia_em(w: Dictionary, carimbos: Dictionary, p: Vector2) -> String:
	var copias := copias_de(w)
	for cid: String in copias:
		var info: Dictionary = copias[cid]
		var c: Dictionary = carimbos.get(str(info.get("carimbo", "")), {})
		if c.is_empty():
			continue
		var g := giro_efetivo(c, float(info.get("giro", 0.0)), int(info.get("semente", 1)))
		var poli := PackedVector2Array(cantos(c, Vector2(float(info["centro"][0]), float(info["centro"][1])), g, float(info.get("escala", 1.0))))
		if Geometry2D.is_point_in_polygon(p, poli):
			return cid
	return ""


## Faz uma coisa solta fazer parte de uma cópia (vai para o carimbo quando a cópia for mandada).
static func juntar(w: Dictionary, e: Dictionary, cid: String) -> void:
	var info: Dictionary = copias_de(w).get(cid, {})
	if not info.is_empty():
		e["carimbo"] = {"id": str(info.get("carimbo", "")), "copia": cid, "i": -1}


## Guarda no carimbo como a cópia "cid" está agora: as coisas dela (mexidas, com as apagadas fora, e as
## novas que foram juntadas a ela). O que a cópia não tinha por causa de "Faltar" fica no carimbo como
## estava. Devolve quantas coisas o carimbo ficou tendo (-1 se a cópia não existe).
static func guardar_copia(w: Dictionary, c: Dictionary, cid: String) -> int:
	var info: Dictionary = copias_de(w).get(cid, {})
	if info.is_empty():
		return -1
	var centro := Vector2(float(info["centro"][0]), float(info["centro"][1]))
	var escala := maxf(float(info.get("escala", 1.0)), 0.01)
	var semente := int(info.get("semente", 1))
	var g := giro_efetivo(c, float(info.get("giro", 0.0)), semente)
	var a := deg_to_rad(g)
	var t: Array = c.get("tam", [1.0, 1.0])
	var meio := Vector2(float(t[0]), float(t[1])) * 0.5
	# o que esta cópia teve quando foi posta (para saber o que faltou pelo acaso e o tamanho sorteado)
	var postas := {}
	for e: Dictionary in planejar(c, centro, float(info.get("giro", 0.0)), escala, semente, true):
		postas[int(e["_i"])] = e
	var antigas: Array = c.get("entidades", [])
	var novas: Array = []
	var vistas := {}
	for lista: Array in listas_do_mundo(w):
		for e: Dictionary in lista:
			var l: Variant = e.get("carimbo")
			var minha := l is Dictionary and str((l as Dictionary).get("copia", "")) == cid
			var p: Variant = e.get("props", {}).get("posicao")
			if not minha or not (p is Vector3):
				continue
			var n: Dictionary = CowTipos.de_json(CowTipos.para_json(e))
			n.erase("carimbo")
			var pr: Dictionary = n.get("props", {})
			var rot := Vector2((p as Vector3).x, (p as Vector3).z) - centro
			var rel := Vector2(rot.x * cos(a) - rot.y * sin(a), rot.x * sin(a) + rot.y * cos(a)) / escala + meio
			pr["posicao"] = Vector3(snappedf(rel.x, 0.001), snappedf((p as Vector3).y / escala, 0.001), snappedf(rel.y, 0.001))
			pr["giro"] = fposmod(float(pr.get("giro", 0.0)) - g, 360.0)
			var i := int((l as Dictionary).get("i", -1)) if minha else -1
			var tam := float(pr.get("tamanho", 1.0))
			if i >= 0 and postas.has(i) and is_equal_approx(tam, float(postas[i].get("props", {}).get("tamanho", 1.0))) and i < antigas.size():
				# o tamanho não foi mexido: fica o do carimbo (sem o sorteio desta cópia)
				var t0: Variant = antigas[i].get("props", {}).get("tamanho")
				if t0 == null:
					pr.erase("tamanho")
				else:
					pr["tamanho"] = t0
			elif not is_equal_approx(tam / escala, 1.0):
				pr["tamanho"] = snappedf(tam / escala, 0.01)
			else:
				pr.erase("tamanho")
			n["props"] = pr
			novas.append(n)
			if i >= 0:
				vistas[i] = true
	# o que faltou nesta cópia pelo acaso continua no carimbo
	for i in antigas.size():
		if not postas.has(i) and not vistas.has(i):
			novas.append(CowTipos.de_json(CowTipos.para_json(antigas[i])))
	c["entidades"] = novas
	c["versao"] = int(c.get("versao", 0)) + 1  # quantas vezes uma cópia foi mandada para ele
	return novas.size()


## Refaz as cópias de um carimbo do jeito que ele está (menos a cópia "menos"): tira as coisas delas
## (menos as soltas) e põe de novo, com o mesmo lugar, giro, tamanho e sorteio. Devolve quantas refez.
static func atualizar_copias(w: Dictionary, c: Dictionary, menos := "") -> int:
	var id := str(c.get("id", ""))
	var copias := copias_de(w)
	var refazer: Array = []
	for cid: String in copias:
		if cid != menos and str(copias[cid].get("carimbo", "")) == id:
			refazer.append(cid)
	if refazer.is_empty():
		return 0
	var destino := {}  ## cópia -> a lista onde ela estava (mundo aberto: a região)
	for lista: Array in listas_do_mundo(w):
		for k in range(lista.size() - 1, -1, -1):
			var cid := copia_de(lista[k])
			if cid in refazer:
				if not destino.has(cid):
					destino[cid] = lista
				lista.remove_at(k)
	for cid: String in refazer:
		var info: Dictionary = copias[cid]
		var lista: Array = destino.get(cid, w.get("entidades", []))
		lista.append_array(_ligar(planejar(c, Vector2(float(info["centro"][0]), float(info["centro"][1])), float(info.get("giro", 0.0)), float(info.get("escala", 1.0)), int(info.get("semente", 1)), true), id, cid))
	return refazer.size()


## Solta uma cópia inteira: as coisas ficam onde estão, mas não acompanham mais o carimbo.
static func soltar_copia(w: Dictionary, cid: String) -> void:
	for lista: Array in listas_do_mundo(w):
		for e: Dictionary in lista:
			if copia_de(e) == cid:
				e.erase("carimbo")
	copias_de(w).erase(cid)


## Esquece as cópias que não têm mais nenhuma coisa no mundo (apagadas).
static func limpar_copias(w: Dictionary) -> void:
	var vivas := {}
	for lista: Array in listas_do_mundo(w):
		for e: Dictionary in lista:
			var cid := copia_de(e)
			if cid != "":
				vivas[cid] = true
	var copias := copias_de(w)
	for cid: String in copias.keys():
		if not vivas.has(cid):
			copias.erase(cid)
