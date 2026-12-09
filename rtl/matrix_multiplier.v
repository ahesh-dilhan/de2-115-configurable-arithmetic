// Sequential unsigned matrix engine, runtime 3x3 / 5x5 / 7x7.
// Matrices are packed row-major in addresses 0..N*N-1.
// Write all active A and B elements while idle before pulsing start.
// matrix_mode: 0=3, 1=5, 2=7; all other values are errors.
// Element width is a compile-time parameter: 8,16,32,64,128 supported.
module matrix_multiplier #(
    parameter ELEMENT_WIDTH = 16,
    parameter RESULT_WIDTH = 2*ELEMENT_WIDTH+3
) (
    input wire clk, reset, start,
    input wire [1:0] matrix_mode,
    input wire write_enable, write_matrix_b,
    input wire [5:0] write_address,
    input wire [ELEMENT_WIDTH-1:0] write_data,
    input wire [5:0] read_address,
    output wire [RESULT_WIDTH-1:0] read_data,
    output reg busy, done, error
);
    localparam IDLE=0, LAUNCH=1, WAIT_PRODUCT=2;
    localparam [2:0] MULT_MODE = ELEMENT_WIDTH==8 ? 3'd0 :
        ELEMENT_WIDTH==16 ? 3'd1 : ELEMENT_WIDTH==32 ? 3'd2 :
        ELEMENT_WIDTH==64 ? 3'd3 : 3'd4;
    reg [1:0] state;
    reg [ELEMENT_WIDTH-1:0] matrix_a[0:48];
    reg [ELEMENT_WIDTH-1:0] matrix_b[0:48];
    reg [RESULT_WIDTH-1:0] matrix_c[0:48];
    reg [RESULT_WIDTH-1:0] sum;
    reg [3:0] dimension, row, column, inner;
    reg [5:0] row_base, a_address, b_address, output_address;
    wire [127:0] mult_a={{(128-ELEMENT_WIDTH){1'b0}},matrix_a[a_address]};
    wire [127:0] mult_b={{(128-ELEMENT_WIDTH){1'b0}},matrix_b[b_address]};
    wire [255:0] product;
    wire mult_done;
    wire [RESULT_WIDTH-1:0] next_sum = sum + {3'b0,product[2*ELEMENT_WIDTH-1:0]};
    integer i;

    assign read_data=(read_address<49) ? matrix_c[read_address] : {RESULT_WIDTH{1'b0}};
    integer_multiplier arithmetic (
        .clk(clk),.reset(reset),.start(state==LAUNCH),.mode(MULT_MODE),
        .operand_a(mult_a),.operand_b(mult_b),.product(product),
        .busy(),.done(mult_done),.error()
    );
    always @(posedge clk) begin
        if (reset) begin
            state<=IDLE; busy<=0; done<=0; error<=0;
            sum<=0; dimension<=0; row<=0; column<=0; inner<=0;
            row_base<=0; a_address<=0; b_address<=0; output_address<=0;
            for(i=0;i<49;i=i+1) begin
                matrix_a[i]<=0; matrix_b[i]<=0; matrix_c[i]<=0;
            end
        end else begin
            done<=0;
            if (!busy && !start && write_enable && write_address<49) begin
                if (write_matrix_b) matrix_b[write_address]<=write_data;
                else matrix_a[write_address]<=write_data;
            end
            case(state)
                IDLE: if(start) begin
                    error<=0;
                    if(matrix_mode==3) begin
                        done<=1; error<=1;
                    end else begin
                        case(matrix_mode)
                            0: dimension<=3;
                            1: dimension<=5;
                            2: dimension<=7;
                        endcase
                        row<=0; column<=0; inner<=0; sum<=0;
                        row_base<=0; a_address<=0; b_address<=0; output_address<=0;
                        busy<=1; state<=LAUNCH;
                    end
                end
                LAUNCH: state<=WAIT_PRODUCT;
                WAIT_PRODUCT: if(mult_done) begin
                    if(inner==dimension-1'b1) begin
                        matrix_c[output_address]<=next_sum;
                        sum<=0; inner<=0;
                        if(column==dimension-1'b1 && row==dimension-1'b1) begin
                            busy<=0; done<=1; state<=IDLE;
                        end else begin
                            output_address<=output_address+1'b1;
                            if(column==dimension-1'b1) begin
                                row<=row+1'b1; column<=0;
                                row_base<=row_base+dimension;
                                a_address<=row_base+dimension; b_address<=0;
                            end else begin
                                column<=column+1'b1;
                                a_address<=row_base; b_address<=column+1'b1;
                            end
                            state<=LAUNCH;
                        end
                    end else begin
                        sum<=next_sum; inner<=inner+1'b1;
                        a_address<=a_address+1'b1;
                        b_address<=b_address+dimension;
                        state<=LAUNCH;
                    end
                end
                default: begin state<=IDLE; busy<=0; error<=1; done<=1; end
            endcase
        end
    end
endmodule
