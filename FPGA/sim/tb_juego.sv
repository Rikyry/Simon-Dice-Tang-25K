module tb_juego;
    reg clk=0,rst=1,lista=1;
    always #1 clk=~clk;
    reg [1:0] div=0;
    always @(posedge clk) div<=div+1'b1;
    wire ms=(div==3);
    reg [3:0] raw=15;
    wire [3:0] botones_p;
    wire [1:0] tecla_f,tecla,color,aviso;
    wire evento_f,evento,reinicio,pausa,apagando,dormido,luz,sonar,fin,repetir;
    wire [2:0] mensaje;
    wire toque_en_curso;
    wire [4:0] nivel,barra;
    botones b(.clk(clk),.reset(rst),.tick_ms(ms),.botones_n(raw),
        .pulsados(botones_p),.evento(evento_f),.color(tecla_f));
    gestos g(.jugando(nivel!=0 && !fin),.repetir(repetir),.toque_en_curso(toque_en_curso),.clk(clk),.reset(rst),.tick_ms(ms),.listo(lista),.pantalla_final(fin),
        .pulsados(botones_p),.evento_fisico(evento_f),.tecla_fisica(tecla_f),.evento(evento),
        .tecla(tecla),.reiniciar(reinicio),.pausa(pausa),.apagando(apagando),
        .dormido(dormido),.progreso(barra));
    juego_simon #(.PREPARAR_MS(12),.LUZ_MS(25),.PAUSA_MS(8),.ECO_MS(18),.BIEN_MS(45))
        j(.repetir(repetir),.toque_en_curso(toque_en_curso),.clk(clk),.reset(rst||dormido),.tick_ms(ms),.listo(lista),.evento(evento),
          .pausa(pausa),.reiniciar(reinicio),.tecla(tecla),.pulsados(botones_p),
          .mensaje(mensaje),.ronda(nivel),.luz(luz),.color(color),.sonar(sonar),.fin(fin),.aviso(aviso));
    integer pulsos=0,reanuda=0,perdio=0,gano=0;
    always @(posedge clk) if(!rst) begin
        if(evento) pulsos=pulsos+1;
        if(reinicio) reanuda=reanuda+1;
        if(aviso==1 && ms && !pausa) perdio=perdio+1;
        if(aviso==2 && ms && !pausa) gano=gano+1;
        if(sonar && aviso!=0) $fatal(1,"Avisos solapados");
        if(sonar && !luz) $fatal(1,"Aviso fuera del color");
        if(nivel>16) $fatal(1,"Nivel fuera de rango");
    end
    task esperar(input integer t); begin repeat(t*4) @(negedge clk); end endtask
    task pulsar(input integer n,input integer t);
        begin raw=~(4'b0001<<n); esperar(t); raw=15; esperar(21); end
    endtask
    integer n,i,guardado,prev,cuenta;
    reg [1:0] orden[0:15];
    reg [3:0] vistos=0;
    initial begin
        esperar(4); rst=0; esperar(18);
        pulsar(0,6); pulsar(3,9);
        if(mensaje!==0 || pulsos!=0) $fatal(1,"Rebote");
        raw=4'b1100; esperar(70); raw=15; esperar(25);
        if(pulsos!=0) $fatal(1,"Dos botones simultaneos");
        pulsar(3,850);
        if(mensaje!=0 || pulsos!=0 || dormido) $fatal(1,"Cancelar espera");
        pulsar(3,45);
        wait(mensaje==1 && luz); @(negedge clk);
        if(nivel!=1 || pulsos!=1 || !sonar) $fatal(1,"Inicio azul");
        guardado=color;
        wait(mensaje==2); @(negedge clk);
        // El azul debe poder apagar aunque no sea la respuesta correcta.
        prev=pulsos; raw=7; esperar(1018);
        if(!apagando || barra!=4 || pausa || mensaje!=2 || j.respuesta_ms>=4000) $fatal(1,"Barra azul %d",barra);
        raw=15; esperar(22);
        if(mensaje!=2 || pulsos!=prev || dormido || apagando || pausa) $fatal(1,"Azul cancelado");
        // Se fuerza una derrota. Mantener la tecla del error no reinicia.
        pulsar((guardado+1)%4,52);
        if(!fin || mensaje!=4 || nivel!=1) $fatal(1,"Error no detectado");
        esperar(910);
        if(perdio!=720 || gano!=0) $fatal(1,"Duracion derrota %d",perdio);
        pulsar(1,2200); pulsar(2,51); pulsar(3,53); pulsar(0,1999);
        if(!fin || reanuda!=0) $fatal(1,"Reinicio indebido");
        raw=14; wait(g.tv==1000); @(negedge clk);
        if(barra!=10 || mensaje!=4) $fatal(1,"Barra verde");
        wait(g.tv==1999); @(negedge clk);
        if(!fin || reanuda!=0) $fatal(1,"Reinicio prematuro");
        esperar(1);
        if(nivel!=1 || mensaje!=7 || reanuda!=1) $fatal(1,"Umbral 2000 ms");
        esperar(2500);
        if(mensaje!=7 || reanuda!=1 || sonar) $fatal(1,"Reinicio duplicado");
        raw=15;
        // Se responde con lo observado en MIRA, sin leer la memoria del juego.
        for(n=1;n<=16;n=n+1) begin
            for(i=0;i<n;i=i+1) begin
                wait(mensaje==1 && luz); @(negedge clk);
                if(nivel!=n || !sonar) $fatal(1,"Nivel de demostracion");
                if(i<n-1 && orden[i]!==color) $fatal(1,"Cambio de prefijo");
                orden[i]=color; vistos[color]=1;
                wait(!luz); @(negedge clk);
            end
            wait(mensaje==2); @(negedge clk);
            for(i=0;i<n;i=i+1) begin
                prev=pulsos; pulsar(orden[i],39);
                if(pulsos!=prev+1 || color!==orden[i]) $fatal(1,"Color no registrado");
                if(i!=n-1 && mensaje!=2) $fatal(1,"Salida prematura de turno");
            end
            if(n<16 && mensaje!=3) $fatal(1,"No avanza %d %d",n,mensaje);
        end
        if(nivel!=16 || mensaje!=5 || !fin || vistos!=15) $fatal(1,"Victoria o colores %d",vistos);
        esperar(900);
        if(gano!=350) $fatal(1,"Duracion victoria %d",gano);
        pulsar(0,2000); wait(mensaje==2);
        if(reanuda!=2 || nivel!=1) $fatal(1,"Reinicio tras ganar");
        // El propio verde equivocado no debe valer como reinicio.
        @(negedge clk); j.patron[0]=2'd2; raw=14; esperar(2800);
        if(mensaje!=4 || reanuda!=2) $fatal(1,"El error verde se uso para reiniciar");
        raw=15; esperar(25);
        pulsar(3,4999);
        if(dormido || mensaje!=4) $fatal(1,"Apagado prematuro");
        raw=7; wait(g.ta==4999); @(negedge clk);
        if(dormido || barra!=19) $fatal(1,"Antes de 5 s");
        esperar(1);
        if(!dormido) $fatal(1,"No entro en reposo");
        esperar(5900);
        if(!dormido || nivel!=0 || sonar || aviso!=0) $fatal(1,"Repeticion de apagado");
        lista=0; raw=15; esperar(25); pulsar(0,2100); pulsar(3,4999);
        if(!dormido) $fatal(1,"Despertar prematuro");
        pulsar(3,5000);
        if(dormido) $fatal(1,"No desperto en 5 s");
        lista=1; esperar(40);
        if(mensaje!=0 || nivel!=0 || sonar) $fatal(1,"Inicio fantasma");
        $display("OK 16 niveles, 4 colores, derrota/victoria, antirrebote, controles de 2 y 5 segundos");
        $finish;
    end
    initial begin #1200000; $fatal(1,"Tiempo excedido, nivel %d mensaje %d",nivel,mensaje); end
endmodule
