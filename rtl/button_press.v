// Synchronize an active-low button and emit one pulse per debounced press.
module button_press #(parameter DEBOUNCE_CYCLES=500000) (
    input wire clk,reset,button_n,
    output reg pressed
);
    reg sync1,sync2,stable;
    reg [19:0] count;
    always @(posedge clk) begin
        if(reset) begin sync1<=1; sync2<=1; stable<=1; count<=0; pressed<=0; end
        else begin
            sync1<=button_n; sync2<=sync1; pressed<=0;
            if(sync2==stable) count<=0;
            else if(count==DEBOUNCE_CYCLES-1) begin
                stable<=sync2; count<=0;
                if(!sync2) pressed<=1;
            end else count<=count+1'b1;
        end
    end
endmodule
