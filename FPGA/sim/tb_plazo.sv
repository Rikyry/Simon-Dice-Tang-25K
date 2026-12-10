// Un ciclo de este banco representa un milisegundo. La logica de contactos
// y las duraciones reales de los gestos se verifican aparte en tb_plus.
module tb_plazo;
    reg clk=0, reset=1, evento=0, pendiente=0, repetir=0;
    reg [3:0] pulsados=0;
    reg [1:0] tecla=0;
    wire [2:0] mensaje;
    wire [4:0] ronda;
    wire [1:0] aviso;
    wire [12:0] restante;
    wire fin, tarde, luz;
    always #1 clk=~clk;
    juego_simon #(.PREPARAR_MS(2),.LUZ_MS(4),.PAUSA_MS(3),.BIEN_MS(3))
        j(.clk(clk),.reset(reset),.tick_ms(1'b1),.listo(1'b1),.evento(evento),
          .pausa(1'b0),.reiniciar(1'b0),.repetir(repetir),.tecla(tecla),
          .pulsados(pulsados),.toque_en_curso(pendiente),.respuesta_ms(restante),
          .sin_tiempo(tarde),.fin(fin),.aviso(aviso),.ronda(ronda),.mensaje(mensaje),.luz(luz));
    task pasar(input integer ms);
        repeat(ms) @(negedge clk);
    endtask
    task nueva;
        begin
            reset=1; pulsados=0; evento=0; pendiente=0; repetir=0; pasar(2);
            reset=0; evento=1; pasar(1); evento=0;
        end
    endtask
    task responder(input [1:0] color);
        begin tecla=color; evento=1; pasar(1); evento=0; end
    endtask
    task turno(input integer nivel);
        begin
            wait(ronda==nivel && mensaje==2); @(negedge clk);
            if(restante!=5000 || fin) $fatal(1,"Plazo inicial nivel %d",nivel);
        end
    endtask
    initial begin
        nueva; turno(1); pasar(4999);
        if(fin || restante!=1) $fatal(1,"Derrota antes de 5 s");
        pasar(1);
        if(!fin || !tarde || aviso!=1 || luz) $fatal(1,"Inactividad en 5000 ms");
        responder(j.patron[0]);
        if(!fin) $fatal(1,"Acierto despues de perder");
        nueva; turno(1); pasar(4999); responder(j.patron[0]); turno(2);
        pasar(4100); responder(j.patron[0]);
        if(restante!=5000 || j.indice!=1) $fatal(1,"Falta renovar tiempo al acertar");
        pasar(4999); responder(j.patron[1]); turno(3); pasar(1700);
        repetir=1; pasar(1); repetir=0; wait(mensaje==2); @(negedge clk);
        if(restante!=3299 || j.indice!=0) $fatal(1,"Repetir borro el tiempo restante");
        pasar(3298); responder(j.patron[0]+2'd1);
        if(!fin || tarde || !luz) $fatal(1,"Error de color antes del limite");
        nueva; wait(mensaje==1 && luz); @(negedge clk); pulsados=2; pendiente=1;
        turno(1); pasar(5000);
        if(!fin || !tarde) $fatal(1,"Tecla de la demostracion dejo el plazo bloqueado");
        nueva; turno(1); pasar(4970);
        pendiente=1; pasar(100);
        if(fin || restante!=0) $fatal(1,"Corte de un toque iniciado a tiempo");
        pendiente=0; pasar(1);
        if(!fin || !tarde) $fatal(1,"Toque cancelado tras el limite");
        $display("OK vencimiento exacto, ultimo tick, entrada tardia, plazo por acierto, repeticion y teclas retenidas");
        $finish;
    end
    initial begin #200000; $fatal(1,"Tiempo del banco agotado"); end
endmodule
