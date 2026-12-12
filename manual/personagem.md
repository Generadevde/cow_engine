# Criar um personagem
> Desenhar em cubinhos, separar as partes que se mexem, animar, e fazer ele andar e pular.
@grupo Objetivos
@ordem 2
@palavras personagem, herói, jogador, boneco, criatura, animal, andar, pular, animação, esqueleto, braço, perna

## 1. Desenhar
1. {abrir:Peças}. **Novo** com cubinho de 4 cm (personagem de uns 1,7 m tem cerca de 42 cubinhos de altura).
2. **Espelho (M)** liga a simetria: o que faz de um lado aparece do outro.
3. Pinte com MATERIAL (Pele, Pano, Couro, Aço: as letras) e TINTA (a cor). O balde enche uma área.
4. **Formas e mudanças…** ajuda: cilindros para braços, bola para a cabeça, "Mexe em: só a tinta" para mudar só uma parte.
5. **Salvar** com um nome. Uma **FOTO DE REFERÊNCIA** atrás ajuda a seguir um desenho seu.

## 2. Partes que se mexem (esqueleto)
1. {abrir:Animação} › **Esqueleto**. Escolha a peça e **Criar esqueleto**.
2. **+ Parte nova**: braço direito, braço esquerdo, perna, cabeça. Pinte os cubinhos de cada parte na prévia (o que não for de nenhuma fica no "corpo").
3. Clique na peça para marcar o **ponto de giro** (o ombro, o quadril).
4. **Espelhar para o outro lado** copia o braço direito para o esquerdo.

## 3. Animações
1. **Movimento** › **+ Animação nova** ("Andar", "Parado", "Golpe").
2. Escolha uma parte, mexa nela (ou arraste na prévia): marca um quadro-chave no tempo atual. Ande na linha do tempo e marque outro.
3. Curvas (suave, salto, elástico...), repetir, velocidade. Uma faixa em "onda" faz movimentos repetidos (cauda, respiração).
4. **Tocar sozinho no jogo**: no modelo, "andando → Andar", "parado → Parado", "no ar → Pulo". Pronto, sem regra nenhuma.

## 4. O modelo e o andar
1. {abrir:Lógica} › o **+** ao lado de **Entidades** › Aparência = a peça.
2. Regra: {caixinha:ev.quadro} → {caixinha:jog.direcao} → {caixinha:esp.mover} (a direção vai na direção). No "Ao nascer", {caixinha:jog.camera}.
3. Para pular: **Dar corpo físico** no modelo (massa, atrito, gravidade...), e {caixinha:ev.tecla} (PULAR) → {caixinha:fis.no_chao} → {caixinha:ctl.se} → {caixinha:fis.pular}.
4. Teclas: Lógica › Começo do jogo › **Controles e física** ([[teclas_acoes]]).

## 5. Equipamentos
No Esqueleto, **◇ Encaixe** marca um lugar numa parte (mão, cabeça, costas). {caixinha:fx.equipar} prende uma peça ali (espada, elmo, mochila) e ela acompanha a animação.

## Cabelo, capa e roupa que balançam
Não há simulação de tecido; e nem precisa animar cada movimento à mão. Três jeitos:
1. **No material** ({abrir:Materiais}): a **ondulação** do material do cabelo ou do pano faz as letras dele balançarem com o vento. Barato e bonito no ASCII.
2. **Uma faixa com fórmula** (o melhor para começar): no Esqueleto, a parte **capa** (ou cabelo) com o ponto de giro nos ombros (ou na nuca). Em Movimento, **+ Animação nova** numa camada só dela; **+ Faixa**: a capa, canal giro, tipo **fórmula**:
   `sin(t * 6) * 10 + min(p.velocidade, 5) * 4`
   - `t` é o tempo; `sin(t * 6)` vai de −1 a 1 e volta (mais ou menos uma vez por segundo); `* 10` faz isso virar 10 graus para cada lado: o balanço calmo.
   - `p.velocidade` é o quanto ele anda; `min(…, 5) * 4` soma até 20 graus correndo: a capa levanta.
   - "Quanto vai em x" = 1 (o giro de frente e trás). Em **Tocar sozinho**: **sempre** → esta animação. Ela toca por cima de andar, correr e lutar.
   - `* 6` maior balança mais rápido; `* 10` maior, mais largo.
3. **Coisa pendurada** (lanterna, corrente): peça solta presa com **Ligações físicas** (mola, corda). Veja [[caminhos]].

## Avançado: animação que reage ao jogo
- Uma faixa pode ser uma **fórmula** (`sin(t * 6) * 20`, `min(p.velocidade, 5) * 4`) ou uma **caixinha** sua, que lê o jogo (quem está perto, o vento).
- {caixinha:anim.mexer} vira uma parte por cima da animação (olhar para alguém, apontar a arma).
- Camadas de animação: andar na camada 0 e acenar na 1, juntas.
- Marcas na linha do tempo viram o evento {caixinha:ev.marca} (o som do passo, o golpe acertar no meio do movimento).
