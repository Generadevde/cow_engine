# Configurar teclas e ações
> Ações com nome (pular, atacar), teclado, controle de videogame, mouse e combos.
@grupo Objetivos
@ordem 10
@palavras tecla, teclado, controle, joystick, gamepad, mouse, botão, ação, pular, mapear, configurar, combo, analógico

## Ações
1. {abrir:Lógica} › no explorador, **Dados e começo do jogo** › **Controles e física**.
2. **+ Ação**: "pular", "atacar", "inventário". Em cada uma, "+ entrada" espera a próxima tecla, botão do controle ou do mouse.
3. **Teclas de andar** (W A S D ou as setas; o direcional e o analógico esquerdo do controle já vêm), e a **Folga do analógico**.
4. **Gravidade (m/s²)** do mundo.

## Usar nas regras
- {caixinha:ev.tecla} e {caixinha:jog.tecla} aceitam o nome da ação (PULAR) ou uma tecla direta (E, ESPAÇO, CONTROLE A, MOUSE ESQUERDO). Trocar a tecla da ação não mexe nas regras.
- {caixinha:jog.direcao}: a direção de andar (com a força de 0 a 1 no analógico).
- {caixinha:jog.mira}: o analógico direito, ou do personagem até o mouse.
- {caixinha:jog.mouse}: o ponto do mundo debaixo do mouse (em cima da ponte, se ele estiver lá), quem está ali e os botões.
- {caixinha:jog.vibrar} e {caixinha:jog.girar_camera}.

## Combos
{caixinha:jog.combo}: a sequência acabou de ser feita ("ataque, ataque, especial"), com no máximo tantos segundos entre uma e outra; andar no meio não atrapalha. Use depois do {caixinha:ev.tecla} da última.

## Nas telas
Botões têm **Tecla de atalho**. Menus andam com as setas ou o direcional; Enter, Espaço ou A confirmam; Backspace ou B cancelam.
