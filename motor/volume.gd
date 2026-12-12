class_name CowVolume
## Andar em cima e dentro das coisas: pisos e escadas da construção, e peças de cubinhos com "forma
## sólida" (pontes, ilhas flutuantes, cavernas, túneis, plataformas, andaimes). O chão do terreno é um mapa
## de alturas; estas coisas ficam por cima dele e podem ter vãos (a caverna tem chão e teto).
##
## Cada peça vira colunas (uma por cubinho em x e z) com faixas cheias [de, até]. Quem anda fica em cima
## da faixa mais alta que alcança subindo no máximo um degrau, e bate de lado nas faixas que estão na
## altura do corpo. As alturas aqui são do mundo (o chão do terreno naquele ponto mais a altura).

const DEGRAU := 0.45  ## o quanto se sobe sem pular (degrau de escada, beirada de piso)
const CORPO := 1.7  ## a altura do corpo, quando a entidade não diz ("altura_corpo")
const GRANDE := 8.0  ## volumes com raio maior que isto ficam numa lista à parte (não cabem na grade de 12 m)

static var _cache := {}  ## caminho -> [quando, dados]


## Esta entidade é um volume (dá para subir e entrar)?
static func e_volume(aparencia: String, props: Dictionary) -> bool:
	if aparencia == "@piso" or aparencia == "@escada":
		return true
	return aparencia != "" and not aparencia.begins_with("@") and bool(props.get("forma_solida", false))


## As colunas de uma peça de cubinhos: {"vox", "mn": Vector2i, "nx", "nz", "centro": Vector3, "col": Array
## de PackedFloat32Array [de0, ate0, de1, ate1...] em metros da peça (o pé da peça é o 0), "raio"}.
static func da_peca(projeto: CowProjeto, peca: String) -> Dictionary:
	if projeto == null or peca == "":
		return {}
	if CowRocha.e_versao(peca):
		return CowRocha.volume_jogo(projeto, peca)  # rocha cavada durante o jogo
	var caminho := str(projeto.pecas.get(peca, ""))
	if caminho == "" and projeto.pasta != "":
		caminho = projeto.pasta.path_join("pecas/%s.cow.json" % peca)
	var agora := Time.get_ticks_msec()
	var c: Variant = _cache.get(caminho)
	if c is Array and agora - int(c[2]) < 1000:  # olha o arquivo no máximo uma vez por segundo
		return c[1]
	if caminho == "" or not FileAccess.file_exists(caminho):
		_cache[caminho] = [0, {}, agora]
		return {}
	var quando := FileAccess.get_modified_time(caminho)
	if c is Array and c[0] == quando:
		c[2] = agora
		return c[1]
	var m := Modelo.abrir(caminho)
	var d := de_cubos(m.cubos, m.vox) if m != null and not m.cubos.is_empty() else {}
	_cache[caminho] = [quando, d, agora]
	return d


## Esquece as formas guardadas (a peça mudou no editor).
static func esquecer() -> void:
	_cache.clear()


## Esquece uma peça só (o arquivo mudou duas vezes no mesmo segundo: a data não muda).
static func esquecer_caminho(caminho: String) -> void:
	_cache.erase(caminho)


## As colunas a partir dos cubinhos (o mesmo centro que CowMalhas.de_cubos usa para a malha).
static func de_cubos(cubos: Dictionary, vox: float) -> Dictionary:
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := -mn
	for k: Vector3i in cubos:
		mn = mn.min(k)
		mx = mx.max(k)
	var nx := mx.x - mn.x + 1
	var nz := mx.z - mn.z + 1
	var ys: Array = []
	ys.resize(nx * nz)
	for k2: Vector3i in cubos:
		var i := (k2.x - mn.x) + (k2.z - mn.z) * nx
		if ys[i] == null:
			ys[i] = []
		(ys[i] as Array).append(k2.y)
	var col: Array = []
	col.resize(nx * nz)
	for i2 in ys.size():
		var f := PackedFloat32Array()
		if ys[i2] != null:
			var l: Array = ys[i2]
			l.sort()
			var ini := int(l[0])
			var ant := int(l[0])
			for j in range(1, l.size()):
				var y := int(l[j])
				if y != ant + 1:
					f.append((ini - mn.y) * vox)
					f.append((ant + 1 - mn.y) * vox)
					ini = y
				ant = y
			f.append((ini - mn.y) * vox)
			f.append((ant + 1 - mn.y) * vox)
		col[i2] = f
	var centro := Vector3((mn.x + mx.x + 1) * 0.5, mn.y, (mn.z + mx.z + 1) * 0.5) * vox
	return {"vox": vox, "mn": Vector2i(mn.x, mn.z), "nx": nx, "nz": nz, "centro": centro, "col": col,
		"raio": Vector2(nx, nz).length() * vox * 0.5}


## O raio (no plano) que cobre a coisa toda, para saber se vale olhar.
static func raio_de(projeto: CowProjeto, aparencia: String, props: Dictionary) -> float:
	var esc := _num(props, "tamanho", 1.0)
	match aparencia:
		"@piso":
			return Vector2(_num(props, "largura", 4.0), _num(props, "fundo", 4.0)).length() * 0.5
		"@escada":
			return Vector2(_num(props, "largura", 1.2), _num(props, "comprimento", 4.0)).length() * 0.5
	var d := da_peca(projeto, aparencia)
	return float(d.get("raio", 0.5)) * esc


## As faixas cheias (alturas do mundo, de baixo para cima) de uma coisa no ponto (x, z) do mundo.
## base_y: a altura do mundo do pé da coisa (o chão embaixo do centro dela mais a "posicao".y).
static func faixas(projeto: CowProjeto, aparencia: String, props: Dictionary, base_y: float, x: float, z: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	var pos: Vector3 = props.get("posicao", Vector3.ZERO)
	var esc := maxf(_num(props, "tamanho", 1.0), 0.01)
	var local := Basis(Vector3.UP, -deg_to_rad(_num(props, "giro", 0.0))) * Vector3(x - pos.x, 0.0, z - pos.z) / esc
	match aparencia:
		"@piso":
			if absf(local.x) <= _num(props, "largura", 4.0) * 0.5 and absf(local.z) <= _num(props, "fundo", 4.0) * 0.5:
				r.append(base_y - _num(props, "espessura", 0.15))
				r.append(base_y)
			return r
		"@escada":
			var c := _num(props, "comprimento", 4.0)
			if absf(local.x) <= _num(props, "largura", 1.2) * 0.5 and absf(local.z) <= c * 0.5:
				# uma rampa: anda subindo do começo (z negativo) até o fim
				r.append(base_y)
				r.append(base_y + _num(props, "altura", 3.0) * clampf((local.z + c * 0.5) / c, 0.0, 1.0))
			return r
	var d := da_peca(projeto, aparencia)
	if d.is_empty():
		return r
	var vox: float = d["vox"]
	var centro: Vector3 = d["centro"]
	var i := int(floor((local.x + centro.x) / vox)) - (d["mn"] as Vector2i).x
	var k := int(floor((local.z + centro.z) / vox)) - (d["mn"] as Vector2i).y
	if i < 0 or k < 0 or i >= int(d["nx"]) or k >= int(d["nz"]):
		return r
	var f: PackedFloat32Array = d["col"][i + k * int(d["nx"])]
	for v: float in f:
		r.append(base_y + v * esc)
	return r


## A superfície mais alta (altura do mundo) em que se fica partindo dos pés em "pes", subindo no máximo
## um degrau, entre as faixas dadas; ou o chão "chao" se nenhuma serve.
static func apoio_entre(faixas_todas: Array, chao: float, pes: float) -> float:
	var melhor := chao
	for f: PackedFloat32Array in faixas_todas:
		for j in range(1, f.size(), 2):
			var topo := f[j]
			if topo <= pes + DEGRAU and topo > melhor:
				melhor = topo
	return melhor


## Bate de lado? Alguma faixa ocupa a altura do corpo (acima do degrau) no ponto.
static func bate_entre(faixas_todas: Array, pes: float, corpo: float, degrau := DEGRAU) -> bool:
	for f: PackedFloat32Array in faixas_todas:
		for j in range(0, f.size(), 2):
			if f[j] < pes + corpo and f[j + 1] > pes + degrau:
				return true
	return false


## O teto: a base mais baixa de uma faixa acima da cabeça (INF se é céu aberto).
static func teto_entre(faixas_todas: Array, pes: float, corpo: float) -> float:
	var t := INF
	for f: PackedFloat32Array in faixas_todas:
		for j in range(0, f.size(), 2):
			if f[j] >= pes + corpo * 0.6 and f[j] < t:
				t = f[j]
	return t


static func _num(d: Dictionary, k: String, padrao: float) -> float:
	var v: Variant = d.get(k)
	return float(v) if (v is float or v is int) else padrao
