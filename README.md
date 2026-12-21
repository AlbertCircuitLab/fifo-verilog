# Synchronous FIFO (4 x 8)
[![simulate](https://github.com/AlbertCircuitLab/fifo-verilog/actions/workflows/sim.yml/badge.svg)](https://github.com/AlbertCircuitLab/fifo-verilog/actions/workflows/sim.yml)


A synchronous FIFO (first in, first out buffer) written in Verilog and verified by simulation with Icarus Verilog. It holds 4 items of 8 bits, has `full` and `empty` flags, and refuses writes when full and reads when empty. It is checked by a directed testbench, a random testbench with a reference model, and a regression test added after a  fault injection showed the first testbench missed a bug

## What a FIFO is

A FIFO is a queue in hardware: the first value written is the first value read. It sits between two blocks that produce and consume data at different speeds or in bursts, such as a UART receiver and a CPU, so no data is lost while the slower side catches up.

```
 wr_en, wdata --->  +---------------------------+
                    | mem: 4 slots x 8 bits     | ---> rdata (oldest item)
 rd_en ---------->  | wr_ptr, rd_ptr (3 bits)   | ---> full
 clk, rst ------->  +---------------------------+ ---> empty
```

## Interface

| port | direction | width | meaning |
|---|---|---|---|
| `clk` | input | 1 | clock, rising edge |
| `rst` | input | 1 | synchronous reset, empties the FIFO |
| `wr_en` | input | 1 | write request |
| `wdata` | input | 8 | data to write |
| `rd_en` | input | 1 | read request (removes the oldest item) |
| `rdata` | output | 8 | the oldest item, always visible (valid when `empty` is 0) |
| `full` | output | 1 | 1 when all 4 slots are used |
| `empty` | output | 1 | 1 when no items are stored |

## Behaviour

- A write is accepted when `wr_en` is 1 and the FIFO is not full. Otherwise it is ignored.
- A read is accepted when `rd_en` is 1 and the FIFO is not empty. Otherwise it is ignored.
- A write and a read can happen on the same clock edge.
- `full` and `empty` are judged from the state before the clock edge. A write on a full FIFO is therefore refused even if a read happens on the same edge.

## Design notes

- Storage is a 4-entry memory with a write pointer and a read pointer.
- Each pointer is 3 bits wide. The low 2 bits choose the slot and wrap around by themselves, so the memory behaves as a circular buffer. The top bit counts laps.
- The pointers alone cannot tell full from empty, because both give equal slot numbers. The lap bit separates them:
  - `empty` when the pointers are equal
  - `full` when the low 2 bits are equal and the top bits differ

## Verification

Three verification approaches are combined, because a FIFO has too many possible histories to test exhaustively.

**1. Directed test** (`tb/tb_fifo_flags.v`): 19 hand-written clock ticks that fill the FIFO, drain it, try a write while full, and try a read while empty. After every tick it checks `full`, `empty` and `rdata`. Comparisons use `!==`, so an unknown (`X`) output counts as a failure.

**2. Random test with a reference model** (`tb/tb_fifo_rand.v`): 10,000 ticks of random `wr_en`, `rd_en` and `wdata`. A reference model inside the testbench, a plain array that shifts items forward on each read, predicts what the FIFO must show. The model is built differently from the design, so a shared mistake is unlikely. Every tick is compared. In the run, the FIFO was full on 1,114 ticks and empty on 1,365, so both edge cases were reached.

**3. Fault injection.** Each bug was injected on purpose to check that the testbenches can fail.

| injected bug | directed test | random test |
|---|---|---|
| read pointer never advances | caught | 9,988 errors |
| write accepted on a full FIFO when a read happens on the same tick | **passed (missed it)** | 2,447 errors |

The second bug was missed because the first directed test never did a write and a read at the same time while full. Ticks 13 to 19 were added to cover exactly that case as a regression test. With the bug present, the directed test now reports 2 errors.

## How to run

Requires Icarus Verilog. On Windows, from the top folder of the repo in PowerShell:

```
.\run.bat
```

Expected output:

```
=== directed test ===
PASS
=== random test ===
PASS: 10000 ticks, full 1114 times, empty 1365 times
```

## Files

- `rtl/fifo_flags.v`: the FIFO design
- `tb/tb_fifo_flags.v`: the directed testbench, including the regression ticks
- `tb/tb_fifo_rand.v`: the random testbench with a reference model
- `run.bat`: builds and runs both testbenches

## Status

Verified by simulation only (Icarus Verilog). The design has not been synthesized or run on an FPGA.