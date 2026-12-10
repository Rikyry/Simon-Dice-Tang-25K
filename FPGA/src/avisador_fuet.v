// FUET-9018 pasivo. Salidas registradas en contrafase.
// E11 -> 1 kOhm -> piezo -> 1 kOhm -> A10. Sin conexion a GND en el piezo.
// Los dos pines quedan bajos en silencio para evitar tension continua.
module avisador_fuet(
    input wire clk, reset, habilitado,
    input wire [1:0] color, aviso,
    output reg piezo, piezo_b
);
    // Acumulador fraccionario a 50 MHz. Cada unidad equivale a 100 Hz.
    wire [5:0] paso_color = color==0 ? 6'd32 :
                            color==1 ? 6'd36 :
                            color==2 ? 6'd40 : 6'd45;
    // Avisos de interfaz independientes. Derrota, victoria e inicio de turno.
    wire [5:0] paso = aviso==1 ? 6'd23 : aviso==2 ? 6'd42 :
                      aviso==3 ? 6'd18 : paso_color;
    reg [17:0] fase;
    wire [18:0] suma = {1'b0,fase}+{13'd0,paso};
    wire [18:0] resto = suma-19'd250000;
    always @(posedge clk) begin
        if(reset || !habilitado) begin
            fase<=0; piezo<=0; piezo_b<=0;
        end else if(suma>=19'd250000) begin
            fase<=resto[17:0];
            piezo<=~piezo; piezo_b<=piezo;
        end else begin
            fase<=suma[17:0];
            piezo_b<=~piezo;
        end
    end
endmodule
