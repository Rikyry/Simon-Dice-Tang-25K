// Verifica ambos terminales a 50 MHz y el silencio sin componente continua.
module tb_audio;
    reg clk=0,rst=1,en=0;
    reg [1:0] color=0,aviso=0;
    wire a,b;
    always #10 clk=~clk;
    avisador_fuet dut(.clk(clk),.reset(rst),.habilitado(en),.color(color),.aviso(aviso),
                      .piezo(a),.piezo_b(b));
    task medir(input [1:0] c,input [1:0] estado,input integer hz);
        integer ciclos,flancos,altos,desde,previo,ideal,alto_exacto,k;
        reg ultimo;
        begin
            en=0; @(negedge clk);
            if({a,b}!==0) $fatal(1,"Tension de reposo");
            color=c; aviso=estado; en=1; ultimo=0; flancos=0; altos=0; desde=0;
            for(ciclos=1;ciclos<=500000;ciclos=ciclos+1) begin
                @(negedge clk);
                if((a^b)!==1'b1) $fatal(1,"Salidas no complementarias");
                if(a) altos=altos+1;
                if(ultimo!=a) begin
                    previo=ciclos-desde;
                    if(previo<25000000/hz || previo>25000000/hz+1) $fatal(1,"Semiperiodo");
                    ideal=((flancos+1)*64'd25000000+hz-1)/hz;
                    if(ciclos!=ideal) $fatal(1,"Flanco %d en ciclo %d, esperado %d",flancos,ciclos,ideal);
                    flancos=flancos+1; ultimo=a; desde=ciclos;
                end
            end
            // Para divisores fraccionarios los semiperiodos se redondean a ciclos de reloj.
            alto_exacto=0;
            for(k=1;k<hz/50;k=k+2)
                alto_exacto=alto_exacto+((k+1)*64'd25000000+hz-1)/hz-(k*64'd25000000+hz-1)/hz;
            if(flancos!=hz/50 || altos!=alto_exacto) $fatal(1,"Frecuencia o simetria %d %d",flancos,altos);
            $display("OK %0d Hz, %0d flancos en 10 ms, contrafase",hz,flancos);
            en=0; repeat(5) @(negedge clk);
            if({a,b}!==0) $fatal(1,"No se apago");
        end
    endtask
    initial begin
        repeat(5) @(negedge clk); rst=0;
        medir(0,0,3200); medir(1,0,3600); medir(2,0,4000); medir(3,0,4500);
        medir(0,1,2300); medir(0,2,4200); medir(0,3,1800);
        en=1; repeat(4) @(negedge clk); rst=1; @(negedge clk);
        if({a,b}!==0) $fatal(1,"Reset");
        $finish;
    end
endmodule
