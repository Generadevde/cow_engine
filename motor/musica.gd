class_name CowMusica
## Músicas feitas num sequenciador: pistas, cada uma tocando um som do projeto como instrumento
## (a nota muda o tom do som), numa grade de passos. Cada pista pode ter o volume ligado a uma
## propriedade (a trilha dinâmica: os tambores sobem conforme o "perigo" sobe).
##
## Uma música:
##   {"id", "nome", "tempo" (batidas por minuto), "compassos", "batidas" (por compasso),
##    "passos" (por batida), "repetir", "pistas": [pista]}
## Uma pista:
##   {"nome", "som", "volume", "liga": {"quem": "jogador"|"mundo", "propriedade", "de", "ate"},
##    "notas": [{"p": passo, "n": semitons a partir do tom do som, "d": passos que dura}]}
## Uma música gravada: {"id", "nome", "arquivo" (como um som gravado), "volume", "repetir"}: toca o arquivo
## inteiro; não tem pistas.

static var _cache := {}


static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "tempo": 110.0, "compassos": 2, "batidas": 4, "passos": 4, "repetir": true, "pistas": []}


static func pista(nome: String, som: String) -> Dictionary:
	return {"nome": nome, "som": som, "volume": 0.8, "liga": {"quem": "jogador", "propriedade": "", "de": 0.0, "ate": 100.0}, "notas": []}


static func total_passos(m: Dictionary) -> int:
	return maxi(int(m.get("compassos", 2)) * int(m.get("batidas", 4)) * int(m.get("passos", 4)), 1)


static func seg_por_passo(m: Dictionary) -> float:
	return 60.0 / maxf(float(m.get("tempo", 110.0)), 1.0) / maxf(float(m.get("passos", 4)), 1.0)


static func duracao(m: Dictionary) -> float:
	return total_passos(m) * seg_por_passo(m)


## Põe ou tira uma nota (no mesmo passo e altura).
static func alternar_nota(p: Dictionary, passo: int, n: int, dur := 1) -> bool:
	var notas: Array = p["notas"]
	for x: Dictionary in notas:
		if int(x["p"]) == passo and int(x["n"]) == n:
			notas.erase(x)
			return false
	notas.append({"p": passo, "n": n, "d": maxi(dur, 1)})
	return true


## As amostras de uma pista inteira. Cada nota toca o som do instrumento no tom da nota; se a nota
## é mais curta que o som, ele é cortado com um fim suave. Repetindo, o que passa do fim volta no começo.
static func amostras_pista(sons: Dictionary, m: Dictionary, p: Dictionary) -> PackedFloat32Array:
	var n := int(duracao(m) * CowSom.TAXA)
	var buf := PackedFloat32Array()
	buf.resize(maxi(n, 1))
	var som := CowSom.achar(sons, str(p.get("som", "")))
	if som.is_empty():
		return buf
	var sp := seg_por_passo(m)
	var repetir := bool(m.get("repetir", true))
	var feitas := {}
	var corte := int(0.015 * CowSom.TAXA)
	for x: Dictionary in p.get("notas", []):
		var nn := int(x["n"])
		if not feitas.has(nn):
			feitas[nn] = CowSom.amostras(som, 1 + nn * 7, float(nn))
		var a: PackedFloat32Array = feitas[nn]
		var ini := int(float(x["p"]) * sp * CowSom.TAXA)
		var lim := mini(a.size(), int(float(x.get("d", 1)) * sp * CowSom.TAXA) + corte)
		for i in lim:
			var g := 1.0
			if a.size() > lim and i > lim - corte:
				g = float(lim - i) / float(corte)
			var k := ini + i
			if k >= n:
				if not repetir:
					break
				k = k % n
			buf[k] += a[i] * g
	var vol := float(p.get("volume", 0.8))
	for i in buf.size():
		buf[i] = clampf(buf[i] * vol, -1.0, 1.0)
	return buf


## As pistas prontas para tocar juntas (uma por pista, todas do mesmo tamanho), guardadas até mudar.
static func streams(sons: Dictionary, m: Dictionary) -> Array:
	if CowSom.e_arquivo(m):
		var cop := {"arquivo": m["arquivo"], "repetir": bool(m.get("repetir", true))}
		var st := CowSom.arquivo_stream(cop)
		return [st] if st != null else []
	var usados := []
	for p: Dictionary in m.get("pistas", []):
		usados.append(CowSom.achar(sons, str(p.get("som", ""))))
	var chave := "%d|%d" % [hash(m), hash(usados)]
	if _cache.has(chave):
		return _cache[chave]
	if _cache.size() > 40:
		_cache.clear()
	var r: Array = []
	for p: Dictionary in m.get("pistas", []):
		r.append(CowSom.para_stream(amostras_pista(sons, m, p), bool(m.get("repetir", true))))
	_cache[chave] = r
	return r


## As pistas para tocar (uma música gravada tem uma só, com o volume dela).
static func pistas_de(m: Dictionary) -> Array:
	if CowSom.e_arquivo(m):
		return [{"nome": "Arquivo", "volume": float(m.get("volume", 0.8)), "liga": {}}]
	return m.get("pistas", [])


## Quanto a pista soa agora (0 a 1): com uma propriedade ligada, vai de "de" (mudo) até "ate" (cheio).
## As regras podem mudar o volume de uma pista ("Volume da pista"): vale o que elas puseram.
static func volume_ligado(p: Dictionary, sim: CowSim) -> float:
	if sim != null and sim.musica.get("pistas") is Dictionary:
		var forcado: Variant = (sim.musica["pistas"] as Dictionary).get(Catalogo.simples(str(p.get("nome", ""))))
		if forcado != null:
			return float(forcado)
	var liga: Dictionary = p.get("liga", {})
	var nome := str(liga.get("propriedade", ""))
	if nome == "" or sim == null:
		return 1.0
	var e: CowEntidade = sim.mundo
	if str(liga.get("quem", "jogador")) == "jogador":
		var s: Variant = sim.camera.get("seguir")
		e = s if s is CowEntidade else null
	if e == null:
		return 0.0
	var v := CowTipos.para("num", sim.ler(e, nome)) as float
	var de := float(liga.get("de", 0.0))
	var ate := float(liga.get("ate", 100.0))
	if is_equal_approx(de, ate):
		return 1.0 if v >= ate else 0.0
	return clampf((v - de) / (ate - de), 0.0, 1.0)


static func achar(musicas: Dictionary, texto: String) -> Dictionary:
	if texto == "":
		return {}
	if musicas.has(texto):
		return musicas[texto]
	var alvo := CowProjeto.id_de(texto, {})
	for k: String in musicas:
		if k == alvo or CowProjeto.id_de(str(musicas[k].get("nome", "")), {}) == alvo:
			return musicas[k]
	return {}
