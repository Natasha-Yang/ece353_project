# Nov 30: simulate the vector datapath on its own (no .mif needed)
# In ModelSim:  cd to processor_v3_verilog, then   do vector_sim.do
vlib work

vlog -vlog01compat -work work register_8bit.v
vlog -vlog01compat -work work register_32bit.v
vlog -vlog01compat -work work mux2to1_8bit.v
vlog -vlog01compat -work work mux5to1_8bit.v
vlog -vlog01compat -work work VRF.v
vlog -vlog01compat -work work VectorUnit.v
vlog -vlog01compat -work work vector_datapath_tb.v

vsim work.vector_datapath_tb

add wave -noupdate /vector_datapath_tb/clock
add wave -noupdate /vector_datapath_tb/reset
add wave -noupdate -radix binary /vector_datapath_tb/IR
add wave -noupdate -divider {Control}
add wave -noupdate /vector_datapath_tb/X1Load
add wave -noupdate /vector_datapath_tb/X2Load
add wave -noupdate /vector_datapath_tb/VRFWrite
add wave -noupdate /vector_datapath_tb/T0Ld
add wave -noupdate /vector_datapath_tb/T1Ld
add wave -noupdate /vector_datapath_tb/T2Ld
add wave -noupdate /vector_datapath_tb/T3Ld
add wave -noupdate /vector_datapath_tb/VoutSel
add wave -noupdate /vector_datapath_tb/R2Sel
add wave -noupdate /vector_datapath_tb/R2Ld
add wave -noupdate /vector_datapath_tb/MemWrite
add wave -noupdate -radix unsigned /vector_datapath_tb/MemIn
add wave -noupdate -divider {Datapath}
add wave -noupdate -radix hexadecimal /vector_datapath_tb/R2wire
add wave -noupdate -radix hexadecimal /vector_datapath_tb/MEMwire
add wave -noupdate -radix hexadecimal /vector_datapath_tb/MemDataIn
add wave -noupdate -radix hexadecimal /vector_datapath_tb/X1
add wave -noupdate -radix hexadecimal /vector_datapath_tb/X2
add wave -noupdate -radix hexadecimal /vector_datapath_tb/T0
add wave -noupdate -radix hexadecimal /vector_datapath_tb/T1
add wave -noupdate -radix hexadecimal /vector_datapath_tb/T2
add wave -noupdate -radix hexadecimal /vector_datapath_tb/T3
add wave -noupdate -divider {Vector registers}
add wave -noupdate -radix hexadecimal /vector_datapath_tb/v0
add wave -noupdate -radix hexadecimal /vector_datapath_tb/v1
add wave -noupdate -radix hexadecimal /vector_datapath_tb/v2
add wave -noupdate -radix hexadecimal /vector_datapath_tb/v3

run -all
wave zoom full
