# Criar missões
> Objetivos que o jogo confere sozinho, recompensa, falha, tempo limite e correntes de missões.
@grupo Objetivos
@ordem 13
@palavras missão, missao, quest, objetivo, tarefa, recompensa, diário, journal

## 1. A missão
1. {abrir:Telas} › aba **Missões** › **+ Missão nova**.
2. Nome e o que o jogador lê.
3. **+ Objetivo**. Cada objetivo mede algo do jogo, sem caixinha:
  - uma **contagem** sobe tanto (a caixinha {caixinha:dado.contar} "lobos" na morte do lobo);
  - um **evento** acontece N vezes;
  - uma **propriedade** compara (madeira ≥ 3);
  - chegar numa **região** ou **perto** de alguém;
  - terminar uma **conversa**;
  - uma caixinha sua diz sim; ou "manual" (uma regra usa {caixinha:mis.cumprir}).
4. Em ordem (um de cada vez) ou todos juntos; objetivos opcionais.
5. **Falha se...**: quem você escolta morreu, o tempo acabou (**Tempo limite**).
6. **Quando acabar, começa**: a próxima missão (correntes).
7. À direita, **Como o jogador vê**.

## 2. Começar
- Numa resposta de conversa: "começar missão" ([[dialogos]]).
- Numa regra: {caixinha:mis.comecar}.

## 3. Recompensa
Regra no Mundo com {caixinha:ev.missao} (quando a missão é concluída) → {caixinha:dado.somar} ouro +50, {caixinha:it.guardar} a espada.

## 4. Na tela
Textos com `{missão}`, `{objetivo}` (com "3/5"), `{objetivos}` e `{missões}`. Avisos "Nova missão", "Missão concluída" e "Missão falhou" aparecem sozinhos (dá para desligar por missão).

{demo:conversa}

## Avançado
- {caixinha:mis.estado}, {caixinha:mis.objetivos}, {caixinha:mis.ativas} para telas e regras suas (um diário).
- O save guarda as missões. A biblioteca leva uma missão com a próxima e as conversas que a usam.
