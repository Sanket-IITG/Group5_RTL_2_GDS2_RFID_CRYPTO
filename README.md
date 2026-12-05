# RFID_crypto — `crypto_rfid_top` RTL-to-GDSII

**EE5239 Course Project · Group 5**

A crypto-RFID baseband subsystem taken from RTL to a signed-off GDSII layout on the SCL 180 nm 4-metal process. It combines an APB slave interface, an RFID oversampler, an ISO 14443-A Manchester decoder and a PRESENT-80 cipher core.

---

## 1. What the design does

Hardware sits between an RFID antenna and a cryptographic engine. A frame received over the air is decoded and encrypted with PRESENT-80, with no software involved. A 2-bit control register on the APB bus selects one of three modes:

| Mode | Name | What happens |
|---|---|---|
| 0 | Live RFID | `rfid_rx_bit` → oversampler → decoder → cipher → APB registers |
| 1 | DBB loopback | A 576-bit Manchester bitstream is pre-loaded into 18 APB registers; writing the last one starts the decode chain |
| 2 | Crypto loopback | Plaintext is written into two APB registers; writing the second one starts the cipher |

---

## 2. Technology and tools

| Item | Value |
|---|---|
| Process | SCL 180 nm CMOS, 4 metals (M1, M2, M3, TOP_M) |
| Standard cells | SCL `tsl18fs120` |
| Clock | 50 MHz (20 ns) |
| RTL simulation / gate-level simulation | Cadence Xcelium 22.09 |
| Synthesis | Synopsys Design Compiler T-2022.03-SP5 |
| Place and route | Synopsys IC Compiler II U-2022.12-SP3 |
| DRC / LVS / antenna | Siemens Calibre 2022.4 |
| Static timing analysis | Synopsys PrimeTime T-2022.03-SP2 |

---

## 3. Results at a glance

| Stage | Result |
|---|---|
| RTL verification | 31 hard checks run, 30 passed, 1 design finding documented |
| Synthesis (SS, 50 MHz) | 3,303 cells, 0 setup / hold violations, 115,072 µm² cell area |
| Place and route | 477.92 µm × 476.80 µm die (0.228 mm²), 61.9 % core utilization |
| DRC | 0 results |
| LVS | CORRECT |
| Antenna | 0 violations |
| Setup STA (SS) | WNS +3.73 ns |
| Hold STA (FF) | WNS +0.01 ns |
| Gate-level simulation (SS and FF, SDF) | 4 / 4 system testbenches pass at each corner |

Full details are in the reports under [`Docs/`](Docs/).

---

## 4. Repository structure

```
RFID_crypto/
├── README.md
├── RTL/                          Verilog source of crypto_rfid_top and sub-modules
├── Verification/                 RTL testbenches, run scripts and verification report
│   ├── Scripts/                  run_tests.sh
│   ├── Testbenches/              tb_crypto_rfid_top (×3), tb_dbb_decoder, tb_dbb_oversampler,
│                                 tb_mode1_group (×4), tb_mode_switch, tb_present_80_cipher,
│                                 tb_present_pbox, tb_present_sbox
├── Synthesis/                    Design Compiler scripts, SDC, reports, gate netlist
├── Physical_Design/              ICC2 place-and-route
│   ├── Scripts/                  01_init.tcl … 08_gds.tcl, hold and antenna ECO scripts
│   ├── Reports/                  report_qor after CTS, after route and final
│   ├── Outputs/                  LEF, DEF, post-layout netlists, SDC, SPEF
│   └── Images/                   layout screenshots
├── Physical_Verification/        Calibre
│   ├── DRC/                      run_drc.sh + DRC summary
│   ├── LVS/                      run_lvs.sh + LVS report
│   └── Antenna/                  run_antenna.sh + antenna summary and results
├── STA_Signoff/                  PrimeTime
│   ├── Scripts/                  setup (SS), hold (FF) and hold-ECO scripts
│   ├── Reports/                  QoR and reg-to-reg timing reports
│   ├── ECO/                      hold-fix change file applied in ICC2
│   └── SDF/                      SS and FF SDF files for gate-level simulation
├── Post_Layout_Simulation/       Xcelium gate-level simulation with SDF
│   ├── Scripts/
│   └── Logs/
├── Tapeout/                      Final GDSII and checksums
└── Docs/                         Project reports
    ├── Physical_Design_Report.pdf
    ├── Synthesis_Report.pdf
    └── verification_report.pdf
```

---

## 5. Flow

```
RTL ──► RTL simulation ──► Synthesis (DC) ──► Place and route (ICC2) ──► GDSII
                                                     ▲                    │
                                                     │                    ▼
                                             ECO (hold, antenna) ◄── DRC · LVS · Antenna · STA
                                                                          │ all clean
                                                                          ▼
                                                            Gate-level simulation (SDF) ──► Tapeout
```

### 5.1 Place and route order (`Physical_Design/Scripts/`)

| # | Script | Opens block | Saves block |
|---|---|---|---|
| 1 | `01_init.tcl` | — | `_init` |
| 2 | `02_floorplan.tcl` | `_init` | `_fp` |
| 3 | `03_power.tcl` | `_fp` | `_power` |
| 4 | `04_place.tcl` | `_power` | `_place` |
| 5 | `05_cts.tcl` | `_place` | `_cts` |
| 6 | `06_route.tcl` | `_cts` | `_route` |
| 7 | `07_eco_drc_fix.tcl` | `_route` | `_eco` |
| 8 | `09_hold_eco.tcl` | `_eco` | `_eco_hold` |
| 9 | `12_antenna_auto.tcl` (3 passes) | `_eco_hold` | `_eco_ant` → `_eco_ant3` |
| 10 | `08_filler_antenna.tcl` | `_eco_ant3` | `_final` |
| 11 | `07_signoff.tcl` | `_final` | `_signoff` |
| 12 | `08_gds.tcl` | `_signoff` | GDSII, LEF, DEF, netlists |

### 5.2 Signoff commands

```bash
# Calibre
bash Physical_Verification/DRC/run_drc.sh
bash Physical_Verification/LVS/run_lvs.sh
bash Physical_Verification/Antenna/run_antenna.sh

# PrimeTime
bash STA_Signoff/Scripts/run_sta.sh

# Gate-level simulation (bash; from csh use `bash -c`)
env SIM_CORNER=ss bash Post_Layout_Simulation/Scripts/run_tests.sh all
env SIM_CORNER=ff bash Post_Layout_Simulation/Scripts/run_tests.sh all
```

Paths inside the scripts point to the group's project area (`/storage/EE5239G5/`). Change them to match your own setup.

---

## 6. Notes

- **PDK files are not included.** The SCL 180 nm libraries, technology files, Calibre rule decks and cell simulation models are covered by the PDK licence. Point the scripts to your own installed copy.
- **Timing signoff is PrimeTime.** ICC2 uses one library model for both its SS and FF scenarios, so its own timing numbers are for reference only.
- **Gate-level simulation** runs the 4 system testbenches. Unit and white-box testbenches need internal hierarchy that no longer exists in the flat netlist; they are covered at RTL.
- **Metal density and fill** are handled at full-chip level.

---

## 7. Team

Group 5 · EE5239
1. Sanket Ravindra Daduria 230102085
2. Smit Dinkar Kadu 230102090
3. Anshika Raj Yadav 230102111
4. Shantanu Barai 230108011
5. Youkta Mandavkar 230108062