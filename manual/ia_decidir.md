# Mentes que decidem: árvore, estados e plano
> Árvore de comportamento, máquina de estados e plano (objetivos e ações), sozinhos ou juntos, com memória, sinais, ordens de grupo e o porquê de cada decisão.
@grupo Objetivos
@ordem 9
@palavras ia, inteligência, árvore de comportamento, behavior tree, máquina de estados, fsm, goap, plano, objetivo, ação, prioridade, sequência, seletor, transição, sinal, memória, crença, boato, ordem, exército, vila, líder, reputação, guarda, patrulha, fazendeiro, comerciante, lobo, coelho, goblin

Uma mente ([[npc]]) pode decidir de quatro jeitos. Em {abrir:IA}, **Como decide**:

- **Pontuação**: cada comportamento ganha uma nota; o maior vira o estado dela. Bom para bichos e para escolhas que pesam muitas coisas.
- **Árvore de comportamento**: prioridades e sequências desenhadas. Bom para combate, rotinas e reações.
- **Máquina de estados**: um estado de cada vez, com transições. Bom para guarda, comerciante, chefe com fases.
- **Plano**: ela recebe objetivos e acha sozinha a sequência de ações mais barata. Bom para trabalhadores e criaturas espertas.

Dá para juntar: um estado pode ter dentro uma árvore, a pontuação ou o plano; uma árvore pode ter um nó **Por nota** (pontuação) e um nó **Seguir o plano**; um nó **Sub-comportamento** usa a árvore de outra mente (um pedaço que se reaproveita).

{demo:ia}

![A árvore do lobo no laboratório: o caminho que rodou fica pintado](img/ia_arvore.png)

## 1. Ações viram estados
Toda ação é um estado da entidade. As regras dizem o que fazer: {caixinha:ev.entrar_estado} "comer" → a animação, o som, somar na barriga. A ação termina:
- por **tempo** ("dura"), ou falha se passar do **limite**;
- quando um teste passa (**Termina quando…**: chegou perto, a fome caiu);
- ao chegar, se **anda sozinha** (até o mais perto de um modelo, para longe dele, até uma lembrança, até quem ela percebe, até o alvo da ordem do grupo; ela acha caminho em volta das paredes);
- ou pela regra: {caixinha:ia.terminar} (deu certo ou falhou).

Sem nada disso, a ação continua até outra mais importante interromper.

## 2. Árvore
Clique num nó para mudar; **+ Filho** põe outro embaixo. Da esquerda para a direita é a ordem.
- **Prioridades**: o primeiro filho que não falha; um de cima que volta a valer interrompe os de baixo.
- **Em ordem**: um depois do outro; se um falha, para.
- **Ao mesmo tempo**, **Ao acaso**, **Por nota** (pontuação dentro da árvore).
- **Condição** (fome ≥ 60, vê um lobo, sinal "barulho" há menos de 3 s, é de noite…), **Ação**, **Esperar**, **Mudar propriedade**, **Avisar evento**.
- Enfeites: **Ao contrário**, **Repetir**, **Sempre dá certo**, **Recarga** (não repete o ataque toda hora), **Tempo máximo**, **Às vezes**.

## 3. Estados
Arraste os estados; clique para mudar. Cada transição tem condições (todas precisam passar), **prioridade** e **só após** (tempo mínimo no estado; sem condições, muda sozinha depois desse tempo). **Qualquer estado** guarda as interrupções (fugir com a vida baixa, obedecer uma ordem). A condição **a ação terminou** vê quando o que o estado fazia acabou.

## 4. Plano
- **Fatos**: verdadeiro ou falso, medidos agora (perto da horta, tem semente).
- **Ações**: o que **precisa** e o que **faz** (fatos separados por vírgula; "não" na frente = falso), **custo** e **risco**.
- **Objetivos**: o que **quer**, com peso e considerações (o objetivo de nota maior que ainda não está cumprido é o escolhido).
Ela planeja de novo quando uma ação falha, quando o que precisava deixou de valer ou quando outro objetivo fica mais importante. **Medo do risco**: uma propriedade (0 a 100) que deixa as ações arriscadas mais caras para quem tem medo.

## 5. Sinais, memória e grupos
- {caixinha:ia.sinal}: avise a mente de algo (ouviu barulho, foi atacada); ela pensa na hora.
- **Lembra onde viu** (Percepção) guarda "viu Lobo" com o lugar e a hora. {caixinha:ia.lembrar} tem **importância**; a mente tem **limite** e **esquece por hora**.
- {caixinha:ia.contar} passa uma lembrança adiante: quem ouve acredita um pouco menos (certeza) e sabe quem contou. {caixinha:ia.lembranca} mostra a certeza.
- {caixinha:ia.dar_ordem}: uma ordem para o grupo todo (atacar, recuar, colher), com alvo; {caixinha:ia.ordem}, {caixinha:ia.lider}, {caixinha:ia.escolher_lider}, {caixinha:ia.reputacao}.

## 6. Ver por que ela fez
- No laboratório ({abrir:IA}, à direita): mexa nos valores e veja o caminho na árvore, o estado e o plano.
- No jogo: **F3** mostra em cima de cada um o que faz, o estado e o objetivo; **F4 › Inspecionar** mostra o porquê, as lembranças, os sinais e as últimas decisões.
- Nas regras: {caixinha:ia.por_que}, {caixinha:ia.plano}, {caixinha:ia.estado_mente}, {caixinha:ia.ir_estado}, {caixinha:ev.planejou}, {caixinha:ev.estado_mente}.

## Avançado: muitas entidades
- **Pensa a cada (s)**: mais tempo = mais leve. Com **Pensa já ao perceber alguém**, ela ainda reage rápido.
- Num modelo, **Longe do jogador** deixa quem está longe pensar mais devagar (ou parar).
- Quando muitos andam sozinhos, metade anda num quadro e metade no outro. O caminho só é calculado quando algo tapa a reta.
- O plano tem **tentativas** e **ações no máx.** (limites do planejador).
- {caixinha:ia.por_quadro}: no máximo tantas mentes decidem por quadro (as outras esperam o próximo).
- Medido aqui (sem placa de vídeo, só a simulação, 2 núcleos), média por quadro com todos pensando a cada 0,5 s: veja `docs/PLANO.md` (versão 2.3.0). Para medir no seu computador: `godot --headless --path . -s testes/ia_desempenho.gd`.
