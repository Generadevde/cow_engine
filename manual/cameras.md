# Câmeras e interiores
> Isométrica, terceira e primeira pessoa, lateral, estratégica, fixa, livre ou a sua: trocar aos poucos, olhar para algo, e ver dentro das casas.
@grupo Objetivos
@ordem 5
@palavras câmera, camera, terceira pessoa, primeira pessoa, isométrica, lateral, de cima, estratégica, cinematográfica, fixa, livre, transição, zoom, perspectiva, campo de visão, telhado, interior, transparente, contorno, obstáculo, limites, câmera de segurança, espelho, minimapa, região, altura, andar

Uma câmera é só um jeito de olhar: de onde, de que altura, com ou sem perspectiva, seguindo quem, com que suavidade. Todas são a mesma câmera com números diferentes, então dá para misturar (uma terceira pessoa de cima, uma lateral com perspectiva) e trocar durante o jogo aos poucos.

{demo:cameras}

![Terceira pessoa com a parede entre a câmera e o herói: a parede fica transparente em volta dele](img/cameras.png)

## 1. Criar as câmeras
1. {abrir:Mundo} › **Câmeras** (à esquerda). Clique numa das prontas em **Nova, a partir de**: Isométrica, Vista superior, Terceira pessoa, Primeira pessoa, Lateral, Estratégica, Cinematográfica, Fixa ou Livre.
2. À direita: **Perspectiva**, **Primeira pessoa**, inclinação, giro, zoom, distância, campo de visão, altura do olhar, para o lado (câmera de ombro), para a frente, suavidade, botão direito gira, roda dá zoom, zoom mínimo e máximo.
3. **Ver por ela** põe a vista do editor olhando como ela; **Testar a troca** mostra a passagem da câmera de agora até ela.
4. **★ Usar no começo**: o jogo começa com esta. Sem nenhuma, vale o ângulo de **Letras e zoom › Câmera do jogo**.
5. **Limites**: arraste no mapa o retângulo de onde ela não sai (a sala, a arena, a borda). Com **Fixa num ponto**, clique no mapa para pôr para onde ela olha.

## 2. Trocar durante o jogo
- {caixinha:jog.usar_camera}: vai para outra câmera em tantos segundos, com a curva (suave, linear, acelerando, freando, elástica). Ligada a **Ao apertar tecla**, troca a perspectiva numa tecla; ligada a **Ao entrar na região**, muda a câmera na arena, na casa, no diálogo. Com **guardar a anterior** ligado, {caixinha:jog.voltar_camera} volta para a de antes; desligado, troca no lugar. Se duas regras pedirem câmeras ao mesmo tempo, vale a de maior **prioridade**.
- {caixinha:jog.mudar_camera}: muda uma coisa só (o zoom na batalha, a inclinação, o campo de visão), aos poucos. {caixinha:jog.ler_camera} lê como ela está.
- {caixinha:jog.olhar_para}: vai até uma coisa ou um ponto (a porta que abriu, o chefe que chegou) e volta sozinha depois de tantos segundos, ou com {caixinha:jog.voltar_seguir}.
- {caixinha:jog.camera} troca quem ela segue (o projétil, outro personagem), {caixinha:jog.tremer} treme, {caixinha:jog.limites_camera} põe ou tira os limites, {caixinha:jog.zoom} e {caixinha:jog.girar_camera} continuam valendo.
- As **cenas** (Telas › Cenas) têm a sua própria linha do tempo de câmera.

## 3. Mouse na primeira pessoa
Na câmera: **Prender o mouse**, sensibilidade de lado e de cima, inverter, limites de olhar para cima e para baixo, suavidade e a **tecla** que prende e solta. Ele solta sozinho com menus, inventários e conversas (telas que seguram os cliques) e volta quando fecham. Pelas regras: {caixinha:jog.prender_mouse}, {caixinha:jog.mouse_preso}.

## 4. Ver dentro
- **Telhado e andares de cima** somem aos poucos quando quem a câmera segue entra numa construção, e voltam quando sai. A sombra continua.
- **O que tapa a vista** (na câmera): fica **transparente** ou vira **contorno** quando uma parede, uma árvore ou um morro fica entre a câmera e o personagem.
- **Chão e paredes no meio** (**Colisão** na câmera): **aproximar**, **subir**, **desviar** ou **subir e aproximar**; ela volta aos poucos quando o caminho fica livre. Com **esconder**, só os modelos escolhidos que tapam a vista somem.
- {caixinha:fx.visao}: qualquer coisa fica normal, escondida, transparente ou só contorno, na hora ou aos poucos (o fantasma, a copa da árvore, a parede do porão). É só a aparência: ela continua lá, bate, faz sombra e ouve as regras.

## 5. Regiões com altura
Em {abrir:Mundo} › **Regiões**, **Altura: de** e **até** fazem a região ser uma caixa: o andar de cima, o porão, o céu sobre a cidade. As regras ganham {caixinha:ev.na_regiao} (acontece de novo enquanto alguém está dentro: o veneno do pântano, a cura da fonte), {caixinha:reg.quantos} e {caixinha:reg.centro}.

## 6. Outra câmera na tela
Em {abrir:Telas}, o elemento **Visão de câmera** mostra o mesmo mundo por outra câmera: câmera de segurança, espelho, retrato do personagem, o que acontece longe. **De quem** diz quem ela segue. Para não pesar: **Quadros** (quantas vezes por segundo se refaz), **Raio** (só o que está perto do que ela olha) e **Resolução**. **Luz** (leve ou simples), **Só estes modelos** (radar, retrato) e **Só refazer quando algo muda** deixam mais leve; no máximo 4 aparecem juntas. Com F3, cada uma mostra quanto custa; F4 › Desempenho lista todas.

## Outros interiores
A casa por dentro, a masmorra e o portal também podem ser **outro mundo**: {caixinha:jog.ir_mundo} leva o jogador e guarda o mundo de agora como está. Veja [[cavernas_pontes]] para cavernas, pontes e andares de peças.

## Avançado: o céu e as letras
- Com a câmera baixa (terceira e primeira pessoa, lateral), o fundo atrás do mundo vira céu com a cor da hora e da névoa (**Letras e zoom › Câmera do jogo › Céu atrás do mundo**).
- Na terceira e na primeira pessoa a grade das letras fica presa à tela (o mundo passa por baixo dela); de longe e no isométrico ela fica presa ao mundo. **Mesmo tamanho na tela** deixa as letras do mesmo tamanho em qualquer distância.
