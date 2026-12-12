# Criar uma habilidade ou poder
> Golpe, bola de fogo, cura, investida: com o formulário rápido ou caixinha por caixinha.
@grupo Objetivos
@ordem 7
@palavras habilidade, poder, magia, feitiço, ataque, golpe, especial, bola de fogo, cura, recarga, mana, cooldown, projétil, investida

## O jeito rápido: ⚡ Poder
1. {abrir:Lógica} › **⚡ Poder**.
2. Tipo: área em volta, golpe na frente (cone), raio em linha, projétil, em si mesmo (melhora ou cura) ou investida.
3. **Quando pode usar**: recarga (segundos) e custo numa propriedade sua (mana, fúria, munição) que precisa ter.
4. **O que faz**: tira (ou soma) de uma propriedade (o dano é "vida −25"; a cura é "vida +25"), alcance, ângulo, largura, só acerta um modelo, empurrão e uma mudança por um tempo (lentidão, força).
5. **Como aparece e soa**: efeito ao usar e no acerto, sons, animação, tremer a tela.
6. **Quem usa**: um modelo e uma tecla (ou uma ação dos Controles). Várias teclas separadas por vírgula viram um combo.
7. Ele monta caixinhas comuns: a caixinha "Poder: <nome>", o projétil (se for), e a regra da tecla. "Em palavras" diz o que o poder faz. Abra e mude à mão quando quiser.

## O jeito livre: caixinha por caixinha
- {caixinha:cmb.pronto}: recarga pronta? (segue por "pode" ou "ainda não").
- {caixinha:cmb.lancar}: um projétil de qualquer modelo (com efeito), com velocidade, gravidade (arco), alcance e "atravessa".
- {caixinha:cmb.area}: quem está num círculo, cone, linha ou quadrado.
- {caixinha:cmb.empurrar}, {caixinha:cmb.mudar_por} (lentidão, veneno, força extra por um tempo), {caixinha:cmb.interromper}, {caixinha:jog.tremer}.
- Eventos: {caixinha:ev.acertar} (no projétil), {caixinha:ev.ser_acertado} (no alvo, com o dono), {caixinha:ev.bater} (na parede ou no chão).
- Depois junte tudo em **Fazer caixinha** ("Bola de fogo") e use em quem quiser.

## Projéteis e coisas que não estão no mundo no começo
Bala, chumbo, flecha, item de baú, loot: tudo que aparece depois se faz igual.
1. **Desenhe** em {abrir:Peças} (um chumbinho: cubinho de 1 ou 2 cm).
2. **O modelo**: {abrir:Lógica} › + em Entidades, Aparência = a peça. **Não ponha no mundo**: ele fica no projeto esperando.
3. **Na hora**: {caixinha:cmb.lancar} (projétil), {caixinha:ent.criar} (o lobo morre e cria a pele; o baú abre e cria a espada) ou direto na mochila, uma tabela com `peca` = o nome da peça (o ícone sai sozinho, veja [[inventario]]).

**Espingarda**: {caixinha:ctl.repetir} 6 vezes → **Lançar**, com a direção = **Para onde olha** mais um desvio de {caixinha:mat.aleatorio}: os chumbos abrem em leque.

**Sem o Lançar, na mão**: {caixinha:ent.criar} o projétil na ponta da arma → {caixinha:fis.impulso} para onde olha (ou {caixinha:esp.mover} a cada quadro) → no modelo dele, {caixinha:ev.bater} ou {caixinha:esp.perto} tira vida → {caixinha:ent.destruir}. Assim dá para bala que quica, que gruda, que se divide. Toda caixinha pronta (Lançar, ⚡ Poder, telas prontas) é feita de caixinhas simples que você também tem.

O visual (fogo, rastro, explosão) é um efeito de {abrir:Efeitos} (do zero com **Vazio**), escolhido em "Como aparece e soa" ou na caixinha.

## Invocar aliados (um portal)
- O portal: um efeito em {abrir:Efeitos} (do Vazio, ou começando de "magia"), com partículas girando e puxando para o meio.
- O aliado: um modelo com peça e uma mente ([[npc]]): inimigo perto → atacar; senão → seguir o líder. {caixinha:ia.escolher_lider} e {caixinha:ia.dar_ordem} fazem o herói ser o líder e o grupo ir atrás.
- A magia: a tecla → {caixinha:fx.mostrar} (o portal na frente) → {caixinha:ctl.esperar} 1 s → {caixinha:ctl.repetir} 3 vezes {caixinha:ent.criar} "Aliado" ali → esperar 30 s → {caixinha:ent.destruir} com um efeito de sumir. Recarga e mana: {caixinha:cmb.pronto} e "Somar" −30 na mana.

## Testar
**F3** no jogo mostra as áreas de golpe, as trajetórias e os números que mudam. Um mundo "arena" com bonecos é um bom laboratório ([[combate]]).

## Avançado: combos, esquiva, bloqueio
- {caixinha:jog.combo}: a sequência "ataque, ataque, especial" com no máximo tantos segundos entre uma e outra.
- Esquiva e invulnerável: {caixinha:cmb.mudar_por} numa propriedade sua ("invulneravel" por 0,4 s), e a sua regra de dano olha para ela.
- Estados ({caixinha:ctl.mudar_estado}) para "atacando", "atordoado", "bloqueando".
