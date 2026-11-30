// ---------------------------------------------------------------------
// Copyright (c) 2007 by University of Toronto ECE 243 development team 
// ---------------------------------------------------------------------
//
// Major Functions:	a simple processor which operates basic mathematical
//					operations as follow:
//					(1)loading, (2)storing, (3)adding, (4)subtracting,
//					(5)shifting, (6)oring, (7)branch if zero,
//					(8)branch if not zero, (9)branch if positive zero
//					 
// Input(s):		1. KEY0(reset): clear all values from registers,
//									reset flags condition, and reset
//									control FSM
//					2. KEY1(clock): manual clock controls FSM and all
//									synchronous components at every
//									positive clock edge
//
//
// Output(s):		1. HEX Display: display registers value K3 to K1
//									in hexadecimal format
//
//					** For more details, please refer to the document
//					   provided with this implementation
//
// ---------------------------------------------------------------------

module multicycle
(
SW, KEY, HEX0, HEX1, HEX2, HEX3,
HEX4, HEX5, LEDR
);

// ------------------------ PORT declaration ------------------------ //
input	[1:0] KEY;
input [4:0] SW;
output	[6:0] HEX0, HEX1, HEX2, HEX3;
output	[6:0] HEX4, HEX5;
output reg [17:0] LEDR;

// ------------------------- Registers/Wires ------------------------ //
wire	clock, reset;
wire	IRLoad, MDRLoad, MemRead, MemWrite, PCWrite, RegIn, AddrSel;
wire	ALU1, ALUOutWrite, FlagWrite, R1R2Load, R1Sel, RFWrite;
wire	stop_detected, display_sel; // stop detection, display routing wire
wire	[7:0] R2wire, PCwire, R1wire, RFout1wire, RFout2wire;
wire	[7:0] ALU1wire, ALU2wire, ALUwire, ALUOut, MDRwire, MEMwire;
wire	[7:0] IR, SE4wire, ZE5wire, ZE3wire, AddrWire, RegWire;
wire	[7:0] reg0, reg1, reg2, reg3;
wire	[7:0] display0, display1, display2, display3;
wire	[7:0] constant;
wire	[2:0] ALUOp, ALU2;
wire	[1:0] R1_in;
wire	Nwire, Zwire;
reg		N, Z;
reg	[15:0] counter; // 16 bit counter

// ---------------- Vector extension wires (Nov 30) ----------------- //
// control signals (driven by FSM)
wire	X1Load, X2Load, VRFWrite;		// load X1 / X2, write VRF
wire	T0Ld, T1Ld, T2Ld, T3Ld;			// load T0..T3
wire	VoutSel;						// T input: 0 = adders, 1 = memory
wire	R2Sel, R2Ld;					// R2 input: 0 = RF data2, 1 = R2+1
wire	[2:0] MemIn;					// memory write data select
// datapath wires
wire	[7:0] R2inc, R2in;				// R2 + 1, R2 register input
wire	[7:0] MemDataIn;				// data written to memory
wire	[31:0] X1wire, X2wire, VRFDatawire;
wire	[7:0] T0wire, T1wire, T2wire, T3wire;
wire	[31:0] vreg0, vreg1, vreg2, vreg3;

// ------------------------ Input Assignment ------------------------ //
assign	clock = KEY[1];
assign	reset =  ~KEY[0]; // KEY is active high
assign	stop_detected = (IR == 8'b00000001);

// SW[2] selects the 16-bit performance counter on HEX3..HEX0.
assign	display0 = SW[2] ? 8'b0 : reg0;
assign	display1 = SW[2] ? 8'b0 : reg1;
assign	display2 = SW[2] ? counter[15:8] : reg2;
assign	display3 = SW[2] ? counter[7:0] : reg3;
assign	display_sel = SW[2] ? 1'b1 : SW[0]; // set display_sel to 1 if switch 2 is on, otherwise set it to the value of switch 0


// ------------------- DE2 compatible HEX display ------------------- //
HEXs	HEX_display(
	.in0(display0),.in1(display1),.in2(display2),.in3(display3),.selH(display_sel),
	.out0(HEX0),.out1(HEX1),.out2(HEX2),.out3(HEX3),
	.out4(HEX4),.out5(HEX5)
);
// ----------------- END DE2 compatible HEX display ----------------- //

/*
// ------------------- DE1 compatible HEX display ------------------- //
chooseHEXs	HEX_display(
	.in0(reg0),.in1(reg1),.in2(reg2),.in3(reg3),
	.out0(HEX0),.out1(HEX1),.select(SW[1:0])
);
// turn other HEX display off
assign HEX2 = 7'b1111111;
assign HEX3 = 7'b1111111;
assign HEX4 = 7'b1111111;
assign HEX5 = 7'b1111111;
assign HEX6 = 7'b1111111;
assign HEX7 = 7'b1111111;
// ----------------- END DE1 compatible HEX display ----------------- //
*/

FSM		Control(
	.reset(reset),.clock(clock),.N(N),.Z(Z),.instr(IR),
	.PCwrite(PCWrite),.AddrSel(AddrSel),.MemRead(MemRead),.MemWrite(MemWrite),
	.IRload(IRLoad),.R1Sel(R1Sel),.MDRload(MDRLoad),.R1R2Load(R1R2Load),
	.ALU1(ALU1),.ALUOutWrite(ALUOutWrite),.RFWrite(RFWrite),.RegIn(RegIn),
	.FlagWrite(FlagWrite),.ALU2(ALU2),.ALUop(ALUOp),
	// vector extension control signals
	.X1Load(X1Load),.X2Load(X2Load),.VRFWrite(VRFWrite),
	.T0Ld(T0Ld),.T1Ld(T1Ld),.T2Ld(T2Ld),.T3Ld(T3Ld),.VoutSel(VoutSel),
	.R2Sel(R2Sel),.R2Ld(R2Ld),.MemIn(MemIn)
);

memory	DataMem(
	.MemRead(MemRead),.wren(MemWrite),.clock(clock),
	.address(AddrWire),.data(MemDataIn),.q(MEMwire)
);

// --------------------- Vector datapath (Nov 30) ------------------- //
// vreg1 / vregw = IR[7:6] (X1 / destination), vreg2 = IR[5:4] (X2)
VectorUnit	VU(
	.clock(clock),.reset(reset),
	.vreg1(IR[7:6]),.vreg2(IR[5:4]),.vregw(IR[7:6]),
	.X1Load(X1Load),.X2Load(X2Load),.VRFWrite(VRFWrite),
	.T0Ld(T0Ld),.T1Ld(T1Ld),.T2Ld(T2Ld),.T3Ld(T3Ld),.VoutSel(VoutSel),
	.MemData(MEMwire),
	.X1(X1wire),.X2(X2wire),.VRFData(VRFDatawire),
	.T0(T0wire),.T1(T1wire),.T2(T2wire),.T3(T3wire),
	.v0(vreg0),.v1(vreg1),.v2(vreg2),.v3(vreg3)
);

// MemIn mux: what gets written to memory (input order as in the
// handout's datapath figure)
//   000 = X1 element 0 [31:24], 001 = element 1 [23:16]
//   010 = X1 element 2 [15:8],  011 = element 3 [7:0]
//   100 = R1 (scalar STORE, original behaviour)
mux5to1_8bit		MemIn_mux(
	.data0x(X1wire[31:24]),.data1x(X1wire[23:16]),.data2x(X1wire[15:8]),
	.data3x(X1wire[7:0]),.data4x(R1wire),
	.sel(MemIn),.result(MemDataIn)
);

// R2 incrementer: R2 can load RF data2 (original) or its own value + 1
assign	R2inc = R2wire + 8'd1;		// wraps mod 256 as the ISA requires

mux2to1_8bit		R2Sel_mux(
	.data0x(RFout2wire),.data1x(R2inc),
	.sel(R2Sel),.result(R2in)
);

ALU		ALU(
	.in1(ALU1wire),.in2(ALU2wire),.out(ALUwire),
	.ALUOp(ALUOp),.N(Nwire),.Z(Zwire)
);

RF		RF_block(
	.clock(clock),.reset(reset),.RFWrite(RFWrite),
	.dataw(RegWire),.reg1(R1_in),.reg2(IR[5:4]),
	.regw(R1_in),.data1(RFout1wire),.data2(RFout2wire),
	.r0(reg0),.r1(reg1),.r2(reg2),.r3(reg3)
);

register_8bit	IR_reg(
	.clock(clock),.aclr(reset),.enable(IRLoad),
	.data(MEMwire),.q(IR)
);

register_8bit	MDR_reg(
	.clock(clock),.aclr(reset),.enable(MDRLoad),
	.data(MEMwire),.q(MDRwire)
);

register_8bit	PC(
	.clock(clock),.aclr(reset),.enable(PCWrite),
	.data(ALUwire),.q(PCwire)
);

register_8bit	R1(
	.clock(clock),.aclr(reset),.enable(R1R2Load),
	.data(RFout1wire),.q(R1wire)
);

// R2 loads with R1 in decode (R1R2Load) as before, or alone via R2Ld
register_8bit	R2(
	.clock(clock),.aclr(reset),.enable(R1R2Load | R2Ld),
	.data(R2in),.q(R2wire)
);

register_8bit	ALUOut_reg(
	.clock(clock),.aclr(reset),.enable(ALUOutWrite),
	.data(ALUwire),.q(ALUOut)
);

mux2to1_2bit		R1Sel_mux(
	.data0x(IR[7:6]),.data1x(constant[1:0]),
	.sel(R1Sel),.result(R1_in)
);

mux2to1_8bit 		AddrSel_mux(
	.data0x(R2wire),.data1x(PCwire),
	.sel(AddrSel),.result(AddrWire)
);

mux2to1_8bit 		RegMux(
	.data0x(ALUOut),.data1x(MDRwire),
	.sel(RegIn),.result(RegWire)
);

mux2to1_8bit 		ALU1_mux(
	.data0x(PCwire),.data1x(R1wire),
	.sel(ALU1),.result(ALU1wire)
);

mux5to1_8bit 		ALU2_mux(
	.data0x(R2wire),.data1x(constant),.data2x(SE4wire),
	.data3x(ZE5wire),.data4x(ZE3wire),.sel(ALU2),.result(ALU2wire)
);

sExtend		SE4(.in(IR[7:4]),.out(SE4wire));
zExtend		ZE3(.in(IR[5:3]),.out(ZE3wire));
zExtend		ZE5(.in(IR[7:3]),.out(ZE5wire));
// define parameter for the data size to be extended
defparam	SE4.n = 4;
defparam	ZE3.n = 3;
defparam	ZE5.n = 5;

always@(posedge clock or posedge reset)
begin
if (reset)
	begin
	N <= 0;
	Z <= 0;
	end
else
if (FlagWrite)
	begin
	N <= Nwire;
	Z <= Zwire;
	end
end

// Count every active clock cycle until stop is present in decode (IR).
always@(posedge clock or posedge reset)
begin
if (reset)
	counter <= 16'b0;
else if (!stop_detected)
	counter <= counter + 1'b1; // increment counter
end

// ------------------------ Assign Constant 1 ----------------------- //
assign	constant = 1;

// ------------------------- LEDs Indicator ------------------------- //
always @ (*)
begin

    case({SW[4],SW[3]})
    2'b00:
    begin
      LEDR[9] = 0;
      LEDR[8] = 0;
      LEDR[7] = PCWrite;
      LEDR[6] = AddrSel;
      LEDR[5] = MemRead;
      LEDR[4] = MemWrite;
      LEDR[3] = IRLoad;
      LEDR[2] = R1Sel;
      LEDR[1] = MDRLoad;
      LEDR[0] = R1R2Load;
    end

    2'b01:
    begin
      LEDR[9] = ALU1;
      LEDR[8:6] = ALU2[2:0];
      LEDR[5:3] = ALUOp[2:0];
      LEDR[2] = ALUOutWrite;
      LEDR[1] = RFWrite;
      LEDR[0] = RegIn;
    end

    2'b10:
    begin
      LEDR[9] = 0;
      LEDR[8] = 0;
      LEDR[7] = FlagWrite;
      LEDR[6:2] = constant[7:3];
      LEDR[1] = N;
      LEDR[0] = Z;
    end

    2'b11:
    begin
      LEDR[9:0] = 10'b0;
    end
  endcase
end
endmodule
