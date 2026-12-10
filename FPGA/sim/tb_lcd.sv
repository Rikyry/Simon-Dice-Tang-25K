module tb_lcd;
    reg clk=0, reset=1, dormir=0, recuperar=0;
    reg [2:0] mensaje=0;
    reg [4:0] ronda=0;
    reg luz=0;
    reg [1:0] color=0;
    wire sck,mosi,dc,cs,rst,lista,pitido;
    reg [15:0] inicio[0:57599],mira[0:57599];
    always #1 clk=~clk;
    pantalla #(.MEDIO_SPI(1),.MEDIO_CONFIG(2)) t(.clk(clk),.reset(reset),.tick_ms(1'b1),
        .panel(19'd0),.recuperar(recuperar),.mensaje(mensaje),.ronda(ronda),.luz(luz),.color(color),.dormido(dormir),.progreso(5'd0),
        .lcd_sck(sck),.lcd_sda(mosi),.lcd_dc(dc),.lcd_cs_n(cs),.lcd_rst_n(rst),.lista(lista),.aviso_inicio(pitido));
    integer bits=0,num=0,bytes=0,frames=0,init=0,sw=0,avisos=0,resets=0;
    always @(negedge clk) if(!reset && pitido) begin
        if((frames!=1 && frames!=4) || lista || !cs) $fatal(1,"Pitido de inicio incorrecto");
        avisos=avisos+1;
    end
    always @(negedge rst) if(!reset) resets=resets+1;
    always @(posedge cs) if(!reset && (sck || bits!=0)) $fatal(1,"Trama parcial");
    reg [7:0] registro=0,alto=0,cmd=0;
    reg tipo,datos=0,colmod=0,despierta=0,on=0,off=0,sleep=0;
    reg [15:0] pixel,esperado;
    always @(posedge sck) begin
        if(cs!==0 || rst!==1) $fatal(1,"SPI inactivo");
        if(!bits) tipo=dc;
        if(tipo!==dc) $fatal(1,"DC en mitad de byte");
        registro={registro[6:0],mosi};
        if(bits==7) begin
            bits=0;
            if(^registro===1'bx) $fatal(1,"byte indefinido");
            if(!dc) begin
                cmd=registro; bytes=0;
                if(datos) $fatal(1,"comando a mitad de trama");
                case(cmd)
                    8'h01: sw=sw+1;
                    8'h11: despierta=1;
                    8'h29: begin if(!despierta) $fatal(1,"sin despertar"); on=1; init=init+1; end
                    8'h2C: begin
                        if(!on || !colmod) $fatal(1,"no inicializada");
                        datos=1; num=0;
                    end
                    8'h28: begin off=1; on=0; end
                    8'h10: begin
                        if(!off || frames!=5) $fatal(1,"reposo incorrecto");
                        sleep=1; despierta=0; colmod=0;
                    end
                endcase
            end else if(datos) begin
                if((bytes%2)==0) alto=registro;
                else begin
                    pixel={alto,registro};
                    if(frames==0 || frames==3) begin
                        if(num%240<60) esperado=16'hf800;
                        else if(num%240<120) esperado=16'h07e0;
                        else if(num%240<180) esperado=16'h001f;
                        else esperado=16'hffff;
                    end else esperado=(frames==2 || frames==4)?mira[num]:inicio[num];
                    if(pixel!==esperado) $fatal(1,"Cuadro %d, pixel %d: %h frente a %h",frames,num,pixel,esperado);
                    num=num+1;
                    if(num==57600) begin frames=frames+1; datos=0; end
                end
                bytes=bytes+1;
            end else begin
                if(cmd==8'h3a && registro==8'h05) colmod=1;
                if(cmd==8'h2a || cmd==8'h2b)
                    if(registro!==(bytes==3?8'hef:8'h00)) $fatal(1,"ventana");
                bytes=bytes+1;
            end
        end else bits=bits+1;
    end
    initial begin
        $readmemh("inicio.hex",inicio); $readmemh("mira.hex",mira);
        repeat(4) @(negedge clk); reset=0;
        wait(frames==1 && datos && num==2345); @(negedge clk);
        mensaje=1; ronda=8; luz=1; color=1;
        wait(frames==2 && num==12345); @(negedge clk); recuperar=1;
        @(negedge clk); recuperar=0;
        if(lista) $fatal(1,"Se aceptaron teclas durante la recuperacion");
        wait(frames==5 && lista);
        if(init!=2 || sw!=2 || avisos!=200 || resets!=2) $fatal(1,"Rescate incompleto");
        @(negedge clk); dormir=1;
        wait(sleep && cs); repeat(200) begin
            @(negedge clk);
            if(!cs || lista || sck) $fatal(1,"actividad en reposo");
        end
        dormir=0; mensaje=0; ronda=0; luz=0; color=0;
        wait(frames==6 && lista);
        if(init!=3 || sw!=3 || avisos!=200 || resets!=3) $fatal(1,"Reinicio %d %d %d %d",init,sw,avisos,resets);
        $display("OK SPI, 345600 pixeles, barras RGBW, pitido, portada, rescate a media trama, reposo y reencendido"); $finish;
    end
    initial begin #43000000; $fatal(1,"Tiempo agotado"); end
endmodule
