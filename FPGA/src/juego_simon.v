// A cada ronda se conserva el prefijo y se agrega un color.
module juego_simon #(
    parameter LIMITE = 16,        // Entre 1 y 16
    parameter PREPARAR_MS = 550,
    parameter LUZ_MS = 460,
    parameter PAUSA_MS = 250,
    parameter ECO_MS = 200,
    parameter BIEN_MS = 650,
    parameter RESPUESTA_MS = 5000
) (
    input wire clk, reset, tick_ms, listo,
    input wire evento, pausa, reiniciar, repetir, toque_en_curso,
    input wire [1:0] tecla,
    input wire [3:0] pulsados,
    output reg [2:0] mensaje,
    output reg [4:0] ronda,
    output reg luz,
    output reg [1:0] color,
    output wire sonar, fin,
    output wire [1:0] aviso, correcto,
    output wire [4:0] pasos,
    output reg [12:0] respuesta_ms,
    output reg sin_tiempo
);
    localparam INICIO=0, PREPARAR=1, MOSTRAR=2, PAUSA=3, SOLTAR=4,
               RESPONDER=5, ACIERTO=6, PERDIDO=7, GANADO=8, SUELTA_INICIO=9;
    localparam TXT_PULSA=0, TXT_MIRA=1, TXT_TURNO=2, TXT_BIEN=3,
               TXT_FIN=4, TXT_GANASTE=5, TXT_SUELTA=7;

    reg [3:0] estado, indice;
    reg [1:0] patron [0:15];
    reg [15:0] azar;
    reg [15:0] tiempo, eco;
    reg [3:0] pausa_aviso;
    reg [1:0] ultima;
    reg conservar_plazo;
    wire turno = estado==SOLTAR || estado==RESPONDER;
    wire limite = (respuesta_ms==0) || (tick_ms && respuesta_ms==1);
    wire toque_pendiente = estado==RESPONDER && toque_en_curso;
    wire respuesta_valida = estado==RESPONDER && evento;
    wire ultimo = ({1'b0, indice} + 5'd1 == ronda);
    wire vence = tick_ms && (tiempo <= 1);

    // También suena la tecla pulsada al fallar. El inicio no añade un color.
    assign sonar = luz && (pausa_aviso == 0);

    assign fin = estado==PERDIDO || estado==GANADO;
    assign correcto = (estado==PERDIDO) ? patron[indice] : 2'd0;
    assign pasos = (estado==MOSTRAR || estado==PAUSA) ? {1'b0,indice}+5'd1 :
                   (estado==RESPONDER || estado==PERDIDO) ? {1'b0,indice} :
                   (estado==ACIERTO || estado==GANADO) ? ronda : 5'd0;
    // Al terminar se oye el color, una pausa y un solo aviso de estado.
    assign aviso = estado==PERDIDO && tiempo>0 && tiempo<=720 ? 2'd1 :
                   estado==GANADO  && tiempo>0 && tiempo<=350 ? 2'd2 :
                   turno && tiempo!=0 ? 2'd3 : 2'd0;

    always @* begin
        luz = 0;
        color = ultima;
        case (estado)
            INICIO: mensaje = TXT_PULSA;
            SUELTA_INICIO: mensaje = TXT_SUELTA;
            PREPARAR, PAUSA: mensaje = TXT_MIRA;
            MOSTRAR: begin mensaje = TXT_MIRA; luz = 1; color = patron[indice]; end
            RESPONDER, SOLTAR: begin mensaje = TXT_TURNO; luz = (eco != 0); end
            ACIERTO: begin mensaje = TXT_BIEN; luz = (eco != 0); end
            PERDIDO: begin mensaje = TXT_FIN; luz = (eco != 0); end
            GANADO: begin mensaje = TXT_GANASTE; luz = (eco != 0); end
            default: mensaje = TXT_PULSA;
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            estado <= INICIO;
            ronda <= 0;
            indice <= 0;
            tiempo <= 0;
            eco <= 0;
            pausa_aviso <= 0;
            ultima <= 0;
            azar <= 16'hACE1;
            respuesta_ms <= 0;
            conservar_plazo <= 0;
            sin_tiempo <= 0;
        end else if (!pausa) begin
            azar <= {azar[14:0], azar[15] ^ azar[13] ^ azar[12] ^ azar[10]};
            if (tick_ms && tiempo != 0) tiempo <= tiempo - 1'b1;
            if (tick_ms && eco != 0) eco <= eco - 1'b1;
            if (tick_ms && pausa_aviso != 0) pausa_aviso <= pausa_aviso - 1'b1;
            if (tick_ms && turno && respuesta_ms!=0) respuesta_ms <= respuesta_ms-1'b1;
            // El toque confirmado en el ultimo tick gana el desempate.
            if (turno && limite && !respuesta_valida && !toque_pendiente) begin
                estado <= PERDIDO;
                sin_tiempo <= 1;
                eco <= 0;
                pausa_aviso <= 0;
                tiempo <= 720;
            end else if (repetir && !fin && ronda!=0 && estado!=ACIERTO) begin
                // La demostracion no gasta tiempo ni regala un plazo nuevo.
                if (turno) conservar_plazo <= 1;
                estado <= PREPARAR;
                indice <= 0;
                eco <= 0;
                tiempo <= PREPARAR_MS;
                pausa_aviso <= 0;
            end else case (estado)
                INICIO, PERDIDO, GANADO: begin
                    if (listo && ((estado==INICIO && evento) || (fin && reiniciar))) begin
                        ronda <= 1;
                        indice <= 0;
                        patron[0] <= azar[1:0];
                        tiempo <= 0;
                        eco <= 0;
                        pausa_aviso <= 0;
                        respuesta_ms <= 0;
                        conservar_plazo <= 0;
                        sin_tiempo <= 0;
                        estado <= SUELTA_INICIO;
                    end
                end
                SUELTA_INICIO: if (pulsados == 0) begin
                    tiempo <= PREPARAR_MS;
                    estado <= PREPARAR;
                end
                PREPARAR: if (vence) begin
                    indice <= 0;
                    tiempo <= LUZ_MS;
                    estado <= MOSTRAR;
                end
                MOSTRAR: if (vence) begin
                    tiempo <= PAUSA_MS;
                    estado <= PAUSA;
                end
                PAUSA: if (vence) begin
                    if (ultimo) begin
                        indice <= 0;
                        estado <= pulsados==0 ? RESPONDER : SOLTAR;
                        tiempo <= 85;
                        if (!conservar_plazo) respuesta_ms <= RESPUESTA_MS;
                        conservar_plazo <= 0;
                    end else begin
                        indice <= indice + 1'b1;
                        tiempo <= LUZ_MS;
                        estado <= MOSTRAR;
                    end
                end
                // Un contacto de la demostracion nunca cuenta como respuesta.
                // Tambien corre el plazo durante la espera de su liberacion.
                SOLTAR: if (pulsados == 0) estado<=RESPONDER;
                RESPONDER: if (evento) begin
                    tiempo <= 0;
                    ultima <= tecla;
                    // Dos pulsaciones rápidas del mismo color deben oírse por separado.
                    // No se retrasa el registro de la tecla ni el cambio en pantalla.
                    pausa_aviso <= (eco != 0 && ECO_MS > 12) ? 4'd12 : 4'd0;
                    eco <= ECO_MS;
                    if (tecla != patron[indice]) begin
                        tiempo <= ECO_MS + 90 + 720;
                        estado <= PERDIDO;
                    end else if (ultimo) begin
                        tiempo <= (ronda == LIMITE) ? (ECO_MS + 90 + 350) : BIEN_MS;
                        estado <= (ronda == LIMITE) ? GANADO : ACIERTO;
                    end else begin
                        indice <= indice + 1'b1;
                        respuesta_ms <= RESPUESTA_MS;
                    end
                end
                ACIERTO: if (vence) begin
                    patron[ronda[3:0]] <= azar[1:0];
                    ronda <= ronda + 1'b1;
                    indice <= 0;
                    tiempo <= PREPARAR_MS;
                    estado <= PREPARAR;
                end
                default: estado <= INICIO;
            endcase
        end
    end
endmodule
