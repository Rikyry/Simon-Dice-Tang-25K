# Generador de la ROM de letras de 5x7. Ejecutar con Python 3.
from pathlib import Path
font={
'A':[14,17,17,31,17,17,17],'B':[30,17,17,30,17,17,30],'C':[15,16,16,16,16,16,15],
'D':[30,17,17,17,17,17,30],'E':[31,16,16,30,16,16,31],'F':[31,16,16,30,16,16,16],
'G':[15,16,16,23,17,17,15],'H':[17,17,17,31,17,17,17],'I':[31,4,4,4,4,4,31],
'J':[7,2,2,2,2,18,12],'K':[17,18,20,24,20,18,17],'L':[16,16,16,16,16,16,31],
'M':[17,27,21,21,17,17,17],'N':[17,25,21,21,19,17,17],'O':[14,17,17,17,17,17,14],
'P':[30,17,17,30,16,16,16],'Q':[14,17,17,17,21,18,13],'R':[30,17,17,30,20,18,17],
'S':[15,16,16,14,1,1,30],'T':[31,4,4,4,4,4,4],'U':[17,17,17,17,17,17,14],
'V':[17,17,17,17,17,10,4],'W':[17,17,17,21,21,27,17],'X':[17,17,10,4,10,17,17],
'Y':[17,17,10,4,4,4,4],'Z':[31,1,2,4,8,16,31],'2':[14,17,1,2,4,8,31],
'1':[4,12,4,4,4,4,14],'5':[31,16,16,30,1,1,30],' ':[0]*7,'É':[2,4,31,16,30,16,31]}
words=['','MIRA','TURNO','BIEN','PERDISTE','GANASTE','APAGAR','SUELTA','MEMORIA',
       'PULSA','NIVEL','REINICIAR','MANTÉN VERDE 2 S','MANTÉN AZUL 5 S','PARA CANCELAR','AZUL 5 S',
       'MEJOR','PAUSA','SIGUE EN','SEGUNDOS','AMARILLO 1 S','UNA POR PARTIDA',
       'BOTONES','TOCA','VERDE','ROJO','AMARILLO','AZUL',
       'ERA VERDE','ERA ROJO','ERA AMARILLO','ERA AZUL','SALIR','TEST','SIN TIEMPO','S']
out=['    function [94:0] glifo;',
     '        input [5:0] codigo;','        input [2:0] fila;',
     '        begin','            case ({codigo,fila})']
for i,txt in enumerate(words):
    if not i: continue
    out.append('                // '+txt)
    for y in range(7):
        row='0'.join(format(font[c][y],'05b') for c in txt)
        assert len(row)<=95
        out.append("                9'd%d: glifo=95'b%s;"%(i*8+y,row.ljust(95,'0')))
out+=['                default: glifo=0;','            endcase','        end','    endfunction']
target=Path(__file__).resolve().parents[1]/'src/tablero.v'
src=target.read_text(encoding='utf8')
ini=src.index('    // INICIO DE ROM')+len('    // INICIO DE ROM')
fin=src.index('    // FIN DE ROM')
target.write_text(src[:ini]+'\n'+'\n'.join(out)+'\n'+src[fin:],encoding='utf8')
