`timescale 1 ps / 1 ps
// ---------------------------------------------------------------------
// ECE352 Vector Extension
// ---------------------------------------------------------------------
//
// Major Functions:	Vector Register File (VRF). Stores four 32-bit
//					vector registers V0..V3. Each vector holds four
//					8-bit elements:
//
//					  element 0 = bits [31:24]   (lowest memory address)
//					  element 1 = bits [23:16]
//					  element 2 = bits [15:8]
//					  element 3 = bits [7:0]     (highest memory address)
//
//					e.g. the vector (6,8,10,12) is stored as 0x06080A0C
//
// Input(s):		1. reset:	clear all vector registers to zero
//					2. clock:	data written at positive clock edge
//					3. vreg1:	register number output through vdata1
//					4. vreg2:	register number output through vdata2
//					5. vregw:	register number overwritten by vdataw
//					6. vdataw:	32-bit data to be written
//					7. VRFWrite: write enable
//
// Output(s):		1. vdata1:	contents of register vreg1 (combinational)
//					2. vdata2:	contents of register vreg2 (combinational)
//					3. v0-v3:	contents of every register (for debugging
//								and display)
//
// ---------------------------------------------------------------------

module VRF
(
clock, reset, vreg1, vreg2, vregw,
vdataw, VRFWrite, vdata1, vdata2,
v0, v1, v2, v3
);

// ------------------------ PORT declaration ------------------------ //
input			clock, reset;
input	[1:0]	vreg1, vreg2, vregw;
input	[31:0]	vdataw;
input			VRFWrite;
output	[31:0]	vdata1, vdata2;
output	[31:0]	v0, v1, v2, v3;

// ------------------------- Registers/Wires ------------------------ //
reg		[31:0]	vr0, vr1, vr2, vr3;
reg		[31:0]	vdata1_tmp, vdata2_tmp;

// Asynchronously (combinationally) read two vector registers
always @(*)
begin
	case (vreg1)
		2'd0: vdata1_tmp = vr0;
		2'd1: vdata1_tmp = vr1;
		2'd2: vdata1_tmp = vr2;
		2'd3: vdata1_tmp = vr3;
	endcase
	case (vreg2)
		2'd0: vdata2_tmp = vr0;
		2'd1: vdata2_tmp = vr1;
		2'd2: vdata2_tmp = vr2;
		2'd3: vdata2_tmp = vr3;
	endcase
end

// Synchronously write one vector register (edge triggered);
// asynchronous reset clears all vector registers
always @(posedge clock or posedge reset)
begin
	if (reset) begin
		vr0 <= 32'b0;
		vr1 <= 32'b0;
		vr2 <= 32'b0;
		vr3 <= 32'b0;
	end else if (VRFWrite) begin
		case (vregw)
			2'd0: vr0 <= vdataw;
			2'd1: vr1 <= vdataw;
			2'd2: vr2 <= vdataw;
			2'd3: vr3 <= vdataw;
		endcase
	end
end

assign vdata1 = vdata1_tmp;
assign vdata2 = vdata2_tmp;

assign v0 = vr0;
assign v1 = vr1;
assign v2 = vr2;
assign v3 = vr3;

endmodule
