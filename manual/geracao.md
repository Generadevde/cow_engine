# Gerar mundos: biomas, clima, líquidos e mundo aberto
> Mundos feitos por regras, biomas com vegetação e criaturas, clima que muda, rios e lava, mundos maiores que a memória.
@grupo Objetivos
@ordem 17
@palavras gerar, geração, procedural, aleatório, bioma, floresta, deserto, neve, clima, chuva, tempestade, neblina, rio, lava, pântano, mar, mundo aberto, infinito, região, semente, limite, borda, beira, tamanho do mundo, mapa grande, chunk, fim do mundo, ilha

## Biomas
1. {abrir:Mundo} › **Biomas**. "Começar com 5 biomas de exemplo" (Floresta, Campo, Deserto, Montanha, Neve), ou **+ Bioma**.
2. Cada bioma: chão, cor no mapa, onde nasce (temperatura e umidade), relevo (altura, morros), vegetação e coisas (quantas a cada 100 m²), criaturas (aparecem perto do jogador, de dia ou de noite), som de fundo, **Luz e ar** (cor da luz, névoa, efeito no ar) e propriedades suas.
3. Arrastar pinta o bioma. **Gerar o mundo com os biomas** cria a regra e gera.

## Clima
Em Biomas › **Climas do projeto**: "Começar com 4 climas de exemplo" (Chuva, Neve caindo, Neblina, Tempestade). Cada bioma tem "Climas aqui", cada um com uma chance e, se quiser, **só nestas estações** ("Inverno": neve só no inverno; vazio = em todas). No jogo o clima muda sozinho; {caixinha:fx.clima}, {caixinha:fx.clima_agora} e {caixinha:ev.clima} nas regras.

## Água, rios e lava
Em **Pintar o chão**, com Água escolhida: "Água e líquidos". "Começar com 4 líquidos de exemplo" (Rio com correnteza, Pântano, Lava que brilha, Mar agitado). Cada um: cor, ondas, rapidez, correnteza, reflexo, brilho próprio, espuma e propriedades suas (a lava tem `dano`: {caixinha:ter.valor_liquido}).

## Gerar por regras
1. **Gerar** › sem regra ainda, um botão cria uma simples (morros, lagos, pedras e árvores) para mudar.
2. A regra é do Mundo, com {caixinha:ev.gerar}: {caixinha:ter.cada_casa}, {caixinha:ter.ruido} (0 a 1: morros, ilhas, umidade), {caixinha:ter.mudar_altura}, {caixinha:ter.pintar}, {caixinha:ter.pincel} e {caixinha:ter.carimbo} (os seus pincéis e carimbos), {caixinha:ter.gerar_biomas}.
3. A mesma **semente** dá o mesmo mundo. Dá para gerar só a área marcada; Ctrl + Z desfaz; **Regiões** protegidas não mudam.

## Mundo aberto (maior que a memória)
**Fazer este mundo aberto**: o mundo vira regiões (32, 64 ou 128 m) e só as de perto do jogador ficam carregadas: o **Raio** diz quantas para cada lado (2 = 5 × 5 regiões; mais vê mais longe, menos fica mais leve). É o "chunk" de outros motores; o chão também é desenhado em pedaços, sozinho. As de longe dormem no disco como estavam; as novas nascem das regras de gerar, sem o jogo esperar. {caixinha:ev.acordar} põe em dia o que cresceu enquanto dormia. Modelos com "Nunca dorme" ficam sempre.

### Mundo grande com fim
Sem limite, o mundo aberto cresce para sempre. Para um mapa grande **com tamanho certo**:
1. No painel do mundo aberto, **Limite do mundo** › **Com fim (tamanho fixo)**.
2. Largura × comprimento em regiões (ex.: 10 × 10 regiões de 128 m = 1280 × 1280 m) › **Mudar o tamanho**. A região do começo do jogo fica no meio.
3. **Depois da beira**: **Mar** (com praia), **Montanhas** (uma serra que sobe a partir da beira, neve no alto) ou **Chão vazio**.

![Um mundo de 3 × 3 regiões com mar depois da beira](img/mundo_com_fim.png)

No jogo, ninguém passa da beira: o jogador, os NPCs e o que voa param nela (uma parede que não se vê). O que tem depois da beira é só para ver: não nasce das regras de gerar e não vai para o save.

O que ficar fora quando o limite diminui não se perde: fica guardado e volta se o limite crescer. O tamanho de cada região (32, 64 ou 128 m) é escolhido ao fazer o mundo aberto.

## Regiões
**Regiões**: retângulos e círculos com nome e valores seus (perigo, dono, temperatura). {caixinha:ev.entrar_regiao}, {caixinha:reg.dentro}, {caixinha:reg.valor}.

## Avançado: números
Medido aqui: 64 × 64 casas com biomas em 48 ms; uma região de 64 m pelo gerador de exemplo em 0,55 s, noutra linha. No seu notebook deve ser mais rápido.
