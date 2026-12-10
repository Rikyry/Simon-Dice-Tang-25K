// Tang Primer 25K. Reloj de 50 MHz. Los pines coinciden con Memoria_TFT.
module simon_top #(
    parameter CICLOS_MS=50000
)(
    input wire clk,
    input wire [3:0] btn_n,
    output wire lcd_sck, lcd_sda, lcd_cs_n, lcd_dc, lcd_rst_n,
    output wire piezo, piezo_b
);
    reg [4:0] arranque=0;
    always @(posedge clk) if (!arranque[4]) arranque<=arranque+1'b1;
    wire reset=!arranque[4];
    reg [15:0] divisor_ms;
    wire tick_ms=(divisor_ms==CICLOS_MS-1);
    always @(posedge clk) begin
        if(reset || tick_ms) divisor_ms<=0;
        else divisor_ms<=divisor_ms+1'b1;
    end

    wire aviso_inicio, evento_fisico, evento, lista, luz, sonar, fin, pausa, apagando, dormido, reiniciar;
    wire repetir, recuperar, pausa_manual, practica, confirmacion;
    wire pausa_usada, toque_en_curso, sin_tiempo;
    wire [12:0] pausa_ms, respuesta_ms;
    wire [3:0] pulsados;
    wire [1:0] tecla_fisica, tecla, color, aviso, correcto;
    wire [2:0] mensaje;
    wire [4:0] ronda, progreso, pasos;
    wire jugando=ronda!=0 && !fin;
    reg [4:0] mejor;
    reg [8:0] eco_test;
    reg [1:0] tecla_test;
    // El mejor nivel superado pertenece a la sesion, incluso en espera.
    always @(posedge clk) begin
        if(reset) mejor<=0;
        else if((mensaje==3 || mensaje==5) && ronda>mejor) mejor<=ronda;
        if(reset || !practica || !lista || dormido) begin
            eco_test<=0; tecla_test<=0;
        end else if(evento_fisico) begin
            eco_test<=300; tecla_test<=tecla_fisica;
        end else if(tick_ms && eco_test!=0) eco_test<=eco_test-1'b1;
    end
    botones controles(.clk(clk),.reset(reset),.tick_ms(tick_ms),.botones_n(btn_n),
        .pulsados(pulsados),.evento(evento_fisico),.color(tecla_fisica));
    gestos mando(.clk(clk),.reset(reset),.tick_ms(tick_ms),.listo(lista),
        .pantalla_final(fin),.jugando(jugando),.pulsados(pulsados),.evento_fisico(evento_fisico),
        .tecla_fisica(tecla_fisica),.evento(evento),.tecla(tecla),
        .reiniciar(reiniciar),.pausa(pausa),.apagando(apagando),
        .dormido(dormido),.progreso(progreso),.repetir(repetir),.recuperar(recuperar),
        .pausa_manual(pausa_manual),.pausa_usada(pausa_usada),.pausa_ms(pausa_ms),
        .toque_en_curso(toque_en_curso),.practica(practica),.confirmacion(confirmacion));
    juego_simon juego(.clk(clk),.reset(reset || dormido),.tick_ms(tick_ms),.listo(lista || fin),
        .evento(evento),.tecla(tecla),.pulsados(pulsados),.pausa(pausa),.repetir(repetir),
        .reiniciar(reiniciar),.fin(fin),.aviso(aviso),.correcto(correcto),.pasos(pasos),
        .toque_en_curso(toque_en_curso),.respuesta_ms(respuesta_ms),.sin_tiempo(sin_tiempo),
        .mensaje(mensaje),.ronda(ronda),.luz(luz),.color(color),.sonar(sonar));
    wire [1:0] modo=apagando ? 2'd0 : pausa_manual ? 2'd1 : practica ? 2'd2 : 2'd0;
    wire [12:0] restante=pausa_manual ? pausa_ms : (mensaje==2 ? respuesta_ms : 13'd0);
    wire [2:0] segundos=restante>4000 ? 3'd5 : restante>3000 ? 3'd4 :
                        restante>2000 ? 3'd3 : restante>1000 ? 3'd2 :
                        restante!=0   ? 3'd1 : 3'd0;
    wire [18:0] panel={pausa_usada,sin_tiempo,segundos,modo,mejor,pasos,correcto};
    pantalla tft(.clk(clk),.reset(reset),.tick_ms(tick_ms),.recuperar(recuperar),.panel(panel),
        .mensaje(apagando ? 3'd6 : mensaje),.ronda(ronda),
        .luz(practica ? (eco_test!=0) : luz),.color(practica ? tecla_test : color),
        .dormido(dormido),.progreso(progreso),.lista(lista),.aviso_inicio(aviso_inicio),
        .lcd_sck(lcd_sck),.lcd_sda(lcd_sda),.lcd_cs_n(lcd_cs_n),
        .lcd_dc(lcd_dc),.lcd_rst_n(lcd_rst_n));

    wire eco_boton=practica && eco_test!=0;
    wire aviso_portada=aviso_inicio && !jugando && !fin;
    wire [1:0] fuente_color=aviso_portada ? 2'd2 : practica ? tecla_test : color;
    wire [1:0] fuente_aviso=(aviso_portada || eco_boton) ? 2'd0 :
                             confirmacion ? 2'd3 : aviso;
    wire permitir=aviso_portada || ((lista || jugando || fin) && !dormido &&
          (eco_boton || confirmacion || (!pausa && !practica && (sonar || aviso!=0))));
    avisador_fuet avisador(.clk(clk),.reset(reset || (evento && aviso==3)),
        .habilitado(permitir),.color(fuente_color),.aviso(fuente_aviso),
        .piezo(piezo),.piezo_b(piezo_b));
endmodule
