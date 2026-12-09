`timescale 1ns/1ps
module tb_de2_115_top;
    reg clk=0;
    always #10 clk=~clk;
    reg [3:0] key=4'b1111;
    reg [17:0] sw=0;
    wire [17:0] ledr;
    wire [8:0] ledg;
    wire [6:0] h0,h1,h2,h3,h4,h5,h6,h7;
    integer i;
    de2_115_top #(.DEBOUNCE_CYCLES(4)) dut(clk,key,sw,ledr,ledg,h0,h1,h2,h3,h4,h5,h6,h7);
    task press_key;
        input integer index;
        begin
            repeat(5) @(negedge clk);
            key[index]=0;
            repeat(15) @(negedge clk);
            key[index]=1;
            repeat(15) @(negedge clk);
        end
    endtask
    task reset_board;
        begin
            @(negedge clk); key[0]=0;
            repeat(5) @(negedge clk);
            key[0]=1;
            repeat(10) @(negedge clk);
        end
    endtask
    initial begin
        reset_board;
        sw=18'd12; press_key(1);
        sw=(18'd1<<16)|18'd13; press_key(1);
        press_key(2);
        if(dut.arithmetic_result!==256'd156 || !ledg[1] || ledg[2])
            $fatal(1,"Board multiplication failed");
        if(h1!==7'b0010000 || h0!==7'b1000110) $fatal(1,"Hex display failed");
        press_key(3);
        if(ledr[2:0]!==1 || dut.display_word!==0) $fatal(1,"Page control failed");
        sw=18'd123; press_key(1);
        sw=(18'd1<<16)|18'd7; press_key(1);
        sw=18'd1<<12; press_key(2);
        if(dut.arithmetic_result!=={128'd17,128'd4} || !ledg[1] || ledg[2])
            $fatal(1,"Board division failed");
        sw=18'd1<<16; press_key(1);
        sw=18'd1<<12; press_key(2);
        if(!ledg[1] || !ledg[2] || !ledg[3]) $fatal(1,"Board divide-by-zero failed");
        // Verify the highest operand byte and highest product display page.
        reset_board;
        sw=(18'd4<<13)|(18'd15<<8)|18'd1; press_key(1);
        sw=(18'd1<<16)|(18'd4<<13)|(18'd15<<8)|18'd1; press_key(1);
        press_key(2);
        repeat(100) @(negedge clk);
        if(dut.arithmetic_result!==(256'd1<<240) || !ledg[1] || ledg[2])
            $fatal(1,"128-bit operand loading/multiplication failed");
        repeat(7) press_key(3);
        if(dut.display_word!==32'h00010000) $fatal(1,"Highest product page failed");
        sw=(18'd4<<13)|(18'd1<<12); press_key(2);
        repeat(150) @(negedge clk);
        if(dut.arithmetic_result!=={128'd1,128'd0} || !ledg[1] || ledg[2])
            $fatal(1,"128-bit board division failed");
        // Load A=2I and B=3I as 3x3 matrices through the physical controls.
        sw=18'd1<<17; press_key(3);
        for(i=0;i<9;i=i+1) begin
            sw=(18'd1<<17)|((i==0 || i==4 || i==8) ? 18'd2 : 18'd0);
            press_key(1);
        end
        if(dut.load_a!==9) $fatal(1,"A loading/debounce failed");
        for(i=0;i<9;i=i+1) begin
            sw=(18'd1<<17)|(18'd1<<16)|((i==0 || i==4 || i==8) ? 18'd3 : 18'd0);
            press_key(1);
        end
        if(dut.load_b!==9) $fatal(1,"B loading/debounce failed");
        sw=18'd1<<17; press_key(2);
        repeat(200) @(negedge clk);
        if(!ledg[1] || ledg[0] || ledg[2]) $fatal(1,"Matrix board status failed");
        for(i=0;i<9;i=i+1) begin
            sw=(18'd1<<17)|i;
            repeat(5) @(negedge clk);
            if(dut.display_word!==((i==0 || i==4 || i==8) ? 32'd6 : 32'd0))
                $fatal(1,"Matrix board read failed at %0d",i);
        end
        sw=(18'd1<<17)|(18'd1<<7);
        repeat(5) @(negedge clk);
        if(dut.display_word!==162) $fatal(1,"Matrix cycle counter failed: %0d",dut.display_word);
        reset_board;
        if(ledg[3:0]!==0 || dut.arithmetic_result!==0) $fatal(1,"Board reset failed");
        $display("PASS: DE2-115 button/operand/page/display/division-error/matrix integration checks");
        $finish;
    end
    initial begin #1000000; $fatal(1,"Board simulation timeout"); end
endmodule
