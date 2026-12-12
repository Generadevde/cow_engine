# Sons e música
> Sons feitos do zero (sem arquivo) ou trazidos, música num sequenciador, som no lugar certo e trilha que muda com o jogo.
@grupo Objetivos
@ordem 15
@palavras som, sons, música, musica, áudio, audio, trilha, efeito sonoro, passo, explosão, wav, mp3, ogg, instrumento, nota, piano, baixo, flauta, violão, sino, bateria, bumbo, caixa, chimbal, instrumentos prontos

## Um som
1. {abrir:Som} › **+ Som novo**. Comece de um ponto de partida (Impacto, Explosão, Tiro, Magia, Rugido, Passo, Moeda, Motor, Vento, Nota) ou do zero.
2. Um som tem **camadas**: onda (seno, quadrada, serra, triângulo, pulso) ou ruído, com tom que sobe ou desce, vibrato, **Envelope** (como nasce e some), **Filtro e distorção** e volume.
3. No som todo: eco, reverberação, tom e velocidade, repetir (para ambientes) e **variação** a cada vez que toca (passos e golpes não ficam iguais).
4. **▶ Ouvir** e **▶ Com variação**.
5. **Trazer arquivo (WAV, OGG, MP3)…** usa um som gravado seu (o projeto precisa estar salvo; o arquivo vai para a pasta dele).

## Uma música
1. Modo **Músicas** › **+ Música nova**.
2. **+ Pista**: cada pista toca um som do projeto como instrumento. Na grade, clique para pôr ou tirar uma nota (o meio é o tom do próprio som); botão direito tira.
   - **Pôr instrumentos prontos** cria os sons **Piano, Baixo, Flauta, Corda** (tipo violão), **Sino, Bumbo, Caixa e Chimbal**. Os de tom ficam em Dó no meio da grade; a bateria toca no meio. Uma música nova num projeto sem nenhum som já nasce com eles. Cada um é um som comum: mude em **Sons** (camadas, envelope, filtro, eco).
3. Compassos, batidas, passos e batidas por minuto.
4. **Volume ligado a uma propriedade**: os tambores entram quando o perigo sobe (trilha dinâmica).

## No jogo
- {caixinha:som.tocar}: no lugar de uma coisa ou ponto (mais alto perto, do lado certo).
- {caixinha:som.prender} (fica repetindo na coisa; também pela propriedade `som` do modelo), {caixinha:som.parar}.
- {caixinha:som.musica} (troca misturando), {caixinha:som.parar_musica}, {caixinha:som.pista}, {caixinha:som.nota}.
- Marcas de animação e botões de tela tocam um som sozinhos. Atrás de uma parede, o som sai abafado.
- **A altura conta**: um som bem mais alto ou mais baixo que quem a câmera segue sai mais baixo (pela metade a cada 12 m de diferença: o pássaro lá no alto), e cada piso no meio (andar de cima, ponte, teto de caverna) abafa mais: a criatura no andar de cima, o monstro no subsolo. Desliga em {abrir:Som} › **Som sente a altura e os andares**.
- Cada bioma e cada clima tem o seu som de fundo ([[geracao]]).

## Avançado
Como instrumento numa música feita na grade, só WAV (as notas precisam das amostras). Uma música gravada toca o arquivo inteiro.
