// Unsigned iterative multiplier. mode: 0=8, 1=16, 2=32, 3=64, 4=128 bits.
// Latency: N clocks for radix-2, N/2+2 clocks for carry-save radix-4.
// done is a one-cycle pulse; product remains valid until the next completion.
// An invalid mode completes immediately with error=1 and product=0.
module integer_multiplier #(
    parameter BITS_PER_CYCLE = 1
) (
    input wire clk,
    input wire reset,
    input wire start,
    input wire [2:0] mode,
    input wire [127:0] operand_a,
    input wire [127:0] operand_b,
    output reg [255:0] product,
    output reg busy,
    output reg done,
    output reg error
);
    reg [255:0] multiplicand;
    // Precompute 3A once at acceptance, then shift it alongside A.
    reg [255:0] triple_multiplicand;
    reg [127:0] multiplier;
    reg [255:0] accumulator;
    reg [255:0] saved_carry;
    reg [1:0] final_phase;
    reg [127:0] final_low;
    reg carry_to_high;
    reg [7:0] cycles_left;
    reg [127:0] selected_a, selected_b;
    reg [7:0] selected_width;
    wire [255:0] addend;
    wire [255:0] next_accumulator;
    wire [255:0] next_saved_carry=((accumulator & addend) |
        (accumulator & saved_carry) | (addend & saved_carry)) << 1;
    wire [128:0] final_low_sum={1'b0,accumulator[127:0]} + {1'b0,saved_carry[127:0]};
    wire [128:0] final_high_sum={1'b0,accumulator[255:128]} +
        {1'b0,saved_carry[255:128]} + {{128{1'b0}},carry_to_high};
    generate
        if (BITS_PER_CYCLE == 2) begin: radix4
            assign addend = multiplier[1:0]==0 ? 256'b0 :
                multiplier[1:0]==1 ? multiplicand :
                multiplier[1:0]==2 ? (multiplicand << 1) :
                triple_multiplicand;
            assign next_accumulator=accumulator ^ addend ^ saved_carry;
        end else begin: radix2
            assign addend = multiplier[0] ? multiplicand : 256'b0;
            assign next_accumulator=accumulator+addend;
        end
    endgenerate

    always @* begin
        selected_a = 0;
        selected_b = 0;
        selected_width = 0;
        case (mode)
            0: begin selected_a = {120'b0, operand_a[7:0]}; selected_b = {120'b0, operand_b[7:0]}; selected_width = 8; end
            1: begin selected_a = {112'b0, operand_a[15:0]}; selected_b = {112'b0, operand_b[15:0]}; selected_width = 16; end
            2: begin selected_a = {96'b0, operand_a[31:0]}; selected_b = {96'b0, operand_b[31:0]}; selected_width = 32; end
            3: begin selected_a = {64'b0, operand_a[63:0]}; selected_b = {64'b0, operand_b[63:0]}; selected_width = 64; end
            4: begin selected_a = operand_a; selected_b = operand_b; selected_width = 128; end
            default: begin end
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            product <= 0;
            multiplicand <= 0;
            triple_multiplicand <= 0;
            multiplier <= 0;
            accumulator <= 0;
            saved_carry <= 0;
            final_phase <= 0;
            final_low <= 0;
            carry_to_high <= 0;
            cycles_left <= 0;
            busy <= 0;
            done <= 0;
            error <= 0;
        end else begin
            done <= 0;
            if (busy) begin
                if (BITS_PER_CYCLE==2 && final_phase==1) begin
                    {carry_to_high,final_low} <= final_low_sum;
                    final_phase <= 2;
                end else if (BITS_PER_CYCLE==2 && final_phase==2) begin
                    product <= {final_high_sum[127:0],final_low};
                    busy <= 0;
                    done <= 1;
                    final_phase <= 0;
                end else begin
                    accumulator <= next_accumulator;
                    saved_carry <= next_saved_carry;
                    multiplicand <= multiplicand << BITS_PER_CYCLE;
                    triple_multiplicand <= triple_multiplicand << BITS_PER_CYCLE;
                    multiplier <= multiplier >> BITS_PER_CYCLE;
                    cycles_left <= cycles_left - 1'b1;
                    if (cycles_left == 1) begin
                        if (BITS_PER_CYCLE==2) final_phase <= 1;
                        else begin
                            product <= next_accumulator;
                            busy <= 0;
                            done <= 1;
                        end
                    end
                end
            end else if (start) begin
                error <= 0;
                if (selected_width == 0) begin
                    product <= 0;
                    error <= 1;
                    done <= 1;
                end else begin
                    multiplicand <= {128'b0, selected_a};
                    triple_multiplicand <= {128'b0,selected_a} + ({128'b0,selected_a} << 1);
                    multiplier <= selected_b;
                    accumulator <= 0;
                    saved_carry <= 0;
                    final_phase <= 0;
                    cycles_left <= BITS_PER_CYCLE==2 ? (selected_width >> 1) : selected_width;
                    busy <= 1;
                end
            end
        end
    end
endmodule
