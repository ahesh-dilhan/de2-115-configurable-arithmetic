// Seven column lanes: all active columns of one row are accumulated together.
// Same host interface/storage layout as matrix_multiplier. Unused lanes run zero.
module matrix_multiplier_parallel #(
    parameter ELEMENT_WIDTH=16,
    parameter RESULT_WIDTH=2*ELEMENT_WIDTH+3
) (
    input wire clk,reset,start,
    input wire [1:0] matrix_mode,
    input wire write_enable,write_matrix_b,
    input wire [5:0] write_address,
    input wire [ELEMENT_WIDTH-1:0] write_data,
    input wire [5:0] read_address,
    output wire [RESULT_WIDTH-1:0] read_data,
    output reg busy,done,error
);
    localparam IDLE=0,LAUNCH=1,WAIT_PRODUCT=2;
    localparam [2:0] MULT_MODE=ELEMENT_WIDTH==8 ? 3'd0 :
        ELEMENT_WIDTH==16 ? 3'd1 : ELEMENT_WIDTH==32 ? 3'd2 :
        ELEMENT_WIDTH==64 ? 3'd3 : 3'd4;
    reg [1:0] state;
    reg [ELEMENT_WIDTH-1:0] matrix_a[0:48],matrix_b[0:48];
    reg [RESULT_WIDTH-1:0] matrix_c[0:48],sum[0:6];
    reg [3:0] dimension,row,inner;
    reg [5:0] row_base,a_address,b_base;
    wire [255:0] product[0:6];
    wire [6:0] mult_done;
    wire [RESULT_WIDTH-1:0] next_sum[0:6];
    integer i;
    genvar lane;
    generate for(lane=0;lane<7;lane=lane+1) begin: column_lane
        localparam [6:0] LANE_INDEX=lane;
        wire [6:0] b_address={1'b0,b_base}+LANE_INDEX;
        wire [127:0] mult_a={{(128-ELEMENT_WIDTH){1'b0}},matrix_a[a_address]};
        wire [ELEMENT_WIDTH-1:0] b_element=(lane<dimension && b_address<49)
            ? matrix_b[b_address] : {ELEMENT_WIDTH{1'b0}};
        wire [127:0] mult_b={{(128-ELEMENT_WIDTH){1'b0}},b_element};
        integer_multiplier arithmetic(.clk(clk),.reset(reset),.start(state==LAUNCH),
            .mode(MULT_MODE),.operand_a(mult_a),.operand_b(mult_b),
            .product(product[lane]),.busy(),.done(mult_done[lane]),.error());
        assign next_sum[lane]=sum[lane]+{3'b0,product[lane][2*ELEMENT_WIDTH-1:0]};
    end endgenerate
    assign read_data=read_address<49 ? matrix_c[read_address] : {RESULT_WIDTH{1'b0}};
    always @(posedge clk) begin
        if(reset) begin
            busy<=0; done<=0; error<=0; state<=IDLE;
            dimension<=0; row<=0; inner<=0; row_base<=0; a_address<=0; b_base<=0;
            for(i=0;i<49;i=i+1) begin matrix_a[i]<=0; matrix_b[i]<=0; matrix_c[i]<=0; end
            for(i=0;i<7;i=i+1) sum[i]<=0;
        end else begin
            done<=0;
            if(!busy && !start && write_enable && write_address<49) begin
                if(write_matrix_b) matrix_b[write_address]<=write_data;
                else matrix_a[write_address]<=write_data;
            end
            case(state)
                IDLE: if(start) begin
                    error<=0;
                    if(matrix_mode==3) begin done<=1; error<=1; end
                    else begin
                        case(matrix_mode)
                            0:dimension<=3;
                            1:dimension<=5;
                            2:dimension<=7;
                        endcase
                        row<=0; inner<=0; row_base<=0; a_address<=0; b_base<=0;
                        for(i=0;i<7;i=i+1) sum[i]<=0;
                        busy<=1; state<=LAUNCH;
                    end
                end
                LAUNCH:state<=WAIT_PRODUCT;
                WAIT_PRODUCT:if(&mult_done) begin
                    if(inner==dimension-1'b1) begin
                        for(i=0;i<7;i=i+1) begin
                            if(i<dimension) matrix_c[row_base+i]<=next_sum[i];
                            sum[i]<=0;
                        end
                        inner<=0; b_base<=0;
                        if(row==dimension-1'b1) begin busy<=0; done<=1; state<=IDLE; end
                        else begin
                            row<=row+1'b1; row_base<=row_base+dimension;
                            a_address<=row_base+dimension; state<=LAUNCH;
                        end
                    end else begin
                        for(i=0;i<7;i=i+1) sum[i]<=next_sum[i];
                        inner<=inner+1'b1; a_address<=a_address+1'b1;
                        b_base<=b_base+dimension; state<=LAUNCH;
                    end
                end
                default:begin state<=IDLE; busy<=0; error<=1; done<=1; end
            endcase
        end
    end
endmodule
