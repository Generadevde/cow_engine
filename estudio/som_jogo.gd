class_name CowSomJogo
extends Node2D
## Toca os sons do jogo: os pedidos das regras ("Tocar som", marcas das animações, botões), os sons
## presos nas entidades (propriedade "som", repetindo) e a música (as pistas ligadas a propriedades
## sobem e descem sozinhas). Um som com lugar toca onde a coisa aparece na tela: mais alto perto do
## meio e do lado certo (o som espacial do Godot em 2D, que combina com a câmera isométrica).
## Com uma parede (ou outra coisa sólida) entre quem ouve e o som, ele sai abafado e mais baixo.
## A altura conta: um som bem mais alto ou mais baixo que quem ouve sai mais baixo (o pássaro lá em cima,
## o monstro no fundo da caverna), e cada piso (andar, ponte, teto de caverna) entre os dois abafa mais.

const VOZES := 24

var sim: CowSim
var vista: CowVistaMundo
var _vozes: Array[AudioStreamPlayer2D] = []
var _seguir := {}  ## voz -> entidade que ela acompanha
var _presos := {}  ## id da entidade -> [voz, nome do som]
var _musica_id := ""
var _pistas: Array = []  ## [[AudioStreamPlayer, pista]]
var _saindo: Array = []  ## [AudioStreamPlayer, volume de onde sai, começo, duração]
var _entra := 0.0  ## quando a música atual começou a entrar
var _entra_dur := 1.0
var _rng := RandomNumberGenerator.new()
var _t_abafar := 0.0
## Som de fundo do bioma de quem a câmera segue: [tocador, nome do som]; o que sai some aos poucos.
var _ambiente: Array = []
var _ambiente_saindo: Array = []
var _ambiente_clima: Array = []  ## o som do clima (chuva), por cima do som do bioma
const BUS_ABAFADO := "Cow abafado"
## A quantos metros de altura de diferença o som cai pela metade.
const METADE_ALTURA := 12.0
## Quanto sobra do som a cada piso no meio do caminho.
const POR_PISO := 0.45


func _ready() -> void:
	for i in VOZES:
		var v := AudioStreamPlayer2D.new()
		v.max_polyphony = 1
		add_child(v)
		_vozes.append(v)
	_rng.randomize()
	if AudioServer.get_bus_index(BUS_ABAFADO) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS_ABAFADO)
		AudioServer.set_bus_send(i, "Master")
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 700.0
		AudioServer.add_bus_effect(i, f)


func parar_tudo() -> void:
	for v in _vozes:
		v.stop()
	_seguir.clear()
	_presos.clear()
	for p: Array in _pistas:
		(p[0] as AudioStreamPlayer).queue_free()
	_pistas.clear()
	for s: Array in _saindo:
		(s[0] as AudioStreamPlayer).queue_free()
	_saindo.clear()
	_musica_id = ""
	if not _ambiente.is_empty():
		(_ambiente[0] as AudioStreamPlayer).queue_free()
	_ambiente = []
	if not _ambiente_clima.is_empty():
		(_ambiente_clima[0] as AudioStreamPlayer).queue_free()
	_ambiente_clima = []
	for pl: AudioStreamPlayer in _ambiente_saindo:
		pl.queue_free()
	_ambiente_saindo.clear()


func _process(_delta: float) -> void:
	if sim == null or vista == null:
		return
	var alcance := maxf(vista.size.length() * 0.75, 400.0)
	for r: Dictionary in sim.sons:
		if r.has("parar"):
			_parar(r)
		else:
			_tocar(r, alcance)
	sim.sons.clear()
	# quem acompanha uma entidade anda junto com ela
	for v: AudioStreamPlayer2D in _seguir.keys():
		var e: CowEntidade = _seguir[v]
		if not v.playing or not e.viva:
			_seguir.erase(v)
			continue
		v.position = _na_tela(e.props.get("posicao", Vector3.ZERO))
	_sons_presos(alcance)
	_musica()
	_t_abafar -= _delta
	if _t_abafar <= 0.0:
		_t_abafar = 0.15
		_abafar()
	_som_do_bioma(_delta)


## O som de fundo do bioma onde quem a câmera segue está (vento, grilos, ondas), trocando devagar.
func _som_do_bioma(dt: float) -> void:
	var quer := ""
	var s: Variant = sim.camera.get("seguir")
	if sim.terreno and s is CowEntidade and (s as CowEntidade).viva and s.props.get("posicao") is Vector3:
		var b := sim.terreno.bioma_em(s.props["posicao"].x, s.props["posicao"].z)
		quer = str(sim.projeto.biomas.get(b, {}).get("som", ""))
	_ambiente = _canal_ambiente(_ambiente, quer, dt)
	_ambiente_clima = _canal_ambiente(_ambiente_clima, str(sim.projeto.climas.get(sim.clima, {}).get("som", "")), dt)
	for i in range(_ambiente_saindo.size() - 1, -1, -1):
		var pl3: AudioStreamPlayer = _ambiente_saindo[i]
		pl3.volume_db -= dt * 30.0
		if pl3.volume_db < -59.0:
			pl3.queue_free()
			_ambiente_saindo.remove_at(i)


## Um som de fundo que toca repetindo e troca devagar ([tocador, nome] ou []).
func _canal_ambiente(canal: Array, quer: String, dt: float) -> Array:
	var atual := str(canal[1]) if not canal.is_empty() else ""
	if quer != atual:
		if not canal.is_empty():
			_ambiente_saindo.append(canal[0])
		canal = []
		var som := CowSom.achar(sim.projeto.sons, quer)
		if not som.is_empty():
			var cop: Dictionary = som.duplicate()
			cop["repetir"] = true
			var pl := AudioStreamPlayer.new()
			pl.stream = CowSom.stream(cop)
			pl.volume_db = -60.0
			add_child(pl)
			pl.play()
			canal = [pl, quer]
	if not canal.is_empty():
		var pl2: AudioStreamPlayer = canal[0]
		pl2.volume_db = move_toward(pl2.volume_db, linear_to_db(0.45), dt * 30.0)
	return canal


## O que tem parede no meio soa abafado (filtro que corta o agudo) e mais baixo.
## O que a altura faz com um som: {"fator": quanto sobra (0..1), "pisos": quantos pisos no meio, "lado":
## "cima", "baixo" ou ""}. ouvinte e onde são "posicao" (a altura é acima do chão do terreno).
static func pela_altura(s: CowSim, ouvinte: Vector3, onde: Vector3) -> Dictionary:
	var ca := s.terreno.altura_em(ouvinte.x, ouvinte.z) if s.terreno else 0.0
	var cb := s.terreno.altura_em(onde.x, onde.z) if s.terreno else 0.0
	var ha := ca + ouvinte.y + 1.2  # o ouvido
	var hb := cb + onde.y + 0.5
	var dy := hb - ha
	var fator := 1.0 / (1.0 + pow(absf(dy) / METADE_ALTURA, 2.0))
	var lo := minf(ha, hb)
	var hi := maxf(ha, hb)
	var pisos := 0
	if absf(dy) > 1.0:
		for pt: Vector3 in [ouvinte, onde]:
			var n := 0
			for f: PackedFloat32Array in s.faixas_em(pt.x, pt.z):
				for j in range(0, f.size(), 2):
					if f[j] > lo - 0.05 and f[j + 1] < hi + 0.05 and f[j + 1] > lo and f[j] < hi:
						n += 1
			pisos = maxi(pisos, n)
	fator *= pow(POR_PISO, pisos)
	return {"fator": fator, "pisos": pisos, "lado": ("cima" if dy > 0.0 else "baixo") if absf(dy) > 1.5 else ""}


func _abafar() -> void:
	var ligado := bool(sim.projeto.som_opcoes.get("abafar", true))
	var altura := bool(sim.projeto.som_opcoes.get("altura", true))
	var s: Variant = sim.camera.get("seguir")
	var ouvinte: Variant = s.props.get("posicao") if (s is CowEntidade and s.viva) else null
	for v: AudioStreamPlayer2D in _vozes:
		if not v.playing:
			continue
		var onde: Variant = v.get_meta("onde", null)
		if _seguir.has(v):
			onde = (_seguir[v] as CowEntidade).props.get("posicao")
		var tapado := false
		var fator := 1.0
		if ligado and ouvinte is Vector3 and onde is Vector3 and (ouvinte as Vector3).distance_to(onde) < 60.0:
			var quem: Variant = _seguir.get(v)
			tapado = not CowIA.linha_livre(sim, s, quem if quem is CowEntidade else null, ouvinte, onde)
		if tapado:
			fator = 0.5
		if altura and ouvinte is Vector3 and onde is Vector3:
			var a := pela_altura(sim, ouvinte, onde)
			fator *= float(a["fator"])
			if int(a["pisos"]) > 0:
				tapado = true
		var bus := BUS_ABAFADO if tapado else "Master"
		if v.bus != bus:
			v.bus = bus
		var alvo := linear_to_db(maxf(float(v.get_meta("vol", 1.0)) * fator, 0.0001))
		if absf(v.volume_db - alvo) > 0.2:
			v.volume_db = move_toward(v.volume_db, alvo, 6.0)


func _na_tela(p: Vector3) -> Vector2:
	var y := vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
	return vista.posicao_na_tela(Vector3(p.x, y + p.y + 1.0, p.z))


## Uma voz livre (ou a mais antiga, se todas estão ocupadas).
func _voz() -> AudioStreamPlayer2D:
	var livre: AudioStreamPlayer2D = null
	var mais_tempo := -1.0
	for v in _vozes:
		if _presos.values().any(func(x: Array) -> bool: return x[0] == v):
			continue
		if not v.playing:
			return v
		if v.get_playback_position() > mais_tempo:
			mais_tempo = v.get_playback_position()
			livre = v
	return livre


func _tocar(r: Dictionary, alcance: float) -> void:
	var som := CowSom.achar(sim.projeto.sons, str(r.get("som", "")))
	if som.is_empty():
		return
	var v := _voz()
	if v == null:
		return
	var var_: Dictionary = som.get("variacao", {})
	var tom := float(r.get("tom", 0.0)) + _rng.randf_range(-1.0, 1.0) * float(var_.get("tom", 0.0))
	var vol := float(r.get("volume", 1.0)) * (1.0 + _rng.randf_range(-1.0, 1.0) * float(var_.get("volume", 0.0)))
	v.stream = CowSom.stream(som)
	if v.stream == null:
		return
	if CowSom.e_arquivo(som):
		tom += float(som.get("tom", 0.0))
		vol *= float(som.get("volume", 0.8)) / 0.8
	v.pitch_scale = clampf(pow(2.0, tom / 12.0), 0.05, 16.0)
	v.volume_db = linear_to_db(maxf(vol, 0.0001))
	v.set_meta("vol", vol)
	v.bus = "Master"
	v.max_distance = alcance
	v.attenuation = 1.4
	_seguir.erase(v)
	var e: Variant = r.get("entidade")
	v.set_meta("onde", null)
	if e is CowEntidade:
		v.position = _na_tela(e.props.get("posicao", Vector3.ZERO))
		_seguir[v] = e
	elif r.get("ponto") is Vector3:
		v.position = _na_tela(r["ponto"])
		v.set_meta("onde", r["ponto"])
	else:
		v.position = vista.size * 0.5  # sem lugar: no meio
		v.max_distance = 1000000.0
	v.set_meta("som", str(som.get("id", "")))
	v.play()


func _parar(r: Dictionary) -> void:
	var e: Variant = r.get("entidade")
	var qual := str(CowSom.achar(sim.projeto.sons, str(r.get("parar", ""))).get("id", ""))
	for v: AudioStreamPlayer2D in _seguir.keys():
		if _seguir[v] == e and (qual == "" or str(v.get_meta("som", "")) == qual):
			v.stop()
			_seguir.erase(v)


## Entidades com a propriedade "som": o som fica repetindo nelas.
func _sons_presos(alcance: float) -> void:
	var vistos := {}
	for e: CowEntidade in sim.entidades.values():
		var nome: Variant = e.props.get("som")
		if not (nome is String) or nome == "":
			continue
		vistos[e.id] = true
		var atual: Array = _presos.get(e.id, [])
		if atual.is_empty() or atual[1] != nome:
			if not atual.is_empty():
				(atual[0] as AudioStreamPlayer2D).stop()
			var som := CowSom.achar(sim.projeto.sons, nome)
			if som.is_empty():
				continue
			var v := _voz()
			if v == null:
				continue
			var cop: Dictionary = som.duplicate()
			cop["repetir"] = true
			v.stream = CowSom.stream(cop)
			if v.stream == null:
				continue
			v.pitch_scale = clampf(pow(2.0, float(som.get("tom", 0.0)) / 12.0), 0.05, 16.0) if CowSom.e_arquivo(som) else 1.0
			v.volume_db = linear_to_db(0.8)
			v.set_meta("vol", 0.8)
			v.bus = "Master"
			v.max_distance = alcance
			v.attenuation = 1.6
			_seguir.erase(v)
			v.play(_rng.randf() * maxf(float(som.get("duracao", 1.0)) - 0.05, 0.0))
			_presos[e.id] = [v, nome]
			atual = _presos[e.id]
		(atual[0] as AudioStreamPlayer2D).position = _na_tela(e.props.get("posicao", Vector3.ZERO))
		(atual[0] as AudioStreamPlayer2D).set_meta("onde", e.props.get("posicao"))
	for id in _presos.keys():
		if not vistos.has(id):
			(_presos[id][0] as AudioStreamPlayer2D).stop()
			_presos.erase(id)


func _musica() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	var quer := str(sim.musica.get("id", ""))
	if quer != _musica_id:
		var trans := maxf(float(sim.musica.get("trans", 1.0)), 0.01)
		for p: Array in _pistas:
			var pl: AudioStreamPlayer = p[0]
			_saindo.append([pl, db_to_linear(pl.volume_db), agora, trans])
		_pistas.clear()
		_musica_id = quer
		_entra = agora
		_entra_dur = trans
		var m := CowMusica.achar(sim.projeto.musicas, quer)
		if not m.is_empty():
			var ss: Array = CowMusica.streams(sim.projeto.sons, m)
			var pistas: Array = CowMusica.pistas_de(m)
			for i in ss.size():
				var pl := AudioStreamPlayer.new()
				pl.stream = ss[i]
				pl.volume_db = -80.0
				add_child(pl)
				pl.play()
				_pistas.append([pl, pistas[i]])
	var entrada := clampf((agora - _entra) / _entra_dur, 0.0, 1.0)
	for p: Array in _pistas:
		var alvo := CowMusica.volume_ligado(p[1], sim) * entrada
		var pl2: AudioStreamPlayer = p[0]
		# as pistas dinâmicas mudam devagar, sem pulo
		var atual := db_to_linear(pl2.volume_db)
		pl2.volume_db = linear_to_db(maxf(lerpf(atual, alvo, 0.08), 0.0001))
	for i in range(_saindo.size() - 1, -1, -1):
		var s: Array = _saindo[i]
		var u := clampf((agora - float(s[2])) / float(s[3]), 0.0, 1.0)
		var pl3: AudioStreamPlayer = s[0]
		pl3.volume_db = linear_to_db(maxf(float(s[1]) * (1.0 - u), 0.0001))
		if u >= 1.0:
			pl3.queue_free()
			_saindo.remove_at(i)
