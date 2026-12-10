// Cuatro contactos. Los mandos largos nunca cuentan como un color al soltar.
// Rojo y amarillo se confirman al soltar para distinguir el gesto conjunto.
module gestos(
    input wire clk, reset, tick_ms, listo, pantalla_final, jugando,
    input wire [3:0] pulsados,
    input wire evento_fisico,
    input wire [1:0] tecla_fisica,
    output wire evento, reiniciar, pausa, apagando, repetir, recuperar,
    output wire [1:0] tecla,
    output reg dormido, practica, pausa_usada,
    output wire pausa_manual, toque_en_curso,
    output reg [12:0] pausa_ms,
    output wire [4:0] progreso,
    output wire confirmacion
);
    reg azul, verde, bloqueo;
    reg [12:0] ta;
    reg [10:0] tv, tc;
    reg [7:0] tramo;
    reg [4:0] pasos;
    reg [1:0] especial;
    reg [9:0] ts;
    reg [6:0] confirmar_ms;
    // Un reinicio de la TFT no detiene el reloj ni inhabilita el juego de oido.
    wire activo = !dormido && (listo || jugando || pantalla_final);
    wire nuevo = activo && evento_fisico && !bloqueo && !pausa_manual;
    wire inicia_azul = evento_fisico && tecla_fisica==3 && (activo || dormido);
    wire inicia_verde = nuevo && tecla_fisica==0 && pantalla_final;
    wire sigue_azul = azul && pulsados==4'b1000;
    wire sigue_verde = verde && pulsados==4'b0001 && pantalla_final && activo;
    wire toca_azul = azul && pulsados==0 && ta<13'd650;
    wire combo = pulsados==4'b0110 && !dormido;
    wire inicia_especial = nuevo && !pantalla_final && (tecla_fisica==1 || tecla_fisica==2);
    wire sigue_especial = activo && !pantalla_final &&
          ((especial==1 && pulsados==4'b0010)||(especial==2 && pulsados==4'b0100));
    wire largo = sigue_especial && tick_ms && ts==10'd999;
    wire toque = especial!=0 && pulsados==0 && activo && !bloqueo;
    wire iniciar_pausa = jugando && especial==1 && largo && !pausa_usada && !bloqueo;
    wire cambiar_practica = !jugando && !pantalla_final && especial==2 && largo;
    assign repetir = jugando && largo && especial==2 && !pausa_manual && !bloqueo;
    assign recuperar = combo && listo && activo && !bloqueo && tick_ms && tc==11'd1999;
    assign apagando = sigue_azul && ta>=13'd650 && !dormido;
    assign pausa_manual = pausa_ms!=0;
    assign pausa = !activo || pausa_manual;
    assign reiniciar = sigue_verde && tick_ms && tv==11'd1999;
    assign progreso = apagando || sigue_verde ? pasos : 5'd0;
    assign tecla = toca_azul ? 2'd3 : toque ? especial : tecla_fisica;
    assign evento = activo && !pantalla_final && !pausa_manual && !practica && !bloqueo && !combo &&
                    (toca_azul || toque || (nuevo && tecla_fisica==0));
    // Un toque corto iniciado a tiempo puede confirmarse al soltar. La espera
    // termina en cuanto la tecla pasa a ser un mando largo o se cancela.
    assign toque_en_curso = activo && !practica && !bloqueo && !combo && !pausa_manual &&
             ((nuevo && tecla_fisica!=0) || (sigue_especial && !largo) ||
              (sigue_azul && ta<13'd650) || toque || toca_azul);
    assign confirmacion = confirmar_ms!=0 && activo && !apagando;

    always @(posedge clk) begin
        if(reset) begin
            azul<=0; verde<=0; ta<=0; tv<=0; dormido<=0;
            pasos<=0; tramo<=0;
            especial<=0; ts<=0; pausa_ms<=0; pausa_usada<=0; practica<=0;
            tc<=0; bloqueo<=0; confirmar_ms<=0;
        end else begin
            if(inicia_azul) begin
                azul<=1; ta<=0;
            end else if(!sigue_azul) begin
                azul<=0; ta<=0;
            end else if(tick_ms) begin
                if(ta==13'd4999) begin
                    dormido<=~dormido; azul<=0; ta<=0;
                end else ta<=ta+1'b1;
            end
            if(inicia_verde) begin
                verde<=1; tv<=0;
            end else if(!sigue_verde || reiniciar) begin
                verde<=0; tv<=0;
            end else if(tick_ms) tv<=tv+1'b1;

            if(inicia_especial) begin
                especial<=tecla_fisica; ts<=0;
            end else if(!sigue_especial || largo || combo) begin
                especial<=0; ts<=0;
            end else if(tick_ms) ts<=ts+1'b1;

            // Tras solicitar la recuperacion, esperar la liberacion de ambas
            // teclas. La pantalla acepta la orden al finalizar su trama.
            if(pulsados==0) bloqueo<=0;
            else if(recuperar || pausa_manual || iniciar_pausa) bloqueo<=1;
            if(!combo || !listo || !activo || bloqueo) tc<=0;
            else if(recuperar) tc<=0;
            else if(tick_ms) tc<=tc+1'b1;

            if(!jugando || dormido || reiniciar) begin
                pausa_ms<=0;
                pausa_usada<=0;
            end else if(iniciar_pausa) begin
                pausa_ms<=13'd5000;
                pausa_usada<=1;
            end else if(tick_ms && pausa_manual) begin
                pausa_ms<=pausa_ms-1'b1;
            end
            if(dormido || pantalla_final || reiniciar) practica<=0;
            else if(cambiar_practica) practica<=~practica;
            if(dormido || recuperar || evento) confirmar_ms<=0;
            else if(cambiar_practica || iniciar_pausa || repetir) confirmar_ms<=85;
            else if(tick_ms && confirmar_ms!=0) confirmar_ms<=confirmar_ms-1'b1;

            if(!(sigue_azul || sigue_verde) || inicia_azul || inicia_verde) begin
                pasos<=0; tramo<=0;
            end else if(tick_ms) begin
                if(tramo==(sigue_azul ? 8'd249 : 8'd99)) begin
                    tramo<=0;
                    if(pasos<20) pasos<=pasos+1'b1;
                end else tramo<=tramo+1'b1;
            end
        end
    end
endmodule
