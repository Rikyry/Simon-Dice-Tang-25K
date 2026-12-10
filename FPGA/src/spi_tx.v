// SPI modo 0. Se muestrea MOSI en el flanco ascendente, bit más alto primero.
module spi_tx #(
    parameter MEDIO = 4, MEDIO_LENTO = 16
) (
    input wire clk, reset, valido, es_dato, lento,
    input wire [7:0] octeto,
    output wire libre,
    output reg sck, dc,
    output wire mosi
);
    reg ocupado;
    reg [7:0] registro, divisor, recarga;
    wire [7:0] ajuste = lento ? MEDIO_LENTO-1 : MEDIO-1;
    reg [2:0] bit_actual;
    assign libre = !ocupado;
    assign mosi = registro[7];

    always @(posedge clk) begin
        if (reset) begin
            ocupado <= 0;
            registro <= 0;
            divisor <= 0;
            recarga <= 0;
            bit_actual <= 0;
            sck <= 0;
            dc <= 0;
        end else if (!ocupado) begin
            if (valido) begin
                registro <= octeto;
                dc <= es_dato;
                bit_actual <= 7;
                divisor <= ajuste;
                recarga <= ajuste;
                ocupado <= 1;
            end
        end else if (divisor == 0) begin
            divisor <= recarga;
            sck <= ~sck;
            if (sck) begin
                if (bit_actual == 0) ocupado <= 0;
                else begin
                    bit_actual <= bit_actual - 1'b1;
                    registro <= {registro[6:0], 1'b0};
                end
            end
        end else divisor <= divisor - 1'b1;
    end
endmodule
