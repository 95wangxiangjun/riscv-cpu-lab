module RF(
    input clk,
    input rst,
    input RFWr,
    input [4:0] A1,
    input [4:0] A2,
    input [4:0] A3,
    input [31:0] WD,
    output [31:0] RD1,
    output [31:0] RD2,
    input [4:0] reg_sel,
    output [31:0] reg_data
);

reg [31:0] rf[31:0];
integer i;

assign RD1 = (A1 == 5'b00000) ? 32'h0000_0000 : rf[A1];
assign RD2 = (A2 == 5'b00000) ? 32'h0000_0000 : rf[A2];

assign reg_data = (reg_sel == 5'b00000) ? 32'h0000_0000 : rf[reg_sel];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (i = 0; i < 32; i = i + 1) begin
            rf[i] <= 32'h0000_0000;
        end
    end
    else if (RFWr && (A3 != 5'b00000)) begin
        rf[A3] <= WD;
    end
end

endmodule
