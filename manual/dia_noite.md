# Dia, noite e o relógio do jogo
> A hora passa sozinha e a luz acompanha; quanto dura o dia, a hora de começar, as estações, dormir até de manhã e a iluminação.
@grupo Objetivos
@ordem 21
@palavras dia, noite, hora, relógio, relogio, calendário, calendario, estação, estacao, dormir, amanhecer, anoitecer, luz, iluminação, iluminacao, lampião, tocha, ciclo

## O relógio
A hora passa sozinha no jogo e a luz acompanha: amanhece, o sol anda, a tarde fica quente, a noite escurece. O teste mostra "Dia 1 · 08 h · Primavera" embaixo.

{abrir:Lógica} › no explorador, **Mundo (o jogo todo)** › **Tempo do jogo**:
- **Um dia dura (minutos)**: quantos minutos de verdade dura um dia inteiro (10 é o padrão).
- **Começa às (hora)**: 8 começa de manhã; 20, de noite.
- **Horas num dia**, **Dias por estação** e os nomes das **Estações** (separados por vírgula).

## Nas regras
- {caixinha:tmp.calendario}: o dia, a hora, a estação e o ano de agora.
- {caixinha:ev.nova_hora}, {caixinha:ev.novo_dia}, {caixinha:ev.nova_estacao}: avisam a virada (lojas que fecham à noite, a plantação que cresce por dia, a neve no inverno).
- {caixinha:tmp.ir_hora}: adianta o relógio até a próxima vez que der aquela hora. **Dormir até de manhã**: Ao interagir com a cama → {caixinha:fx.cor_cena} com exposição 0 em 1 s (escurece) → esperar 1 s → "Ir até a hora" 6 → "Cor da cena" com exposição 1 (clareia). As viradas de hora e de dia acontecem; as esperas e os "A cada" não pulam.
- {caixinha:tmp.velocidade}: o jogo inteiro mais lento (0,3: câmera lenta no golpe final) ou mais rápido.
- {caixinha:tmp.passar}: adianta tantas horas (descansar, viajar).
- As mentes ([[ia_decidir]]) leem a hora: o guarda patrulha de dia e dorme de noite.

## As estações
Mude quando quiser em Tempo do jogo. Para a estação mudar o jogo: propriedades no Mundo (`temperatura`, `colheita_aberta`) e uma regra {caixinha:ev.nova_estacao} → {caixinha:tmp.calendario} → {caixinha:ctl.escolher} (Inverno: frio, neve, cor da cena fria). Os climas de cada bioma podem valer **só em algumas estações** ([[geracao]]).

## A iluminação
- {abrir:Mundo} › Ver › **Hora**: o mapa em qualquer hora enquanto você edita.
- **Luz e cor da cena**: exposição, temperatura, saturação, contraste, vinheta, brilho em volta das luzes, **cor da hora** (quente no nascer e no pôr do sol), luz de preenchimento e sombras coloridas.
- Biomas e climas têm luz e névoa próprias ([[geracao]]).
- A propriedade **luz** numa coisa (lampião, fogueira, tocha) ilumina em volta, dentro de casas e cavernas também. Materiais com brilho próprio (chama, cristal) brilham no escuro.
