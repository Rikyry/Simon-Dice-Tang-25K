// Cuatro pulsadores normalmente abiertos. El contacto cierra a tierra.
module botones #(
    parameter FILTRO_MS = 15
) (
    input wire clk, reset, tick_ms,
    input wire [3:0] botones_n,
    output reg [3:0] pulsados,
    output reg evento,
    output reg [1:0] color
);
    reg [3:0] meta, sincronizados, candidato;
    reg [7:0] tiempo;

    always @(posedge clk) begin
        if (reset) begin
            meta <= 0;
            sincronizados <= 0;
        end else begin
            meta <= ~botones_n;
            sincronizados <= meta;
        end
    end

    always @(posedge clk) begin
        evento <= 0;
        if (reset) begin
            candidato <= 0;
            pulsados <= 0;
            tiempo <= 0;
            color <= 0;
        end else if (tick_ms) begin
            if (sincronizados != candidato) begin
                candidato <= sincronizados;
                tiempo <= 0;
            end else if (candidato != pulsados) begin
                if (tiempo == FILTRO_MS - 1) begin
                    pulsados <= candidato;
                    tiempo <= 0;
                    // Un gesto comienza con todas las teclas sueltas.
                    if (pulsados == 0) begin
                        case (candidato)
                            4'b0001: begin evento <= 1; color <= 0; end
                            4'b0010: begin evento <= 1; color <= 1; end
                            4'b0100: begin evento <= 1; color <= 2; end
                            4'b1000: begin evento <= 1; color <= 3; end
                            default: evento <= 0;
                        endcase
                    end
                end else tiempo <= tiempo + 1'b1;
            end
        end
    end
endmodule
