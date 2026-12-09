// Unsigned radix-2 restoring divider. mode 0..4 selects 8..128 bits.
// Inputs are captured on start while idle. Normal latency: N processing clocks.
// Invalid mode or zero divisor: immediate done/error, zero outputs.
module integer_divider (
    input wire clk, reset, start,
    input wire [2:0] mode,
    input wire [127:0] dividend, divisor,
    output reg [127:0] quotient, remainder,
    output reg busy, done, error, divide_by_zero
);
    reg [127:0] selected_a, selected_b;
    reg [7:0] selected_width;
    reg [127:0] dividend_shift, divisor_work, quotient_work, remainder_work;
    reg [7:0] cycles_left;
    wire [128:0] trial_remainder = {remainder_work, dividend_shift[127]};
    wire can_subtract = trial_remainder >= {1'b0, divisor_work};
    wire [128:0] next_remainder = can_subtract
        ? trial_remainder - {1'b0, divisor_work} : trial_remainder;
    wire [127:0] next_quotient = {quotient_work[126:0], can_subtract};

    always @* begin
        selected_a=0; selected_b=0; selected_width=0;
        case (mode)
            0: begin selected_a={120'b0,dividend[7:0]}; selected_b={120'b0,divisor[7:0]}; selected_width=8; end
            1: begin selected_a={112'b0,dividend[15:0]}; selected_b={112'b0,divisor[15:0]}; selected_width=16; end
            2: begin selected_a={96'b0,dividend[31:0]}; selected_b={96'b0,divisor[31:0]}; selected_width=32; end
            3: begin selected_a={64'b0,dividend[63:0]}; selected_b={64'b0,divisor[63:0]}; selected_width=64; end
            4: begin selected_a=dividend; selected_b=divisor; selected_width=128; end
            default: begin end
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            quotient<=0; remainder<=0; busy<=0; done<=0; error<=0;
            divide_by_zero<=0; dividend_shift<=0; divisor_work<=0;
            quotient_work<=0; remainder_work<=0; cycles_left<=0;
        end else begin
            done<=0;
            if (busy) begin
                dividend_shift<=dividend_shift << 1;
                quotient_work<=next_quotient;
                remainder_work<=next_remainder[127:0];
                cycles_left<=cycles_left-1'b1;
                if (cycles_left==1) begin
                    quotient<=next_quotient;
                    remainder<=next_remainder[127:0];
                    busy<=0; done<=1;
                end
            end else if (start) begin
                error<=0; divide_by_zero<=0;
                if (selected_width==0 || selected_b==0) begin
                    quotient<=0; remainder<=0; done<=1; error<=1;
                    divide_by_zero<=(selected_width!=0 && selected_b==0);
                end else begin
                    dividend_shift<=selected_a << (128-selected_width);
                    divisor_work<=selected_b;
                    quotient_work<=0; remainder_work<=0;
                    cycles_left<=selected_width; busy<=1;
                end
            end
        end
    end
endmodule
