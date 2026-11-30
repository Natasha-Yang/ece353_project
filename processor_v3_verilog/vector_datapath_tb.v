`timescale 1ns / 100ps
// ---------------------------------------------------------------------
// ECE352 Vector Extension -- Nov 30 datapath testbench (self-checking)
// ---------------------------------------------------------------------
//
// The control unit for the vector instructions is not built yet, so this
// testbench plays the role of the FSM: it drives the vector control
// signals cycle by cycle, in the same sequence the FSM will use, and
// checks the results.
//
// Hardware under test:
//   - VectorUnit (VRF, X1, X2, four 8-bit adders, VoutSel muxes, T0..T3)
//   - R2 incrementer (R2Sel mux + "+1" adder) and MemIn mux, wired
//     exactly as in multicycle.v, using the same library modules
//   - a simple 256-byte memory model (combinational read, write on the
//     clock edge)
//
// Run in ModelSim:   do vector_sim.do
// Expected result:   every line prints PASS, then "ALL TESTS PASSED"
// ---------------------------------------------------------------------

module vector_datapath_tb;

reg		clock, reset;

// ---- control signals (from the FSM in the real processor) ---------- //
reg		X1Load, X2Load, VRFWrite;
reg		T0Ld, T1Ld, T2Ld, T3Ld, VoutSel;
reg		R2Sel, R2Ld, MemWrite;
reg		[2:0] MemIn;

// ---- values that come from the scalar datapath ---------------------- //
reg		[7:0] IR;			// instruction: supplies vector register numbers
reg		[7:0] Kdata2;		// RF data2 output (value of the K register B)
reg		[7:0] R1wire;		// R1 (data for a scalar STORE)

// ---- wires ---------------------------------------------------------- //
wire	[7:0]  R2wire, R2in, R2inc, MemDataIn, MEMwire;
wire	[31:0] X1, X2, VRFData, v0, v1, v2, v3;
wire	[7:0]  T0, T1, T2, T3;

reg		[7:0] mem [0:255];
integer	errors, i;

// ---------------------- R2 incrementer path -------------------------- //
assign	R2inc = R2wire + 8'd1;

mux2to1_8bit	R2Sel_mux(
	.data0x(Kdata2),.data1x(R2inc),.sel(R2Sel),.result(R2in)
);

register_8bit	R2(
	.clock(clock),.aclr(reset),.enable(R2Ld),.data(R2in),.q(R2wire)
);

// ---------------------------- MemIn mux ------------------------------ //
mux5to1_8bit	MemIn_mux(
	.data0x(X1[31:24]),.data1x(X1[23:16]),.data2x(X1[15:8]),
	.data3x(X1[7:0]),.data4x(R1wire),
	.sel(MemIn),.result(MemDataIn)
);

// ------------------------- memory model ------------------------------ //
assign	MEMwire = mem[R2wire];
always @(posedge clock)
	if (MemWrite) mem[R2wire] <= MemDataIn;

// ------------------------ vector datapath ---------------------------- //
VectorUnit	DUT(
	.clock(clock),.reset(reset),
	.vreg1(IR[7:6]),.vreg2(IR[5:4]),.vregw(IR[7:6]),
	.X1Load(X1Load),.X2Load(X2Load),.VRFWrite(VRFWrite),
	.T0Ld(T0Ld),.T1Ld(T1Ld),.T2Ld(T2Ld),.T3Ld(T3Ld),.VoutSel(VoutSel),
	.MemData(MEMwire),
	.X1(X1),.X2(X2),.VRFData(VRFData),
	.T0(T0),.T1(T1),.T2(T2),.T3(T3),
	.v0(v0),.v1(v1),.v2(v2),.v3(v3)
);

always #10 clock = ~clock;

// ============================ helpers ================================ //
task clear_ctrl;
begin
	X1Load = 0; X2Load = 0; VRFWrite = 0;
	T0Ld = 0; T1Ld = 0; T2Ld = 0; T3Ld = 0; VoutSel = 0;
	R2Sel = 0; R2Ld = 0; MemWrite = 0; MemIn = 3'b000;
end
endtask

// advance one clock cycle (controls set before the call act on this edge)
task step;
begin
	@(posedge clock);
	#1;
end
endtask

task check;
	input [31:0]	got;
	input [31:0]	expected;
	input [8*48:1]	what;
begin
	if (got === expected)
		$display("PASS  %0s = %h", what, got);
	else begin
		$display("FAIL  %0s = %h  (expected %h)", what, got, expected);
		errors = errors + 1;
	end
end
endtask

// VLOAD Vx (Kb):  IR = x x b b 1 0 1 0
task do_vload;
	input [1:0] vx;
	input [7:0] addr;		// value held in the K register
begin
	IR = {vx, 2'b01, 4'b1010};
	Kdata2 = addr;
	// decode: R2 <- K register (R2Sel = 0)
	clear_ctrl; R2Ld = 1; step;
	// four memory reads: Ti <- MEM[R2], R2 <- R2 + 1
	clear_ctrl; VoutSel = 1; R2Sel = 1; R2Ld = 1; T0Ld = 1; step;
	clear_ctrl; VoutSel = 1; R2Sel = 1; R2Ld = 1; T1Ld = 1; step;
	clear_ctrl; VoutSel = 1; R2Sel = 1; R2Ld = 1; T2Ld = 1; step;
	clear_ctrl; VoutSel = 1; R2Sel = 1; R2Ld = 1; T3Ld = 1; step;
	// write {T0,T1,T2,T3} into Vx in one cycle
	clear_ctrl; VRFWrite = 1; step;
	clear_ctrl;
end
endtask

// VSTORE Vx (Kb):  IR = x x b b 1 1 0 0
task do_vstore;
	input [1:0] vx;
	input [7:0] addr;
begin
	IR = {vx, 2'b01, 4'b1100};
	Kdata2 = addr;
	// decode: X1 <- Vx, R2 <- K register
	clear_ctrl; X1Load = 1; R2Ld = 1; step;
	// four memory writes: MEM[R2] <- X1 element i, R2 <- R2 + 1
	clear_ctrl; MemWrite = 1; MemIn = 3'b000; R2Sel = 1; R2Ld = 1; step;
	clear_ctrl; MemWrite = 1; MemIn = 3'b001; R2Sel = 1; R2Ld = 1; step;
	clear_ctrl; MemWrite = 1; MemIn = 3'b010; R2Sel = 1; R2Ld = 1; step;
	clear_ctrl; MemWrite = 1; MemIn = 3'b011; R2Sel = 1; R2Ld = 1; step;
	clear_ctrl;
end
endtask

// VADD Va Vb:  IR = a a b b 1 1 1 0
task do_vadd;
	input [1:0] va;
	input [1:0] vb;
begin
	IR = {va, vb, 4'b1110};
	// decode: X1 <- Va, X2 <- Vb
	clear_ctrl; X1Load = 1; X2Load = 1; step;
	// four parallel adds into T0..T3
	clear_ctrl; VoutSel = 0; T0Ld = 1; T1Ld = 1; T2Ld = 1; T3Ld = 1; step;
	// write result into Va
	clear_ctrl; VRFWrite = 1; step;
	clear_ctrl;
end
endtask

// ============================== tests ================================ //
initial begin
	errors = 0;
	clock  = 0;
	reset  = 0;
	IR     = 8'b0;
	Kdata2 = 8'b0;
	R1wire = 8'h5A;
	clear_ctrl;

	for (i = 0; i < 256; i = i + 1) mem[i] = 8'h00;
	// handout example data
	mem[8'h10] = 8'd5;  mem[8'h11] = 8'd6;  mem[8'h12] = 8'd7;  mem[8'h13] = 8'd8;
	mem[8'h14] = 8'd1;  mem[8'h15] = 8'd2;  mem[8'h16] = 8'd3;  mem[8'h17] = 8'd4;
	// overflow / address-wrap data
	mem[8'hFE] = 8'hFF; mem[8'hFF] = 8'h80; mem[8'h00] = 8'h7F; mem[8'h01] = 8'h00;
	mem[8'h20] = 8'h02; mem[8'h21] = 8'h80; mem[8'h22] = 8'h01; mem[8'h23] = 8'h00;

	#2  reset = 1;		// clean 0->1 edge triggers the async clears
	#23 reset = 0;
	step;

	check(v0 | v1 | v2 | v3, 32'h0, "VRF cleared by reset");

	// ---- Test 1: the handout example ---------------------------------
	$display("--- Test 1: handout example ---");
	do_vload(2'd0, 8'h10);
	check(v0, 32'h05060708, "VLOAD V0,(0x10)        V0");
	check({24'b0, R2wire}, 32'h14, "R2 after 4 increments");
	do_vload(2'd1, 8'h14);
	check(v1, 32'h01020304, "VLOAD V1,(0x14)        V1");
	do_vadd(2'd0, 2'd1);
	check(v0, 32'h06080A0C, "VADD V0,V1             V0");
	check(v1, 32'h01020304, "VADD V0,V1             V1 unchanged");
	do_vstore(2'd0, 8'h10);
	check({mem[8'h10], mem[8'h11], mem[8'h12], mem[8'h13]}, 32'h06080A0C,
	      "VSTORE V0,(0x10)  MEM[0x10..0x13]");
	check({mem[8'h14], mem[8'h15], mem[8'h16], mem[8'h17]}, 32'h01020304,
	      "                  MEM[0x14..0x17]");

	// ---- Test 2: no carry between elements, address wraps mod 256 ----
	$display("--- Test 2: element overflow and address wrap ---");
	do_vload(2'd2, 8'hFE);	// reads 0xFE, 0xFF, 0x00, 0x01
	check(v2, 32'hFF807F00, "VLOAD V2,(0xFE) wraps  V2");
	do_vload(2'd3, 8'h20);
	check(v3, 32'h02800100, "VLOAD V3,(0x20)        V3");
	do_vadd(2'd2, 2'd3);	// FF+02=01, 80+80=00, 7F+01=80, 00+00=00
	check(v2, 32'h01008000, "VADD V2,V3 (no carries) V2");
	do_vstore(2'd2, 8'hFE);	// writes 0xFE, 0xFF, 0x00, 0x01
	check({mem[8'hFE], mem[8'hFF], mem[8'h00], mem[8'h01]}, 32'h01008000,
	      "VSTORE V2,(0xFE) wraps MEM");

	// ---- Test 3: same register as both operands ----------------------
	$display("--- Test 3: VADD V1,V1 ---");
	do_vadd(2'd1, 2'd1);
	check(v1, 32'h02040608, "VADD V1,V1             V1");
	check(v3, 32'h02800100, "other registers        V3 unchanged");

	// ---- Test 4: scalar STORE path still selects R1 ------------------
	$display("--- Test 4: scalar path ---");
	clear_ctrl; MemIn = 3'b100; #1;
	check({24'b0, MemDataIn}, 32'h5A, "MemIn=100 passes R1");

	// ---- summary -----------------------------------------------------
	if (errors == 0) $display("=== ALL TESTS PASSED ===");
	else             $display("=== %0d TEST(S) FAILED ===", errors);
	$stop;
end

endmodule
