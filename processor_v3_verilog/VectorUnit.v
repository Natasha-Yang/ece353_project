`timescale 1 ps / 1 ps
// ---------------------------------------------------------------------
// ECE352 Vector Extension
// ---------------------------------------------------------------------
//
// Major Functions:	Vector datapath (the red region of the handout's
//					datapath figure, except the MemIn mux and the R2
//					incrementer, which live in multicycle.v because they
//					modify the existing scalar datapath).
//
//					Contains:
//					  - VRF: 4 x 32-bit vector register file
//					  - X1, X2: 32-bit temporary vector registers loaded
//					    from VRF read ports vdata1 / vdata2
//					  - four 8-bit adders, adder i adds element i of X1
//					    and element i of X2 (carries do NOT cross
//					    element boundaries; each sum wraps mod 256)
//					  - four 2:1 muxes (VoutSel) choosing what each T
//					    register loads: the adder result or the 8-bit
//					    memory output
//					  - four 8-bit temporary registers T0..T3; the VRF
//					    write data is {T0, T1, T2, T3}
//
// Control inputs:	X1Load, X2Load	load X1 / X2 from vdata1 / vdata2
//					VRFWrite		write {T0,T1,T2,T3} into V[vregw]
//					T0Ld..T3Ld		load T0..T3
//					VoutSel			0 = T regs load adder outputs (VADD)
//									1 = T regs load memory data  (VLOAD)
//
// Element / byte ordering (matches the handout: (6,8,10,12) = 0x06080A0C):
//					element 0 = [31:24] <-> T0 <-> MEM[R2]
//					element 1 = [23:16] <-> T1 <-> MEM[R2+1]
//					element 2 = [15:8]  <-> T2 <-> MEM[R2+2]
//					element 3 = [7:0]   <-> T3 <-> MEM[R2+3]
//
// ---------------------------------------------------------------------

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

// ------------------------ PORT declaration ------------------------ //
input			clock, reset;
input	[1:0]	vreg1, vreg2, vregw;
input			X1Load, X2Load, VRFWrite;
input			T0Ld, T1Ld, T2Ld, T3Ld, VoutSel;
input	[7:0]	MemData;			// 8-bit output of data memory
output	[31:0]	X1, X2;				// X1 also feeds the MemIn mux (VSTORE)
output	[31:0]	VRFData;			// {T0,T1,T2,T3}, the VRF write data
output	[7:0]	T0, T1, T2, T3;
output	[31:0]	v0, v1, v2, v3;		// VRF contents, for debug / display

// ------------------------- Registers/Wires ------------------------ //
wire	[31:0]	vdata1, vdata2;
wire	[7:0]	sum0, sum1, sum2, sum3;
wire	[7:0]	T0in, T1in, T2in, T3in;

// -------------------------- Vector RF ----------------------------- //
VRF		VRF_block(
	.clock(clock),.reset(reset),
	.vreg1(vreg1),.vreg2(vreg2),.vregw(vregw),
	.vdataw(VRFData),.VRFWrite(VRFWrite),
	.vdata1(vdata1),.vdata2(vdata2),
	.v0(v0),.v1(v1),.v2(v2),.v3(v3)
);

// ------------------ Temporary vector registers -------------------- //
register_32bit	X1_reg(
	.clock(clock),.aclr(reset),.enable(X1Load),
	.data(vdata1),.q(X1)
);

register_32bit	X2_reg(
	.clock(clock),.aclr(reset),.enable(X2Load),
	.data(vdata2),.q(X2)
);

// ------------------- Four independent 8-bit adders ---------------- //
assign	sum0 = X1[31:24] + X2[31:24];
assign	sum1 = X1[23:16] + X2[23:16];
assign	sum2 = X1[15:8]  + X2[15:8];
assign	sum3 = X1[7:0]   + X2[7:0];

// ------------- VoutSel muxes: adder result or memory data --------- //
mux2to1_8bit	T0_mux(.data0x(sum0),.data1x(MemData),.sel(VoutSel),.result(T0in));
mux2to1_8bit	T1_mux(.data0x(sum1),.data1x(MemData),.sel(VoutSel),.result(T1in));
mux2to1_8bit	T2_mux(.data0x(sum2),.data1x(MemData),.sel(VoutSel),.result(T2in));
mux2to1_8bit	T3_mux(.data0x(sum3),.data1x(MemData),.sel(VoutSel),.result(T3in));

// -------------------- 8-bit temporary registers ------------------- //
register_8bit	T0_reg(.clock(clock),.aclr(reset),.enable(T0Ld),.data(T0in),.q(T0));
register_8bit	T1_reg(.clock(clock),.aclr(reset),.enable(T1Ld),.data(T1in),.q(T1));
register_8bit	T2_reg(.clock(clock),.aclr(reset),.enable(T2Ld),.data(T2in),.q(T2));
register_8bit	T3_reg(.clock(clock),.aclr(reset),.enable(T3Ld),.data(T3in),.q(T3));

// ------------------------- VRF write data ------------------------- //
assign	VRFData = {T0, T1, T2, T3};

endmodule
