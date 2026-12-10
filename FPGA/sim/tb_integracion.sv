// Botones fisicos, juego, avisos y pines. Se comprime el reloj de ms.
// La inicializacion y los pixeles del modulo de pantalla se validan en tb_lcd.
module tb_integracion;
    reg clk=0;
    reg [3:0] btn=15;
    wire ck,mosi,cs,dc,rst,a,b;
    always #1 clk=~clk;
    simon_top #(.CICLOS_MS(64)) t(.clk(clk),.btn_n(btn),.lcd_sck(ck),.lcd_sda(mosi),
        .lcd_cs_n(cs),.lcd_dc(dc),.lcd_rst_n(rst),.piezo(a),.piezo_b(b));
    task esperar(input integer ms);
        begin repeat(ms*64) @(negedge clk); end
    endtask
    task tocar(input integer color);
        begin btn=~(4'b1<<color); esperar(44); btn=15; esperar(21); end
    endtask
    task verificar(input integer color);
        integer i, semiperiodo;
        begin
            case(color)
                0: semiperiodo=7813; 1: semiperiodo=6945;
                2: semiperiodo=6250; default: semiperiodo=5556;
            endcase
            if(t.color!==color[1:0] || !t.sonar) $fatal(1,"Color incorrecto");
            wait(b==1 && a==0);
            @(negedge clk);
            i=1;
            while(!a && i<=semiperiodo+2) begin
                if(b!==1) $fatal(1,"Sin contrafase");
                @(negedge clk); i=i+1;
            end
            if(i!=semiperiodo || {a,b}!==2'b10) $fatal(1,"Color %d, flanco %d",color,i);
        end
    endtask
    integer c;
    initial begin
        force t.lista=1'b0; force t.tft.estado=5'd8;
        btn=7; esperar(50);
        force t.lista=1'b1; esperar(5100);
        if(t.dormido || t.apagando || t.mensaje!=0) $fatal(1,"Azul retenido al arrancar");
        btn=15; esperar(30);
        if(t.mensaje!=0) $fatal(1,"Inicio involuntario al soltar");
        for(c=0;c<4;c=c+1) begin
            if(c==0) tocar(0);
            else begin
                btn=14; esperar(2050); btn=15; esperar(22);
            end
            if(t.ronda!=1) $fatal(1,"Inicio");
            t.juego.patron[0]=c[1:0];
            wait(t.sonar && t.mensaje==1); verificar(c);
            wait(t.mensaje==2);
            fork
                tocar(c);
                begin wait(t.sonar && t.mensaje==3); verificar(c); end
            join
            wait(t.mensaje==2 && t.ronda==2);
            tocar((c+1)%4);
            wait(t.aviso==1); @(negedge clk); @(negedge clk);
            if(!t.fin || (a^b)!==1) $fatal(1,"Derrota sin aviso");
            wait(t.aviso==0); esperar(1);
            if({a,b}!==0) $fatal(1,"Silencio final");
        end
        btn=7; esperar(5100);
        if(!t.dormido || {a,b}!==0 || t.ronda!=0) $fatal(1,"Espera");
        btn=15; esperar(40); btn=7; esperar(5100); btn=15; esperar(100);
        if(t.dormido || t.mensaje!=0 || {a,b}!==0) $fatal(1,"Despertar");
        $display("OK entradas activas bajas, 4 pares de avisos, espera y retorno a inicio");
        $finish;
    end
    initial begin #6000000; $fatal(1,"Tiempo de integracion"); end
endmodule
