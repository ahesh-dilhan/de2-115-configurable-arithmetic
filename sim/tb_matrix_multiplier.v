`timescale 1ns/1ps
module tb_matrix_multiplier;
    reg clk=0;
    always #5 clk=~clk;
    reg reset=1,start=0,write_enable=0,write_matrix_b=0;
    reg [1:0] matrix_mode=0;
    reg [5:0] write_address=0,read_address=0;
    reg [15:0] write_data=0;
    wire [34:0] read_data;
    wire busy,done,error;
    reg [15:0] a[0:48],b[0:48];
    reg [34:0] expected[0:48];
    integer checks=0,mode_i,kind,i,r,c,k,n,elapsed;
`ifdef PARALLEL_MATRIX
    localparam PARALLEL=1;
    matrix_multiplier_parallel dut(clk,reset,start,matrix_mode,write_enable,write_matrix_b,
`else
    localparam PARALLEL=0;
    matrix_multiplier dut(clk,reset,start,matrix_mode,write_enable,write_matrix_b,
`endif
        write_address,write_data,read_address,read_data,busy,done,error);

    task write_element;
        input bank;
        input [5:0] addr;
        input [15:0] data;
        begin
            @(negedge clk);
            write_enable=1; write_matrix_b=bank; write_address=addr; write_data=data;
        end
    endtask

    initial begin
        repeat(3) @(negedge clk);
        reset=0;
        for(mode_i=0;mode_i<3;mode_i=mode_i+1) begin
            n=3+2*mode_i;
            for(kind=0;kind<5;kind=kind+1) begin
                for(r=0;r<n;r=r+1) begin
                    for(c=0;c<n;c=c+1) begin
                        case(kind)
                            0: begin a[r*n+c]=0; b[r*n+c]=$random; end
                            1: begin a[r*n+c]=$random; b[r*n+c]=(r==c); end
                            2: begin a[r*n+c]=65535; b[r*n+c]=65535; end
                            3: begin a[r*n+c]=r*n+c+1; b[r*n+c]=(r+1)*17+c; end
                            4: begin a[r*n+c]=$random; b[r*n+c]=$random; end
                        endcase
                    end
                end
                for(r=0;r<n;r=r+1) begin
                    for(c=0;c<n;c=c+1) begin
                        expected[r*n+c]=0;
                        for(k=0;k<n;k=k+1)
                            expected[r*n+c]=expected[r*n+c]+({19'b0,a[r*n+k]}*{19'b0,b[k*n+c]});
                    end
                end
                for(i=0;i<n*n;i=i+1) write_element(0,i,a[i]);
                for(i=0;i<n*n;i=i+1) write_element(1,i,b[i]);
                // Out-of-range writes must have no effect.
                write_element(0,63,123);
                @(negedge clk); write_enable=0; matrix_mode=mode_i; start=1;
                @(posedge clk); #1;
                if(!busy || done || error) $fatal(1,"Matrix start failed");
                @(negedge clk); start=0; matrix_mode=3;
                // Writes and starts while busy must be ignored.
                write_enable=1; write_address=0; write_data=0;
                elapsed=0;
                while(!done && elapsed<=n*n*(PARALLEL ? 1 : n)*18) begin
                    @(posedge clk); #1; elapsed=elapsed+1;
                end
                if(!done || busy || error || elapsed!=n*n*(PARALLEL ? 1 : n)*18)
                    $fatal(1,"Matrix latency/status failure n=%0d cycles=%0d",n,elapsed);
                @(negedge clk); write_enable=0;
                for(i=0;i<n*n;i=i+1) begin
                    read_address=i; #1;
                    if(read_data!==expected[i])
                        $fatal(1,"n=%0d kind=%0d addr=%0d result=%0d expected=%0d",n,kind,i,read_data,expected[i]);
                    checks=checks+1;
                end
                read_address=63; #1;
                if(read_data!==0) $fatal(1,"Out-of-range read failed");
                @(posedge clk); #1;
                if(done) $fatal(1,"Done pulse failed");
            end
        end
        @(negedge clk); matrix_mode=3; start=1;
        @(posedge clk); #1;
        if(!done || !error || busy) $fatal(1,"Invalid matrix mode failed");
        @(negedge clk); start=0;
        @(negedge clk); matrix_mode=2; start=1;
        @(negedge clk); start=0;
        repeat(5) @(negedge clk);
        reset=1;
        @(posedge clk); #1;
        if(busy || done || error || read_data!==0) $fatal(1,"Matrix reset failed");
        read_address=0; #1;
        if(read_data!==0) $fatal(1,"Matrix result reset failed");
        $display("PASS: matrix parallel=%0d: %0d result checks (15 cases), modes, bounds, and reset",PARALLEL,checks);
        $finish;
    end
    initial begin #2000000; $fatal(1,"Matrix simulation timeout"); end
endmodule
