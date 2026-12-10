// Ensayo de mandos con contactos activos a nivel bajo y antirrebote real.
// El bus y el reinicio fisico del panel se comprueban aparte en tb_lcd.
module tb_plus;
    reg clk=0;
    always #1 clk=~clk;
    reg [3:0] btn=15;
    wire a,b;
    simon_top #(.CICLOS_MS(4)) t(.clk(clk),.btn_n(btn),.piezo(a),.piezo_b(b));
    task esperar(input integer ms);
        begin repeat(4*ms) @(negedge clk); end
    endtask
    task tocar(input integer color, input integer ms);
        begin btn=~(4'b1<<color); esperar(ms); btn=15; esperar(25); end
    endtask
    integer rescates=0, jugadas=0, repeticiones=0;
    always @(posedge clk) if(!t.reset) begin
        if(t.recuperar) rescates=rescates+1;
        if(t.evento) jugadas=jugadas+1;
        if(t.repetir) repeticiones=repeticiones+1;
    end
    integer i,base,ticks=0,inicio_pausa,restante;
    always @(posedge clk) if(!t.reset && t.tick_ms) ticks=ticks+1;
    reg [1:0] primero,segundo;
    initial begin
        force t.lista=1'b1;
        force t.tft.estado=5'd8;
        esperar(40);
        tocar(2,1000);
        if(!t.practica || t.ronda!=0 || jugadas!=0) $fatal(1,"Entrada en BOTONES");
        esperar(95);
        for(i=0;i<4;i=i+1) begin
            tocar(i,42);
            if(t.tecla_test!==i[1:0] || t.eco_test==0 || !t.permitir || (a^b)!==1'b1 ||
               t.ronda!=0 || jugadas!=0) $fatal(1,"Lectura de tecla %d en BOTONES",i);
            esperar(330);
            if(t.permitir || a || b) $fatal(1,"Eco sin terminar");
        end
        tocar(2,1050);
        if(t.practica || t.ronda!=0 || jugadas!=0) $fatal(1,"Salida de BOTONES");
        tocar(0,40);
        wait(t.mensaje==2); @(negedge clk);
        if(t.aviso!==3 || !t.permitir) $fatal(1,"Sin aviso al comenzar el turno");
        esperar(84);
        if(t.aviso!=3) $fatal(1,"Aviso corto");
        esperar(2);
        if(t.aviso!=0 || t.permitir) $fatal(1,"Aviso largo");
        tocar(t.juego.patron[0],50);
        wait(t.ronda==2 && t.mensaje==2); @(negedge clk);
        if(t.mejor!=1 || t.pasos!=0) $fatal(1,"Mejor nivel y pasos");
        primero=t.juego.patron[0]; segundo=t.juego.patron[1];
        tocar(primero,45);
        if(t.pasos!=1 || t.juego.indice!=1 || t.aviso!=0) $fatal(1,"Respuesta parcial");
        base=jugadas;
        btn=13; wait(t.pausa_manual); @(negedge clk);
        inicio_pausa=ticks; restante=t.respuesta_ms; btn=15;
        if(t.pausa_ms!=5000 || t.segundos!=5 || !t.pausa_usada) $fatal(1,"Inicio de pausa");
        esperar(120); tocar(1,45); tocar(2,1080);
        if(!t.pausa_manual || t.ronda!=2 || t.pasos!=1 || jugadas!=base ||
           t.permitir || repeticiones || t.respuesta_ms!=restante) $fatal(1,"Pausa interrumpida");
        wait(t.pausa_ms==120); @(negedge clk); btn=13;
        wait(!t.pausa_manual); @(negedge clk);
        if(ticks-inicio_pausa!=5000 || t.respuesta_ms!=restante) $fatal(1,"Pausa no dura exactamente 5 s");
        esperar(35); btn=15; esperar(25);
        if(jugadas!=base || t.pasos!=1) $fatal(1,"Tecla de la pausa filtrada al turno");
        tocar(1,1050);
        if(t.pausa_manual || !t.pausa_usada || t.pasos!=1 || jugadas!=base)
            $fatal(1,"Segunda pausa");
        tocar(2,1000);
        if(t.pasos!=0 || t.ronda!=2 || repeticiones!=1 || jugadas!=base) $fatal(1,"Repeticion");
        wait(t.sonar && t.mensaje==1);
        if(t.color!==primero || t.pasos!=1) $fatal(1,"Primer elemento repetido");
        wait(!t.sonar); wait(t.sonar);
        if(t.color!==segundo || t.pasos!=2) $fatal(1,"Segundo elemento repetido");
        wait(t.mensaje==2); @(negedge clk);
        if(t.ronda!=2 || t.pasos!=0 || t.respuesta_ms>=restante-2000)
            $fatal(1,"La repeticion regalo tiempo");
        tocar(primero,45); tocar(segundo,45);
        wait(t.mensaje==2 && t.ronda==3); @(negedge clk);
        if(!t.pausa_usada || t.mejor!=2) $fatal(1,"Pausa repuesta al subir de nivel");
        base=jugadas; tocar(1,1050);
        if(t.pausa_manual || t.pasos!=0 || jugadas!=base) $fatal(1,"Pausa nueva al subir de nivel");
        btn=9; esperar(2150); force t.lista=0; esperar(2100);
        if(rescates!=1 || !t.fin || !t.sin_tiempo || jugadas!=base)
            $fatal(1,"Rescatar TFT o mantener dos teclas congelo el turno");
        btn=15; esperar(40); force t.lista=1;
        tocar(0,2000);
        if(t.fin || t.ronda!=1 || t.mejor!=2 || t.pausa_usada || t.sin_tiempo)
            $fatal(1,"Nueva partida");
        t.juego.patron[0]=1;
        wait(t.mensaje==2 && t.respuesta_ms==170); @(negedge clk);
        tocar(1,235);
        if(t.mensaje!=3 || t.fin || t.sin_tiempo) $fatal(1,"Toque rojo iniciado a tiempo");
        wait(t.mensaje==2 && t.ronda==2); @(negedge clk);
        tocar(1,1020);
        if(!t.pausa_manual) $fatal(1,"No se repuso la pausa al iniciar otra partida");
        wait(!t.pausa_manual); @(negedge clk);
        tocar(3,5000);
        if(!t.dormido || t.mejor!=2 || t.ronda!=0) $fatal(1,"Marca en espera");
        tocar(3,5000);
        if(t.dormido || t.mejor!=2 || t.ronda!=0) $fatal(1,"Marca al despertar");
        $display("OK pausa unica de 5000 ms, reanudacion exacta, toques al limite, repeticion, rescate y reinicio");
        $finish;
    end
    initial begin #900000; $fatal(1,"Tiempo agotado, ronda %d, mensaje %d",t.ronda,t.mensaje); end
endmodule
