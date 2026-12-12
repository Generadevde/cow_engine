# Do zero ao jogo exportado
> O caminho inteiro num projeto vazio: peça, personagem, mundo, regra, tela, testar, salvar e exportar.
@grupo Comece aqui
@ordem 2
@palavras novo projeto, vazio, começar do zero, passo a passo, jogo completo, independência, exportar

Este é o caminho completo, sem código e sem internet. Leva uns 30 minutos na primeira vez.

## 1. Projeto novo
1. Em cima, **Novo**. Dê um nome. O Studio cria a pasta e já salva sozinho daqui em diante.
   - **Começar com o básico** (marcado): já vem um herói que anda com W A S D, a câmera seguindo, num chão com árvores e pedras. Aperte **Testar** e jogue; depois troque o que quiser (pule os passos 2 a 4 abaixo, ou faça para aprender).
   - Desmarcado: o projeto vem vazio.
2. Se quiser ver um jogo pronto antes, o projeto de exemplo continua em **Abrir** (pasta `exemplo`).

## 2. Uma peça
1. {abrir:Peças}. **Novo**, escolha o tamanho do cubinho (4 cm dá detalhe; 10 cm é mais rápido).
2. Escolha um MATERIAL (quais letras) e uma TINTA (qual cor) e clique no chão de trabalho para pôr cubinhos. Botão direito tira. **Formas e mudanças…** faz caixas, bolas, cilindros, rochas e ilhas de uma vez.
3. **Salvar** com um nome (por exemplo, `heroi`). Veja [[personagem]].

## 3. O modelo do personagem
1. {abrir:Lógica}. No explorador, o **+** ao lado de **Entidades**; nome "Herói".
2. Em **Aparência**, escolha a peça `heroi`.
3. **+ Propriedade**: `vida` (número, começa com 100), `madeira` (número, 0). Os nomes são seus.

## 4. Andar com o teclado
1. Com o modelo escolhido, o **+** ao lado de **Regras**: o quadro abre com uma regra nova marcada para ele.
2. Ponha {caixinha:ev.quadro} (ou "A cada 0,02 s"), {caixinha:jog.direcao} e {caixinha:esp.mover}: ligue "então" de um no ">" do outro, e "direção" na direção do Mover.
3. Ponha {caixinha:jog.camera} no "Ao nascer" para a câmera seguir quem anda.
4. "Em palavras", à direita, lê a regra como frases: confira se diz o que você quer.

## 5. O mundo
1. {abrir:Mundo}. **Esculpir** sobe morros (botão direito desce), **Pintar o chão** troca grama por terra, areia, água.
2. **Pôr uma coisa**: escolha "Herói" à direita e clique no chão.
3. **Começa aqui** marca este mundo como o do começo do jogo. Veja [[primeiro_mundo]].

## 6. Testar
1. **Testar** (o botão verde, em cima). W A S D andam; Esc para.
2. **F4** abre o painel de teste: pausar, acelerar o tempo, mudar propriedades na hora e ver o que mais gasta. Veja [[f_jogar]].
3. Um problema numa regra aparece em português, com "Abrir a regra onde aconteceu".

## 7. Uma tela
1. {abrir:Telas}. **+ Tela nova**, **Barra**, e em "O que ele mostra?": de quem = o jogador, propriedade `vida`, máximo 100.
2. Marque "Começa aberta (HUD)". No Testar, a barra já aparece. Veja [[interface]].

## 8. Som, efeitos, animação, inimigos, conversas
Cada um tem a sua página por objetivo: [[sons_musica]], [[efeitos_visuais]], [[personagem]], [[combate]], [[npc]], [[dialogos]], [[missoes]].

## 9. Salvar e exportar
1. Ctrl + S (ou espere: salva sozinho).
2. **Exportar o jogo** (no menu do projeto, em cima à esquerda) faz a pasta do jogo em `Documentos/Cow Studio/exportados/<jogo>/`, com o jogo, o motor, o programa e os atalhos `jogar.sh` e `jogar.bat`. Copie a pasta inteira para outro computador do mesmo sistema e jogue, sem instalar nada. Veja [[salvar_exportar]].

## O que precisa de alguma coisa de fora
Nada. Peças, sons, músicas, efeitos, telas, lógica, testar e exportar são feitos aqui dentro, sem internet. Só o jogo num **arquivo único** (em vez da pasta) precisa dos modelos de exportação do Godot, e isso é opcional.
