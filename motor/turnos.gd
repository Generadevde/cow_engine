class_name CowTurnos
## Controle de execução: filas de turnos que servem para combate por turnos, cartas, tabuleiro, estratégia,
## eventos e simulações. Nada é fixo: as regras dizem o que acontece em cada vez, fase e rodada.
##
## Fila: {"nome", "participantes": [CowEntidade], "vez": índice de quem joga, "rodada": 1.., "fases": [nomes],
## "fase": índice, "modo": "um por vez" | "grupos" (o grupo inteiro joga junto) | "todos" (todos juntos: a
## vez acaba quando todos disserem "pronto"), "grupo_prop" (a propriedade que diz o grupo), "pontos" (pontos
## de ação dados a cada vez), "pontos_prop" (onde eles ficam), "pausar_quem_espera" (quem não está na vez fica
## parado: sem "A cada", sem mente, sem andar), "fim_um_grupo" (acaba quando só sobra um grupo vivo),
## "prontos": {id: true}, "planos": [[prioridade, entidade, ação, valor]], "ativa"}

const MODOS := ["um por vez", "grupos", "todos"]


static func nova(nome: String, participantes: Array, cfg := {}) -> Dictionary:
	var f := {"nome": nome, "participantes": participantes.filter(func(e: Variant) -> bool: return e is CowEntidade), "vez": 0, "rodada": 1, "fases": [], "fase": 0,
		"modo": "um por vez", "grupo_prop": "grupo", "pontos": 0.0, "pontos_prop": "pontos_acao", "pausar_quem_espera": false, "fim_um_grupo": false,
		"prontos": {}, "planos": [], "ativa": false}
	f.merge(cfg, true)
	return f


## Ordena pela propriedade (maior primeiro; "sorte" embaralha; vazio deixa como está).
static func ordenar(sim: CowSim, f: Dictionary, prop: String) -> void:
	var l: Array = f["participantes"]
	if prop == "":
		return
	if prop == "sorte":
		for i in range(l.size() - 1, 0, -1):
			var j := sim.rng.randi_range(0, i)
			var t: Variant = l[i]
			l[i] = l[j]
			l[j] = t
		return
	l.sort_custom(func(a: CowEntidade, b: CowEntidade) -> bool: return float(sim.ler(a, prop) if sim.ler(a, prop) is float else 0.0) > float(sim.ler(b, prop) if sim.ler(b, prop) is float else 0.0))


static func vivos(f: Dictionary) -> Array:
	return (f["participantes"] as Array).filter(func(e: CowEntidade) -> bool: return e.viva)


static func grupo_de(sim: CowSim, f: Dictionary, e: CowEntidade) -> String:
	return str(sim.ler(e, str(f.get("grupo_prop", "grupo"))))


## Os grupos na ordem em que aparecem na fila.
static func grupos(sim: CowSim, f: Dictionary) -> Array:
	var r := []
	for e: CowEntidade in vivos(f):
		var g := grupo_de(sim, f, e)
		if not r.has(g):
			r.append(g)
	return r


## Quem está na vez agora (no modo "grupos", todos do grupo da vez; em "todos", todos os vivos).
static func ativos(sim: CowSim, f: Dictionary) -> Array:
	var v := vivos(f)
	if v.is_empty():
		return []
	match str(f.get("modo", "um por vez")):
		"todos":
			return v
		"grupos":
			var gs := grupos(sim, f)
			var g: String = gs[int(f["vez"]) % gs.size()]
			return v.filter(func(e: CowEntidade) -> bool: return grupo_de(sim, f, e) == g)
	var l: Array = f["participantes"]
	if l.is_empty():
		return []
	var e2: Variant = l[int(f["vez"]) % l.size()]
	return [e2] if e2 is CowEntidade and (e2 as CowEntidade).viva else []


## Quantas vezes há numa rodada (participantes, grupos ou 1).
static func vezes_na_rodada(sim: CowSim, f: Dictionary) -> int:
	match str(f.get("modo", "um por vez")):
		"todos":
			return 1
		"grupos":
			return maxi(grupos(sim, f).size(), 1)
	return maxi((f["participantes"] as Array).size(), 1)
