class_name CowAnimacao
## Animações: faixas com quadros-chave (ou ondas) que mexem as partes de um esqueleto e as
## propriedades de uma entidade ao longo do tempo. Nada aqui sabe o que é andar ou atacar:
## uma animação vale para qualquer peça que tenha partes com os mesmos nomes.
##
## Uma animação:
##   {"id", "nome", "duracao" (s), "repetir", "segurar" (sem repetir: fica no último quadro), "velocidade", "camada" (0, 1, 2...),
##    "modo": "substituir" | "somar", "transicao" (s para misturar com a anterior),
##    "faixas": [faixa], "marcas": [{"t", "nome"}]}
## Uma faixa:
##   {"alvo": "parte" | "prop", "nome": parte ou propriedade, "canal", "tipo": "chaves" | "onda" | "formula" | "caixinha",
##    "chaves": [{"t", "v", "curva"}], "onda": {"base", "amplitude", "ciclos", "fase"},
##    "formula": {"texto", "eixos": [x, y, z]}, "caixinha": {"id", "eixos": [x, y, z]}}
## Faixas que calculam (animação procedural):
##  - fórmula: uma conta com t (segundos dentro da animação), u (0 a 1) e p (as propriedades de quem
##    anima: p.velocidade), como "sin(t * 6) * 20". Nos canais de três números, "eixos" diz quanto vai
##    para x, y e z (o resultado vezes os eixos, somado ao normal do canal).
##  - caixinha: uma caixinha de cálculo sua com as entradas "tempo", "progresso" e "entidade"; devolve um
##    número (vezes os eixos) ou um ponto (x, y, z). Precisa do jogo rodando (ou do laboratório).
## Canais das partes: giro, posicao e tamanho ([x, y, z]), material (número, 0 = o dela), cor
## (número, -1 = a dela) e visivel. Nas propriedades o canal é "valor": números passam suave,
## o resto muda de uma vez.
##
## Quem toca guarda um "estado" (veja tocar/parar) e pede a pose de um instante com pose().

const CANAIS := ["giro", "posicao", "tamanho", "material", "cor", "visivel"]
const VETORES := ["giro", "posicao", "tamanho"]
const CURVAS := ["suave", "linear", "entrada", "saída", "salto", "elástico", "quique"]
## Quem está sendo animado agora (para as faixas de caixinha e as propriedades das fórmulas):
## {"sim": CowSim, "e": CowEntidade}. Quem pede a pose põe antes e tira depois.
static var contexto := {}
static var _formulas := {}
const TIPOS_FAIXA := ["chaves", "onda", "formula", "caixinha"]
const NOME_CANAL := {"giro": "Giro", "posicao": "Posição", "tamanho": "Tamanho", "material": "Material", "cor": "Cor", "visivel": "Visível", "valor": "Valor"}


static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "duracao": 1.0, "repetir": true, "segurar": false, "velocidade": 1.0, "camada": 0,
		"modo": "substituir", "transicao": 0.2, "faixas": [], "marcas": []}


static func padrao(canal: String) -> Variant:
	match canal:
		"giro", "posicao":
			return Vector3.ZERO
		"tamanho":
			return Vector3.ONE
		"material":
			return 0
		"cor":
			return -1
		"visivel":
			return true
	return 0.0


## O valor guardado num quadro-chave (listas viram Vector3).
static func ler_v(v: Variant) -> Variant:
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return v


static func gravar_v(v: Variant) -> Variant:
	if v is Vector3:
		return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]
	return v


static func curva(nome: String, u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	match nome:
		"linear":
			return u
		"entrada":
			return u * u
		"saída":
			return 1.0 - (1.0 - u) * (1.0 - u)
		"salto":
			return 0.0 if u < 1.0 else 1.0
		"elástico":
			if u <= 0.0 or u >= 1.0:
				return u
			return pow(2.0, -10.0 * u) * sin((u * 10.0 - 0.75) * TAU / 3.0) + 1.0
		"quique":
			var n1 := 7.5625
			var d1 := 2.75
			if u < 1.0 / d1:
				return n1 * u * u
			if u < 2.0 / d1:
				u -= 1.5 / d1
				return n1 * u * u + 0.75
			if u < 2.5 / d1:
				u -= 2.25 / d1
				return n1 * u * u + 0.9375
			u -= 2.625 / d1
			return n1 * u * u + 0.984375
	return u * u * (3.0 - 2.0 * u)  # suave


static func misturar(a: Variant, b: Variant, u: float) -> Variant:
	if a is Vector3 and b is Vector3:
		return (a as Vector3).lerp(b, u)
	if (a is float or a is int) and (b is float or b is int) and not (a is int and b is int):
		return lerpf(float(a), float(b), u)
	return a if u < 0.5 else b


static func discreto(canal: String) -> bool:
	return canal == "material" or canal == "cor" or canal == "visivel"


## O valor de uma faixa no instante t (segundos dentro da animação).
static func valor_faixa(f: Dictionary, t: float, dur: float, circular := false) -> Variant:
	var canal := str(f.get("canal", "giro"))
	var tipo := str(f.get("tipo", "chaves"))
	if tipo == "formula" or tipo == "caixinha":
		return _calculada(f, canal, tipo, t, dur)
	if str(f.get("tipo", "chaves")) == "onda" and not discreto(canal):
		var o: Dictionary = f.get("onda", {})
		var fase := TAU * (float(o.get("ciclos", 1.0)) * t / maxf(dur, 0.001) + float(o.get("fase", 0.0)))
		var base: Variant = ler_v(o.get("base", gravar_v(padrao(canal))))
		var amp: Variant = ler_v(o.get("amplitude", 0.0))
		if base is Vector3:
			var a: Vector3 = amp if amp is Vector3 else Vector3.ONE * float(amp)
			return base + a * sin(fase)
		return float(base) + float(amp if not (amp is Vector3) else 0.0) * sin(fase)
	var chaves: Array = f.get("chaves", [])
	if chaves.is_empty():
		return padrao(canal)
	if chaves.size() == 1:
		return ler_v(chaves[0]["v"])
	var primeira: Dictionary = chaves[0]
	var ultima: Dictionary = chaves[chaves.size() - 1]
	if t < float(primeira["t"]):
		if circular and float(ultima["t"]) < dur:
			var span := dur - float(ultima["t"]) + float(primeira["t"])
			var u := (t + dur - float(ultima["t"])) / maxf(span, 0.0001)
			return _entre(canal, ultima, primeira, u)
		return ler_v(primeira["v"])
	if t >= float(ultima["t"]):
		if circular and float(ultima["t"]) < dur:
			var span2 := dur - float(ultima["t"]) + float(primeira["t"])
			var u2 := (t - float(ultima["t"])) / maxf(span2, 0.0001)
			return _entre(canal, ultima, primeira, u2)
		return ler_v(ultima["v"])
	for i in chaves.size() - 1:
		var a: Dictionary = chaves[i]
		var b: Dictionary = chaves[i + 1]
		if t >= float(a["t"]) and t < float(b["t"]):
			var u3 := (t - float(a["t"])) / maxf(float(b["t"]) - float(a["t"]), 0.0001)
			return _entre(canal, a, b, u3)
	return ler_v(ultima["v"])


static func _entre(canal: String, a: Dictionary, b: Dictionary, u: float) -> Variant:
	var va: Variant = ler_v(a["v"])
	var vb: Variant = ler_v(b["v"])
	if discreto(canal) or not (va is Vector3 or va is float or va is int):
		return va if u < 1.0 else vb
	return misturar(va, vb, curva(str(a.get("curva", "suave")), u))


## Põe as chaves em ordem de tempo (depois de mexer nelas).
static func ordenar(f: Dictionary) -> void:
	var ch: Array = f.get("chaves", [])
	ch.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))


## A faixa de uma parte (ou propriedade) e canal; cria se "criar".
static func faixa(anim: Dictionary, alvo: String, nome: String, canal: String, criar := false) -> Dictionary:
	for f: Dictionary in anim.get("faixas", []):
		if str(f["alvo"]) == alvo and str(f["nome"]) == nome and str(f["canal"]) == canal:
			return f
	if not criar:
		return {}
	var f2 := {"alvo": alvo, "nome": nome, "canal": canal, "tipo": "chaves", "chaves": []}
	(anim["faixas"] as Array).append(f2)
	return f2


## Põe (ou troca) a chave do instante t numa faixa.
static func por_chave(f: Dictionary, t: float, v: Variant, curva_ := "") -> Dictionary:
	var ch: Array = f["chaves"]
	t = snappedf(t, 0.001)
	for k: Dictionary in ch:
		if absf(float(k["t"]) - t) < 0.0005:
			k["v"] = gravar_v(v)
			if curva_ != "":
				k["curva"] = curva_
			return k
	var nova_ := {"t": t, "v": gravar_v(v), "curva": curva_ if curva_ != "" else "suave"}
	ch.append(nova_)
	ordenar(f)
	return nova_


## O que a animação faz no instante t: {"partes": {nome: {canal: valor}}, "props": {nome: valor}}.
static func amostrar(anim: Dictionary, t: float) -> Dictionary:
	var dur := maxf(float(anim.get("duracao", 1.0)), 0.001)
	var circ := bool(anim.get("repetir", false))
	var partes := {}
	var props := {}
	for f: Dictionary in anim.get("faixas", []):
		var v: Variant = valor_faixa(f, t, dur, circ)
		if str(f["alvo"]) == "prop":
			props[str(f["nome"])] = v
		else:
			var n := str(f["nome"])
			if not partes.has(n):
				partes[n] = {}
			partes[n][str(f["canal"])] = v
	return {"partes": partes, "props": props}


# --- tocar: o estado de quem está animado ---------------------------------------------------
## estado = {"tocando": [entrada], "extra": {parte: {canal: {"de", "para", "inicio", "dur"}}}, "_n": contador}
## entrada = {"n", "anim" (id), "inicio", "vel", "repetir", "camada", "modo", "trans", "sai_em" (ou -1), "auto"}

## O instante dentro da animação para uma entrada.
static func tempo_de(entrada: Dictionary, dur: float, agora: float) -> float:
	var t := (agora - float(entrada["inicio"])) * float(entrada["vel"])
	if bool(entrada["repetir"]):
		return fposmod(t, maxf(dur, 0.001))
	return clampf(t, 0.0, dur)


## Começa uma animação. Na mesma camada, a que estava vai sumindo enquanto a nova entra (transição).
## Devolve a entrada nova (o sim usa o "n" dela para as marcas).
static func tocar(estado: Dictionary, anim: Dictionary, agora: float, vel := -1.0, repetir: Variant = null, trans := -1.0, auto := false) -> Dictionary:
	if not estado.has("tocando"):
		estado["tocando"] = []
	estado["_n"] = int(estado.get("_n", 0)) + 1
	var e := {"n": estado["_n"], "anim": str(anim.get("id", "")), "inicio": agora,
		"vel": vel if vel > 0.0 else maxf(float(anim.get("velocidade", 1.0)), 0.01),
		"repetir": bool(anim.get("repetir", false)) if repetir == null else bool(repetir),
		"camada": int(anim.get("camada", 0)), "modo": str(anim.get("modo", "substituir")),
		"trans": trans if trans >= 0.0 else float(anim.get("transicao", 0.2)), "sai_em": -1.0, "auto": auto}
	var lista: Array = estado["tocando"]
	# a que estava nesta camada continua até a nova entrar de todo (depois sai da lista)
	for o: Dictionary in lista:
		if int(o["camada"]) == e["camada"] and float(o["sai_em"]) < 0.0:
			o["sai_em"] = agora + float(e["trans"])
			o["corte"] = true
	lista.append(e)
	return e


## Para uma animação (ou todas, com id vazio), sumindo aos poucos em "trans" segundos.
static func parar(estado: Dictionary, anim_id: String, agora: float, trans := 0.2) -> void:
	for o: Dictionary in estado.get("tocando", []):
		if (anim_id == "" or o["anim"] == anim_id) and float(o["sai_em"]) < 0.0:
			o["sai_em"] = agora + maxf(trans, 0.0)


## Tira da lista o que já sumiu.
static func limpar(estado: Dictionary, agora: float) -> void:
	var l: Array = estado.get("tocando", [])
	for i in range(l.size() - 1, -1, -1):
		var s := float(l[i]["sai_em"])
		if s >= 0.0 and agora >= s:
			l.remove_at(i)


static func tocando(estado: Dictionary, anim_id: String) -> Dictionary:
	for o: Dictionary in estado.get("tocando", []):
		if o["anim"] == anim_id and float(o["sai_em"]) < 0.0 and int(o["n"]) >= 0:
			return o
	return {}


## Quanto a entrada pesa agora (entrando ou saindo).
static func peso(e: Dictionary, agora: float) -> float:
	var tr := maxf(float(e["trans"]), 0.0)
	var w := 1.0 if tr <= 0.0 else clampf((agora - float(e["inicio"])) / tr, 0.0, 1.0)
	var s := float(e["sai_em"])
	if s >= 0.0 and not e.get("corte", false):
		w *= 1.0 if tr <= 0.0 else clampf((s - agora) / tr, 0.0, 1.0)
		if tr <= 0.0 and agora >= s:
			w = 0.0
	return w


## A pose do instante "agora": juntando as camadas (de baixo para cima) e as mexidas da lógica.
## "animacoes": id -> animação (o projeto).
static func pose(animacoes: Dictionary, estado: Dictionary, agora: float) -> Dictionary:
	var partes := {}
	var props := {}
	var lista: Array = estado.get("tocando", []).duplicate()
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["camada"]) != int(b["camada"]):
			return int(a["camada"]) < int(b["camada"])
		return int(a["n"]) < int(b["n"]))
	for e: Dictionary in lista:
		var anim: Dictionary = animacoes.get(e["anim"], {})
		if anim.is_empty():
			continue
		var w := peso(e, agora)
		if w <= 0.0:
			continue
		var dur := maxf(float(anim.get("duracao", 1.0)), 0.001)
		var a := amostrar(anim, tempo_de(e, dur, agora))
		var somar := str(e["modo"]) == "somar"
		for n: String in a["partes"]:
			var chave := Catalogo.simples(n)
			if not partes.has(chave):
				partes[chave] = {}
			var dst: Dictionary = partes[chave]
			for canal: String in a["partes"][n]:
				var v: Variant = a["partes"][n][canal]
				var atual: Variant = dst.get(canal, padrao(canal))
				if discreto(canal):
					if w >= 0.5:
						dst[canal] = v
				elif somar and v is Vector3:
					if canal == "tamanho":
						dst[canal] = (atual as Vector3) * Vector3.ONE.lerp(v, w)
					else:
						dst[canal] = (atual as Vector3) + (v as Vector3) * w
				else:
					dst[canal] = misturar(atual, v, w)
		for pn: String in a["props"]:
			var pv: Variant = a["props"][pn]
			if props.has(pn) and (pv is float) and (props[pn] is float):
				props[pn] = lerpf(props[pn], pv, w) if not somar else float(props[pn]) + float(pv) * w
			elif w >= 0.5 or not props.has(pn):
				props[pn] = pv
	# mexidas da lógica ("Mexer parte"): somam por cima de tudo
	var extra: Dictionary = estado.get("extra", {})
	for n: String in extra:
		var chave := Catalogo.simples(n)
		if not partes.has(chave):
			partes[chave] = {}
		for canal: String in extra[n]:
			var x: Dictionary = extra[n][canal]
			var v2: Vector3 = valor_extra(x, agora)
			var atual2: Vector3 = partes[chave].get(canal, padrao(canal))
			partes[chave][canal] = atual2 * v2 if canal == "tamanho" else atual2 + v2
	return {"partes": partes, "props": props}


static func valor_extra(x: Dictionary, agora: float) -> Vector3:
	var dur := float(x.get("dur", 0.0))
	var u := 1.0 if dur <= 0.0 else clampf((agora - float(x["inicio"])) / dur, 0.0, 1.0)
	return (x["de"] as Vector3).lerp(x["para"], curva("suave", u))


## A lógica mexe uma parte por cima da animação (cabeça olhando para alguém, braço apontando).
## Giro e posição somam; tamanho multiplica. "segundos" para chegar lá.
static func mexer(estado: Dictionary, parte: String, canal: String, valor: Vector3, agora: float, segundos := 0.2) -> void:
	if not estado.has("extra"):
		estado["extra"] = {}
	var ex: Dictionary = estado["extra"]
	if not ex.has(parte):
		ex[parte] = {}
	var de: Vector3 = Vector3.ONE if canal == "tamanho" else Vector3.ZERO
	if ex[parte].has(canal):
		de = valor_extra(ex[parte][canal], agora)
	ex[parte][canal] = {"de": de, "para": valor, "inicio": agora, "dur": maxf(segundos, 0.0)}


## As marcas entre dois instantes da animação [t0, t1).
static func marcas_entre(anim: Dictionary, t0: float, t1: float) -> Array:
	var r: Array = []
	for m: Dictionary in anim.get("marcas", []):
		var t := float(m["t"])
		if t >= t0 and t < t1:
			r.append(m)
	return r


## Nomes de partes que a animação usa (para avisar quando a peça não tem a parte).
static func partes_usadas(anim: Dictionary) -> Array:
	var r: Array = []
	for f: Dictionary in anim.get("faixas", []):
		if str(f["alvo"]) == "parte" and not r.has(str(f["nome"])):
			r.append(str(f["nome"]))
	return r


## Uma animação pelo id ou pelo nome (sem ligar para maiúsculas e acentos). Vazio se não existe.
static func achar(animacoes: Dictionary, texto: String) -> Dictionary:
	if texto == "":
		return {}
	if animacoes.has(texto):
		return animacoes[texto]
	var alvo := CowProjeto.id_de(texto, {})
	for k: String in animacoes:
		if k == alvo or CowProjeto.id_de(str(animacoes[k].get("nome", "")), {}) == alvo:
			return animacoes[k]
	return {}


# --- faixas que calculam ---------------------------------------------------------------------

static func _calculada(f: Dictionary, canal: String, tipo: String, t: float, dur: float) -> Variant:
	var d: Dictionary = f.get(tipo, {})
	var u := clampf(t / maxf(dur, 0.001), 0.0, 1.0)
	var r: Variant = null
	if tipo == "formula":
		r = formula(str(d.get("texto", "0")), t, u, _props_contexto())
	else:
		var sim: CowSim = contexto.get("sim")
		if sim != null and str(d.get("id", "")) != "":
			r = sim.calcular_caixinha_anim(str(d["id"]), contexto.get("e"), t, u)
	var base: Variant = padrao(canal)
	if r == null:
		return base
	if base is Vector3:
		if r is Vector3:
			return (base as Vector3) + (r as Vector3) if canal != "tamanho" else (r as Vector3)
		var ex: Array = d.get("eixos", [1.0, 0.0, 0.0])
		var e3 := Vector3(float(ex[0]), float(ex[1]), float(ex[2]))
		return (base as Vector3) + e3 * float(r)
	if canal == "visivel":
		return bool(r)
	if canal in ["material", "cor"]:
		return int(roundf(float(r)))
	return float(r) if (r is float or r is int) else r


static func _props_contexto() -> Dictionary:
	var e: Variant = contexto.get("e")
	return (e as CowEntidade).props if e is CowEntidade else {}


## O resultado de uma fórmula de faixa (com t, u e p). Uma fórmula errada dá null (o canal fica normal).
static func formula(texto: String, t: float, u: float, p: Dictionary) -> Variant:
	var guardada: Variant = _formulas.get(texto)
	if guardada == null:
		var nova := Expression.new()
		if nova.parse(texto, ["t", "u", "p"]) != OK:
			_formulas[texto] = false
			return null
		_formulas[texto] = nova
		guardada = nova
	if not (guardada is Expression):
		return null
	var ex: Expression = guardada
	var r: Variant = ex.execute([t, u, p], null, false)
	return null if ex.has_execute_failed() else r


## O que está errado numa fórmula ("" se está certa).
static func erro_formula(texto: String) -> String:
	var ex := Expression.new()
	if ex.parse(texto, ["t", "u", "p"]) != OK:
		return ex.get_error_text()
	ex.execute([0.0, 0.0, {}], null, false)
	return "não conseguiu calcular (falta alguma propriedade em p?)" if ex.has_execute_failed() else ""

