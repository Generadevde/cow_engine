# Criar o meu primeiro mundo
> Chão, morros, água, árvores, onde o jogo começa e como andar por ele.
@grupo Objetivos
@ordem 1
@palavras mundo, mapa, cenário, chão, terreno, morro, lago, árvore, floresta, fase, nível

## O chão
1. {abrir:Mundo}. Em **TAMANHO DO CHÃO** (à direita, com nada escolhido), escolha 32, 48, 64 ou 96 m. Maior, só com "Mundo aberto" ([[geracao]]).
2. **Esculpir**: arraste para subir. Botão direito desce, **Shift** alisa. Os modos: subir, descer, alisar, nivelar (fica na altura de onde começou), ruído e erosão. Tamanho e força do pincel à direita.
3. **Pintar o chão**: grama, terra, areia, pedra, água, grama escura, neve. A água pintada vira lago; com "Água e líquidos" ela vira rio com correnteza, pântano ou lava. A divisa entre dois chãos fica **ondulada**, natural, em vez da escadinha de quadrados; para o visual de bloquinho, desligue "Beira ondulada entre chãos" (em Mais, na ferramenta Pintar o chão).

![A mesma pintura com a escadinha de quadrados (esquerda) e com a beira ondulada (direita)](img/borda_ondulada.png)

## As coisas
1. **Pôr uma coisa**: escolha o modelo à direita (☆ marca favorito; "Procurar…" filtra) e clique no chão. Em cima de uma ponte ou de um piso, ela fica lá em cima.
2. **Pincel de coisas** espalha muitas de uma vez (floresta, pedras, flores), com densidade, distância mínima e onde pode (inclinação, altura, tipo de chão). Botão direito tira.
3. **Escolher e mover**: arraste uma coisa; **R** gira; **Delete** apaga; à direita, giro, tamanho, altura e camada.
4. **Selecionar área**: copiar, colar, mover, apagar, trocar o modelo de tudo, subir o chão da área. **Virar carimbo** guarda a área para pôr de novo com **Carimbos**.

## Onde o jogo começa
- No explorador, **Mundos**: o botão direito num mundo › **O jogo começa neste mundo**. Um projeto pode ter vários mundos (o **+** ao lado de Mundos): casa por dentro, masmorra, outra ilha. {caixinha:jog.ir_mundo} leva de um para outro.
- O jogador é a coisa que a câmera segue: ponha {caixinha:jog.camera} no "Ao nascer" do modelo dele.

## Ver melhor
- **Q** e **E** giram, roda aproxima, **F** vai até a coisa escolhida. "Vista": isométrica, de cima, de lado ou em perspectiva.
- **Hora**: veja o mundo de dia, de tarde, de noite.
- **Mostrar o que bloqueia**: as coisas sólidas em vermelho, a água em azul, o chão íngreme em laranja.
- **Camadas** (Terreno, Vegetação, Construções, Objetos, Criaturas...): esconda ou trave uma camada para não mexer nela sem querer.

## Testar
**Testar**. O dia anda, as regras rodam. Esc volta.

## Avançado: um mundo feito por regras
Em vez de desenhar à mão, **Gerar** usa regras suas com {caixinha:ev.gerar}, {caixinha:ter.cada_casa}, {caixinha:ter.ruido}, {caixinha:ter.mudar_altura} e {caixinha:ter.pintar}, ou os biomas. Veja [[geracao]].
