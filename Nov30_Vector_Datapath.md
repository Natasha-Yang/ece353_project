# Lab of Nov 30: Vector Unit Datapath

ECE352 course project: SIMD (vector) extension for the multicycle processor.

## 1. What this lab asks for

The course project adds **vector instructions** to the 8-bit multicycle processor. The work is split over three labs:

| Lab | Deliverable | Weight |
|---|---|---|
| Nov 23 | `nop` (`10000001`), `stop` (`00000001`) and the 16-bit cycle counter | 5% |
| **Nov 30** | **Datapath of the vector unit in Verilog.** The control unit does not need to be finished. TAs check progress during the lab. | **30%** |
| Dec 7 | Complete processor (datapath and control) demoed and tested. Submit the Verilog and the test programs (assembly and binary). | 65% |

This lab is therefore about **building the hardware** that the vector instructions will use. Making the FSM drive that hardware is next week's work.

## 2. The vector extension in brief

The CPU gains four **vector registers**, `V0`–`V3`. Each is 32 bits wide and holds four 8-bit elements, for example `(6, 8, 10, 12)`, which is stored as `0x06080A0C`.

| Instruction | Meaning | Encoding (bits 7..0) |
|---|---|---|
| `VLOAD X1 (R2)` | `X1 = (MEM[R2], MEM[R2+1], MEM[R2+2], MEM[R2+3])`; addresses wrap mod 256 | `X1 X1 R2 R2 1 0 1 0` |
| `VSTORE X1 (R2)` | write the four elements of `X1` to `MEM[R2..R2+3]` | `X1 X1 R2 R2 1 1 0 0` |
| `VADD X1 X2` | `X1 = X1 + X2`, element by element (each 8-bit sum wraps on its own) | `X1 X1 X2 X2 1 1 1 0` |

`X1`/`X2` are vector register numbers and `R2` is a scalar `K` register holding the memory address.

## 3. The datapath that was built

This follows the handout's figure (the red region) plus the R2 incrementer detail.

```
                      IR[7:6]  IR[5:4]
                         |        |
                    +----v--------v----+
   {T0,T1,T2,T3} -->| vdataw    VRF    |  vreg1 = IR[7:6], vreg2 = IR[5:4]
   VRFWrite ------->|  V0..V3 (4x32b)  |  vregw = IR[7:6]
                    | vdata1    vdata2 |
                    +----+--------+----+
                         |        |
               X1Load -> X1       X2 <- X2Load        (32-bit temp registers)
                         |        |
         +---------------+---+----+---------------+
         | byte0  byte1  byte2  byte3   (of X1/X2)|
         |  (+)    (+)    (+)    (+)   four 8-bit adders
         +---+------+------+------+---------------+
             |      |      |      |      MEMwire (memory output, 8b)
           [mux]  [mux]  [mux]  [mux] <---- same byte to all four
             |      |      |      |      VoutSel: 0 = adder, 1 = memory
            T0     T1     T2     T3   <- T0Ld..T3Ld  (8-bit temp registers)


  Memory write data (MemIn mux)          R2 address register
  000 -> X1[31:24] (element 0)           R2Sel=0 -> RF data2 (K register)
  001 -> X1[23:16] (element 1)           R2Sel=1 -> R2 + 1
  010 -> X1[15:8]  (element 2)           loads when R1R2Load | R2Ld
  011 -> X1[7:0]   (element 3)
  100 -> R1 (scalar STORE)
```

### New control signals

| Signal | Width | Effect |
|---|---|---|
| `X1Load`, `X2Load` | 1 | Load X1 from `vdata1` and X2 from `vdata2` |
| `VRFWrite` | 1 | Write `{T0,T1,T2,T3}` into `V[IR[7:6]]` |
| `T0Ld`–`T3Ld` | 1 each | Load each T register |
| `VoutSel` | 1 | `0`: T registers take the adder outputs (VADD). `1`: they take the memory byte (VLOAD). |
| `R2Sel` | 1 | `0`: R2 input is RF `data2` (original behaviour). `1`: R2 input is `R2 + 1`. |
| `R2Ld` | 1 | Load R2 on its own (R2 still also loads with `R1R2Load`) |
| `MemIn` | 3 | Memory write data: `000`–`011` select X1 element 0–3, `100` selects R1. This is the input order in the handout's figure. |

### Design decisions

- **Element order.** Element 0 is bits `[31:24]`, which matches the handout's `(6,8,10,12) = 0x06080a0c`. So `T0` ↔ `MEM[R2]` ↔ `[31:24]`, and `T3` ↔ `MEM[R2+3]` ↔ `[7:0]`.
- **Separate adders.** Four separate 8-bit adders mean a carry never crosses from one element into the next. A single 32-bit add would be wrong.
- **Register numbers come straight from IR.** `IR[7:6]` gives the first operand and destination (`vreg1`, `vregw`), and `IR[5:4]` gives the second (`vreg2`). This is the same field layout as the scalar instructions.
- **R2 enable is `R1R2Load | R2Ld`.** The existing decode cycle (`c2`) keeps loading R2 exactly as before, and the vector states can then increment R2 alone.
- **Address wrap-around for free.** `R2 + 1` is an 8-bit add, so `0xFF + 1 = 0x00`, which is the `MOD 256` the ISA asks for.
- **MemIn order follows the handout.** The four X1 bytes are on inputs `000`–`011` and R1 is on `100`, as in the handout's figure. So the scalar STORE state (`c3_store`) now sets `MemIn = 100`.
- **Scalar instructions are unaffected.** The FSM drives every new signal to 0 by default (`R2Sel = 0` selects RF `data2`). MemIn's default of `000` puts X1 element 0 on the memory data input, but that only matters when `MemWrite = 1`, and the one scalar state that writes memory (`c3_store`) sets `MemIn = 100` to select R1. The processor therefore behaves exactly as it did on Nov 23.

## 4. What changed, file by file

All files are in [processor_v3_verilog/](processor_v3_verilog/).

**New files**

| File | Contents |
|---|---|
| [VRF.v](processor_v3_verilog/VRF.v) | Vector register file: four 32-bit registers, two read ports that need no clock, one write port that writes on the clock edge, async reset |
| [register_32bit.v](processor_v3_verilog/register_32bit.v) | 32-bit register with enable and async clear (used for X1 and X2) |
| [VectorUnit.v](processor_v3_verilog/VectorUnit.v) | VRF + X1/X2 + four 8-bit adders + four VoutSel muxes + T0–T3 |
| [vector_datapath_tb.v](processor_v3_verilog/vector_datapath_tb.v) | Testbench that checks its own results (see section 6) |
| [vector_sim.do](processor_v3_verilog/vector_sim.do) | ModelSim script that compiles and runs that testbench, with waveforms |

**Modified files**

| File | Change |
|---|---|
| [multicycle.v](processor_v3_verilog/multicycle.v) | Adds the `VectorUnit` instance, the `MemIn` mux in front of memory `data`, and the `R2Sel` mux with the `+1` adder. R2's enable becomes `R1R2Load \| R2Ld`. Adds wires for all new signals. |
| [FSM.v](processor_v3_verilog/FSM.v) | Adds 11 new control outputs. They default to 0 at the top of the output `always` block. The one change to an existing state is that `c3_store` sets `MemIn = 100` so that STORE still writes R1. |
| [compile.do](processor_v3_verilog/compile.do) | Compiles the three new modules |
| [multicycle.qsf](processor_v3_verilog/multicycle.qsf) | Adds the three new modules to the Quartus project |
| [wave.do](processor_v3_verilog/wave.do) | Adds a "Vector datapath" group: R2, memory write data, X1, X2, T0–T3, V0–V3 |

## 5. How each instruction will use the datapath

These are the control sequences the testbench applies, and they are the plan for the Dec 7 FSM. `c1` (fetch) and `c2` (decode) are the existing shared states. In `c2`, `R1R2Load` already loads R2 with `K[IR[5:4]]`, which is the address VLOAD and VSTORE need. Asserting `X1Load`/`X2Load` in `c2` for every instruction is harmless, because only vector instructions read X1 and X2.

**VADD A B (4 cycles)**

| Cycle | Signals |
|---|---|
| c2 | `X1Load=1, X2Load=1` (X1 ← V[A], X2 ← V[B]) |
| c3 | `VoutSel=0, T0Ld=T1Ld=T2Ld=T3Ld=1` (four sums into T) |
| c4 | `VRFWrite=1` (V[A] ← {T0,T1,T2,T3}) |

**VLOAD A (B) (7 cycles)**

| Cycle | Signals |
|---|---|
| c2 | `R1R2Load=1` (R2 ← K[B]) |
| c3 | `MemRead=1, AddrSel=0, VoutSel=1, T0Ld=1, R2Sel=1, R2Ld=1` |
| c4 | same as c3, with `T1Ld` |
| c5 | same as c3, with `T2Ld` |
| c6 | same as c3, with `T3Ld` |
| c7 | `VRFWrite=1` |

`MemRead=1` is required because [memory.v](processor_v3_verilog/memory.v) forces its output to 0 when `MemRead=0`.

**VSTORE A (B) (6 cycles)**

| Cycle | Signals |
|---|---|
| c2 | `R1R2Load=1, X1Load=1` (R2 ← K[B], X1 ← V[A]) |
| c3 | `MemWrite=1, AddrSel=0, MemIn=000, R2Sel=1, R2Ld=1` |
| c4 | same as c3, with `MemIn=001` |
| c5 | same as c3, with `MemIn=010` |
| c6 | same as c3, with `MemIn=011` |

**Why reading and incrementing in the same cycle works.** The memory is clocked on the **inverted** clock, so it latches the address (and any write data) at the falling edge in the middle of the cycle. R2 changes only at the next rising edge. Each cycle therefore uses the old R2 value for its memory access, and then R2 moves on to the next address.

## 6. Testing

### Vector datapath testbench (new)

Until the FSM exists, [vector_datapath_tb.v](processor_v3_verilog/vector_datapath_tb.v) acts as the control unit. It drives the cycle sequences from section 5 into the real `VectorUnit`, plus an R2 path and MemIn mux wired exactly as in `multicycle.v`, plus a 256-byte memory model. It then checks the results:

| Test | Checks |
|---|---|
| Reset | All vector registers are 0 |
| Handout example | `VLOAD V0,(0x10)` → `05060708`; R2 ends at `0x14`; `VLOAD V1,(0x14)` → `01020304`; `VADD V0,V1` → `06080A0C`; `VSTORE V0,(0x10)` writes 6, 8, 10, 12; neighbouring memory is unchanged |
| Overflow and wrap | `VLOAD` from `0xFE` reads `FE, FF, 00, 01`; `FF807F00 + 02800100 = 01008000` (a single 32-bit add would give `02008000`); `VSTORE` to `0xFE` wraps correctly |
| Same register twice | `VADD V1,V1` → `02040608`; other registers are unchanged |
| Scalar path | `MemIn=100` passes R1, so a normal STORE is unaffected |

**To run it:** open ModelSim, `cd` into `processor_v3_verilog`, then enter `do vector_sim.do`. Every line should print `PASS`, followed by `=== ALL TESTS PASSED ===`. No `.mif` file is needed.

> **Status:** this code has not been compiled or simulated yet, because no Verilog simulator was available on the machine where it was written. Run the testbench in ModelSim before demoing it.

### Regression check (existing programs)

Because all new control signals are 0, the Nov 23 test programs (for example `wk1test1`, which should end with `k0=00 k1=1F k2=03 k3=03`) should give the same results as before. Run them with the usual `compile.do` / `simulate.do` flow.

## 7. Next steps for Dec 7

1. **Widen the FSM state register.** `state` is 4 bits and all 16 codes (0–15) are already used. The vector states (about 11 more) need a 5-bit `state`.
2. **Decode the new opcodes in `c2`.** Low nibbles `1010` (VLOAD), `1100` (VSTORE) and `1110` (VADD) don't clash with any existing check. Today they fall into `else state = 0`.
3. **Add the states from section 5**, setting the new signals in each.
4. **Write test programs** with the updated assembler ([ppoolad/multicycle_assembler](https://github.com/ppoolad/multicycle_assembler), which supports `vload`/`vstore`/`vadd`). Start with the handout example, then add the wrap-around and overflow cases above.
5. *(Optional)* Show the V registers on the HEX displays or LEDs for the board demo.
