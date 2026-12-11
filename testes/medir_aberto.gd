extends SceneTree
## Mede o mundo aberto: o herói anda muitas regiões para um lado e volta, num mundo com o gerador de
## exemplo (morros, lagos, pedras e árvores a 2%). Mostra o tempo de cada troca de janela, quantas
## entidades ficam na memória e quanto a memória cresce. Nada é salvo no projeto.
## Rodar: godot --headless --path . -s testes/medir_aberto.gd


func _init() -> void:
	var p := CowProjeto.abrir(ProjectSettings.globalize_path("res://projetos/exemplo"))
	var mid := p.mundo_inicial
	var arvore := ""
	for k: String in p.modelos:
		if k != CowProjeto.MUNDO and str(p.modelos[k].get("nome", "")).to_lower().begins_with("árvore"):
			arvore = k
	_gerador(p, arvore)
	var args := OS.get_cmdline_user_args()
	var tam := int(args[0]) if args.size() > 0 else 64
	var r := int(args[1]) if args.size() > 1 else 2
	var vel := float(args[2]) if args.size() > 2 else 16.0
	var regioes := int(args[3]) if args.size() > 3 else 6
	_medir(p, mid, tam, r, vel, regioes)
	quit()


## O herói anda "regioes" regiões para o leste a "vel" m/s e volta; cada passo de 0,25 s espera 0,25 s de
## verdade (como um jogo rodando), para as linhas terem tempo de gerar.
func _medir(p: CowProjeto, mid: String, tam: int, r: int, vel: float, regioes: int) -> void:
	CowMundoAberto.ligar(p, mid, tam, r)
	p.mundos[mid]["aberto"]["semente"] = 7
	p.mundos[mid]["guardadas"] = {}
	var mem0 := OS.get_static_memory_usage() / 1048576.0
	var t0 := Time.get_ticks_msec()
	var s := CowSim.new(p, 1)
	s.iniciar(mid)
	var ms_inicio := Time.get_ticks_msec() - t0
	var heroi := s.criar("heroi" if p.modelos.has("heroi") else p.modelos.keys()[1], {"posicao": Vector3.ZERO}, "Medidor")
	s.camera["seguir"] = heroi
	var trocas: Array = []
	var esperas: Array = []
	var ents_max := 0
	var mem_max := OS.get_static_memory_usage() / 1048576.0
	var x := 0.0
	var passos := int(regioes * tam / (vel * 0.25))
	for ida in [1.0, -1.0]:
		for i in passos:
			x += vel * 0.25 * ida
			heroi.props["posicao"] = Vector3(x, 0, 0)
			var c0 := s.aberto.centro
			var q0 := Time.get_ticks_usec()
			s.avancar(0.25)
			var gasto := (Time.get_ticks_usec() - q0) / 1000.0
			if s.aberto.centro != c0:
				trocas.append(s.aberto.ms_troca)
				esperas.append(s.aberto.ms_esperando)
				print("MEDIDA     troca %.0f ms: dormir %.0f, chão %.0f, carregar %.0f (esperando %.0f)" % [s.aberto.ms_troca, s.aberto.partes_troca[0], s.aberto.partes_troca[1], s.aberto.partes_troca[2], s.aberto.ms_esperando])
			ents_max = maxi(ents_max, s.entidades.size())
			mem_max = maxf(mem_max, OS.get_static_memory_usage() / 1048576.0)
			OS.delay_msec(maxi(250 - int(gasto), 0))
	var soma := 0.0
	var pior := 0.0
	var esp := 0.0
	for i in trocas.size():
		soma += float(trocas[i])
		pior = maxf(pior, float(trocas[i]))
		esp += float(esperas[i])
	var arqs := DirAccess.get_files_at(s.aberto.pasta_viva).size()
	print("MEDIDA região %d m, raio %d (%d × %d), %d linhas gerando, andando a %.0f m/s %d regiões e voltando" % [tam, r, 2 * r + 1, 2 * r + 1, s.aberto._linhas.size(), vel, regioes])
	print("MEDIDA   começo: %d ms (%d entidades)" % [ms_inicio, s.entidades.size()])
	print("MEDIDA   %d trocas de janela: média %.0f ms, pior %.0f ms (esperando regiões geradas: %.0f ms no total)" % [trocas.size(), soma / maxf(trocas.size(), 1), pior, esp])
	print("MEDIDA   entidades na memória: no máximo %d; memória %.0f MB -> no máximo %.0f MB; regiões no disco: %d; geradas: %d" % [ents_max, mem0, mem_max, arqs, s.aberto.n_geradas])


static func _gerador(p: CowProjeto, modelo: String) -> void:
	var g := CowGrafo.new()
	g.id = "medir_gerar"
	g.nome = "Gerar (medida)"
	var ev := g.novo_no("ev.gerar")
	var cada := g.novo_no("ter.cada_casa", {"passo": 1.0})
	var ru := g.novo_no("ter.ruido", {"escala": 18.0})
	var al := g.novo_no("mat.formula", {"fórmula": "a * 8 - 2.5"})
	var mu := g.novo_no("ter.mudar_altura", {"raio": 0.8})
	var se1 := g.novo_no("ctl.se")
	var c1 := g.novo_no("log.comparar", {"comparação": "<", "b": 0.0})
	var agua := g.novo_no("ter.pintar", {"chão": "Água"})
	var se2 := g.novo_no("ctl.se")
	var c2 := g.novo_no("log.comparar", {"comparação": ">", "b": 3.5})
	var pedra := g.novo_no("ter.pintar", {"chão": "Pedra"})
	var sorte := g.novo_no("ctl.chance", {"porcento": 2.0})
	var cria := g.novo_no("ent.criar", {"modelo": modelo})
	g.ligar(ev, "então", cada, ">")
	g.ligar(ev, "semente", ru, "semente")
	g.ligar(cada, "ponto", ru, "ponto")
	g.ligar(ru, "valor", al, "a")
	g.ligar(cada, "cada casa", mu, ">")
	g.ligar(cada, "ponto", mu, "ponto")
	g.ligar(al, "resultado", mu, "altura")
	g.ligar(mu, "então", se1, ">")
	g.ligar(al, "resultado", c1, "a")
	g.ligar(c1, "sim", se1, "condição")
	g.ligar(se1, "sim", agua, ">")
	g.ligar(cada, "ponto", agua, "ponto")
	g.ligar(se1, "não", se2, ">")
	g.ligar(al, "resultado", c2, "a")
	g.ligar(c2, "sim", se2, "condição")
	g.ligar(se2, "sim", pedra, ">")
	g.ligar(cada, "ponto", pedra, "ponto")
	g.ligar(se2, "não", sorte, ">")
	g.ligar(sorte, "sim", cria, ">")
	g.ligar(cada, "ponto", cria, "posição")
	p.regras[g.id] = g
	p.modelos[CowProjeto.MUNDO]["regras"].append(g.id)
