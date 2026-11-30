`timescale 1 ps / 1 ps
// Vector datapath: VRF, X1/X2, four 8-bit adders, VoutSel muxes, T0..T3.
// VoutSel: 0 = T registers load adder outputs, 1 = load memory data.
// VRF write data is {T0, T1, T2, T3}.

module VectorUnit
(
clock, reset,
vreg1, vreg2, vregw,
X1Load, X2Load, VRFWrite,
T0Ld, T1Ld, T2Ld, T3Ld, VoutSel,
MemData,
X1, X2, VRFData,
T0, T1, T2, T3,
v0, v1, v2, v3
);

input			clock, reset;
input	[1:0]	vreg1, vreg2, vregw;
input			X1Load, X2Load, VRFWrite;
input			T0Ld, T1Ld, T2Ld, T3Ld, VoutSel;
input	[7:0]	MemData;
output	[31:0]	X1, X2;
output	[31:0]	VRFData;
output	[7:0]	T0, T1, T2, T3;
output	[31:0]	v0, v1, v2, v3;

wire	[31:0]	vdata1, vdata2;
wire	[7:0]	sum0, sum1, sum2, sum3;
wire	[7:0]	T0in, T1in, T2in, T3in;

VRF		VRF_block(
	.clock(clock),.reset(reset),
	.vreg1(vreg1),.vreg2(vreg2),.vregw(vregw),
	.vdataw(VRFData),.VRFWrite(VRFWrite),
	.vdata1(vdata1),.vdata2(vdata2),
	.v0(v0),.v1(v1),.v2(v2),.v3(v3)
);

register_32bit	X1_reg(
	.clock(clock),.aclr(reset),.enable(X1Load),
	.data(vdata1),.q(X1)
);

register_32bit	X2_reg(
	.clock(clock),.aclr(reset),.enable(X2Load),
	.data(vdata2),.q(X2)
);

// separate 8-bit adders so carries do not cross elements
assign	sum0 = X1[31:24] + X2[31:24];
assign	sum1 = X1[23:16] + X2[23:16];
assign	sum2 = X1[15:8]  + X2[15:8];
assign	sum3 = X1[7:0]   + X2[7:0];

mux2to1_8bit	T0_mux(.data0x(sum0),.data1x(MemData),.sel(VoutSel),.result(T0in));
mux2to1_8bit	T1_mux(.data0x(sum1),.data1x(MemData),.sel(VoutSel),.result(T1in));
mux2to1_8bit	T2_mux(.data0x(sum2),.data1x(MemData),.sel(VoutSel),.result(T2in));
mux2to1_8bit	T3_mux(.data0x(sum3),.data1x(MemData),.sel(VoutSel),.result(T3in));

register_8bit	T0_reg(.clock(clock),.aclr(reset),.enable(T0Ld),.data(T0in),.q(T0));
register_8bit	T1_reg(.clock(clock),.aclr(reset),.enable(T1Ld),.data(T1in),.q(T1));
register_8bit	T2_reg(.clock(clock),.aclr(reset),.enable(T2Ld),.data(T2in),.q(T2));
register_8bit	T3_reg(.clock(clock),.aclr(reset),.enable(T3Ld),.data(T3in),.q(T3));

assign	VRFData = {T0, T1, T2, T3};

endmodule
