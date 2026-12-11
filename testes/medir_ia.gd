extends SceneTree
## Mede quanto as mentes custam por quadro com muitas entidades (veja docs/PLANO.md, IA 0.16.0).
## godot --headless --path . -s testes/medir_ia.gd   (PAREDES=0 desliga "paredes tapam"; SEMDIST=1 tira a distância)

func _init() -> void:
	var p := CowProjeto.new()
	var m := CowMente.nova("a", "A")
	m["necessidades"] = [CowMente.necessidade("fome"), CowMente.necessidade("sono")]
	m["emocoes"] = [CowMente.emocao("medo")]
	var bs: Array = []
	for nome in ["comer", "dormir", "fugir", "conversar"]:
		var b := CowMente.comportamento(nome)
		var c := CowMente.consideracao("propriedade")
		c["prop"] = "fome"
		var c2 := CowMente.consideracao("distancia")
		c2["modelo"] = "a"
		b["consideracoes"] = [c, c2]
		bs.append(b)
	m["comportamentos"] = bs
	m["percepcao"]["paredes"] = OS.get_environment("PAREDES") != "0"
	if OS.get_environment("SEMDIST") == "1":
		for b in bs: b["consideracoes"] = [b["consideracoes"][0]]
	p.mentes["a"] = m
	p.modelos["a"] = CowProjeto.novo_modelo_vazio("a", "A")
	p.modelos["a"]["mente"] = "a"
	for n in [200, 1000, 3000]:
		var s := CowSim.new(p, 1)
		var lado := sqrt(n) * 4.0
		for i in n:
			s.criar("a", {"posicao": Vector3(randf() * lado, 0, randf() * lado), "giro": randf() * 360.0})
		s.avancar(0.0)
		for i in 30:
			s.avancar(1.0 / 60.0)
		var t0 := Time.get_ticks_usec()
		var q := 300
		for i in q:
			s.avancar(1.0 / 60.0)
		var us := float(Time.get_ticks_usec() - t0) / q
		print("MEDIDA %d mentes (pensam a cada 0,5 s, 4 comportamentos, percepção 12 m): %.2f ms por quadro" % [n, us / 1000.0])
	quit()
