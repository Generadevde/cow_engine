class_name CowSom
## Sons feitos por síntese, sem arquivo: camadas de ondas (ou ruído) com envelope, varredura de
## frequência, vibrato, filtro e distorção, misturadas, com eco e reverberação. Tom e velocidade
## mudam separados (o som é refeito com as frequências ou os tempos mudados).
##
## Um som:
##   {"id", "nome", "duracao", "volume", "tom" (semitons), "velocidade", "repetir",
##    "variacao": {"tom", "volume"} (sorteado a cada vez que toca), "camadas": [camada],
##    "eco": {"atraso", "retorno", "mistura"}, "reverb": {"tamanho", "mistura"}}
## Uma camada:
##   {"onda", "freq", "freq_fim", "curva" ("linear"|"exponencial"), "vibrato": {"freq", "quanto"},
##    "volume", "inicio", "duracao", "envelope": {"ataque", "decaimento", "sustentacao", "soltura"},
##    "filtro": {"tipo", "corte", "corte_fim", "ressonancia"}, "distorcao", "largura" (pulso)}
##
## Um som gravado (um arquivo que você trouxe): {"id", "nome", "arquivo" ("sons/x.ogg", dentro da pasta
## do projeto), "duracao", "volume", "tom", "repetir", "variacao"}. WAV, OGG ou MP3. Num gravado o tom muda
## a rapidez junto. Como instrumento de música só serve WAV (as notas precisam das amostras).

const TAXA := 22050
const ONDAS := ["seno", "quadrada", "serra", "triângulo", "pulso", "ruído", "ruído grave", "ruído com tom"]
const FILTROS := ["nenhum", "passa-baixa", "passa-alta", "passa-faixa"]
const NOTAS := ["Dó", "Dó#", "Ré", "Ré#", "Mi", "Fá", "Fá#", "Sol", "Sol#", "Lá", "Lá#", "Si"]
const PRONTOS := ["Vazio", "Impacto", "Explosão", "Tiro", "Magia", "Rugido", "Passo", "Moeda", "Motor", "Vento", "Nota",
	"Piano", "Baixo", "Flauta", "Corda", "Sino", "Bumbo", "Caixa", "Chimbal"]
## Os instrumentos prontos para música (o tom do próprio som é Dó: o meio da grade).
const INSTRUMENTOS := ["Piano", "Baixo", "Flauta", "Corda", "Sino", "Bumbo", "Caixa", "Chimbal"]
const DO4 := 261.63

static var _cache := {}  ## chave do som -> AudioStreamWAV
## A pasta do projeto aberto (os sons gravados ficam em <pasta>/sons/).
static var pasta := ""
static var _arquivos := {}  ## caminho -> [data do arquivo, AudioStream]
const EXTENSOES := ["wav", "ogg", "mp3"]


static func camada(onda := "seno", freq := 440.0) -> Dictionary:
	return {"onda": onda, "freq": freq, "freq_fim": freq, "curva": "exponencial", "vibrato": {"freq": 5.0, "quanto": 0.0},
		"volume": 0.8, "inicio": 0.0, "duracao": 1.0, "envelope": {"ataque": 0.01, "decaimento": 0.1, "sustentacao": 0.7, "soltura": 0.2},
		"filtro": {"tipo": "nenhum", "corte": 2000.0, "corte_fim": 2000.0, "ressonancia": 0.5}, "distorcao": 0.0, "largura": 0.25}


static func novo(id: String, nome: String, pronto := "Vazio") -> Dictionary:
	var s := {"id": id, "nome": nome, "duracao": 1.0, "volume": 0.8, "tom": 0.0, "velocidade": 1.0, "repetir": false,
		"variacao": {"tom": 0.0, "volume": 0.0}, "camadas": [], "eco": {"atraso": 0.25, "retorno": 0.0, "mistura": 0.0},
		"reverb": {"tamanho": 0.5, "mistura": 0.0}}
	var cs: Array = s["camadas"]
	match pronto:
		"Impacto":
			s["duracao"] = 0.35
			var a := camada("seno", 140.0)
			a["freq_fim"] = 45.0
			a["duracao"] = 0.35
			a["envelope"] = {"ataque": 0.002, "decaimento": 0.12, "sustentacao": 0.2, "soltura": 0.15}
			var b := camada("ruído", 0.0)
			b["duracao"] = 0.12
			b["volume"] = 0.5
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.05, "sustentacao": 0.0, "soltura": 0.05}
			b["filtro"] = {"tipo": "passa-baixa", "corte": 3000.0, "corte_fim": 600.0, "ressonancia": 0.3}
			cs.append_array([a, b])
			s["variacao"] = {"tom": 2.0, "volume": 0.15}
		"Explosão":
			s["duracao"] = 1.6
			var a := camada("ruído grave", 0.0)
			a["duracao"] = 1.6
			a["volume"] = 1.0
			a["envelope"] = {"ataque": 0.005, "decaimento": 0.4, "sustentacao": 0.3, "soltura": 1.0}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 1800.0, "corte_fim": 200.0, "ressonancia": 0.4}
			a["distorcao"] = 0.4
			var b := camada("seno", 70.0)
			b["freq_fim"] = 30.0
			b["duracao"] = 0.8
			b["envelope"] = {"ataque": 0.002, "decaimento": 0.3, "sustentacao": 0.2, "soltura": 0.4}
			cs.append_array([a, b])
			s["reverb"] = {"tamanho": 0.8, "mistura": 0.25}
		"Tiro":
			s["duracao"] = 0.4
			var a := camada("ruído", 0.0)
			a["duracao"] = 0.4
			a["envelope"] = {"ataque": 0.001, "decaimento": 0.08, "sustentacao": 0.1, "soltura": 0.25}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 6000.0, "corte_fim": 500.0, "ressonancia": 0.3}
			a["distorcao"] = 0.5
			var b := camada("quadrada", 220.0)
			b["freq_fim"] = 60.0
			b["duracao"] = 0.15
			b["volume"] = 0.35
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.05, "sustentacao": 0.0, "soltura": 0.08}
			cs.append_array([a, b])
			s["eco"] = {"atraso": 0.18, "retorno": 0.3, "mistura": 0.25}
			s["variacao"] = {"tom": 1.5, "volume": 0.1}
		"Magia":
			s["duracao"] = 1.4
			var a := camada("seno", 520.0)
			a["freq_fim"] = 1400.0
			a["duracao"] = 1.2
			a["vibrato"] = {"freq": 9.0, "quanto": 0.6}
			a["envelope"] = {"ataque": 0.15, "decaimento": 0.3, "sustentacao": 0.6, "soltura": 0.6}
			var b := camada("triângulo", 780.0)
			b["freq_fim"] = 2100.0
			b["duracao"] = 1.2
			b["inicio"] = 0.08
			b["volume"] = 0.4
			b["vibrato"] = {"freq": 6.5, "quanto": 0.4}
			b["envelope"] = {"ataque": 0.2, "decaimento": 0.2, "sustentacao": 0.5, "soltura": 0.7}
			var c := camada("ruído", 0.0)
			c["duracao"] = 1.2
			c["volume"] = 0.15
			c["filtro"] = {"tipo": "passa-alta", "corte": 3000.0, "corte_fim": 6000.0, "ressonancia": 0.3}
			c["envelope"] = {"ataque": 0.3, "decaimento": 0.3, "sustentacao": 0.4, "soltura": 0.5}
			cs.append_array([a, b, c])
			s["eco"] = {"atraso": 0.22, "retorno": 0.35, "mistura": 0.3}
			s["reverb"] = {"tamanho": 0.7, "mistura": 0.3}
		"Rugido":
			s["duracao"] = 1.5
			var a := camada("serra", 95.0)
			a["freq_fim"] = 70.0
			a["duracao"] = 1.4
			a["vibrato"] = {"freq": 13.0, "quanto": 1.2}
			a["distorcao"] = 0.6
			a["envelope"] = {"ataque": 0.12, "decaimento": 0.3, "sustentacao": 0.8, "soltura": 0.5}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 900.0, "corte_fim": 500.0, "ressonancia": 0.8}
			var b := camada("ruído com tom", 60.0)
			b["duracao"] = 1.4
			b["volume"] = 0.45
			b["envelope"] = {"ataque": 0.1, "decaimento": 0.2, "sustentacao": 0.7, "soltura": 0.5}
			b["filtro"] = {"tipo": "passa-baixa", "corte": 1200.0, "corte_fim": 600.0, "ressonancia": 0.5}
			cs.append_array([a, b])
			s["reverb"] = {"tamanho": 0.6, "mistura": 0.2}
			s["variacao"] = {"tom": 2.0, "volume": 0.1}
		"Passo":
			s["duracao"] = 0.18
			var a := camada("ruído", 0.0)
			a["duracao"] = 0.18
			a["volume"] = 0.6
			a["envelope"] = {"ataque": 0.002, "decaimento": 0.06, "sustentacao": 0.1, "soltura": 0.08}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 900.0, "corte_fim": 300.0, "ressonancia": 0.4}
			cs.append(a)
			s["variacao"] = {"tom": 3.0, "volume": 0.25}
		"Moeda":
			s["duracao"] = 0.4
			var a := camada("quadrada", 988.0)
			a["duracao"] = 0.08
			a["volume"] = 0.35
			a["envelope"] = {"ataque": 0.001, "decaimento": 0.02, "sustentacao": 0.8, "soltura": 0.01}
			var b := camada("quadrada", 1319.0)
			b["inicio"] = 0.08
			b["duracao"] = 0.3
			b["volume"] = 0.35
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.05, "sustentacao": 0.5, "soltura": 0.2}
			cs.append_array([a, b])
		"Motor":
			s["duracao"] = 1.0
			s["repetir"] = true
			var a := camada("ruído com tom", 55.0)
			a["duracao"] = 1.0
			a["envelope"] = {"ataque": 0.0, "decaimento": 0.0, "sustentacao": 1.0, "soltura": 0.0}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 500.0, "corte_fim": 500.0, "ressonancia": 0.6}
			var b := camada("pulso", 55.0)
			b["duracao"] = 1.0
			b["volume"] = 0.35
			b["envelope"] = {"ataque": 0.0, "decaimento": 0.0, "sustentacao": 1.0, "soltura": 0.0}
			b["filtro"] = {"tipo": "passa-baixa", "corte": 700.0, "corte_fim": 700.0, "ressonancia": 0.5}
			cs.append_array([a, b])
		"Vento":
			s["duracao"] = 4.0
			s["repetir"] = true
			var a := camada("ruído", 0.0)
			a["duracao"] = 4.0
			a["volume"] = 0.5
			a["envelope"] = {"ataque": 0.0, "decaimento": 0.0, "sustentacao": 1.0, "soltura": 0.0}
			a["filtro"] = {"tipo": "passa-faixa", "corte": 400.0, "corte_fim": 400.0, "ressonancia": 0.8}
			a["vibrato"] = {"freq": 0.25, "quanto": 0.0}
			cs.append(a)
		"Nota":
			s["duracao"] = 0.8
			var a := camada("triângulo", 440.0)
			a["duracao"] = 0.8
			a["envelope"] = {"ataque": 0.005, "decaimento": 0.2, "sustentacao": 0.4, "soltura": 0.4}
			var b := camada("seno", 880.0)
			b["duracao"] = 0.5
			b["volume"] = 0.25
			b["envelope"] = {"ataque": 0.005, "decaimento": 0.1, "sustentacao": 0.2, "soltura": 0.2}
			cs.append_array([a, b])
		"Piano":
			s["duracao"] = 1.4
			var a := camada("triângulo", DO4)
			a["duracao"] = 1.4
			a["envelope"] = {"ataque": 0.002, "decaimento": 0.7, "sustentacao": 0.2, "soltura": 0.5}
			var b := camada("seno", DO4 * 2.0)
			b["duracao"] = 0.9
			b["volume"] = 0.3
			b["envelope"] = {"ataque": 0.002, "decaimento": 0.35, "sustentacao": 0.1, "soltura": 0.3}
			var c := camada("quadrada", DO4)
			c["duracao"] = 0.6
			c["volume"] = 0.08
			c["envelope"] = {"ataque": 0.002, "decaimento": 0.2, "sustentacao": 0.0, "soltura": 0.2}
			c["filtro"] = {"tipo": "passa-baixa", "corte": 1800.0, "corte_fim": 500.0, "ressonancia": 0.3}
			cs.append_array([a, b, c])
			s["reverb"] = {"tamanho": 0.5, "mistura": 0.15}
		"Baixo":
			s["duracao"] = 0.7
			var a := camada("serra", DO4 / 4.0)
			a["duracao"] = 0.7
			a["envelope"] = {"ataque": 0.004, "decaimento": 0.25, "sustentacao": 0.5, "soltura": 0.15}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 700.0, "corte_fim": 260.0, "ressonancia": 0.6}
			var b := camada("seno", DO4 / 4.0)
			b["duracao"] = 0.7
			b["volume"] = 0.6
			b["envelope"] = {"ataque": 0.004, "decaimento": 0.2, "sustentacao": 0.6, "soltura": 0.15}
			cs.append_array([a, b])
		"Flauta":
			s["duracao"] = 0.9
			var a := camada("seno", DO4 * 2.0)
			a["duracao"] = 0.9
			a["vibrato"] = {"freq": 5.5, "quanto": 0.25}
			a["envelope"] = {"ataque": 0.07, "decaimento": 0.1, "sustentacao": 0.85, "soltura": 0.2}
			var b := camada("ruído", 0.0)
			b["duracao"] = 0.9
			b["volume"] = 0.06
			b["envelope"] = {"ataque": 0.05, "decaimento": 0.1, "sustentacao": 0.6, "soltura": 0.2}
			b["filtro"] = {"tipo": "passa-faixa", "corte": 2600.0, "corte_fim": 2600.0, "ressonancia": 0.5}
			cs.append_array([a, b])
			s["reverb"] = {"tamanho": 0.6, "mistura": 0.2}
		"Corda":
			s["duracao"] = 1.1
			var a := camada("serra", DO4)
			a["duracao"] = 1.1
			a["envelope"] = {"ataque": 0.001, "decaimento": 0.45, "sustentacao": 0.12, "soltura": 0.45}
			a["filtro"] = {"tipo": "passa-baixa", "corte": 3800.0, "corte_fim": 450.0, "ressonancia": 0.35}
			var b := camada("triângulo", DO4)
			b["duracao"] = 0.8
			b["volume"] = 0.3
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.3, "sustentacao": 0.1, "soltura": 0.3}
			cs.append_array([a, b])
			s["reverb"] = {"tamanho": 0.4, "mistura": 0.12}
		"Sino":
			s["duracao"] = 2.2
			var a := camada("seno", DO4 * 2.0)
			a["duracao"] = 2.2
			a["envelope"] = {"ataque": 0.001, "decaimento": 1.3, "sustentacao": 0.15, "soltura": 0.9}
			var b := camada("seno", DO4 * 2.0 * 2.76)
			b["duracao"] = 1.2
			b["volume"] = 0.35
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.6, "sustentacao": 0.05, "soltura": 0.5}
			var c := camada("seno", DO4 * 2.0 * 5.4)
			c["duracao"] = 0.6
			c["volume"] = 0.15
			c["envelope"] = {"ataque": 0.001, "decaimento": 0.25, "sustentacao": 0.0, "soltura": 0.3}
			cs.append_array([a, b, c])
			s["reverb"] = {"tamanho": 0.7, "mistura": 0.25}
		"Bumbo":
			s["duracao"] = 0.4
			var a := camada("seno", 150.0)
			a["freq_fim"] = 45.0
			a["duracao"] = 0.4
			a["envelope"] = {"ataque": 0.001, "decaimento": 0.18, "sustentacao": 0.2, "soltura": 0.15}
			var b := camada("ruído", 0.0)
			b["duracao"] = 0.03
			b["volume"] = 0.25
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.02, "sustentacao": 0.0, "soltura": 0.01}
			b["filtro"] = {"tipo": "passa-baixa", "corte": 2500.0, "corte_fim": 800.0, "ressonancia": 0.3}
			cs.append_array([a, b])
			s["variacao"] = {"tom": 0.5, "volume": 0.08}
		"Caixa":
			s["duracao"] = 0.25
			var a := camada("ruído", 0.0)
			a["duracao"] = 0.25
			a["envelope"] = {"ataque": 0.001, "decaimento": 0.09, "sustentacao": 0.15, "soltura": 0.1}
			a["filtro"] = {"tipo": "passa-alta", "corte": 1300.0, "corte_fim": 1300.0, "ressonancia": 0.3}
			var b := camada("triângulo", 190.0)
			b["freq_fim"] = 150.0
			b["duracao"] = 0.12
			b["volume"] = 0.5
			b["envelope"] = {"ataque": 0.001, "decaimento": 0.06, "sustentacao": 0.0, "soltura": 0.05}
			cs.append_array([a, b])
			s["variacao"] = {"tom": 1.0, "volume": 0.12}
		"Chimbal":
			s["duracao"] = 0.1
			var a := camada("ruído", 0.0)
			a["duracao"] = 0.1
			a["volume"] = 0.5
			a["envelope"] = {"ataque": 0.001, "decaimento": 0.035, "sustentacao": 0.1, "soltura": 0.04}
			a["filtro"] = {"tipo": "passa-alta", "corte": 7000.0, "corte_fim": 7000.0, "ressonancia": 0.3}
			cs.append(a)
			s["variacao"] = {"tom": 1.0, "volume": 0.15}
		_:
			var a := camada("seno", 440.0)
			cs.append(a)
	return s


## Põe no projeto os instrumentos prontos que ainda não existem (pelo nome). Devolve quantos pôs.
static func por_instrumentos(projeto: CowProjeto) -> int:
	var n := 0
	for nome: String in INSTRUMENTOS:
		if not achar(projeto.sons, nome).is_empty():
			continue
		var id := CowProjeto.id_de(nome, projeto.sons)
		projeto.sons[id] = novo(id, nome, nome)
		n += 1
	return n


## O nome da nota mais perto de uma frequência (Lá 4 = 440 Hz).
static func nota(freq: float) -> String:
	if freq <= 0.0:
		return ""
	var n := int(roundf(12.0 * log(freq / 440.0) / log(2.0))) + 57
	return "%s %d" % [NOTAS[posmod(n, 12)], floori(n / 12.0)]


## As amostras do som (de -1 a 1, TAXA por segundo). "tom_extra" em semitons (para notas de instrumento).
static func amostras(som: Dictionary, semente := 1, tom_extra := 0.0) -> PackedFloat32Array:
	if e_arquivo(som):
		return _amostras_arquivo(som, tom_extra)
	var vel := maxf(float(som.get("velocidade", 1.0)), 0.05)
	var fator_tom := pow(2.0, (float(som.get("tom", 0.0)) + tom_extra) / 12.0)
	var dur := maxf(float(som.get("duracao", 1.0)), 0.01) / vel
	var eco: Dictionary = som.get("eco", {})
	var rev: Dictionary = som.get("reverb", {})
	var cauda := 0.0
	if float(eco.get("mistura", 0.0)) > 0.0 and float(eco.get("retorno", 0.0)) > 0.0:
		var ret := clampf(float(eco.get("retorno", 0.0)), 0.0, 0.95)
		cauda = minf(float(eco.get("atraso", 0.25)) * ceilf(log(0.01) / log(maxf(ret, 0.01))), 3.0)
	if float(rev.get("mistura", 0.0)) > 0.0:
		cauda = maxf(cauda, 0.4 + 2.0 * float(rev.get("tamanho", 0.5)))
	var repetir := bool(som.get("repetir", false))
	var n := int((dur + (0.0 if repetir else cauda)) * TAXA)
	var buf := PackedFloat32Array()
	buf.resize(maxi(n, 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	for c: Dictionary in som.get("camadas", []):
		_camada(buf, c, vel, fator_tom, rng)
	if float(eco.get("mistura", 0.0)) > 0.0:
		_eco(buf, float(eco.get("atraso", 0.25)) / vel, clampf(float(eco.get("retorno", 0.3)), 0.0, 0.95), float(eco.get("mistura", 0.3)), repetir)
	if float(rev.get("mistura", 0.0)) > 0.0:
		_reverb(buf, float(rev.get("tamanho", 0.5)), float(rev.get("mistura", 0.2)))
	# volume e limite (nunca passa de 1)
	var vol := float(som.get("volume", 0.8))
	var pico := 0.0
	for i in buf.size():
		pico = maxf(pico, absf(buf[i]))
	var k := vol
	if pico * vol > 0.98:
		k = 0.98 / pico
	for i in buf.size():
		buf[i] *= k
	return buf


static func _camada(buf: PackedFloat32Array, c: Dictionary, vel: float, fator_tom: float, rng: RandomNumberGenerator) -> void:
	var ini := int(float(c.get("inicio", 0.0)) / vel * TAXA)
	var tam := int(maxf(float(c.get("duracao", 1.0)), 0.001) / vel * TAXA)
	var fim := mini(ini + tam, buf.size())
	if ini >= fim:
		return
	var onda := ONDAS.find(str(c.get("onda", "seno")))
	var f0 := maxf(float(c.get("freq", 440.0)), 0.0) * fator_tom
	var f1 := maxf(float(c.get("freq_fim", c.get("freq", 440.0))), 0.0) * fator_tom
	var expo := str(c.get("curva", "exponencial")) == "exponencial" and f0 > 0.0 and f1 > 0.0
	var vib: Dictionary = c.get("vibrato", {})
	var vf := float(vib.get("freq", 5.0)) * vel
	var vq := float(vib.get("quanto", 0.0)) / 12.0
	var amp := float(c.get("volume", 0.8))
	var env: Dictionary = c.get("envelope", {})
	var at := maxf(float(env.get("ataque", 0.01)) / vel * TAXA, 1.0)
	var de := maxf(float(env.get("decaimento", 0.1)) / vel * TAXA, 1.0)
	var su := clampf(float(env.get("sustentacao", 0.7)), 0.0, 1.0)
	var so := maxf(float(env.get("soltura", 0.2)) / vel * TAXA, 1.0)
	var fil: Dictionary = c.get("filtro", {})
	var ftipo := FILTROS.find(str(fil.get("tipo", "nenhum")))
	var c0 := float(fil.get("corte", 2000.0)) * fator_tom
	var c1 := float(fil.get("corte_fim", fil.get("corte", 2000.0))) * fator_tom
	var qf := 1.0 / maxf(0.5 + 9.5 * clampf(float(fil.get("ressonancia", 0.5)), 0.0, 1.0), 0.5)
	var dist := clampf(float(c.get("distorcao", 0.0)), 0.0, 1.0)
	var dg := 1.0 + dist * 12.0
	var dn := tanh(dg)
	var larg := clampf(float(c.get("largura", 0.25)), 0.02, 0.98)
	var fase := 0.0
	var ruido := 0.0
	var grave := 0.0
	var low := 0.0
	var band := 0.0
	var ff := 0.0
	var inv := 1.0 / float(TAXA)
	var tam_f := float(tam)
	for i in range(ini, fim):
		var j := i - ini
		var u := float(j) / tam_f
		var f := f0 * pow(f1 / f0, u) if expo else lerpf(f0, f1, u)
		if vq != 0.0:
			f *= pow(2.0, vq * sin(TAU * vf * float(j) * inv))
		var antes := fase
		fase += f * inv
		var x := 0.0
		match onda:
			0:
				x = sin(TAU * fase)
			1:
				x = 1.0 if fmod(fase, 1.0) < 0.5 else -1.0
			2:
				x = 2.0 * fmod(fase, 1.0) - 1.0
			3:
				x = 4.0 * absf(fmod(fase, 1.0) - 0.5) - 1.0
			4:
				x = 1.0 if fmod(fase, 1.0) < larg else -1.0
			5:
				x = rng.randf() * 2.0 - 1.0
			6:
				grave = (grave + 0.06 * (rng.randf() * 2.0 - 1.0)) / 1.06
				x = grave * 4.0
			7:
				if floorf(fase) != floorf(antes) or j == 0:
					ruido = rng.randf() * 2.0 - 1.0
				x = ruido
		# envelope
		var e := 1.0
		if j < at:
			e = float(j) / at
		elif j < at + de:
			e = lerpf(1.0, su, (float(j) - at) / de)
		else:
			e = su
		var resta := tam_f - float(j)
		if resta < so:
			e *= resta / so
		x *= e
		# filtro (variável de estado, duas vezes por amostra para ficar estável nos agudos)
		if ftipo > 0:
			if j % 16 == 0:
				var fc := clampf(c0 * pow(c1 / c0, u) if c0 > 0.0 and c1 > 0.0 else lerpf(c0, c1, u), 20.0, TAXA * 0.33)
				ff = 2.0 * sin(PI * fc / (2.0 * TAXA))
			var high := 0.0
			for _k in 2:
				low += ff * band
				high = x - low - qf * band
				band += ff * high
			match ftipo:
				1:
					x = low
				2:
					x = high
				3:
					x = band
		if dist > 0.0:
			x = tanh(x * dg) / dn
		buf[i] += x * amp


static func _eco(buf: PackedFloat32Array, atraso: float, retorno: float, mistura: float, circular: bool) -> void:
	var d := maxi(int(atraso * TAXA), 1)
	var n := buf.size()
	var seco := buf.duplicate()
	# repetindo, roda duas voltas para o eco do fim cair no começo (laço sem emenda)
	var total := n * 2 if circular else n
	var mol := PackedFloat32Array()
	mol.resize(total)
	for i in range(d, total):
		mol[i] = seco[(i - d) % n] * 0.7 + mol[i - d] * retorno
	for i in n:
		buf[i] = seco[i] + mistura * (mol[i + n] if circular else mol[i])


## Reverberação de Schroeder: 4 pentes em paralelo e 2 passa-tudo em série.
static func _reverb(buf: PackedFloat32Array, tamanho: float, mistura: float) -> void:
	var n := buf.size()
	var esc := 0.6 + tamanho * 1.2
	var pentes := [0.0297, 0.0371, 0.0411, 0.0437]
	var ret := 0.70 + 0.25 * clampf(tamanho, 0.0, 1.0)
	var soma := PackedFloat32Array()
	soma.resize(n)
	for atraso: float in pentes:
		var d := maxi(int(atraso * esc * TAXA), 1)
		var linha := PackedFloat32Array()
		linha.resize(n)
		for i in n:
			var y := buf[i] + (linha[i - d] * ret if i >= d else 0.0)
			linha[i] = y
			soma[i] += y * 0.25
	for atraso2: float in [0.005, 0.0017]:
		var d2 := maxi(int(atraso2 * TAXA), 1)
		var saida := PackedFloat32Array()
		saida.resize(n)
		var g := 0.7
		for i in n:
			var xd := soma[i - d2] if i >= d2 else 0.0
			var yd := saida[i - d2] if i >= d2 else 0.0
			saida[i] = -g * soma[i] + xd + g * yd
		soma = saida
	for i in n:
		buf[i] = buf[i] * (1.0 - mistura * 0.5) + soma[i] * mistura


## As amostras viram um som do Godot (16 bits, mono). Repetindo, o som dá a volta sem emenda.
static func para_stream(a: PackedFloat32Array, repetir := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(a.size() * 2)
	for i in a.size():
		bytes.encode_s16(i * 2, int(clampf(a[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	w.stereo = false
	w.data = bytes
	if repetir:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = a.size()
	return w


## O som pronto para tocar, guardado até ele mudar.
static func stream(som: Dictionary, tom_extra := 0.0) -> AudioStream:
	if e_arquivo(som):
		if not is_zero_approx(tom_extra):
			var a := _amostras_arquivo(som, tom_extra)
			if not a.is_empty():
				return para_stream(a, bool(som.get("repetir", false)))
		return arquivo_stream(som)
	var chave := "%d|%s" % [hash(som), tom_extra]
	if _cache.has(chave):
		return _cache[chave]
	if _cache.size() > 300:
		_cache.clear()
	var w := para_stream(amostras(som, 1, tom_extra), bool(som.get("repetir", false)))
	_cache[chave] = w
	return w


## Um som pelo id ou pelo nome (sem ligar para maiúsculas e acentos). Vazio se não existe.
static func achar(sons: Dictionary, texto: String) -> Dictionary:
	if texto == "":
		return {}
	if sons.has(texto):
		return sons[texto]
	var alvo := CowProjeto.id_de(texto, {})
	for k: String in sons:
		if k == alvo or CowProjeto.id_de(str(sons[k].get("nome", "")), {}) == alvo:
			return sons[k]
	return {}


# --- sons gravados -------------------------------------------------------------------------------

static func e_arquivo(som: Dictionary) -> bool:
	return str(som.get("arquivo", "")) != ""


static func caminho(som: Dictionary) -> String:
	var a := str(som.get("arquivo", ""))
	return a if a.is_absolute_path() or a.begins_with("user://") or a.begins_with("res://") else pasta.path_join(a)


## O som de um arquivo (WAV, OGG ou MP3), lido uma vez e guardado; null se não deu para ler.
static func arquivo_stream(som: Dictionary) -> AudioStream:
	var c := caminho(som)
	var repetir := bool(som.get("repetir", false))
	var chave := "%s|%s" % [c, repetir]
	var quando := FileAccess.get_modified_time(c) if FileAccess.file_exists(c) else -1
	var g: Array = _arquivos.get(chave, [])
	if not g.is_empty() and g[0] == quando:
		return g[1]
	var st: AudioStream = null
	if quando >= 0:
		match c.get_extension().to_lower():
			"ogg":
				var o := AudioStreamOggVorbis.load_from_file(c)
				if o:
					o.loop = repetir
				st = o
			"mp3":
				var m := AudioStreamMP3.load_from_file(c)
				if m:
					m.loop = repetir
				st = m
			"wav":
				var w := AudioStreamWAV.load_from_file(c)
				if w:
					if repetir:
						w.loop_mode = AudioStreamWAV.LOOP_FORWARD
						w.loop_begin = 0
						w.loop_end = int(w.get_length() * w.mix_rate)
					else:
						w.loop_mode = AudioStreamWAV.LOOP_DISABLED
				st = w
	_arquivos[chave] = [quando, st]
	return st


## As amostras de um WAV (mono, na taxa dos sons), no tom pedido; vazio para OGG e MP3.
static func _amostras_arquivo(som: Dictionary, tom_extra: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	var st := arquivo_stream(som)
	if not (st is AudioStreamWAV):
		return r
	var w: AudioStreamWAV = st
	var d := w.data
	var canais := 2 if w.stereo else 1
	var lidas := PackedFloat32Array()
	match w.format:
		AudioStreamWAV.FORMAT_16_BITS:
			var n := d.size() / (2 * canais)
			lidas.resize(n)
			for i in n:
				var s := 0.0
				for ch in canais:
					s += d.decode_s16((i * canais + ch) * 2) / 32768.0
				lidas[i] = s / canais
		AudioStreamWAV.FORMAT_8_BITS:
			var n8 := d.size() / canais
			lidas.resize(n8)
			for i in n8:
				var s8 := 0.0
				for ch in canais:
					s8 += d.decode_s8(i * canais + ch) / 128.0
				lidas[i] = s8 / canais
		_:
			return r
	# para a taxa dos sons, já no tom (mais agudo = mais rápido, como uma fita)
	var passo := float(w.mix_rate) / TAXA * pow(2.0, (float(som.get("tom", 0.0)) + tom_extra) / 12.0)
	var total := int(lidas.size() / maxf(passo, 0.001))
	r.resize(maxi(total, 1))
	var vol := float(som.get("volume", 0.8))
	for i in total:
		var x := i * passo
		var a := int(x)
		var b := mini(a + 1, lidas.size() - 1)
		r[i] = lerpf(lidas[a], lidas[b], x - a) * vol
	return r


## Traz um arquivo de som para a pasta do projeto (sons/) e devolve o som novo (ou vazio, com o motivo
## em "erro").
static func trazer(projeto: CowProjeto, origem: String) -> Dictionary:
	var ext := origem.get_extension().to_lower()
	if not EXTENSOES.has(ext):
		return {"erro": "Só WAV, OGG ou MP3."}
	if projeto.pasta == "":
		return {"erro": "Salve o projeto antes: o arquivo vai para a pasta dele."}
	var nome := origem.get_file().get_basename()
	var id := CowProjeto.id_de(nome, projeto.sons)
	var dir := projeto.pasta.path_join("sons")
	DirAccess.make_dir_recursive_absolute(dir)
	# o nome do arquivo também não pode bater com outro que já está em sons/ (de uma música, por exemplo)
	var base := id
	var n := 2
	while FileAccess.file_exists(dir.path_join(id + "." + ext)):
		id = "%s_%d" % [base, n]
		n += 1
	var destino := dir.path_join(id + "." + ext)
	if DirAccess.copy_absolute(origem, destino) != OK:
		return {"erro": "Não consegui copiar o arquivo para a pasta do projeto."}
	pasta = projeto.pasta
	var som := {"id": id, "nome": nome, "arquivo": "sons/%s.%s" % [id, ext], "volume": 0.8, "tom": 0.0, "repetir": false, "variacao": {"tom": 0.0, "volume": 0.0}}
	var st := arquivo_stream(som)
	if st == null:
		DirAccess.remove_absolute(destino)
		return {"erro": "O arquivo não abriu como som (%s)." % ext.to_upper()}
	som["duracao"] = snappedf(st.get_length(), 0.01)
	return som

