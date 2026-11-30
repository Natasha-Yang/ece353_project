`timescale 1 ps / 1 ps
// Vector register file: four 32-bit registers V0..V3.
// Two combinational read ports, one edge-triggered write port.
// Element 0 is bits [31:24], element 3 is bits [7:0].

module VRF
(
clock, reset, vreg1, vreg2, vregw,
vdataw, VRFWrite, vdata1, vdata2,
v0, v1, v2, v3
);

input			clock, reset;
input	[1:0]	vreg1, vreg2, vregw;
input	[31:0]	vdataw;
input			VRFWrite;
output	[31:0]	vdata1, vdata2;
output	[31:0]	v0, v1, v2, v3;

reg		[31:0]	vr0, vr1, vr2, vr3;
reg		[31:0]	vdata1_tmp, vdata2_tmp;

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
