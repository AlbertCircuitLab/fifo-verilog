@echo off
if not exist build mkdir build

echo === directed test ===
iverilog -o build/directed.vvp rtl/fifo_flags.v tb/tb_fifo_flags.v
if errorlevel 1 exit /b 1
vvp build/directed.vvp

echo === random test ===
iverilog -o build/random.vvp rtl/fifo_flags.v tb/tb_fifo_rand.v
if errorlevel 1 exit /b 1
vvp build/random.vvp