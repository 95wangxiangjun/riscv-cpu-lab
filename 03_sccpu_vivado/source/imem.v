`timescale 1ns / 1ps

module imem(
    input  [6:0]  a,
    output [31:0] spo
);

    // Portable instruction ROM for FPGA synthesis.
    // The original successful project used an absolute $readmemh path on the local PC.
    // To make the submitted project runnable on another computer, the instructions
    // for SID 02181147 are embedded directly below.
    (* rom_style = "block" *) reg [31:0] ROM [0:127];

    integer i;

    initial begin
        // Initialize all ROM words to NOP: addi x0, x0, 0
        for (i = 0; i < 128; i = i + 1) begin
            ROM[i] = 32'h00000013;
        end

        // Program: SID sort, 02181147 -> 01112478.
        ROM[0] = 32'h00200113;
        ROM[1] = 32'h00811113;
        ROM[2] = 32'h01810113;
        ROM[3] = 32'h01011113;
        ROM[4] = 32'h01100193;
        ROM[5] = 32'h00819193;
        ROM[6] = 32'h04718193;
        ROM[7] = 32'h00310133;
        ROM[8] = 32'h00010833;
        ROM[9] = 32'h18202023;
        ROM[10] = 32'h00800593;
        ROM[11] = 32'h18002783;
        ROM[12] = 32'h00000133;
        ROM[13] = 32'h00f00213;
        ROM[14] = 32'h0047f3b3;
        ROM[15] = 32'h00211493;
        ROM[16] = 32'h0093d3b3;
        ROM[17] = 32'h00421293;
        ROM[18] = 32'h00010633;
        ROM[19] = 32'h000386b3;
        ROM[20] = 32'h00110193;
        ROM[21] = 32'h02b18663;
        ROM[22] = 32'h0057f433;
        ROM[23] = 32'h00219513;
        ROM[24] = 32'h00a45433;
        ROM[25] = 32'h0086a733;
        ROM[26] = 32'h00070663;
        ROM[27] = 32'h000406b3;
        ROM[28] = 32'h00018633;
        ROM[29] = 32'h00429293;
        ROM[30] = 32'h00118193;
        ROM[31] = 32'hfd9ff06f;
        ROM[32] = 32'h00c12733;
        ROM[33] = 32'h00070463;
        ROM[34] = 32'h02c000ef;
        ROM[35] = 32'h00421213;
        ROM[36] = 32'h00110113;
        ROM[37] = 32'hfab112e3;
        ROM[38] = 32'h18f02223;
        ROM[39] = 32'hffff0137;
        ROM[40] = 32'h00416093;
        ROM[41] = 32'h00c16113;
        ROM[42] = 32'h30000293;
        ROM[43] = 32'h1002f293;
        ROM[44] = 32'hfe9ff06f;
        ROM[45] = 32'h00f00293;
        ROM[46] = 32'h00261513;
        ROM[47] = 32'h00a292b3;
        ROM[48] = 32'h00526333;
        ROM[49] = 32'hfff34313;
        ROM[50] = 32'h0067f7b3;
        ROM[51] = 32'h00969433;
        ROM[52] = 32'h0087e7b3;
        ROM[53] = 32'h00a393b3;
        ROM[54] = 32'h0077e7b3;
        ROM[55] = 32'h00008067;
    end

    assign spo = ROM[a];

endmodule
