class_name CowSalvar
extends RefCounted
## Salvar e carregar o jogo em espaços (1, 2, "automático"...), e as configurações que valem para
## todos os saves (volume, dificuldade...). Ficam na pasta de dados do jogo: saves/<projeto>/.
##
## Um save guarda o jogo inteiro: o tempo, a sorte (o mesmo sorteio continua igual), todas as
## entidades (modelo, nome, propriedades, marcas de "só uma vez", memórias, relações, o que aprenderam,
## grupos), o Mundo, o chão se mudou, as telas abertas, a câmera, a música, os eventos com atraso, o
## histórico, as contagens e as missões. Não guarda: uma regra que estava parada num "Esperar" (ela não continua
## depois de carregar) e animações no meio (as que tocam sozinhas voltam sozinhas).
##
## Versões: o save diz o formato; um modelo que não existe mais no projeto é pulado (com aviso), uma
## propriedade nova do modelo começa com o valor inicial dela.

const FORMATO := 1
const SEMPRE := -1.0  ## no arquivo, uma lembrança "para sempre" (o JSON não guarda infinito)


static func pasta(projeto: CowProjeto) -> String:
	return "user://saves".path_join(CowProjeto.id_de(projeto.nome if projeto.nome != "" else "jogo", {}))


static func _arquivo(projeto: CowProjeto, espaco: String) -> String:
	return pasta(projeto).path_join(CowProjeto.id_de(espaco if espaco.strip_edges() != "" else "1", {}) + ".cowsave.json")


# --- a foto do jogo ------------------------------------------------------------------------------

static func foto(sim: CowSim, descricao := "") -> Dictionary:
	if sim.aberto != null:
		sim.aberto.terminar_pendentes()  # o que ainda estava entrando entra agora, para ir junto
	var ents: Array = []
	for e: CowEntidade in sim.entidades.values():
		ents.append(_ent_json(e))
	var agenda: Array = []
	for balde: Array in sim._baldes.values():
		for a: Array in balde:
			if int(a[1]) == 2:  # evento com atraso
				agenda.append({"t": a[0], "chave": a[2], "saidas": CowTipos.para_json(a[3]), "para": CowTipos.para_json(a[4])})
	var seg: Variant = sim.camera.get("seguir")
	return {
		"formato": FORMATO, "projeto": sim.projeto.nome, "descricao": descricao,
		"quando": Time.get_datetime_string_from_system(false, true), "quando_unix": Time.get_unix_time_from_system(),
		"tempo": sim.tempo, "relogio": sim.relogio, "rocha": CowRocha.jogo_para_save(), "dia": sim.dia(), "hora": sim.hora(), "mundo_id": sim.mundo_id,
		"proximo_id": sim._proximo_id, "sorte": str(sim.rng.state),
		"mundo": {"props": _props_json(sim.mundo.props), "feitos": sim.mundo.feitos.duplicate()},
		"entidades": ents,
		"terreno": sim.terreno.para_json() if sim.terreno and sim.terreno_versao > 0 else null,
		"telas": sim.telas_abertas.keys(),
		"ui_valores": sim.ui_valores.duplicate(true),
		"ui_desloc": sim.ui_desloc.duplicate(true),
		"camadas_ui": sim.camadas_ui.duplicate(true),
		"ar_regra": sim.ar_regra.duplicate(true),
		"clima": [sim.clima, sim.clima_ate, sim.clima_regra],
		"aberto": sim.aberto.para_save() if sim.aberto != null else null,
		"mundos_guardados": sim.mundos_guardados.duplicate(true),
		"camera": {"seguir": seg.id if seg is CowEntidade else -1, "zoom": sim.camera.get("zoom", 14.0), "giro": sim.camera.get("giro", 45.0)},
		"musica": CowTipos.para_json(sim.musica),
		"agenda": agenda,
		"historico": CowTipos.para_json(sim.historico),
		"contagens": sim.contagens.duplicate(),
		"missoes": sim.missoes.duplicate(true), "ordem_missao": sim._ordem_missao, "conversas_feitas": sim.conversas_feitas.duplicate(true),
		"ordens": CowTipos.para_json(sim.ordens), "lideres": sim.lideres.duplicate(),
	}


static func _props_json(props: Dictionary) -> Dictionary:
	var r := {}
	for k: String in props:
		if k.begins_with("_"):  # coisas passageiras da física e dos projéteis
			continue
		r[k] = CowTipos.para_json(props[k])
	return r


static func _plano_json(gp: Dictionary) -> Dictionary:
	if gp.is_empty():
		return {}
	return {"objetivo": str(gp.get("objetivo", "")), "passos": (gp.get("passos", []) as Array).duplicate(), "i": int(gp.get("i", 0)), "custo": float(gp.get("custo", 0.0)), "vezes": int(gp.get("vezes", 0))}


static func _ent_json(e: CowEntidade) -> Dictionary:
	var d := {"id": e.id, "modelo": e.modelo, "nome": e.nome, "props": _props_json(e.props), "feitos": e.feitos.duplicate()}
	if not e.ia.is_empty():
		var mem := {}
		for k: String in e.ia["mem"]:
			var l: Dictionary = e.ia["mem"][k]
			mem[k] = {"valor": CowTipos.para_json(l["valor"]), "quando": l["quando"], "ate": SEMPRE if is_inf(float(l["ate"])) else l["ate"],
				"imp": float(l.get("imp", 1.0)), "cert": float(l.get("cert", 1.0)), "fonte": int(l.get("fonte", -1))}
		var rel := {}
		for id: int in e.ia["rel"]:
			rel[str(id)] = (e.ia["rel"][id] as Dictionary).duplicate()
		d["ia"] = {"mem": mem, "rel": rel, "apr": (e.ia["apr"] as Dictionary).duplicate(), "grupos": (e.ia["grupos"] as Dictionary).keys(),
			"ligada": e.ia.get("ligada", true), "desde": e.ia.get("desde", 0.0),
			# a máquina de estados, o plano e os sinais continuam de onde estavam (a árvore recomeça da raiz)
			"fsm": (e.ia.get("fsm", {}) as Dictionary).duplicate(), "sinais": (e.ia.get("sinais", {}) as Dictionary).duplicate(),
			"gp": _plano_json(e.ia.get("gp", {})), "hist": (e.ia.get("hist", []) as Array).duplicate(true)}
	return d


# --- arquivos ------------------------------------------------------------------------------------

static func salvar(sim: CowSim, espaco: String, descricao := "") -> bool:
	DirAccess.make_dir_recursive_absolute(pasta(sim.projeto))
	var d := foto(sim, descricao)
	d["espaco"] = espaco
	if not CowArquivo.gravar(_arquivo(sim.projeto, espaco), JSON.stringify(d)):
		sim.avisar("Não consegui salvar o jogo no espaço \"%s\" (a pasta de dados não aceitou gravar)." % espaco)
		return false
	# mundo aberto: as regiões que estão dormindo vão junto, numa pasta ao lado do save (uma por mundo)
	var pr := _pasta_regioes(sim.projeto, espaco)
	for mid: String in sim.projeto.mundos:
		var viva := CowMundoAberto.pasta_viva_de(sim.projeto, mid)
		var vai := (sim.aberto != null and sim.aberto.mundo_id == mid) or (sim.mundos_guardados.get(mid, {}).get("aberto") is Dictionary)
		if vai and DirAccess.dir_exists_absolute(viva):
			CowMundoAberto.copiar_pasta(viva, pr.path_join(mid))
	return true


static func _pasta_regioes(projeto: CowProjeto, espaco: String) -> String:
	return _arquivo(projeto, espaco).trim_suffix(".cowsave.json") + ".regioes"


static func ler(projeto: CowProjeto, espaco: String) -> Dictionary:
	var caminho := _arquivo(projeto, espaco)
	if not FileAccess.file_exists(caminho):
		return {}
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}


static func existe(projeto: CowProjeto, espaco: String) -> bool:
	return FileAccess.file_exists(_arquivo(projeto, espaco))


static func apagar(projeto: CowProjeto, espaco: String) -> void:
	var c := _arquivo(projeto, espaco)
	if FileAccess.file_exists(c):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	var pr := _pasta_regioes(projeto, espaco)
	if DirAccess.dir_exists_absolute(pr):
		for sub in DirAccess.get_directories_at(pr):
			CowMundoAberto.limpar_pasta(pr.path_join(sub))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(pr.path_join(sub)))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pr))


## Os espaços que têm save, o mais novo primeiro: [{"espaco", "descricao", "quando", "dia", "hora"}].
static func lista(projeto: CowProjeto) -> Array:
	var r: Array = []
	var dir := DirAccess.open(pasta(projeto))
	if dir == null:
		return r
	for arq in dir.get_files():
		if not arq.ends_with(".cowsave.json"):
			continue
		var f := FileAccess.open(pasta(projeto).path_join(arq), FileAccess.READ)
		if f == null:
			continue
		var d: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if d is Dictionary:
			r.append({"espaco": str(d.get("espaco", arq.trim_suffix(".cowsave.json"))), "descricao": str(d.get("descricao", "")),
				"quando": str(d.get("quando", "")), "unix": float(d.get("quando_unix", 0.0)), "dia": float(d.get("dia", 1)), "hora": float(d.get("hora", 0))})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["unix"]) > float(b["unix"]))
	return r


# --- carregar ------------------------------------------------------------------------------------

## Troca o jogo que está rodando pelo do save. Devolve falso se não existe ou não deu para ler.
static func carregar(sim: CowSim, espaco: String) -> bool:
	var d := ler(sim.projeto, espaco)
	if d.is_empty():
		return false
	var pr := _pasta_regioes(sim.projeto, espaco)
	for mid: String in sim.projeto.mundos:
		if DirAccess.dir_exists_absolute(pr.path_join(mid)):
			CowMundoAberto.copiar_pasta(pr.path_join(mid), CowMundoAberto.pasta_viva_de(sim.projeto, mid))
	aplicar(sim, d)
	sim._fila.append(["_carregou", {"espaço": espaco}, null, 0])
	sim._despachar()
	return true


## Volta entidades guardadas (com os números delas): primeiro todas existem, depois as propriedades (que
## apontam umas para as outras). Quem aponta para uma que não está carregada (num mundo ou região que
## dorme) fica com um objeto vazio no lugar, que vira ela quando ela voltar. Devolve as que voltaram.
static func restaurar(sim: CowSim, lista: Array, avisar_falta := false) -> Array:
	var feitas: Array = []
	for ed: Dictionary in lista:
		var mid := sim.projeto.resolver_modelo(str(ed.get("modelo", "")))
		if mid == "" or mid == CowProjeto.MUNDO:
			if avisar_falta:
				sim.avisar("O save tinha uma entidade do modelo \"%s\", que não existe mais no projeto: ficou de fora." % ed.get("modelo", ""))
			continue
		if sim.entidades.has(int(ed["id"])):
			continue  # já está aqui
		feitas.append([sim._nova_entidade(mid, {}, str(ed.get("nome", "")), int(ed["id"])), ed])
	var achar := func(id: int) -> CowEntidade: return sim.achar_ou_dormindo(id)
	var r: Array = []
	for par: Array in feitas:
		var e: CowEntidade = par[0]
		var ed: Dictionary = par[1]
		var props: Dictionary = CowTipos.de_json(ed.get("props", {}), achar)
		for k: String in props:
			e.props[k] = props[k]
		e.feitos = (ed.get("feitos", {}) as Dictionary).duplicate()
		sim._depois_de_carregar(e)
		var ia: Variant = ed.get("ia")
		if ia is Dictionary:
			var di := CowIA.dados(e)
			for k: String in ia.get("mem", {}):
				var l: Dictionary = ia["mem"][k]
				di["mem"][k] = {"valor": CowTipos.de_json(l["valor"], achar), "quando": float(l["quando"]), "ate": INF if float(l["ate"]) == SEMPRE else float(l["ate"]),
					"imp": float(l.get("imp", 1.0)), "cert": float(l.get("cert", 1.0)), "fonte": int(l.get("fonte", -1))}
			for k: String in ia.get("rel", {}):
				di["rel"][int(k)] = (ia["rel"][k] as Dictionary).duplicate()
			di["apr"] = (ia.get("apr", {}) as Dictionary).duplicate()
			di["ligada"] = bool(ia.get("ligada", true))
			di["desde"] = float(ia.get("desde", sim.tempo))
			di["fsm"] = (ia.get("fsm", {}) as Dictionary).duplicate()
			di["sinais"] = (ia.get("sinais", {}) as Dictionary).duplicate()
			di["hist"] = (ia.get("hist", []) as Array).duplicate(true)
			var gp: Dictionary = ia.get("gp", {})
			if not gp.is_empty():
				di["gp"] = {"objetivo": str(gp.get("objetivo", "")), "passos": (gp.get("passos", []) as Array).map(func(x: Variant) -> int: return int(x)), "i": int(gp.get("i", 0)), "custo": float(gp.get("custo", 0.0)), "vezes": int(gp.get("vezes", 0))}
			for g: Variant in ia.get("grupos", []):
				CowIA.entrar_grupo(sim, e, str(g))
		r.append(e)
	return r


static func aplicar(sim: CowSim, d: Dictionary) -> void:
	if int(d.get("formato", 0)) > FORMATO:
		sim.avisar("Este save foi feito por uma versão mais nova do Cow Studio; pode faltar alguma coisa.")
	sim.limpar_para_carregar()
	sim.tempo = float(d.get("tempo", 0.0))
	sim.relogio = float(d.get("relogio", 0.0))
	CowRocha.jogo_do_save(d.get("rocha"))
	sim._dia_visto = sim.dia()  # o calendário não acha que virou o dia só porque o tempo pulou
	sim._hora_vista = int((sim.tempo + sim.relogio) / float(sim.projeto.calendario["segundos_por_hora"]))  # horas desde o começo, como no calendário
	sim._estacao_vista = sim.estacao()
	sim.mundo_id = str(d.get("mundo_id", sim.projeto.mundo_inicial))
	var w: Dictionary = sim.projeto.mundos.get(sim.mundo_id, {})
	var ter: Variant = d.get("terreno")
	sim.terreno = CowTerreno.de_json(ter) if ter is Dictionary else (CowTerreno.de_json(w["terreno"]) if w.has("terreno") else null)
	sim.terreno_versao += 1
	sim.regioes = w.get("regioes", [])
	if d.get("aberto") is Dictionary and CowMundoAberto.ligado(w):
		if sim.aberto == null or sim.aberto.mundo_id != sim.mundo_id:
			sim.aberto = CowMundoAberto.new(sim, sim.mundo_id)
		sim.aberto.continuar(d["aberto"])
	else:
		sim.aberto = null
	restaurar(sim, d.get("entidades", []), true)
	var achar := func(id: int) -> CowEntidade: return sim.achar_ou_dormindo(id)
	var md: Dictionary = d.get("mundo", {})
	var mp: Dictionary = CowTipos.de_json(md.get("props", {}), achar)
	for k: String in mp:
		sim.mundo.props[k] = mp[k]
	sim.mundo.feitos = (md.get("feitos", {}) as Dictionary).duplicate()
	sim._proximo_id = maxi(int(d.get("proximo_id", 1)), sim._proximo_id)
	if str(d.get("sorte", "")) != "":
		sim.rng.state = int(str(d["sorte"]))
	sim.telas_abertas.clear()
	for t: Variant in d.get("telas", []):
		sim.telas_abertas[str(t)] = true
	sim.ui_valores = (d.get("ui_valores", {}) as Dictionary).duplicate(true)
	sim.ui_desloc = (d.get("ui_desloc", {}) as Dictionary).duplicate(true)
	sim.camadas_ui = (d.get("camadas_ui", {}) as Dictionary).duplicate(true)
	sim.ar_regra = (d.get("ar_regra", {}) as Dictionary).duplicate(true)
	var cl: Array = d.get("clima", ["", 0.0, false])
	sim.clima = str(cl[0])
	sim.clima_ate = float(cl[1])
	sim.clima_regra = bool(cl[2])
	sim._clima_visto = sim.clima
	sim.ar = {}
	sim.mundos_guardados = (d.get("mundos_guardados", {}) as Dictionary).duplicate(true)
	var cam: Dictionary = d.get("camera", {})
	sim.camera["seguir"] = achar.call(int(cam.get("seguir", -1))) if int(cam.get("seguir", -1)) >= 0 else null
	sim.camera["zoom"] = float(cam.get("zoom", 14.0))
	sim.camera["giro"] = float(cam.get("giro", 45.0))
	var mu: Variant = d.get("musica")
	sim.musica = CowTipos.de_json(mu) if mu is Dictionary else {}
	for a: Dictionary in d.get("agenda", []):
		var para: Variant = CowTipos.de_json(a.get("para"), achar)
		sim._agendar(float(a["t"]), 2, str(a["chave"]), CowTipos.de_json(a.get("saidas", {}), achar), para, null)
	sim.historico = CowTipos.de_json(d.get("historico", []), achar)
	sim.contagens = (d.get("contagens", {}) as Dictionary).duplicate()
	sim.missoes = (d.get("missoes", {}) as Dictionary).duplicate(true)
	sim._ordem_missao = int(d.get("ordem_missao", 0))
	sim.conversas_feitas = (d.get("conversas_feitas", []) as Array).duplicate(true)
	var ords: Variant = CowTipos.de_json(d.get("ordens", {}), achar)
	sim.ordens = ords if ords is Dictionary else {}
	sim.lideres = (d.get("lideres", {}) as Dictionary).duplicate()


# --- configurações (valem para todos os saves) -------------------------------------------------

static func _arquivo_config(projeto: CowProjeto) -> String:
	return pasta(projeto).path_join("configuracoes.json")


static func configuracoes(projeto: CowProjeto) -> Dictionary:
	var c := _arquivo_config(projeto)
	if not FileAccess.file_exists(c):
		return {}
	var f := FileAccess.open(c, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}


static func gravar_configuracao(projeto: CowProjeto, nome: String, valor: Variant) -> void:
	var d := configuracoes(projeto)
	d[nome] = CowTipos.para_json(valor)
	DirAccess.make_dir_recursive_absolute(pasta(projeto))
	var f := FileAccess.open(_arquivo_config(projeto), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "\t"))
		f.close()
