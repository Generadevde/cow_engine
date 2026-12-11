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

## Testar
**F3** no jogo mostra as áreas de golpe, as trajetórias e os números que mudam. Um mundo "arena" com bonecos é um bom laboratório ([[combate]]).

## Avançado: combos, esquiva, bloqueio
- {caixinha:jog.combo}: a sequência "ataque, ataque, especial" com no máximo tantos segundos entre uma e outra.
- Esquiva e invulnerável: {caixinha:cmb.mudar_por} numa propriedade sua ("invulneravel" por 0,4 s), e a sua regra de dano olha para ela.
- Estados ({caixinha:ctl.mudar_estado}) para "atacando", "atordoado", "bloqueando".
