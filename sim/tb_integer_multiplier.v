`timescale 1ns/1ps
module tb_integer_multiplier;
    parameter STEP = 1;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset = 1, start = 0;
    reg [2:0] mode = 0;
    reg [127:0] operand_a = 0, operand_b = 0;
    wire [255:0] product;
    wire busy, done, error;
    integer checks = 0;
    integer m, j;
    reg [127:0] mask;
    integer_multiplier #(.BITS_PER_CYCLE(STEP)) dut(clk, reset, start, mode, operand_a, operand_b,
                           product, busy, done, error);

    task check_product;
        input [2:0] test_mode;
        input [127:0] a, b;
        reg [127:0] local_mask;
        reg [255:0] expected;
        integer width, elapsed, expected_cycles;
        begin
            width = 8 << test_mode;
            expected_cycles = width/STEP + (STEP==2 ? 2 : 0);
            local_mask = {128{1'b1}} >> (128-width);
            // Reference multiplication is used only in this testbench.
            expected = {128'b0, (a & local_mask)} * {128'b0, (b & local_mask)};
            @(negedge clk);
            mode = test_mode; operand_a = a; operand_b = b; start = 1;
            @(posedge clk); #1;
            if (!busy || done || error) $fatal(1, "Start handshake failed");
            @(negedge clk);
            start = 1; operand_a = ~a; operand_b = ~b; mode = 7;
            elapsed = 0;
            while (!done && elapsed <= expected_cycles) begin
                @(posedge clk); #1;
                elapsed = elapsed + 1;
            end
            if (!done || busy || error || elapsed != expected_cycles || product !== expected)
                $fatal(1, "mode=%0d cycles=%0d result=%h expected=%h", test_mode, elapsed, product, expected);
            @(negedge clk); start=0;
            @(posedge clk); #1;
            if (done || product !== expected) $fatal(1, "Result hold or done pulse failed");
            checks = checks + 1;
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        reset = 0;
        for (m=0; m<5; m=m+1) begin
            mask = {128{1'b1}} >> (128-(8 << m));
            check_product(m, 0, mask);
            check_product(m, 1, mask);
            check_product(m, mask, mask);
            check_product(m, 128'hAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA,
                             128'h55555555555555555555555555555555);
            check_product(m, {128{1'b1}}, {128{1'b1}});
            for (j=0; j<40; j=j+1)
                check_product(m, {$random,$random,$random,$random},
                                 {$random,$random,$random,$random});
        end
        for (m=5; m<8; m=m+1) begin
            @(negedge clk); mode = m; start = 1;
            @(posedge clk); #1;
            if (!done || !error || busy || product !== 0) $fatal(1, "Invalid mode failed");
            @(negedge clk); start = 0;
            @(posedge clk); #1;
            if (done) $fatal(1, "Invalid-mode done did not clear");
            checks = checks + 1;
        end
        // Reset must abort an in-flight operation.
        @(negedge clk); mode=4; operand_a=123; operand_b=456; start=1;
        @(negedge clk); start=0;
        repeat (4) @(negedge clk);
        reset=1;
        @(posedge clk); #1;
        if (busy || done || error || product !== 0) $fatal(1, "Reset failed");
        @(negedge clk); reset=0;
        check_product(0, 12, 13);
        $display("PASS: multiplier step=%0d: %0d multiplication/mode checks plus reset-abort check", STEP, checks);
        $finish;
    end
    initial begin
        #1000000;
        $fatal(1, "Simulation timeout");
    end
endmodule
