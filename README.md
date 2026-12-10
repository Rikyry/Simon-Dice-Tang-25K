# Simón Dice para Tang Primer 25K

Juego de memoria de Riky Ramos para Sistemas Digitales. La Tang presenta una secuencia de colores en la pantalla redonda GC9A01 de 240 × 240 píxeles. Cada color tiene un tono propio. Repite la secuencia con cuatro pulsadores de 12 mm para superar los 16 niveles.

![Distribución de los cuatro colores y del arte UV en la carcasa](UV/Referencia/Vista_del_montaje.png)

## Descargas

| Para | Archivo |
| --- | --- |
| Grabar el juego en Windows | [Proyecto con el programa compilado y el grabador por lotes](Descargas/Memoria_Crono.zip) |
| Abrir el proyecto en GOWIN IDE | [Memoria_Crono.gprj](FPGA/Memoria_Crono.gprj) |
| Cargar el archivo compilado en GOWIN Programmer | [Memoria_Crono.fs](FPGA/impl/pnr/Memoria_Crono.fs) |
| Imprimir la tapa para la carcasa existente | [Tapa giratoria con tope, 3MF](Carcasa/Tapa/02_Tapa_giro_con_tope.3mf) |
| Comprobar el recorrido de un botón antes de imprimir los cuatro | [Tecla individual, 3MF](Carcasa/Pulsadores/Teclas/Tecla_12mm_libre.3mf) |
| Imprimir los colores y los rótulos de la carcasa | [Arte UV en PNG y SVG](Descargas/UV_Simon_Riky_Ramos.zip) |

## Cómo jugar

Toca un color y suéltalo para empezar. Tras la señal de turno tienes 5 segundos para pulsar el primer color. Cada acierto te da otros 5 segundos. Si te equivocas o se acaba el tiempo, suena la melodía de derrota. Al completar los 16 niveles, suena la de victoria.

| Botón | Posición | Función al mantenerlo pulsado |
| --- | --- | --- |
| Verde | Arriba a la izquierda | 2 s después de perder o ganar para empezar otra partida. |
| Rojo | Arriba a la derecha | 1 s para pausar. La pausa dura 5 s, se activa una vez por partida y termina automáticamente. |
| Amarillo | Abajo a la izquierda | 1 s para repetir la secuencia del nivel. En la portada, entra o sale del diagnóstico. |
| Azul | Abajo a la derecha | 5 s para entrar en reposo. Suelta y vuelve a mantener 5 s para despertar. |

Con la pantalla encendida pero sin imagen, mantén rojo y amarillo juntos durante 2 segundos para reiniciar el controlador de pantalla. El archivo de [asignación de pines](FPGA/src/tang25k.cst) identifica las señales SPI del Dock 60033.

## Grabar en la memoria flash

Extrae el ZIP del juego en Windows, conecta el Dock por USB y ejecuta `Grabar_Flash.cmd` con GOWIN Programmer instalado. La [guía de grabación](FPGA/LEEME.txt) incluye la alternativa desde la interfaz gráfica. Al terminar la verificación, desconecta y vuelve a conectar la placa con los botones sueltos para comprobar el arranque. El programa se conserva al cortar la alimentación. El récord se reinicia al desconectar.

Para compilar, abre el proyecto de la carpeta `FPGA` o ejecuta `gw_sh compilar.tcl` desde allí. Para simular, ejecuta `python sim/verificar.py` desde esa misma carpeta con Python 3 e Icarus Verilog instalados. Consulta los [resultados digitales y la huella SHA-256 del programa](FPGA/Verificacion.txt).

## Carcasa e impresión

Si ya imprimiste la carcasa, conserva la base. La [tapa con tope](Carcasa/Tapa) y las [teclas corregidas](Carcasa/Pulsadores/Teclas) se imprimen por separado. Empieza con una tecla, comprueba el clic y el retorno, y después imprime las otras tres. La variante B tiene la pinza más cerrada para vástagos con menor agarre. Consulta el [montaje de las teclas](Carcasa/Pulsadores/Teclas/Montaje.txt). Para un montaje desde cero, el archivo de la [base con soporte interno](Carcasa/Base_Simon_optimizada.3mf) está en la carpeta de la carcasa.

El arte UV incluye un lienzo de 160 × 160 mm para la carcasa y cuatro círculos de 40,4 mm para las teclas. Imprime a escala 100 %. La [guía de alineación](UV/Instrucciones.txt) indica la posición de cada pieza.

La tabla de inicialización de la pantalla y la biblioteca geométrica conservan sus [créditos de pantalla](FPGA/Creditos.txt) y [licencia de Manifold](Carcasa/CAD/lib/manifold-LICENSE.txt).
