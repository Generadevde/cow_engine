class_name CowCena
## Cenas (cinemáticas): uma linha do tempo de ações com os personagens, a câmera, sons, músicas,
## efeitos, legendas, transições, eventos e conversas. Tudo o que a cena usa foi feito nos outros
## estúdios; aqui só se diz o que acontece e quando.
##
## Cena: {"id", "nome", "duracao", "bloqueia" (o jogador não mexe durante a cena), "pular" (Enter pula),
##        "acoes": [ação]}
## Ação: {"t" (segundo em que começa), "tipo", "quem" (nome da entidade, "jogador" ou vazio), ...}
##   camera:    {"alvo": [x, y, z], "seguir" (nome), "zoom", "giro", "dur", "curva"}
##   andar:     {"quem", "destino": [x, y, z], "velocidade", "animacao"}
##   por:       {"quem", "onde": [x, y, z], "giro"}
##   virar:     {"quem", "giro"}
##   animacao:  {"quem", "animacao"}
##   falar:     {"quem", "texto", "segundos"}
##   som:       {"som", "quem"}
##   musica:    {"musica", "segundos"}
##   efeito:    {"efeito", "quem", "onde"}
##   legenda:   {"texto", "segundos"}
##   transicao: {"tipo": "escurecer" | "clarear", "cor": "preto" | "branco", "segundos"}
##   evento:    {"evento"} (as regras ouvem com "Ao receber evento")
##   conversa:  {"conversa", "quem"} (a cena espera a conversa acabar: sequência interativa)

const TIPOS := ["camera", "andar", "por", "virar", "animacao", "falar", "som", "musica", "efeito", "legenda", "transicao", "evento", "conversa"]
const NOMES := {"camera": "Câmera", "andar": "Andar até", "por": "Pôr em", "virar": "Virar", "animacao": "Animação", "falar": "Falar (balão)",
	"som": "Som", "musica": "Música", "efeito": "Efeito", "legenda": "Legenda", "transicao": "Transição", "evento": "Evento", "conversa": "Conversa"}
## Ações que acontecem com uma entidade (as outras são da cena toda).
const COM_QUEM := ["andar", "por", "virar", "animacao", "falar", "conversa"]


static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "duracao": 8.0, "bloqueia": true, "pular": true, "acoes": []}


static func acao(tipo: String, t: float) -> Dictionary:
	var a := {"t": t, "tipo": tipo, "quem": ""}
	match tipo:
		"camera":
			a.merge({"alvo": [0.0, 0.0, 0.0], "seguir": "", "zoom": 14.0, "giro": 45.0, "dur": 2.0, "curva": "suave"})
		"andar":
			a.merge({"destino": [0.0, 0.0, 0.0], "velocidade": 3.0, "animacao": ""})
		"por":
			a.merge({"onde": [0.0, 0.0, 0.0], "giro": 0.0})
		"virar":
			a.merge({"giro": 0.0})
		"animacao":
			a["animacao"] = ""
		"falar":
			a.merge({"texto": "Olá!", "segundos": 3.0})
		"som":
			a["som"] = ""
		"musica":
			a.merge({"musica": "", "segundos": 1.0})
		"efeito":
			a.merge({"efeito": "", "onde": [0.0, 0.0, 0.0]})
		"legenda":
			a.merge({"texto": "…", "segundos": 3.0})
		"transicao":
			a.merge({"tipo_transicao": "escurecer", "cor": "preto", "segundos": 1.0})
		"evento":
			a["evento"] = ""
		"conversa":
			a["conversa"] = ""
	return a


static func vetor(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO


static func ordenar(c: Dictionary) -> void:
	(c["acoes"] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))


## Quanto dura uma ação (para desenhar na linha do tempo).
static func duracao_acao(a: Dictionary, posicoes: Dictionary = {}) -> float:
	match str(a["tipo"]):
		"camera":
			return float(a.get("dur", 2.0))
		"falar", "legenda":
			return float(a.get("segundos", 3.0))
		"transicao", "musica":
			return float(a.get("segundos", 1.0))
		"andar":
			var de: Variant = posicoes.get(str(a.get("quem", "")))
			if de is Vector3:
				return (de as Vector3).distance_to(vetor(a.get("destino"))) / maxf(float(a.get("velocidade", 3.0)), 0.1)
			return 2.0
	return 0.3


## A câmera da cena no instante "e" (segundos dentro da cena): {"alvo", "zoom", "giro"} ou vazio se
## a cena não mexe na câmera. "inicial" é como a câmera estava quando a cena começou; "achar" acha a
## posição de uma entidade pelo nome (para "seguir").
static func camera_em(c: Dictionary, e: float, inicial: Dictionary, achar: Callable) -> Dictionary:
	var atual := inicial.duplicate()
	var mexeu := false
	for a: Dictionary in c.get("acoes", []):
		if str(a["tipo"]) != "camera":
			continue
		var t := float(a["t"])
		if t > e:
			break
		mexeu = true
		var alvo := vetor(a.get("alvo"))
		var seguir := str(a.get("seguir", ""))
		if seguir != "":
			var p: Variant = achar.call(seguir)
			if p is Vector3:
				alvo = p
		var u := CowAnimacao.curva(str(a.get("curva", "suave")), (e - t) / maxf(float(a.get("dur", 2.0)), 0.001))
		atual = {"alvo": (atual["alvo"] as Vector3).lerp(alvo, u), "zoom": lerpf(float(atual["zoom"]), float(a.get("zoom", 14.0)), u),
			"giro": lerp_angle(deg_to_rad(float(atual["giro"])), deg_to_rad(float(a.get("giro", 45.0))), u) * 180.0 / PI}
	return atual if mexeu else {}


## Onde cada personagem está no instante "e" (sem rodar regras: para a prévia no editor e para saber
## quanto um "andar" demora). "inicio": nome -> {"pos": Vector3, "giro": graus}.
static func posicoes_em(c: Dictionary, e: float, inicio: Dictionary) -> Dictionary:
	var r := {}
	for k: String in inicio:
		r[k] = (inicio[k] as Dictionary).duplicate()
	for a: Dictionary in c.get("acoes", []):
		var t := float(a["t"])
		if t > e:
			break
		var quem := str(a.get("quem", ""))
		if not r.has(quem):
			continue
		var st: Dictionary = r[quem]
		match str(a["tipo"]):
			"por":
				st["pos"] = vetor(a.get("onde"))
				st["giro"] = float(a.get("giro", st["giro"]))
			"virar":
				st["giro"] = float(a.get("giro", 0.0))
			"andar":
				var de: Vector3 = st["pos"]
				var para := vetor(a.get("destino"))
				var dur := de.distance_to(para) / maxf(float(a.get("velocidade", 3.0)), 0.1)
				var u := 1.0 if dur <= 0.0 else clampf((e - t) / dur, 0.0, 1.0)
				st["pos"] = de.lerp(para, u)
				var d := para - de
				if Vector2(d.x, d.z).length() > 0.01:
					st["giro"] = rad_to_deg(atan2(d.x, d.z))
	return r


static func achar(cenas: Dictionary, texto: String) -> Dictionary:
	if texto == "":
		return {}
	if cenas.has(texto):
		return cenas[texto]
	var alvo := CowProjeto.id_de(texto, {})
	for k: String in cenas:
		if k == alvo or CowProjeto.id_de(str(cenas[k].get("nome", "")), {}) == alvo:
			return cenas[k]
	return {}
