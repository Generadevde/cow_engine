# Salvar o jogo e exportar
> Saves em espaços, configurações, e o jogo pronto para jogar sem o Studio.
@grupo Objetivos
@ordem 16
@palavras salvar, save, carregar, continuar, exportar, publicar, executável, programa, distribuir, configurações, opções

## O projeto (o seu trabalho)
Salva sozinho a cada 20 s; Ctrl + S salva na hora; **Cópias** volta para como estava (uma a cada 5 minutos). Se o Studio fechar sem querer, ele avisa ao abrir de novo. Veja [[f_projeto]].

## O save do jogo (a partida do jogador)
- {caixinha:dado.salvar_jogo} num espaço ("1", "2", "automático") e {caixinha:dado.carregar_jogo}. {caixinha:dado.saves} e {caixinha:dado.save} para montar a sua tela de salvar; {caixinha:dado.apagar_save}.
- Guarda o jogo inteiro: o tempo, todas as coisas com as propriedades, o Mundo, o chão mudado, as telas abertas, a câmera, a música, as missões, os mundos que ficaram para trás.
- {caixinha:ev.carregar}: quando um save é carregado.
- **Configurações** (volume, dificuldade) valem para todos os saves: {caixinha:dado.configurar} e {caixinha:dado.configuracao}.
- Na Lógica › DADOS › "Saves deste projeto": ver e apagar os saves feitos testando.

## Começar de novo e sair
{caixinha:jog.novo_jogo} começa do zero (o mundo inicial, como na primeira vez); {caixinha:jog.sair} fecha o jogo (no Studio, para o teste). Os menus prontos de Telas já usam os dois ([[interface]]).

## Exportar
1. **Exportar o jogo** (no menu do projeto, em cima à esquerda).
2. Sai a pasta `Documentos/Cow Studio/exportados/<jogo>/`, com tudo o que precisa: o jogo, o motor, o programa do Godot e os atalhos `jogar.sh` (Linux) e `jogar.bat` (Windows).
3. **Copie a pasta inteira** para outro computador do mesmo sistema (pendrive, zip) e abra o `jogar`: funciona sem instalar nada.
4. Com os **modelos de exportação do Godot** instalados, sai também o jogo num programa de um arquivo só (opcional).
5. O jogo exportado abre no mundo inicial, com as telas, o zoom e a luz; Esc duas vezes sai. O painel de teste (F4) não vai junto.

## Avançado: limites do save
- Uma regra parada num "Esperar" não continua depois de carregar.
- Animações no meio recomeçam (as que tocam sozinhas voltam sozinhas).
- Os bancos de dados não mudam durante o jogo (o que muda fica nas coisas e no Mundo).
