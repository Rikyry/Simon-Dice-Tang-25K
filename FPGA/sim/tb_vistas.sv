module tb_vistas;
    reg clk=0, luz=0;
    reg [2:0] m=0;
    reg [4:0] n=0,p=0;
    reg [1:0] color=0;
    reg [7:0] x=0,y=0;
    wire [15:0] rgb;
    reg [1:0] modo=0,correcto=0;
    reg [4:0] mejor=0,hechos=0;
    reg [2:0] segundos=0;
    reg usada=0,tarde=0;
    always #1 clk=~clk;
    tablero t(.pausa_usada(usada),.sin_tiempo(tarde),.segundos(segundos),.modo(modo),.mejor(mejor),.pasos(hechos),.correcto(correcto),.clk(clk),.x(x),.y(y),.mensaje(m),.ronda(n),.luz(luz),
              .color_activo(color),.progreso(p),.rgb(rgb));
    task frame(input string nombre, input [2:0] msg, input [4:0] nivel,
        input bit enc, input [1:0] pulsador, input [4:0] pasos);
        integer fd, i;
        begin
            fd=$fopen(nombre,"w");
            if(!fd) $fatal(1,"No se abrio %s",nombre);
            m=msg; n=nivel; luz=enc; color=pulsador; p=pasos;
            for(i=0;i<57603;i=i+1) begin
                x=i%240; y=(i/240)%240;
                @(negedge clk);
                if(i>=3) begin
                    if(^rgb===1'bx) $fatal(1,"RGB desconocido %s %d",nombre,i);
                    $fdisplay(fd,"%04h",rgb);
                end
            end
            $fclose(fd);
        end
    endtask
    initial begin
        @(negedge clk);
        frame("inicio.hex",0,0,0,0,0);
        frame("mira.hex",1,8,1,1,0);
        hechos=7; mejor=11; segundos=5; frame("turno.hex",2,12,0,0,0);
        usada=1; segundos=1; frame("ultimo_segundo.hex",2,12,0,0,0);
        correcto=2; frame("perdiste.hex",4,8,0,0,11);
        tarde=1; frame("sin_tiempo.hex",4,8,0,0,0); tarde=0;
        mejor=16; frame("ganaste.hex",5,16,0,0,0);
        frame("apagar.hex",6,7,0,0,15);
        frame("bien.hex",3,1,1,0,0);
        frame("suelta.hex",7,1,0,0,0);
        modo=1; segundos=3; frame("pausa.hex",2,12,0,0,0);
        modo=2; frame("botones.hex",0,0,1,2,0);
        modo=0; frame("record.hex",0,0,0,0,0);
        $display("OK 13 pantallas de 240 x 240 pixeles");
        $finish;
    end
endmodule
