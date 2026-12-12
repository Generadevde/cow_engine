class_name CowRocha
## Rocha escavável: pedra de cubinhos de 50 cm, em pedaços de 8 m × 8 m, que dá para cavar, encher e
## pintar direto no Mundo: cavernas, túneis, arcos, paredes que dobram por cima. O chão do mundo é um mapa
## de alturas (cada ponto tem um chão só); a rocha fica junto dele e tem "dentro".
##
## Cada pedaço é uma peça (pecas/rocha_<mundo>_<i>_<j>.cow.json, em Modelo.extra["base"] a altura do fundo
## em cubinhos) numa entidade do modelo "rocha" com forma sólida: anda em cima e dentro, bate de lado,
## e o teto some quando o jogador entra. A camada de baixo (y = 0) não se cava: ela segura o pedaço no
## lugar (a peça é centrada pelos seus cubinhos) e fica enterrada.
## Com a superfície lisa, cada pedaço olha os cubinhos da borda dos vizinhos, para a casca passar de
## um para o outro sem emenda.

const VOX := 0.5
const LADO := 16  ## cubinhos de lado de um pedaço
const METROS := 8.0  ## LADO * VOX
const ALTO := 120  ## cubinhos para cima (60 m)
const MODELO := "rocha"
const BORDA := [0, 4, 8]  ## cubinhos dos vizinhos que a casca lisa olha (Cubinhos, Lisa, Bem lisa)
## [nome, material (índice), tinta] para encher e pintar
const MATERIAIS := [["Pedra", 9, 2], ["Pedra escura", 9, 3], ["Pedra clara", 9, 1], ["Terra", 60, 19], ["Areia", 60, 8],
	["Neve", 60, 0], ["Grama", 61, 22], ["Musgo", 61, 21], ["Lama", 60, 20], ["Cinzas", 60, 3],
	# veios para minerar: pinte dentro do morro e o "Cavar a rocha" diz quando saiu um deles
	["Veio de ouro", 9, 6], ["Veio de ferro", 9, 16], ["Carvão", 9, 4], ["Cristal", 9, 24]]

static var _pedacos := {}  ## peça -> {"m": Modelo, "malha": ArrayMesh ou null, "salvar": bool, "caminho"}
## Durante o jogo (cavar e encher pelas regras): o que mudou fica só na partida, nunca no projeto. A
## entidade passa a mostrar "peça#versão"; cada mudança é uma versão nova (a vista e a colisão refazem).
static var _jogo := {}  ## peça -> {"m": Modelo (cópia mexida) ou null (igual ao arquivo), "v": versão}
static var _jogo_malha := {}  ## "peça#v" -> [ArrayMesh, AABB]
static var _jogo_vol := {}  ## "peça#v" -> colunas (CowVolume)
static var _bordas := {}  ## peças cuja casca precisa ser refeita no fim do traço (vizinhos mexidos)


static func e_rocha(peca: String) -> bool:
	return peca.begins_with("rocha_")


static func nome_pedaco(mundo_id: String, ij: Vector2i) -> String:
	return "rocha_%s_%d_%d" % [mundo_id.validate_filename().replace("_", "-"), ij.x, ij.y]


static func ij_de(peca: String) -> Vector2i:
	var p := peca.split("_")
	return Vector2i(int(p[p.size() - 2]), int(p[p.size() - 1])) if p.size() >= 4 else Vector2i.ZERO


static func vizinho(peca: String, d: Vector2i) -> String:
	var p := peca.split("_")
	if p.size() < 4:
		return ""
	var ij := ij_de(peca)
	return "%s_%d_%d" % ["_".join(p.slice(0, p.size() - 2)), ij.x + d.x, ij.y + d.y]


static func pedaco_de(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / METROS), floori(z / METROS))


## Esquece os pedaços carregados (outro projeto aberto).
static func esquecer() -> void:
	_pedacos.clear()
	_bordas.clear()


static func base_de(m: Modelo) -> int:
	return int(m.extra.get("base", 0)) if m else 0


## O modelo "Rocha escavável" no projeto (cria se não tem).
static func preparar(p: CowProjeto) -> void:
	if p.modelos.has(MODELO):
		return
	var m := CowProjeto.novo_modelo_vazio(MODELO, "Rocha escavável")
	m["camada"] = "Terreno"
	m["descricao"] = "Pedaço de rocha escavável (espaço Mundo › Rocha escavável). A forma fica na peça de cada pedaço."
	p.modelos[MODELO] = m


## O pedaço (Modelo) de uma peça de rocha, do arquivo ou do que já está aberto.
static func modelo(projeto: CowProjeto, peca: String) -> Modelo:
	var d: Dictionary = _pedacos.get(peca, {})
	if not d.is_empty():
		return d["m"]
	if projeto == null:
		return null
	var cam := str(projeto.pecas.get(peca, ""))
	if cam == "" and projeto.pasta != "":
		var t := projeto.pasta.path_join("pecas/%s.cow.json" % peca)
		cam = t if FileAccess.file_exists(t) else ""
	if cam == "" or not FileAccess.file_exists(cam):
		return null
	var m := Modelo.abrir(cam)
	if m == null:
		return null
	_pedacos[peca] = {"m": m, "malha": null, "salvar": false, "caminho": cam}
	return m


## A entidade do mundo que mostra um pedaço ({} se não tem).
static func entidade(w: Dictionary, peca: String) -> Dictionary:
	for e: Dictionary in w.get("entidades", []):
		if str(e.get("props", {}).get("aparencia", "")) == peca:
			return e
	return {}


## Os pedaços de rocha de um mundo (as peças).
static func pedacos(w: Dictionary) -> Array:
	var r := []
	for e: Dictionary in w.get("entidades", []):
		var a := str(e.get("props", {}).get("aparencia", ""))
		if e_rocha(a) and bool(e.get("props", {}).get("rocha", false)):
			r.append(a)
	return r


## Um pedaço novo: só a camada de baixo, enterrada um cubinho abaixo do chão mais baixo do pedaço.
static func criar_pedaco(projeto: CowProjeto, w: Dictionary, mundo_id: String, terreno: CowTerreno, ij: Vector2i, lisa := 1) -> Modelo:
	preparar(projeto)
	var peca := nome_pedaco(mundo_id, ij)
	var x0 := ij.x * METROS
	var z0 := ij.y * METROS
	var mn := INF
	for a in 9:
		for b in 9:
			mn = minf(mn, terreno.altura_em(x0 + a * METROS / 8.0, z0 + b * METROS / 8.0) if terreno else 0.0)
	var base := floori(mn / VOX) - 1
	var m := Modelo.new()
	m.vox = VOX
	m.lisa = lisa
	m.nome = peca
	m.extra = {"base": base}
	for x in LADO:
		for z in LADO:
			m.cubos[Vector3i(x, 0, z)] = Modelo.valor(9, 3)
	var cam := projeto.pasta.path_join("pecas/%s.cow.json" % peca)
	projeto.pecas[peca] = cam
	_pedacos[peca] = {"m": m, "malha": null, "salvar": true, "caminho": cam}
	var e := entidade(w, peca)
	if e.is_empty():
		e = {"modelo": MODELO, "nome": "", "camada": "Terreno", "props": {}}
		(w["entidades"] as Array).append(e)
	e["props"] = {"posicao": Vector3(x0 + METROS * 0.5, 0.0, z0 + METROS * 0.5), "aparencia": peca, "forma_solida": true, "rocha": true}
	acertar_altura(e, m, terreno)
	return m


## A entidade fica com o fundo na altura certa (a altura dela é contada do chão no meio do pedaço).
static func acertar_altura(e: Dictionary, m: Modelo, terreno: CowTerreno) -> void:
	var pr: Dictionary = e.get("props", {})
	var p: Vector3 = pr.get("posicao", Vector3.ZERO)
	var y := base_de(m) * VOX - (terreno.altura_em(p.x, p.z) if terreno else 0.0)
	if absf(p.y - y) > 0.0005:
		pr["posicao"] = Vector3(p.x, y, p.z)


## Os cubinhos dos vizinhos perto da borda, na conta deste pedaço.
static func _borda(projeto: CowProjeto, peca: String, m: Modelo) -> Dictionary:
	var p: int = BORDA[clampi(m.lisa, 0, 2)]
	if p == 0:
		return {}
	var r := {}
	var b := base_de(m)
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if dx == 0 and dz == 0:
				continue
			var nm := modelo(projeto, vizinho(peca, Vector2i(dx, dz)))
			if nm == null:
				continue
			var off := Vector3i(dx * LADO, base_de(nm) - b, dz * LADO)
			for c: Vector3i in nm.cubos:
				var q := c + off
				if q.x >= -p and q.x < LADO + p and q.z >= -p and q.z < LADO + p:
					r[q] = nm.cubos[c]
	return r


## A malha de um pedaço (com a casca passando pelos vizinhos).
static func construir(projeto: CowProjeto, peca: String, m: Modelo) -> ArrayMesh:
	return CowMalhas.de_cubos(m.cubos, VOX, 0.75, null, m.lisa, _borda(projeto, peca, m))


## A malha de agora de um pedaço (feita de novo só quando ele ou a borda mudou).
static func malha(projeto: CowProjeto, peca: String) -> ArrayMesh:
	var m := modelo(projeto, peca)
	if m == null:
		return null
	var d: Dictionary = _pedacos[peca]
	if d["malha"] == null:
		d["malha"] = construir(projeto, peca, m)
	return d["malha"]


static func _sujar(peca: String) -> void:
	var d: Dictionary = _pedacos.get(peca, {})
	if d.is_empty():
		return
	d["malha"] = null
	d["salvar"] = true
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if dx != 0 or dz != 0:
				_bordas[vizinho(peca, Vector2i(dx, dz))] = true


## Os cubinhos de um pedaço numa lista (para desfazer): [x, y, z, valor, ...].
static func lista(m: Modelo) -> Array:
	var r := []
	for c: Vector3i in m.cubos:
		r.append_array([c.x, c.y, c.z, m.cubos[c]])
	return r


## Volta um pedaço para uma lista guardada ("" = o pedaço não existia: some).
static func restaurar(projeto: CowProjeto, peca: String, l: Variant) -> void:
	if not (l is Array):
		var cam := str(projeto.pecas.get(peca, ""))
		if cam != "" and FileAccess.file_exists(cam):
			DirAccess.remove_absolute(cam)
		projeto.pecas.erase(peca)
		_pedacos.erase(peca)
		return
	var m := modelo(projeto, peca)
	if m == null:
		return
	m.cubos.clear()
	var a: Array = l
	for i in range(0, a.size() - 3, 4):
		m.cubos[Vector3i(int(a[i]), int(a[i + 1]), int(a[i + 2]))] = int(a[i + 3])
	_sujar(peca)


## Cava, enche ou pinta uma bola de "raio" metros em "centro" (mundo). Para encher onde não há pedaço,
## cria. Em "antes" guarda como cada pedaço estava na primeira vez que é mexido (para desfazer). Devolve
## os pedaços mexidos.
static func mexer(projeto: CowProjeto, w: Dictionary, mundo_id: String, terreno: CowTerreno, centro: Vector3, raio: float, modo: String, valor: int, lisa := 1, antes: Variant = null) -> Array:
	var mudados := []
	var a := pedaco_de(centro.x - raio, centro.z - raio)
	var b := pedaco_de(centro.x + raio, centro.z + raio)
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			var ij := Vector2i(i, j)
			var peca := nome_pedaco(mundo_id, ij)
			var tem := not entidade(w, peca).is_empty()
			var m: Modelo = modelo(projeto, peca) if tem else null
			if m == null:
				if modo != "encher":
					continue
				if antes is Dictionary and not (antes as Dictionary).has(peca):
					antes[peca] = ""
				m = criar_pedaco(projeto, w, mundo_id, terreno, ij, lisa)
			elif antes is Dictionary and not (antes as Dictionary).has(peca):
				antes[peca] = lista(m)
			var o := Vector3(i * METROS, base_de(m) * VOX, j * METROS)
			var cl := (centro - o) / VOX
			var r := raio / VOX
			var lo := Vector3i((cl - Vector3.ONE * r).floor()).clamp(Vector3i(0, 1, 0), Vector3i(LADO - 1, ALTO - 1, LADO - 1))
			var hi := Vector3i((cl + Vector3.ONE * r).ceil()).clamp(Vector3i(0, 1, 0), Vector3i(LADO - 1, ALTO - 1, LADO - 1))
			var mexeu := false
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					for z in range(lo.z, hi.z + 1):
						if (Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5)).distance_to(cl) > r:
							continue
						var c := Vector3i(x, y, z)
						match modo:
							"cavar":
								if m.cubos.has(c):
									m.cubos.erase(c)
									mexeu = true
							"encher":
								if not m.cubos.has(c):
									m.cubos[c] = valor
									mexeu = true
							"pintar":
								if m.cubos.has(c) and int(m.cubos[c]) != valor:
									m.cubos[c] = valor
									mexeu = true
			if mexeu:
				_sujar(peca)
				mudados.append(peca)
	return mudados


## O morro de um retângulo vira rocha: cada coluna enche do fundo até o chão (o chão de cima com a cor do
## tipo de chão, um pouco de terra embaixo da grama, e pedra), o chão do mapa desce para baixo da rocha e
## as coisas em cima ficam onde estavam. Água não vira rocha. Devolve [pedaços, colunas].
static func do_chao(projeto: CowProjeto, w: Dictionary, mundo_id: String, terreno: CowTerreno, a: Vector2, b: Vector2, lisa := 1, antes: Variant = null) -> Array:
	var ret := Rect2(a, b - a).abs()
	var ia := pedaco_de(ret.position.x, ret.position.y)
	var ib := pedaco_de(ret.end.x - 0.001, ret.end.y - 0.001)
	var n_ped := 0
	var colunas := 0
	# as coisas em cima: guardam a altura de agora para não afundar quando o chão descer
	var em_cima := []
	for e: Dictionary in w.get("entidades", []):
		var pe: Variant = e.get("props", {}).get("posicao")
		if pe is Vector3 and ret.has_point(Vector2(pe.x, pe.z)) and not bool(e.get("props", {}).get("rocha", false)):
			em_cima.append([e, terreno.altura_em(pe.x, pe.z)])
	for i in range(ia.x, ib.x + 1):
		for j in range(ia.y, ib.y + 1):
			var ij := Vector2i(i, j)
			var peca := nome_pedaco(mundo_id, ij)
			var m: Modelo = modelo(projeto, peca) if not entidade(w, peca).is_empty() else null
			if antes is Dictionary and not (antes as Dictionary).has(peca):
				antes[peca] = lista(m) if m else ""
			if m == null:
				m = criar_pedaco(projeto, w, mundo_id, terreno, ij, lisa)
			n_ped += 1
			var base := base_de(m)
			for cx in LADO:
				for cz in LADO:
					var wx := i * METROS + (cx + 0.5) * VOX
					var wz := j * METROS + (cz + 0.5) * VOX
					if not ret.has_point(Vector2(wx, wz)):
						continue
					var tipo := terreno.tipo_em(wx, wz)
					if tipo == CowTerreno.AGUA:
						continue
					var t: Dictionary = CowTerreno.TIPOS[clampi(tipo, 0, CowTerreno.TIPOS.size() - 1)]
					# na beirada da área, nunca acima do chão de fora (não fica um degrau em volta)
					var na_borda := not ret.grow(-VOX * 1.5).has_point(Vector2(wx, wz))
					var hq := terreno.altura_em(wx, wz) / VOX
					# 0 = só a camada de baixo (o chão ali já está na altura dela)
					var topo := clampi((floori(hq) if na_borda else roundi(hq)) - base - 1, 0, ALTO - 1)
					colunas += 1
					for k in range(0, topo + 1):  # a camada de baixo também ganha a cor quando fica em cima
						var prof := topo - k
						var v: int
						if prof <= 1:
							# as duas de cima com o chão de lá (os degraus do morro ficam da cor dele)
							v = Modelo.valor(int(t["mat"]) - 1, int(t["tinta"]))
						elif prof <= 3 and int(t["mat"]) >= 61:
							v = Modelo.valor(60, 19)
						else:
							v = Modelo.valor(9, 3 if (cx * 7 + k * 3 + cz * 5) % 11 == 0 else 2)
						m.cubos[Vector3i(cx, k, cz)] = v
			_sujar(peca)
	# o chão do mapa desce para o fundo de cada pedaço; perto da beirada (1,5 casa) fica igual, para a
	# rocha lisa encostar nele sem abrir um rego em volta
	var dentro := ret.grow(-terreno.cel * 1.5)
	var n1 := terreno.n + 1
	for jj in n1:
		for ii in n1:
			var pt := terreno.ponto_de(ii, jj)
			if not dentro.has_point(pt):
				continue
			var mm := modelo(projeto, nome_pedaco(mundo_id, pedaco_de(pt.x, pt.y)))
			if mm:
				terreno.alturas[jj * n1 + ii] = minf(terreno.alturas[jj * n1 + ii], base_de(mm) * VOX)
	for par: Array in em_cima:
		# fica em cima da rocha (o topo da coluna embaixo dela) mais o que já estava acima do chão
		var e2: Dictionary = par[0]
		var p2: Vector3 = e2["props"]["posicao"]
		var y_abs := float(par[1]) + p2.y
		var mm2 := modelo(projeto, nome_pedaco(mundo_id, pedaco_de(p2.x, p2.z)))
		if mm2:
			var ij2 := pedaco_de(p2.x, p2.z)
			var cx2 := clampi(floori((p2.x - ij2.x * METROS) / VOX), 0, LADO - 1)
			var cz2 := clampi(floori((p2.z - ij2.y * METROS) / VOX), 0, LADO - 1)
			var top2 := -1
			for k2 in range(ALTO - 1, -1, -1):
				if mm2.cubos.has(Vector3i(cx2, k2, cz2)):
					top2 = k2
					break
			if top2 > 0:
				y_abs = (base_de(mm2) + top2 + 1) * VOX + maxf(p2.y, 0.0)
		e2["props"]["posicao"] = Vector3(p2.x, y_abs - terreno.altura_em(p2.x, p2.z), p2.z)
	for peca2: String in pedacos(w):
		var m2 := modelo(projeto, peca2)
		if m2:
			acertar_altura(entidade(w, peca2), m2, terreno)
	return [n_ped, colunas]


## Onde um raio (mundo) toca a rocha: {"peca", "casa", "normal": Vector3i, "ponto": Vector3, "t"} ou {}.
static func raio(projeto: CowProjeto, w: Dictionary, origem: Vector3, dir: Vector3, limite := 1000.0) -> Dictionary:
	var melhor := {}
	var melhor_t := limite
	dir = dir.normalized()
	for peca: String in pedacos(w):
		var m := modelo(projeto, peca)
		if m == null:
			continue
		var ij := ij_de(peca)
		var o := Vector3(ij.x * METROS, base_de(m) * VOX, ij.y * METROS)
		var tam := Vector3(METROS, ALTO * VOX, METROS)
		# entra e sai da caixa do pedaço
		var t0 := 0.0
		var t1 := melhor_t
		var fora := false
		for k in 3:
			if absf(dir[k]) < 1e-8:
				if origem[k] < o[k] or origem[k] > o[k] + tam[k]:
					fora = true
					break
				continue
			var ta := (o[k] - origem[k]) / dir[k]
			var tb := (o[k] + tam[k] - origem[k]) / dir[k]
			t0 = maxf(t0, minf(ta, tb))
			t1 = minf(t1, maxf(ta, tb))
		if fora or t0 > t1:
			continue
		# anda de cubinho em cubinho (Amanatides e Woo)
		var p := (origem + dir * (t0 + 1e-4) - o) / VOX
		var c := Vector3i(p.floor())
		var passo := Vector3i(int(signf(dir.x)), int(signf(dir.y)), int(signf(dir.z)))
		var t_max := Vector3.ZERO
		var t_delta := Vector3.ZERO
		for k in 3:
			if passo[k] == 0:
				t_max[k] = INF
				t_delta[k] = INF
			else:
				var borda_k := float(c[k] + (1 if passo[k] > 0 else 0))
				t_max[k] = (borda_k - p[k]) / (dir[k] / VOX) if absf(dir[k]) > 1e-8 else INF
				t_delta[k] = absf(VOX / dir[k])
		var t := t0
		var normal := Vector3i.ZERO
		for _s in LADO * 3 + ALTO * 2:
			if c.x < 0 or c.z < 0 or c.y < 0 or c.x >= LADO or c.z >= LADO or c.y >= ALTO:
				if _s > 0:
					break
			elif m.cubos.has(c):
				if t < melhor_t:
					melhor_t = t
					melhor = {"peca": peca, "casa": c, "normal": normal, "ponto": origem + dir * t, "t": t}
				break
			var k2 := 0
			if t_max.y < t_max[k2]:
				k2 = 1
			if t_max.z < t_max[k2]:
				k2 = 2
			if t_max[k2] == INF:
				break
			t = t0 + t_max[k2]
			c[k2] += passo[k2]
			normal = Vector3i.ZERO
			normal[k2] = -passo[k2]
			t_max[k2] += t_delta[k2]
			if t > melhor_t:
				break
	return melhor


## Grava os pedaços mexidos e refaz as cascas da borda (no fim de um traço). Devolve quantos gravou.
static func salvar(projeto: CowProjeto) -> int:
	for peca: String in _bordas:
		var d0: Dictionary = _pedacos.get(peca, {})
		if not d0.is_empty():
			d0["malha"] = null
	_bordas.clear()
	var n := 0
	for peca: String in _pedacos:
		var d: Dictionary = _pedacos[peca]
		if not bool(d["salvar"]):
			continue
		DirAccess.make_dir_recursive_absolute(str(d["caminho"]).get_base_dir())
		(d["m"] as Modelo).salvar(str(d["caminho"]))
		projeto.pecas[peca] = d["caminho"]
		d["salvar"] = false
		CowMalhas.esquecer_caminho(str(d["caminho"]))
		CowVolume.esquecer_caminho(str(d["caminho"]))
		n += 1
	return n


## Muda a superfície (Cubinhos, Lisa, Bem lisa) de toda a rocha do mundo.
static func usar_lisa(projeto: CowProjeto, w: Dictionary, lisa: int) -> void:
	for peca: String in pedacos(w):
		var m := modelo(projeto, peca)
		if m and m.lisa != lisa:
			m.lisa = lisa
			_sujar(peca)


# --- durante o jogo --------------------------------------------------------------------------------

## Começa uma partida sem nada cavado (ou antes de carregar um save).
static func jogo_limpar() -> void:
	_jogo.clear()
	_jogo_malha.clear()
	_jogo_vol.clear()


## "rocha_x_1_2#3" (uma versão de partida)?
static func e_versao(peca: String) -> bool:
	return peca.begins_with("rocha_") and peca.contains("#")


static func base_de_versao(peca: String) -> String:
	return peca.get_slice("#", 0)


## O pedaço como está na partida (o mexido, ou o do arquivo).
static func modelo_jogo(projeto: CowProjeto, peca: String) -> Modelo:
	var b := base_de_versao(peca)
	var d: Dictionary = _jogo.get(b, {})
	if d.get("m") is Modelo:
		return d["m"]
	return modelo(projeto, b)


static func _editavel(projeto: CowProjeto, b: String) -> Modelo:
	var d: Dictionary = _jogo.get(b, {})
	if d.get("m") is Modelo:
		return d["m"]
	var orig := modelo(projeto, b)
	if orig == null:
		return null
	var m := Modelo.new()
	m.vox = orig.vox
	m.lisa = orig.lisa
	m.nome = orig.nome
	m.extra = orig.extra.duplicate()
	m.cubos = orig.cubos.duplicate()
	_jogo[b] = {"m": m, "v": int(d.get("v", 0))}
	return m


static func _nova_versao(b: String) -> String:
	var d: Dictionary = _jogo.get(b, {"m": null, "v": 0})
	var velha := "%s#%d" % [b, int(d["v"])]
	_jogo_malha.erase(velha)
	_jogo_vol.erase(velha)
	d["v"] = int(d["v"]) + 1
	_jogo[b] = d
	return "%s#%d" % [b, int(d["v"])]


## A borda dos vizinhos como está na partida.
static func _borda_jogo(projeto: CowProjeto, b: String, m: Modelo) -> Dictionary:
	var p: int = BORDA[clampi(m.lisa, 0, 2)]
	if p == 0:
		return {}
	var r := {}
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			if dx == 0 and dz == 0:
				continue
			var nm := modelo_jogo(projeto, vizinho(b, Vector2i(dx, dz)))
			if nm == null:
				continue
			var off := Vector3i(dx * LADO, base_de(nm) - base_de(m), dz * LADO)
			for c: Vector3i in nm.cubos:
				var q := c + off
				if q.x >= -p and q.x < LADO + p and q.z >= -p and q.z < LADO + p:
					r[q] = nm.cubos[c]
	return r


## A malha de uma versão de partida: [ArrayMesh, AABB].
static func malha_jogo(projeto: CowProjeto, peca: String) -> Array:
	if _jogo_malha.has(peca):
		return _jogo_malha[peca]
	var m := modelo_jogo(projeto, peca)
	if m == null:
		return []
	var r := [CowMalhas.de_cubos(m.cubos, VOX, 0.75, null, m.lisa, _borda_jogo(projeto, base_de_versao(peca), m)), m.caixa()]
	_jogo_malha[peca] = r
	return r


## A colisão (colunas) de uma versão de partida.
static func volume_jogo(projeto: CowProjeto, peca: String) -> Dictionary:
	if _jogo_vol.has(peca):
		return _jogo_vol[peca]
	var m := modelo_jogo(projeto, peca)
	var d := CowVolume.de_cubos(m.cubos, VOX) if m and not m.cubos.is_empty() else {}
	_jogo_vol[peca] = d
	return d


## A entidade do jogo que mostra um pedaço (pela peça, com ou sem versão).
static func _entidade_jogo(sim: CowSim, b: String) -> CowEntidade:
	for e: CowEntidade in sim.entidades.values():
		if bool(e.props.get("rocha", false)) and base_de_versao(str(e.props.get("aparencia", ""))) == b:
			return e
	return null


## Cava, enche ou pinta a rocha durante o jogo, numa bola em "centro" (mundo). Devolve {"cubinhos": quantos
## mudaram, "valor": o material e a tinta mais comuns do que saiu (cavar) ou -1}.
static func mexer_jogo(sim: CowSim, centro: Vector3, raio: float, modo: String, valor: int) -> Dictionary:
	var projeto := sim.projeto
	var conta := {}
	var n := 0
	# quem está de pé ali perto (para descer junto se o chão sumir embaixo)
	var em_pe := []
	if modo == "cavar":
		var cr := centro
		if sim.terreno:
			cr.y -= sim.terreno.altura_em(centro.x, centro.z)
		for x0: CowEntidade in sim.perto(cr, raio + 1.0):
			var xp0: Variant = x0.props.get("posicao")
			if bool(x0.props.get("rocha", false)) or not (xp0 is Vector3):
				continue
			if absf(sim.apoio(xp0.x, xp0.z, xp0.y, x0) - float(xp0.y)) <= 0.06:
				em_pe.append(x0)
	var a := pedaco_de(centro.x - raio, centro.z - raio)
	var bb := pedaco_de(centro.x + raio, centro.z + raio)
	var mexidos := {}
	for i in range(a.x, bb.x + 1):
		for j in range(a.y, bb.y + 1):
			var ij := Vector2i(i, j)
			var b := nome_pedaco(sim.mundo_id, ij)
			var e := _entidade_jogo(sim, b)
			var m: Modelo = null
			if e != null:
				m = _editavel(projeto, b)
			elif modo == "encher" and sim.terreno != null:
				# pedra nova no chão liso: um pedaço só da partida
				preparar(projeto)
				var x0 := i * METROS
				var z0 := j * METROS
				var mn := INF
				for s0 in 9:
					for s1 in 9:
						mn = minf(mn, sim.terreno.altura_em(x0 + s0 * METROS / 8.0, z0 + s1 * METROS / 8.0))
				m = Modelo.new()
				m.vox = VOX
				m.lisa = 1
				m.nome = b
				m.extra = {"base": floori(mn / VOX) - 1}
				for x in LADO:
					for z in LADO:
						m.cubos[Vector3i(x, 0, z)] = Modelo.valor(9, 3)
				_jogo[b] = {"m": m, "v": 0}
				var meio := Vector3(x0 + METROS * 0.5, 0.0, z0 + METROS * 0.5)
				meio.y = base_de(m) * VOX - sim.terreno.altura_em(meio.x, meio.z)
				e = sim.criar(MODELO, {"posicao": meio, "aparencia": b + "#0", "forma_solida": true, "rocha": true})
			if m == null or e == null:
				continue
			var o := Vector3(i * METROS, base_de(m) * VOX, j * METROS)
			var cl := (centro - o) / VOX
			var r := raio / VOX
			var lo := Vector3i((cl - Vector3.ONE * r).floor()).clamp(Vector3i(0, 1, 0), Vector3i(LADO - 1, ALTO - 1, LADO - 1))
			var hi := Vector3i((cl + Vector3.ONE * r).ceil()).clamp(Vector3i(0, 1, 0), Vector3i(LADO - 1, ALTO - 1, LADO - 1))
			var mexeu := false
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					for z in range(lo.z, hi.z + 1):
						if (Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5)).distance_to(cl) > r:
							continue
						var c := Vector3i(x, y, z)
						match modo:
							"cavar":
								if m.cubos.has(c):
									var v0: int = m.cubos[c]
									conta[v0] = int(conta.get(v0, 0)) + 1
									m.cubos.erase(c)
									mexeu = true
									n += 1
							"encher":
								if not m.cubos.has(c):
									m.cubos[c] = valor
									mexeu = true
									n += 1
							"pintar":
								if m.cubos.has(c) and int(m.cubos[c]) != valor:
									m.cubos[c] = valor
									mexeu = true
									n += 1
			if mexeu:
				mexidos[b] = e
	# versões novas: os mexidos e (com a casca lisa) os vizinhos, que olham a borda deles
	var refazer := mexidos.duplicate()
	for b2: String in mexidos:
		var m2 := modelo_jogo(projeto, b2)
		if m2 and m2.lisa > 0:
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var nb := vizinho(b2, Vector2i(dx, dz))
					if not refazer.has(nb):
						var en := _entidade_jogo(sim, nb)
						if en:
							refazer[nb] = en
	for b3: String in refazer:
		sim.mudar(refazer[b3], "aparencia", _nova_versao(b3))
	# o chão sumiu embaixo de quem estava de pé: quem tem gravidade cai pela física, quem anda desce
	for x1: CowEntidade in em_pe:
		if not x1.viva:
			continue
		var xp1: Vector3 = x1.props["posicao"]
		var s1 := sim.apoio(xp1.x, xp1.z, xp1.y, x1)
		if s1 < xp1.y - 0.06:
			if float(x1.props.get("gravidade", 0.0)) > 0.0:
				sim.mudar(x1, "velocidade", Vector3(0, -0.01, 0))
			else:
				sim.mudar(x1, "posicao", Vector3(xp1.x, s1, xp1.z))
	# o que saiu: o mais comum entre os pintados à mão (um veio), senão o mais comum de todos
	var mais := -1
	var vezes := 0
	for so_veio in [true, false]:
		for v1: int in conta:
			if so_veio and comum(v1):
				continue
			if int(conta[v1]) > vezes:
				vezes = int(conta[v1])
				mais = v1
		if mais >= 0:
			break
	return {"cubinhos": n, "valor": mais, "quantos": vezes}


## Se o cubinho é da pedra que nasce sozinha (pedra, pontinhos escuros, terra de baixo, o chão do mapa
## em cima); o resto foi pintado à mão (veios de minério, faixas de outra pedra).
static func comum(v: int) -> bool:
	if v == Modelo.valor(9, 2) or v == Modelo.valor(9, 3) or v == Modelo.valor(60, 19):
		return true
	for t: Dictionary in CowTerreno.TIPOS:
		if v == Modelo.valor(int(t["mat"]) - 1, int(t["tinta"])):
			return true
	return false


## Se a partida já mexeu em alguma rocha (cavou ou pôs pedra).
static func jogo_mexeu() -> bool:
	for b: String in _jogo:
		if int((_jogo[b] as Dictionary).get("v", 0)) > 0 or (_jogo[b] as Dictionary).get("m") is Modelo:
			return true
	return false


## Se tem rocha num ponto (mundo) durante o jogo: o valor do cubinho (material e tinta) ou -1.
static func em_jogo(sim: CowSim, p: Vector3) -> int:
	var ij := pedaco_de(p.x, p.z)
	var b := nome_pedaco(sim.mundo_id, ij)
	if _entidade_jogo(sim, b) == null:
		return -1
	var m := modelo_jogo(sim.projeto, b)
	if m == null:
		return -1
	var c := Vector3i(floori((p.x - ij.x * METROS) / VOX), floori((p.y - base_de(m) * VOX) / VOX), floori((p.z - ij.y * METROS) / VOX))
	return int(m.cubos.get(c, -1))


## O que a partida mexeu, para o save: {peça: {"v", "cubos": lista ou null}}.
static func jogo_para_save() -> Dictionary:
	var r := {}
	for b: String in _jogo:
		var d: Dictionary = _jogo[b]
		r[b] = {"v": int(d["v"]), "cubos": lista(d["m"]) if d.get("m") is Modelo else null, "base": base_de(d["m"]) if d.get("m") is Modelo else 0, "lisa": (d["m"] as Modelo).lisa if d.get("m") is Modelo else 1}
	return r


static func jogo_do_save(d: Variant) -> void:
	jogo_limpar()
	if not (d is Dictionary):
		return
	for b: String in d:
		var x: Dictionary = d[b]
		var m: Modelo = null
		if x.get("cubos") is Array:
			m = Modelo.new()
			m.vox = VOX
			m.lisa = int(x.get("lisa", 1))
			m.nome = b
			m.extra = {"base": int(x.get("base", 0))}
			var a: Array = x["cubos"]
			for i in range(0, a.size() - 3, 4):
				m.cubos[Vector3i(int(a[i]), int(a[i + 1]), int(a[i + 2]))] = int(a[i + 3])
		_jogo[b] = {"m": m, "v": int(x.get("v", 0))}
