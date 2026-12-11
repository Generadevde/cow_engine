# Fazer combate
> Vida, dano, barra de vida em cima da cabeça, números que sobem, morrer e voltar.
@grupo Objetivos
@ordem 8
@palavras combate, luta, vida, dano, hp, morrer, morte, inimigo, barra de vida, atacar, matar, chefe

{demo:combate}

![A demonstração: F golpeia o boneco na frente; a vida aparece em cima de cada um](img/combate.png)

## 1. Vida
No modelo (Lógica): **+ Propriedade** `vida` (100) e `vida_max` (100). Nada é fixo: pode ser `hp`, `escudo`, `fôlego`.

## 2. Dano
- Um poder ([[habilidade]]) tira da vida de quem acerta.
- Ou na mão: {caixinha:ev.ser_acertado} → {caixinha:dado.somar} vida −20. "Ao ser acertado" traz o projétil e o dono.
- Ver o número subir: {caixinha:ui.numero} ("−20" vermelho em cima dele).

## 3. Morrer
Regra no modelo: {caixinha:ev.mudou} (vida) → {caixinha:log.comparar} ("depois" ≤ 0) → {caixinha:ctl.se} → {caixinha:fx.mostrar} (fumaça) → {caixinha:ent.destruir}. Para o jogador, em vez de destruir: abrir uma tela "Fim de jogo" ou {caixinha:dado.carregar_jogo}.

## 4. Barra de vida
- No HUD: {abrir:Telas} › Barra › de quem = o jogador, propriedade `vida`, máximo `vida_max`.
- Em cima da cabeça dos inimigos: uma tela com **No mundo, em cima das entidades** ligado, o modelo, a altura; na barra, "De quem" = **A entidade onde a tela está**. "Quando aparece: quando a propriedade muda" mostra só ao levar dano.

## 5. Inimigo que ataca
Uma mente ([[npc]]) com o comportamento "atacar" quando o jogador está perto, e a regra do estado usa o poder dele. Ou mais simples: {caixinha:ev.cada} → {caixinha:esp.mais_perto} (o jogador) → {caixinha:esp.distancia} → se perto, {caixinha:esp.caminhar} e o golpe.

## Avançado
- Tipos de dano, resistências, crítico: propriedades suas e {caixinha:mat.formula} (`dano * (1 - resistencia)`), {caixinha:mat.sorte}.
- Atordoar: {caixinha:ctl.mudar_estado} "atordoado" e {caixinha:cmb.interromper}.
- Paredes que quebram: {caixinha:ev.ser_acertado} na parede.
- Equilibrar: o painel de teste (F4) muda a vida e o dano na hora, sem parar o jogo.
