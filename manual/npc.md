# Criar um NPC inteligente
> Uma mente que decide sozinha (necessidades, percepção, comportamentos), andar achando caminho e reagir ao jogador.
@grupo Objetivos
@ordem 5
@palavras npc, inteligência artificial, ia, mente, inimigo, aldeão, comportamento, patrulha, fugir, perseguir, rotina, decidir

Um NPC é um modelo como outro qualquer. O que faz ele "pensar" é uma **mente** (espaço IA), e o que ele **faz** em cada coisa que decide continua nas regras.

## 1. A mente
1. {abrir:IA} › **+ Mente nova** ("Aldeão").
2. **Necessidades**: fome, sono, tédio... sobem ou descem por hora do jogo.
3. **Personalidade**: traços sorteados quando ele nasce (coragem de 0,2 a 0,9).
4. **Percepção**: vê na frente (distância, ângulo; **Paredes tapam**), ouve perto. Marque quem ele percebe (nenhum marcado: quem tem mente e o jogador).
5. **+ Comportamento** para cada coisa que ele pode fazer: "comer", "dormir", "trabalhar", "fugir". Cada um tem **considerações**: uma medida (a fome, a distância até o lobo, a hora do dia, quantos amigos perto...) passada por uma curva. A maior nota ganha.
6. O **Laboratório da mente** (à direita) mexe nos valores como se fosse o jogo e mostra quem ganha e por quê.

## 2. Dar a mente ao modelo
{abrir:Lógica} › o modelo › **Mente (IA)** › a mente. Os filhos do modelo herdam.

## 3. O que cada comportamento faz
O comportamento que ganha vira o **estado** da entidade. Faça uma regra com {caixinha:ev.entrar_estado} para cada um:
- "trabalhar" → {caixinha:esp.caminhar} até a plantação (acha caminho em volta de paredes e por escadas);
- "fugir" → {caixinha:ia.fugir} do lobo;
- "comer" → {caixinha:anim.tocar} "Comer" e {caixinha:dado.somar} fome −30.

## 4. Reagir ao jogador
- {caixinha:ev.perceber} e {caixinha:ev.perder}: viu alguém, perdeu de vista.
- {caixinha:ev.interagir}: o jogador apertou E perto dele (começar uma conversa: [[dialogos]]).
- {caixinha:ia.lembrar}, {caixinha:ia.relacao}, {caixinha:ia.mudar_relacao}: ele lembra de quem bateu nele e passa a não gostar.

## Olhar para quem fala e ter nome
- {caixinha:esp.virar_para}: o NPC vira de frente para o jogador (ou para um ponto). Bom antes de {caixinha:conv.iniciar}.
- {caixinha:ent.dar_nome}: muda o nome (o cavalo que o jogador batizou, o título "Ferreiro da Vila").

## Testar
No Testar, **F3** mostra em cima de cada um o que está fazendo e as três maiores notas. **F4** › Inspecionar mostra a mente de quem você clicar.

## Avançado: grupos, bando e aprender
- {caixinha:ia.entrar_grupo}, {caixinha:ia.membros}, {caixinha:ia.bando} (anda junto com o grupo), {caixinha:ia.contar} (conta o que viu para quem está perto: o alarme corre pela vila).
- {caixinha:ia.reforcar} e {caixinha:ia.aprendido}: aprende o que dá certo.
- "Teimosia" dá vantagem ao comportamento atual (não fica trocando à toa); "sorte" varia a escolha.
- Muitos NPCs: "Pensa a cada" maior, ou no modelo "Longe do jogador" (longe e parado, a mente não roda). Medido aqui: 1000 mentes em cerca de 7 ms por quadro.
