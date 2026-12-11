# Crafting (receitas)
> Receitas em texto ou num banco de dados, conferir ingredientes, gastar e criar o item.
@grupo Objetivos
@ordem 12
@palavras crafting, receita, fabricar, criar item, ingrediente, forja, bancada, cozinhar, alquimia

## A receita
Uma receita pode ser um texto: `Madeira x2, Pedra`. Ou linhas de um banco de dados (Lógica › DADOS › **+ Banco de dados**), com colunas `resultado`, `ingredientes`, `tempo`.

## As caixinhas
1. {caixinha:it.tem_receita}: tem os ingredientes na lista? Diz o que falta.
2. {caixinha:it.gastar}: gasta (sai por "gastou" ou "falta").
3. {caixinha:it.guardar}: guarda o resultado.

## Uma bancada
- O jogador aperta E na bancada ({caixinha:ev.interagir}) → abre a tela "Bancada" ({caixinha:ui.abrir}).
- A tela lista as receitas (uma grade ligada a uma lista de receitas, ou botões). Clicar avisa o evento `fabricar` com o nome.
- A regra: {caixinha:ev.receber} `fabricar` → {caixinha:banco.linhas} (as receitas com aquele nome) → {caixinha:it.tem_receita} → {caixinha:it.gastar} → {caixinha:ctl.esperar} (o tempo) → {caixinha:it.guardar} → {caixinha:ui.aviso}.

## Avançado
- Receitas que só aparecem depois de aprender: uma propriedade lista `receitas_conhecidas` e {caixinha:col.contem}.
- Qualidade aleatória: {caixinha:mat.sorte} e um campo `qualidade` no item.
