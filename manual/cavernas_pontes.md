# Cavernas, pontes, ilhas e andares
> Coisas que dá para subir, passar por baixo e entrar: com colisão, caminho, luz e corte para ver dentro.
@grupo Objetivos
@ordem 4
@palavras caverna, túnel, ponte, ilha, flutuante, plataforma, subsolo, porão, masmorra, andar de cima, rampa, escada, interior, subir, colisão

O chão do mundo é um mapa de alturas (morros, vales). Tudo o que fica **por cima e por dentro** (ponte, caverna, túnel, ilha no ar, andaime, torre por dentro) é feito de peças de cubinhos com **colisão pela forma**.

Para cavar direto num morro, sem montar peça, use a **rocha escavável**: veja [[rocha]].

{demo:caverna}

![O herói dentro de uma caverna: o teto some em volta dele e dentro é escuro](img/caverna.png)

## 1. A peça
1. {abrir:Peças}. Cubinho de 25 cm é bom para coisas grandes.
2. **Formas e mudanças…**: **Rocha**, **Ilha flutuante** e **Túnel (arco)**; **bola** ou **caixa** com **Oca** fazem uma caverna (abra uma boca tirando cubinhos). "Irregular" deixa natural.
3. Uma ponte: uma laje com rampas nas pontas. Degraus de 1 cubinho de 25 cm por cubinho (45 graus) sobem bem.

## 2. O modelo
1. {abrir:Lógica} › o **+** ao lado de **Entidades** (no explorador), Aparência = a peça.
2. Em **Colisão**, escolha **Pela forma: sobe em cima, passa por baixo, entra**.
3. Ponha no Mundo com **Pôr uma coisa**. Para a ilha flutuar, a "altura" dela (à direita, com ela escolhida).

## Como funciona no jogo
- Quem anda **sobe em cima** subindo um degrau de até 45 cm por vez (rampa e escada de até 45 graus), **passa por baixo** dos vãos (a altura do corpo é 1,7 m, ou a propriedade `altura_corpo`), **entra** nos buracos e **bate nas paredes**.
- Quem tem gravidade **cai da beirada** e para em cima do que estiver embaixo. Pulando numa caverna, **bate a cabeça no teto**.
- {caixinha:esp.caminhar} **acha o caminho entre andares**: sobe pela escada até a plataforma e volta.
- A parede da caverna **tapa a vista** das mentes (IA).
- **Luz**: dentro da caverna e debaixo da ponte fica escuro (só o que o céu alcança é claro). Uma fogueira ou um lampião dentro ilumina.
- **Ver dentro**: quando o jogador está debaixo de um teto de peça, o que está acima da cintura dele some num círculo em volta.

## Os andares da construção
O piso do andar de cima e a escada da ferramenta **Construir** funcionam igual: sobe pela escada, anda no andar de cima, passa por baixo. Veja [[casa]].

## Porão e masmorra
- **Porão**: **Esculpir** um buraco e cobrir com um **Piso** no nível do chão. Por cima se anda no chão; embaixo, no buraco.
- **Masmorra grande**: um mundo à parte (**+ Mundo**) e {caixinha:jog.ir_mundo} na escada ou no portal. O mundo que fica é guardado como estava.

## Caixinhas
{caixinha:con.onde_pisa} (a altura em que se fica de pé num ponto), {caixinha:con.coberto} (chuva que não molha dentro da caverna, eco, escuro), {caixinha:con.livre} (cabe aqui, na altura do ponto).

## No editor
- **Pôr uma coisa** em cima da ponte, do piso ou da ilha: ela fica lá em cima.
- Com "Ver só até este andar" (Construir), as peças com forma sólida também são cortadas no teto do andar.

## Avançado: limites e números
- O chão do terreno não tem buraco por dentro: um túnel **dentro de um morro do terreno** não existe. Faça o morro com peças (a rocha é uma peça) ou cave e cubra.
- O degrau é 45 cm. Na beirada do corpo uma escada de cubinhos pode estar um degrau mais alta (aceita subida de 45 graus); o meio do corpo é que decide se o degrau é alto demais.
- O caminho vê quedas de até 3 m como caminho (desce pulando).
- Peças maiores que 1,5 m de altura e 2,5 m de largura guardam, em cada face, quanto do céu ela vê: a caverna por dentro, debaixo da ponte e o tronco debaixo da copa ficam escuros.
- Uma peça com mais de 8 m de raio (uma ilha enorme) é conferida à parte; tudo bem ter várias.
