# Árvore de habilidades
> Pontos de habilidade, requisitos e uma tela com botões que liberam poderes.
@grupo Objetivos
@ordem 9
@palavras árvore de habilidades, talentos, skill tree, nível, experiência, xp, pontos, evoluir, upgrade, liberar

Não existe uma árvore pronta: ela é feita de propriedades, uma tela e regras. Assim cada jogo tem a sua.

## 1. As propriedades
No jogador: `xp`, `nivel`, `pontos`, e uma propriedade sim/não para cada habilidade (`tem_bola_de_fogo`, `tem_pulo_duplo`).

## 2. Ganhar pontos
- {caixinha:ev.mudou} (xp) → se xp ≥ o necessário → {caixinha:dado.somar} nivel +1, pontos +1, e um aviso ({caixinha:ui.aviso}).
- A tabela de quanto xp cada nível pede pode ficar num banco de dados (Lógica › DADOS), lida com {caixinha:banco.valor}.

## 3. A tela da árvore
1. {abrir:Telas} › **+ Tela nova** "Habilidades", marque "Segura os cliques".
2. Um **Botão** para cada habilidade, ligados por **Painéis** finos (as linhas da árvore). Ao clicar: avisa o evento `liberar` com o nome da habilidade.
3. O botão fica diferente quando já tem (**Quando aparece** compara `tem_bola_de_fogo`) ou pulsa quando dá para liberar (Movimento: pulsar quando `pontos` ≥ 1).
4. Uma tecla abre e fecha: {caixinha:ui.alternar}, ou "Tecla de atalho" no botão.

## 4. A regra de liberar
{caixinha:ev.receber} `liberar` → confere pontos e o requisito (tem a de antes?) → {caixinha:dado.somar} pontos −1 → {caixinha:dado.mudar} `tem_bola_de_fogo` = sim.

## 5. Usar a habilidade
Na regra da tecla do poder, antes de usar: {caixinha:dado.ler} `tem_bola_de_fogo` → {caixinha:ctl.se}.

## Avançado
- Habilidades com níveis (1 a 5): um número em vez de sim/não; o dano do poder usa {caixinha:mat.formula} com ele.
- Uma árvore grande: um **componente** para o botão de habilidade (ícone, nome, custo como parâmetros), usado em toda a árvore.
