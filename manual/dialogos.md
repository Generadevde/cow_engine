# Criar diálogos
> Conversas com falas, respostas, condições e consequências; a caixa do jeito que você quiser; NPCs conversando entre si.
@grupo Objetivos
@ordem 6
@palavras diálogo, dialogo, conversa, falar, fala, resposta, npc, texto, história, escolha, balão

{demo:conversa}

![A Ana pedindo madeira: as respostas mudam com a missão](img/conversa.png)

## 1. A conversa
1. {abrir:Telas} › aba **Conversas** › **+ Conversa nova**.
2. Cada **fala** é um cartão: quem fala (o NPC ou o jogador) e o texto. Textos com `|` variam ao acaso: `Olá!|Oi, viajante!`.
3. **+ Resposta**: o que o jogador pode responder, e para qual fala leva (sem fala: a conversa acaba).
4. Em cada resposta:
  - **Só aparece se**: uma propriedade compara (só oferece "Comprar" com ouro ≥ 10);
  - **Soma no jogador**: a consequência (ouro −10, amizade +1);
  - **Avisa o evento**: para uma regra fazer o resto;
  - **Só se a missão** está num estado, e começar, concluir ou falhar uma missão ([[missoes]]).
5. **Testar conversa** joga a conversa ali mesmo.

## 2. Ligar ao NPC
Na regra do NPC: {caixinha:ev.interagir} → {caixinha:conv.iniciar} (a conversa; "jogador" vem do "quem" do evento). No jogo, **E** perto dele começa; números ou clique escolhem; Enter continua. No fim acontece o evento "fim da conversa".

## 3. A caixa da conversa do seu jeito
Sem fazer nada, aparece uma caixa embaixo. Para a sua: faça uma tela com `{falante}` e `{fala}` nos textos e o elemento **Respostas da conversa**; em Conversas, "Caixa de todas" (o projeto) ou "Caixa desta" (uma conversa). O texto pode **digitar** letra por letra, com som.

## Balões e conversa entre NPCs
- {caixinha:ui.balao}: uma frase em cima de alguém, sem parar o jogo.
- {caixinha:conv.entre}: dois NPCs conversam sozinhos em balões, com uma conversa de Conversas ("npc" é o primeiro, "jogador" é o segundo; nas respostas, o segundo escolhe ao acaso).

## Avançado
- {caixinha:conv.falando}: está numa conversa? (para o inimigo não atacar no meio).
- Retrato e barras de quem fala: na tela da caixa, "De quem" = **Quem está falando**.
- Falas longas e muitas conversas: guarde textos num banco de dados (Lógica › DADOS) e escolha com {caixinha:banco.sortear}.
