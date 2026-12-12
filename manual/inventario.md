# Fazer um inventário
> Itens numa lista, uma grade de casas na tela, arrastar entre mochila e baú, pilhas e peso.
@grupo Objetivos
@ordem 11
@palavras ícone, icone, foto do item, desenho do item, inventário, inventario, mochila, item, itens, baú, bau, loja, slot, casa, grade, peso, pilha, equipamento, hotbar

Não há inventário pronto: há ferramentas para montar o seu. Um **item** é uma tabela (`{nome, quantidade, peso, ícone, raridade...}`, os campos são seus) ou uma entidade; a **lista** de itens fica numa propriedade de qualquer coisa: o jogador, um baú, uma loja, uma carroça.

## 1. A lista
No jogador: **+ Propriedade** `mochila`, tipo lista.

## 2. Pegar e usar itens
- {caixinha:it.guardar}: guarda completando pilhas, abrindo casas, respeitando o tamanho da pilha, o número de casas e o peso máximo; diz quanto guardou e quanto sobrou.
- {caixinha:it.tirar}, {caixinha:it.quantos}, {caixinha:it.peso}.
- {caixinha:it.passar}: da mochila para o baú (só o que cabe; o resto volta).
- {caixinha:it.dividir}, {caixinha:it.ordenar} (por qualquer campo), {caixinha:it.filtrar}.
- Pegar do chão: {caixinha:ev.interagir} no item → {caixinha:it.guardar} → {caixinha:ent.destruir}.

## 3. A tela
1. {abrir:Telas} › **+ Tela nova** "Mochila", "Segura os cliques".
2. Elemento **Grade (slots)**: de quem = o jogador, propriedade `mochila`, quantas casas.
3. Marque **Itens podem ser arrastados**: arrastar para outra casa ou outra grade (o baú aberto) passa ou troca. Depois acontece o evento "item arrastado" (e "item solto fora").
4. A casa do seu jeito: um **componente** ([[interface]]) com `[icone]`, `[item]` e `[qtd]`, e a grade usa ele em cada casa.
5. **Tecla de atalho** I no botão, ou {caixinha:ui.alternar} numa regra.

## O ícone de cada item
![A mochila com as fotos das peças: espada deitada, maçã, escudo, coroa, pedras e lenha; a poção usa uma letra](img/icones_inventario.png)

A casinha mostra a **foto da peça** do item, sozinha:
- item que é uma entidade: a peça dela;
- item-tabela: o campo `peca` (o nome da peça) ou o `modelo` (a peça do modelo);
- ou ponha o nome da peça no campo `icone`.

Um `icone` que não é peça (`†`, `ó`) aparece como letra, como antes. Num componente de casinha, um texto só com `[icone]` mostra a foto.

Como a foto sai, você escolhe na peça: {abrir:Peças} › **Ícone no inventário…**
- **Foto automática**: enquadrada sozinha; coisa comprida e fina (espada, cajado) deita na diagonal.
- **Foto do meu jeito**: girar, de cima ou de baixo, aproximar e **deitar na casinha** (ou arraste na foto; a roda aproxima).
- **Desenho meu**: 32 × 32 pontinhos, com lápis, borracha, balde e pegar cor (o botão direito apaga). **Começar da foto** traz a foto para você retocar; **Trazer imagem…** usa um desenho seu de fora.
- **Foto em letras**: com as letras do jogo (sem marcar, sai em formas, que se leem melhor pequenas).

Vale quando a peça é salva. A foto é feita uma vez e guardada; mudou a peça, ela se refaz.

## Equipamentos
São propriedades suas (`mao_direita`, `cabeca`; seis braços = seis propriedades). Para aparecer no corpo: {caixinha:fx.equipar} num encaixe do esqueleto ([[personagem]]).

## Laboratório da tela
Em Telas, "+1 item", "Esvaziar" e "Encher até não caber" testam o inventário cheio, vazio e recebendo itens.

## Avançado
- Itens definidos num banco de dados (Lógica › DADOS: nome, peso, valor, ícone): {caixinha:banco.linha} cria a tabela do item.
- Loja: duas listas e {caixinha:it.passar}, com o preço numa regra.
