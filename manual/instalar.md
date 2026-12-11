# Instalar no Linux e atualizar
> Um comando instala o Cow Studio no menu; o botão "Atualizar" traz as versões novas.
@grupo Comece aqui
@ordem 0
@palavras instalar, instalação, linux, mint, atualizar, atualização, versão nova, patch, menu, atalho, desinstalar

## Instalar (uma vez)
1. Abra o **Terminal** (no menu do Linux Mint).
2. Cole esta linha e aperte Enter:
   `wget -qO- https://raw.githubusercontent.com/Generadevde/cow_engine/main/instalar_linux.sh | bash`
3. Ele baixa o Godot 4.7.2 (o motor por baixo, uns 80 MB, só na primeira vez) e o Cow Studio, e cria o atalho no **menu** (Cow Studio), na **área de trabalho** e o comando `cow-studio`.
4. Não pede senha: fica só no seu usuário, em `~/.local/share/cow-studio`.

Os seus projetos ficam em `Documentos/Cow Studio` e nunca são apagados por instalar ou atualizar.

## Atualizar
1. No Studio, o menu do projeto (em cima, à esquerda) › **Atualizar o Cow Studio**. Ele só usa a internet quando você aperta.
2. Mostra a versão nova e o que mudou. **Atualizar agora** salva o projeto aberto, troca os arquivos do Studio e abre de novo.
3. Deu algo errado na versão nova? **Atualizar** › **Voltar para a** (versão de antes): a anterior fica guardada.

## Avançado
- Rodar o instalador de novo reinstala o Studio do zero (os projetos ficam).
- Se a pasta do Studio for um clone do git, o Atualizar usa `git pull`.
- Desinstalar: apague `~/.local/share/cow-studio`, `~/.local/bin/cow-studio` e `~/.local/share/applications/cow-studio.desktop` (e o atalho da área de trabalho).
