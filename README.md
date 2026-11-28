# UART (TX + RX) with a Class-Based SystemVerilog Testbench

A parameterizable UART (transmitter, receiver and baud generator) with an internal TX-to-RX loopback, verified by a self-checking, constrained-random, class-based SystemVerilog testbench.

- **Frame format:** 1 start bit, 8 data bits (LSB first), 1 stop bit, no parity
- **Default configuration:** 100 MHz clock, 9600 baud (10416 clocks per bit)
- **Receiver:** 16x oversampling
- **Simulator used for the testbench:** Questa 10.7c

---

## Design overview

```
                 +----------------------------------------------+
   tran_bit ---->|  uart_transmitter --- tx_rx_line ---+        |----> tx_serial
   tx_in[7:0] -->|        ^  busy                      |        |----> tx_rx_busy
                 |        | tx_en                      v        |
                 |   +----------+              uart_receiver    |----> rx_data_out[7:0]
   clk, rst_n -->|   | baud_gen |--- rx_en --->      |          |----> rx_busy
                 |   +----------+                    |          |----> framing_err
                 |                                              |----> data_valid
                 +----------------------- uart_top ------------+
```

| Module | Role |
|---|---|
| `uart_top` | Top level. Instantiates the baud generator, transmitter and receiver and connects `tx_out` to the receiver input internally (loopback). |
| `baud_gen` | Generates `tx_en` (one pulse every `freq/baud` clocks) and `rx_en` (one pulse every `freq/(baud*16)` clocks). |
| `uart_transmitter` | FSM: `IDLE`, `START`, `DATA`, `STOP`. A one-clock `tran_bit` pulse with `tx_in` starts a frame. |
| `uart_receiver` | FSM with 16x oversampling. Outputs `rx_data_out`, `rx_busy`, `framing_err` and `data_valid`. |

### `uart_top` ports

| Port | Dir | Description |
|---|---|---|
| `clk`, `rst_n` | in | Clock and active-low asynchronous reset |
| `tran_bit` | in | Transmit request (one-clock pulse) |
| `tx_in[7:0]` | in | Byte to transmit |
| `tx_serial` | out | Tap on the internal serial line |
| `tx_rx_busy` | out | Transmitter busy |
| `rx_data_out[7:0]` | out | Received byte |
| `rx_busy` | out | Receiver busy |
| `framing_err` | out | Stop bit sampled as 0 |
| `data_valid` | out | Received byte valid |

Parameters: `freq` (default 100000000) and `baud` (default 9600).

---

## Testbench architecture

```
 generator --(gen2driv)--> driver ----------------> DUT (via virtual interface)
                             |                        |
                         (drv2scb)                 monitor
                             |                        |
                             +-----> scoreboard <-(mon2scb)
```

| File | Purpose |
|---|---|
| `interface.sv` | `uart_intf` with two modports: `mp_drv` and `mp_mon`. Includes a TB-only `inj_ferr` flag. |
| `transaction.sv` | `tx_in` (randc), `bad_stop` (rand, weighted 4:1 toward good frames), and the fields filled in by the monitor. |
| `generator.sv` | Sends corner values `00`, `FF`, `55`, `AA` first, then constrained-random frames. |
| `driver.sv` | Waits for reset and for TX idle, pulses `tran_bit` with `tx_in`, waits for `tx_rx_busy` to rise and fall, then idles `gap_bits` bit times (default 2). |
| `monitor.sv` | Waits for `rx_busy` to fall (receiver reached its stop state), samples 3/4 of a bit later, and sends the observation to the scoreboard. |
| `scoreboard.sv` | Compares expected and observed results, counts PASS/FAIL, prints the final report. |
| `environment.sv` | Builds the components and mailboxes, runs everything, applies a timeout. |
| `test.sv` | Test module; passes `CPB` (clocks per bit) and `N` (frame count) to the environment. |
| `uart_tb_top.sv` | Top module `tb_top`: clock, reset, interface, DUT, and framing-error injection. |

### Checks

| Frame type | Expected result |
|---|---|
| Good frame | `data_valid == 1`, `framing_err == 0`, `rx_data_out == tx_in` |
| Corrupted stop bit | `framing_err == 1`, `data_valid == 0` |

### Framing-error injection

The receiver is fed only by the internal loopback, so there is no external pin to corrupt. When a frame has `bad_stop = 1`, `uart_tb_top.sv` uses `force` on `dut_sv.tx_rx_line`: it holds the line low for 3/4 of a bit time starting when the transmitter's `busy` falls (the start of the stop bit), then releases it.

### Parameters

`CPB = freq / baud` is computed once in `tb_top` and passed down, so the driver and monitor timing follows the DUT configuration. The number of frames is `N` (default 12) in `uart_tb_top.sv`.

---

## Repository layout

```
.
├── rtl/
│   ├── baud_gen.sv
│   ├── uart_transmitter.sv
│   ├── uart_receiver.sv
│   └── uart_top.sv
├── tb/
│   ├── interface.sv
│   ├── transaction.sv
│   ├── generator.sv
│   ├── driver.sv
│   ├── monitor.sv
│   ├── scoreboard.sv
│   ├── environment.sv
│   ├── test.sv
│   └── uart_tb_top.sv
└── README.md
```

---

## Running the simulation

### Questa / ModelSim

Compile only the RTL files and `uart_tb_top.sv`. The other TB files are pulled in through `` `include `` and must **not** be compiled separately.

```tcl
vlib work
vlog -sv +incdir+tb rtl/baud_gen.sv rtl/uart_transmitter.sv rtl/uart_receiver.sv rtl/uart_top.sv tb/uart_tb_top.sv
vsim -c -voptargs=+acc work.tb_top -do "run -all; quit -f"
```

Simulate the module **`tb_top`**. Simulating `work.uart_tb_top_sv_unit` fails with a virtual-interface resolution error, because that scope has no interface instance.

### Vivado

- Set every `.sv` file to type **SystemVerilog**.
- Put the TB files under **Simulation Sources** and set the top to `tb_top`.
- Mark every TB file except `uart_tb_top.sv` as **Global Include**, so each is compiled only through `` `include ``.
- The Vivado flow has not been verified for this testbench. Use Questa if Vivado's SystemVerilog support rejects the class-based code.

### Expected result

A passing run ends with a summary of this form:

```
=========== SCOREBOARD ===========
 PASS = 12   FAIL = 0   expected = 12
 TEST PASSED
==================================
```

`TIMEOUT` in the report means the scoreboard did not see all frames.

---

## Findings from verification

These were observed while bringing up the testbench.

1. **Transmitter stuck in `START` (bug).** In the original `uart_transmitter`, both branches of the `START` state set `next_state = START`, so the FSM never reached `DATA`. `tx_rx_busy` rose and never fell, and no frame was sent. The fix is `next_state = DATA;` when `tx_en` is high. A registered rewrite that also removes the combinational latches is the version to use in `rtl/uart_transmitter.sv`.
2. **`data_valid` is a level, not a pulse.** It stays high for about one bit time. On a bad stop bit it rises first and drops about half a bit later, when `framing_err` rises, so a consumer that latches on `data_valid` could capture bad data.
3. **Receiver alignment relies on the shared baud generator.** The receiver's sample counter free-runs from reset and is not aligned to the start-bit edge. Its start detection is one bit late (`rx_busy` rises about two bit times after `tran_bit`). The loopback works because `tx_en` and `rx_en` come from the same `baud_gen` with an exact 16:1 ratio. An external transmitter would need a start-edge-synchronized sampler.
4. **Latches in the receiver and original transmitter.** `inter_data`, `rx_data` and `nex_state` are not assigned on every path of their `always_comb` blocks. The `busy` input of the receiver is unused.
5. **Baud generator limits.**
   - `freq/(baud*16)` is integer division, so for non-exact ratios the receiver sample point drifts across a frame.
   - Both counters are 16 bits wide, so `freq/baud` must stay below 65536. At 100 MHz this fails for baud rates below about 1526.

Findings 1 to 3 were confirmed in RTL simulation. Findings 4 and 5 come from reading the code.

---

## Known limitations and next steps

- TX and RX are verified only through the internal loopback. There is no external RX input.
- Not yet covered: `tran_bit` asserted while busy (should be ignored), non-exact baud ratios (for example 50 MHz at 115200), and a back-to-back stress run (`drv.gap_bits = 0`).
- No functional coverage collection.
- Parity and multiple stop bits are not supported by the design.
