// Board controls documented in README.md. All arithmetic is unsigned.
module de2_115_top #(parameter DEBOUNCE_CYCLES=500000) (
    input wire CLOCK_50,
    input wire [3:0] KEY,
    input wire [17:0] SW,
    output wire [17:0] LEDR,
    output wire [8:0] LEDG,
    output wire [6:0] HEX0,HEX1,HEX2,HEX3,HEX4,HEX5,HEX6,HEX7
);
    reg [1:0] reset_pipe;
    always @(posedge CLOCK_50 or negedge KEY[0]) begin
        if(!KEY[0]) reset_pipe<=2'b11;
        else reset_pipe<={reset_pipe[0],1'b0};
    end
    wire reset=reset_pipe[1];
    reg [17:0] sw_meta,sw;
    always @(posedge CLOCK_50) begin
        if(reset) begin sw_meta<=0; sw<=0; end
        else begin sw_meta<=SW; sw<=sw_meta; end
    end
    wire [3:1] press;
    genvar key_index;
    generate for(key_index=1;key_index<4;key_index=key_index+1) begin: buttons
        button_press #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) debounce(
            CLOCK_50,reset,KEY[key_index],press[key_index]);
    end endgenerate
    reg [127:0] operand_a,operand_b;
    reg [255:0] arithmetic_result;
    reg [2:0] page;
    reg [5:0] load_a,load_b;
    reg ready,last_error,last_divide_by_zero;
    reg [31:0] cycle_count;
    wire [255:0] product;
    wire [127:0] quotient,remainder;
    wire [34:0] matrix_result;
    wire mb,md,me,db,dd,de,dz,xb,xd,xe;
    wire any_busy=mb || db || xb;
    wire start_request=press[2] && !any_busy;
    wire matrix_write=press[1] && sw[17] && !any_busy && !start_request;
    wire [5:0] matrix_write_address=sw[16] ? load_b : load_a;
    integer_multiplier #(.BITS_PER_CYCLE(2)) multiply(
        CLOCK_50,reset,start_request && !sw[17] && !sw[12],sw[15:13],
        operand_a,operand_b,product,mb,md,me);
    integer_divider divide(CLOCK_50,reset,start_request && !sw[17] && sw[12],
        sw[15:13],operand_a,operand_b,quotient,remainder,db,dd,de,dz);
    matrix_multiplier_parallel matrix(
        CLOCK_50,reset,start_request && sw[17],sw[1:0],
        matrix_write,sw[16],matrix_write_address,sw[15:0],sw[5:0],
        matrix_result,xb,xd,xe);
    always @(posedge CLOCK_50) begin
        if(reset) begin
            operand_a<=0; operand_b<=0; arithmetic_result<=0; page<=0;
            load_a<=0; load_b<=0; ready<=0; last_error<=0;
            last_divide_by_zero<=0; cycle_count<=0;
        end else begin
            if(press[1] && !sw[17] && !any_busy && !start_request) begin
                if(sw[16]) operand_b[{sw[11:8],3'b000} +: 8]<=sw[7:0];
                else operand_a[{sw[11:8],3'b000} +: 8]<=sw[7:0];
            end
            if(matrix_write && matrix_write_address<49) begin
                if(sw[16]) load_b<=load_b+1'b1;
                else load_a<=load_a+1'b1;
            end
            if(press[3] && !any_busy) begin
                if(sw[17]) begin load_a<=0; load_b<=0; end
                else page<=page+1'b1;
            end
            if(start_request) begin
                page<=0; ready<=0; last_error<=0; last_divide_by_zero<=0;
                cycle_count<=0;
            end else if(any_busy) cycle_count<=cycle_count+1'b1;
            if(md) begin
                arithmetic_result<=product; ready<=1; last_error<=me;
                last_divide_by_zero<=0;
            end
            if(dd) begin
                arithmetic_result<={quotient,remainder}; ready<=1;
                last_error<=de; last_divide_by_zero<=dz;
            end
            if(xd) begin ready<=1; last_error<=xe; last_divide_by_zero<=0; end
        end
    end
    wire [31:0] arithmetic_page=arithmetic_result[{page,5'b0} +: 32];
    // SW7 selects cycle count display in matrix mode. Arithmetic mode uses KEY3 pages.
    wire [31:0] display_word=sw[17]
        ? (sw[7] ? cycle_count : (sw[6] ? {29'b0,matrix_result[34:32]} : matrix_result[31:0]))
        : arithmetic_page;
    assign LEDR={sw[17:16],7'b0,matrix_write_address,page};
    assign LEDG={4'b0,sw[17],last_divide_by_zero,last_error,ready,any_busy};
    function [6:0] hex_segments;
        input [3:0] digit;
        begin
            case(digit)
                0:hex_segments=7'b1000000; 1:hex_segments=7'b1111001;
                2:hex_segments=7'b0100100; 3:hex_segments=7'b0110000;
                4:hex_segments=7'b0011001; 5:hex_segments=7'b0010010;
                6:hex_segments=7'b0000010; 7:hex_segments=7'b1111000;
                8:hex_segments=7'b0000000; 9:hex_segments=7'b0010000;
                10:hex_segments=7'b0001000; 11:hex_segments=7'b0000011;
                12:hex_segments=7'b1000110; 13:hex_segments=7'b0100001;
                14:hex_segments=7'b0000110; 15:hex_segments=7'b0001110;
            endcase
        end
    endfunction
    assign HEX0=hex_segments(display_word[3:0]);
    assign HEX1=hex_segments(display_word[7:4]);
    assign HEX2=hex_segments(display_word[11:8]);
    assign HEX3=hex_segments(display_word[15:12]);
    assign HEX4=hex_segments(display_word[19:16]);
    assign HEX5=hex_segments(display_word[23:20]);
    assign HEX6=hex_segments(display_word[27:24]);
    assign HEX7=hex_segments(display_word[31:28]);
endmodule
