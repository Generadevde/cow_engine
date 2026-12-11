extends SceneTree
## Mede o custo de pôr muitas coisas no mundo (processador). Rode com tela (xvfb):
##   godot --path . -s testes/medir_vista.gd

var _v: CowVistaMundo
var _feito := false


func _init() -> void:
	_v = CowVistaMundo.new()
	_v.size = Vector2(1280, 720)
	root.add_child(_v)


func _process(_d: float) -> bool:
	if _feito:
		return true
	_feito = true
	var p := CowProjeto.abrir(ProjectSettings.globalize_path("res://projetos/exemplo"))
	_v.projeto = p
	_v.config = p.letras
	var t0 := Time.get_ticks_usec()
	var ter := CowTerreno.novo(256, 1.0)
	_v.usar_terreno(ter)
	print("MEDIDA: chão 256x256, inteiro: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	ter.alturas[100 * 257 + 100] = 3.0
	t0 = Time.get_ticks_usec()
	_v.usar_terreno(ter)
	print("MEDIDA: chão 256x256, mudou uma casa: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for n in [500, 3000]:
		var lista := []
		var rng := RandomNumberGenerator.new()
		for i in n:
			lista.append({"chave": i, "modelo": "arvore", "props": {"posicao": Vector3(rng.randf_range(-120, 120), 0, rng.randf_range(-120, 120)), "giro": rng.randf() * 360.0}})
		t0 = Time.get_ticks_usec()
		_v.sincronizar(lista)
		var primeira := (Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		_v.sincronizar(lista)
		print("MEDIDA: %d árvores: primeira vez %.1f ms, depois %.1f ms (lotes: %d)" % [n, primeira, (Time.get_ticks_usec() - t0) / 1000.0, _v._lotes.size()])
	# no jogo: só o que mudou
	p.mundos["inicio"]["entidades"] = [{"modelo": "arvore", "quantidade": 3000, "props": {}}]
	var s := CowSim.new(p)
	s.iniciar("inicio")
	var rng2 := RandomNumberGenerator.new()
	for e: CowEntidade in s.entidades.values():
		s.mudar(e, "posicao", Vector3(rng2.randf_range(-120, 120), 0, rng2.randf_range(-120, 120)))
	_v.sincronizar_sim(s)
	t0 = Time.get_ticks_usec()
	_v.sincronizar_sim(s)
	print("MEDIDA: jogo com 3000 coisas paradas: %.2f ms por quadro" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var algumas: Array = s.entidades.values().slice(0, 50)
	for e: CowEntidade in algumas:
		s.mudar(e, "posicao", (e.props["posicao"] as Vector3) + Vector3(0.1, 0, 0))
	t0 = Time.get_ticks_usec()
	_v.sincronizar_sim(s)
	print("MEDIDA: jogo com 3000 coisas, 50 andando: %.2f ms por quadro" % ((Time.get_ticks_usec() - t0) / 1000.0))
	return true
