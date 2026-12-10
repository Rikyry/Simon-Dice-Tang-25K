// La GC9A01 conserva la imagen en su RAM. Se redibuja al cambiar el juego.
module pantalla #(
    parameter MEDIO_SPI = 4, MEDIO_CONFIG = 16
) (
    input wire clk, reset, tick_ms, recuperar,
    input wire [18:0] panel,
    input wire [2:0] mensaje,
    input wire [4:0] ronda,
    input wire luz, dormido,
    input wire [4:0] progreso,
    input wire [1:0] color,
    output wire lcd_sck, lcd_sda, lcd_dc, aviso_inicio,
    output reg lcd_cs_n, lcd_rst_n,
    output wire lista
);
    localparam REINICIAR=0, DESPERTAR=1, INICIALIZAR=2, DEMORA=3,
               CAPTURAR=4, VENTANA=5, ALTO=6, BAJO=7, ESPERAR=8,
               DISPLAY_OFF=9, SLEEP_IN=10, DRENAR=11, REPOSO=12,
               ESTABILIZAR=13, SWRESET=14, ESPERA_SW=15, FIN_TRAMA=16, FRANJAS=17;
    reg [4:0] estado;
    reg [3:0] paso;
    reg muestra;
    reg [10:0] espera_ms, refresco;
    reg [7:0] direccion, x, y, cola_pixel;
    // El primer cuadro no depende de los pulsadores ni del generador de texto.
    wire [15:0] barras = x<60 ? 16'hf800 : x<120 ? 16'h07e0 :
                          x<180 ? 16'h001f : 16'hffff;
    assign aviso_inicio = (estado==FRANJAS && espera_ms>1100);
    reg [34:0] imagen;
    wire [34:0] juego = {panel, progreso, mensaje, ronda, luz, color};
    wire [9:0] instruccion;
    wire [15:0] pixel_juego;
    wire [15:0] pixel=muestra ? barras : pixel_juego;
    wire lento = muestra || (estado!=ALTO && estado!=BAJO);
    wire libre;
    reg pendiente, lista_interna;
    wire reinicio_tft = reset || (pendiente && estado==ESPERAR && libre);
    // Aceptar una orden incluso a mitad de trama. Se termina de enviar el
    // ultimo pixel antes de reiniciar el panel. El juego conserva su memoria.
    assign lista=lista_interna && !pendiente;
    always @(posedge clk) begin
        if(reinicio_tft) pendiente<=0;
        else if(recuperar) pendiente<=1;
    end
    reg enviar, es_dato;
    reg [7:0] octeto;

    // CS y RESET se registran para aislarlos de los cambios de estado.
    // El ultimo bit debe salir completo antes de liberar CS.
    always @(posedge clk) begin
        if(reinicio_tft) begin
            lcd_rst_n<=1;
            lcd_cs_n<=1;
        end else begin
            lcd_rst_n<=(estado!=REINICIAR);
            if(libre) lcd_cs_n<=!enviar;
        end
    end
    tabla_gc9a01 tabla(.direccion(direccion), .dato(instruccion));
    tablero grafico(.clk(clk), .x(x), .y(y), .mensaje(imagen[10:8]),
                    .pausa_usada(imagen[34]),.sin_tiempo(imagen[33]),.segundos(imagen[32:30]),
                    .modo(imagen[29:28]),.mejor(imagen[27:23]),.pasos(imagen[22:18]),
                    .correcto(imagen[17:16]),.ronda(imagen[7:3]), .luz(imagen[2]),
                    .color_activo(imagen[1:0]), .progreso(imagen[15:11]), .rgb(pixel_juego));
    spi_tx #(.MEDIO(MEDIO_SPI),.MEDIO_LENTO(MEDIO_CONFIG)) emisor(
        .clk(clk), .reset(reinicio_tft), .valido(enviar), .es_dato(es_dato), .lento(lento),
        .octeto(octeto), .libre(libre), .sck(lcd_sck), .dc(lcd_dc), .mosi(lcd_sda)
    );

    always @* begin
        enviar = 0;
        es_dato = 0;
        octeto = 0;
        case (estado)
            INICIALIZAR: begin
                enviar = !instruccion[9];
                es_dato = instruccion[8];
                octeto = instruccion[7:0];
            end
            SWRESET: begin enviar=1; octeto=8'h01; end
            DISPLAY_OFF: begin enviar=1; octeto=8'h28; end
            SLEEP_IN: begin enviar=1; octeto=8'h10; end
            VENTANA: begin
                enviar = 1;
                case (paso)
                    0: octeto = 8'h2A;   // Columnas 0..239
                    5: octeto = 8'h2B;   // Filas 0..239
                    10: octeto = 8'h2C;  // Escritura de píxeles RGB565
                    4, 9: begin es_dato = 1; octeto = 8'd239; end
                    default: begin es_dato = 1; octeto = 0; end
                endcase
            end
            ALTO: begin enviar = 1; es_dato = 1; octeto = pixel[15:8]; end
            BAJO: begin enviar = 1; es_dato = 1; octeto = cola_pixel; end
            default: enviar = 0;
        endcase
    end

    always @(posedge clk) begin
        if (reinicio_tft) begin
            estado <= ESTABILIZAR;
            espera_ms <= 160;
            muestra <= 1;
            refresco <= 0;
            lista_interna <= 0;
            direccion <= 0;
            imagen <= 0;
            x <= 0;
            y <= 0;
            paso <= 0;
            cola_pixel <= 0;
        end else case (estado)
            ESTABILIZAR, REINICIAR, DESPERTAR, DEMORA, ESPERA_SW: if (tick_ms && libre) begin
                if (espera_ms > 1) espera_ms <= espera_ms - 1'b1;
                else if(estado==ESTABILIZAR) begin
                    estado<=REINICIAR; espera_ms<=50;
                end else if (estado==REINICIAR) begin
                    estado<=DESPERTAR; espera_ms<=180;
                end else if(estado==DESPERTAR) estado<=SWRESET;
                else estado<=INICIALIZAR;
            end
            SWRESET: if(libre) begin estado<=ESPERA_SW; espera_ms<=160; end
            INICIALIZAR: if (libre) begin
                direccion <= direccion + 1'b1;
                case (instruccion[9:8])
                    2'b10: begin espera_ms <= {3'b000,instruccion[7:0]}; estado <= DEMORA; end
                    2'b11: estado <= CAPTURAR;
                    default: estado <= INICIALIZAR;
                endcase
            end
            CAPTURAR: begin
                imagen <= juego;
                x <= 0;
                y <= 0;
                paso <= 0;
                estado <= VENTANA;
            end
            VENTANA: if (libre) begin
                if (paso == 10) estado <= ALTO;
                else paso <= paso + 1'b1;
            end
            ALTO: if (libre) begin
                cola_pixel <= pixel[7:0];
                estado <= BAJO;
            end
            BAJO: if (libre) begin
                if (x == 239) begin
                    x <= 0;
                    if (y == 239) begin
                        estado <= FIN_TRAMA;
                    end else begin
                        y <= y + 1'b1;
                        estado <= ALTO;
                    end
                end else begin
                    x <= x + 1'b1;
                    estado <= ALTO;
                end
            end
            FIN_TRAMA: if(libre) begin
                if(muestra) begin
                    espera_ms<=1200;
                    estado<=FRANJAS;
                end else begin
                    lista_interna<=1;
                    refresco<=0;
                    estado<=ESPERAR;
                end
            end
            FRANJAS: if(tick_ms) begin
                if(espera_ms>1) espera_ms<=espera_ms-1'b1;
                else begin
                    muestra<=0;
                    estado<=CAPTURAR;
                end
            end
            // En portada se vuelve a enviar la imagen cada dos segundos.
            // La interfaz de siete pines no devuelve confirmacion de recepcion.
            ESPERAR: begin
                if (dormido && libre) begin
                    lista_interna <= 0;
                    estado <= DISPLAY_OFF;
                end else if (!dormido && (juego!=imagen || refresco>=2000)) estado<=CAPTURAR;
                else if(tick_ms && mensaje==0) refresco<=refresco+1'b1;
            end
            DISPLAY_OFF: if (libre) estado <= SLEEP_IN;
            SLEEP_IN: if (libre) estado <= DRENAR;
            DRENAR: if (libre) begin
                espera_ms <= 150;
                estado <= REPOSO;
            end
            REPOSO: if (tick_ms) begin
                if (espera_ms!=0) espera_ms <= espera_ms - 1'b1;
                else if (!dormido) begin
                    estado <= REINICIAR;
                    espera_ms <= 50;
                    direccion <= 0;
                    paso <= 0;
                    imagen <= 0;
                    x <= 0;
                    y <= 0;
                end
            end
            default: estado <= REINICIAR;
        endcase
    end
endmodule
