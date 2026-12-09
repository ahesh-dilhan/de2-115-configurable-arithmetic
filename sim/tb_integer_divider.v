`timescale 1ns/1ps
module tb_integer_divider;
    reg clk=0;
    always #5 clk=~clk;
    reg reset=1, start=0;
    reg [2:0] mode=0;
    reg [127:0] dividend=0, divisor=0;
    wire [127:0] quotient, remainder;
    wire busy, done, error, divide_by_zero;
    integer checks=0, m, j;
    reg [127:0] mask;
`ifdef NONRESTORING
    integer_divider_nonrestoring dut(clk,reset,start,mode,dividend,divisor,
`else
    integer_divider dut(clk,reset,start,mode,dividend,divisor,
`endif
        quotient,remainder,busy,done,error,divide_by_zero);
    task check_division;
        input [2:0] test_mode;
        input [127:0] a,b;
        reg [127:0] local_mask, aa, bb, expected_q, expected_r;
        integer width, elapsed;
        begin
            width=8 << test_mode;
            local_mask={128{1'b1}} >> (128-width);
            aa=a & local_mask; bb=b & local_mask;
            expected_q=0; expected_r=0;
            if (test_mode<5 && bb!=0) begin
                expected_q=aa/bb; expected_r=aa%bb;
            end
            @(negedge clk); mode=test_mode; dividend=a; divisor=b; start=1;
            @(posedge clk); #1;
            if (test_mode>=5 || bb==0) begin
                if (!done || !error || busy || quotient!==0 || remainder!==0 ||
                    divide_by_zero !== (test_mode<5 && bb==0))
                    $fatal(1,"Error handling failed, mode=%0d",test_mode);
                @(negedge clk); start=0;
            end else begin
                if (!busy || done || error || divide_by_zero) $fatal(1,"Start failed");
                @(negedge clk);
                // Input changes and new starts while busy must be ignored.
                start=1; mode=7; dividend=~a; divisor=0;
                elapsed=0;
                while (!done && elapsed<=width) begin
                    @(posedge clk); #1; elapsed=elapsed+1;
                end
                if (!done || busy || error || divide_by_zero || elapsed!=width ||
                    quotient!==expected_q || remainder!==expected_r)
                    $fatal(1,"mode=%0d cycles=%0d q=%h expected=%h r=%h expected=%h",
                        test_mode,elapsed,quotient,expected_q,remainder,expected_r);
                @(negedge clk); start=0;
            end
            @(posedge clk); #1;
            if (done || quotient!==expected_q || remainder!==expected_r)
                $fatal(1,"Output hold / done pulse failed");
            checks=checks+1;
        end
    endtask
    initial begin
        repeat(3) @(negedge clk);
        reset=0;
        for(m=0;m<5;m=m+1) begin
            mask={128{1'b1}} >> (128-(8 << m));
            check_division(m,0,1);
            check_division(m,mask,1);
            check_division(m,mask,mask);
            check_division(m,1,mask);
            check_division(m,mask,3);
            check_division(m,mask,0);
            check_division(m,mask,(~mask));
            check_division(m,128'h80000000000000008000000080008080,2);
            for(j=0;j<80;j=j+1) begin
                check_division(m,{$random,$random,$random,$random},
                    {$random,$random,$random,$random} | 128'b1);
                // Small divisors exercise many set quotient bits.
                check_division(m,{$random,$random,$random,$random},(j%255)+1);
            end
        end
        for(m=5;m<8;m=m+1) check_division(m,123,7);
        @(negedge clk); mode=4; dividend=123; divisor=7; start=1;
        @(negedge clk); start=0;
        repeat(4) @(negedge clk);
        reset=1;
        @(posedge clk); #1;
        if(busy || done || error || divide_by_zero || quotient!==0 || remainder!==0)
            $fatal(1,"Reset abort failed");
        @(negedge clk); reset=0;
        check_division(0,123,7);
        $display("PASS: %0d division/mode checks plus reset-abort check",checks);
        $finish;
    end
    initial begin #2000000; $fatal(1,"Simulation timeout"); end
endmodule
