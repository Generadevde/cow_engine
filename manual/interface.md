# Fazer a interface: HUD, menus e janelas
> Telas com textos, barras, botões, grades e letras, presas aos cantos, que mostram propriedades e reagem a cliques.
@grupo Objetivos
@ordem 19
@palavras interface, hud, menu, tela, botão, barra, texto, janela, ui, pausa, título, componente, camada, mapa, minimapa, tabela, colunas, ranking, comércio, loja, lista

## Uma tela
1. {abrir:Telas} › **+ Tela nova**.
2. Elementos: **Texto**, **Barra**, **Botão**, **Painel**, **Grade (slots)**, **Letras (ASCII)**, **Efeito (partículas)**, **Mapa**, **Tabela**, **Componente**.
3. Arraste para mover; o quadradinho do canto muda o tamanho; ele encosta nas bordas, no meio e nos outros (linhas-guia). **Âncora**: o canto ou meio ao qual ele fica preso, para funcionar em qualquer tamanho de janela (veja em 16:9, 4:3, 21:9 e celular).
4. **O que ele mostra?**: de quem (o jogador, o Mundo, uma coisa pelo nome, a primeira de um modelo, a coisa onde a tela está), qual propriedade e o máximo. Textos com `{propriedade}`: `Vida: {vida}/{vida_max}`.
5. **Quando aparece**: sempre, quando a propriedade muda (por X segundos), quando compara, quando o texto não está vazio.
6. **Interações**: ao clicar, clique duplo, direito, segurar, passar o mouse: avisar um evento, abrir, fechar ou alternar uma tela, com som. **Tecla de atalho** e **Dica**.
7. **Movimento**: pulsar, piscar, tremer, flutuar, balançar (sempre, quando muda, quando compara). A tela pode entrar surgindo, deslizando ou crescendo.

## Mapa que se desenha sozinho
O elemento **Mapa** desenha o chão do mundo de cima (a cor de cada tipo de chão, mais claro no alto) com `@` em quem ele segue (**De quem**: o jogador, normalmente).
- **Metros**: quanto mundo cabe na largura (0 = o mundo todo, o mapa grande).
- **Gira com a câmera**: desligado, o norte fica em cima.
- **Só o que já foi explorado**: o resto fica escuro até o jogador passar perto (**Vê** metros); o que ele viu vai no save.
- **Marcas**: `Lobo=L:#ff4040, Vila=V:#ffd060, Baú=B` (modelo = letra, e a cor se quiser).
O mapa acompanha o mundo: o que muda no chão aparece nele.

## Tabela com colunas
O elemento **Tabela** mostra uma lista em colunas: comércio, ranking, NPCs, estatísticas.
- **Linhas de**: uma lista (propriedade de alguém, como a mochila), todas as entidades de um modelo ou um banco de dados ([[formatos]]).
- **Colunas**: `Nome=nome, Vida=vida, Ouro=ouro:direita` (título = propriedade; `:direita` ou `:meio` alinha).
- No jogo, clicar no título ordena (de novo, ao contrário), a roda rola e clicar numa linha faz a interação **Ao clicar** (o evento traz o item e a posição).

## Menus
**Tela pronta: menu de pausa** (P abre e fecha, com Continuar, Salvar, Novo jogo e Sair) e **Tela pronta: menu inicial** (abre no começo, com Novo jogo, Continuar e Sair): a tela e as regras dela (no Mundo), para mudar à vontade.

"Segura os cliques" (o jogo não recebe o clique), "Começa aberta (HUD)", "Cancelar fecha esta tela", **"Pausa o jogo enquanto aberta"** (menu, inventário, mapa: o tempo para). Um botão também pode **Pausar ou continuar o jogo**, **Novo jogo** e **Sair do jogo**; nas regras, {caixinha:tmp.pausar_jogo}, {caixinha:tmp.pausado}, {caixinha:jog.novo_jogo} e {caixinha:jog.sair}. Setas e controle andam pelos botões. {caixinha:ui.abrir}, {caixinha:ui.fechar}, {caixinha:ui.alternar}, {caixinha:ui.aberta}.

## Telas em cima das coisas
**No mundo, em cima das entidades**: a vida em cima de cada inimigo, o nome dos NPCs, o ícone de missão.

## Componentes
Uma casa de inventário, uma carta, uma notificação: **+ Componente novo** (ou escolha vários com Shift e **Fazer componente com os escolhidos**). `[nome]` em qualquer texto vira um **parâmetro**. Muda o componente uma vez e muda em todas as telas.

## Camadas
Fundo, HUD, inventário, menus, diálogos, notificações, cinemática: **Camadas** em Telas ("Começar com as comuns"). {caixinha:ui.camada} mostra ou esconde uma camada inteira.

## Problemas da tela
Barra sem propriedade, propriedade que nenhum modelo tem, botão que abre uma tela que não existe, elemento fora da tela: aparecem em português no painel, e clicar escolhe o elemento.

## Avançado
- **Recortado pela caixa de**: uma lista que rola dentro de uma janela, um mapa, um retrato. A roda do mouse rola. {caixinha:ui.deslocar} anda o conteúdo.
- {caixinha:ui.aviso}, {caixinha:ui.numero}, {caixinha:ui.balao}, {caixinha:ui.parametro}.
- Laboratório da tela: um jogador de teste com os valores em controles deslizantes, e **▶ Testar** (em cima da tela) faz os cliques funcionarem ali.
