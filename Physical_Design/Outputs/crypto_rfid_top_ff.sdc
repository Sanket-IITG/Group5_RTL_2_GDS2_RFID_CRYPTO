################################################################################
#
# Design name:  crypto_rfid_top_signoff
#
# Created by icc2 write_sdc on Thu Nov 26 18:50:17 2026
#
################################################################################

set sdc_version 2.1
set_units -time ns -resistance kOhm -capacitance pF -voltage V -current uA

################################################################################
#
# Units
# time_unit               : 1e-09
# resistance_unit         : 1000
# capacitive_load_unit    : 1e-12
# voltage_unit            : 1
# current_unit            : 1e-06
# power_unit              : 1e-12
################################################################################


# Mode: func
# Corner: ff
# Scenario: func_ff

# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 45
create_clock -name clk -period 20 -waveform {0 10} [get_ports {clk}]
set_propagated_clock [get_clocks {clk}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 52
set_false_path -from [get_ports {rst_n}]
set_load -pin_load 0.05 [get_ports {prdata[31]}]
set_load -pin_load 0.05 [get_ports {prdata[30]}]
set_load -pin_load 0.05 [get_ports {prdata[29]}]
set_load -pin_load 0.05 [get_ports {prdata[28]}]
set_load -pin_load 0.05 [get_ports {prdata[27]}]
set_load -pin_load 0.05 [get_ports {prdata[26]}]
set_load -pin_load 0.05 [get_ports {prdata[25]}]
set_load -pin_load 0.05 [get_ports {prdata[24]}]
set_load -pin_load 0.05 [get_ports {prdata[23]}]
set_load -pin_load 0.05 [get_ports {prdata[22]}]
set_load -pin_load 0.05 [get_ports {prdata[21]}]
set_load -pin_load 0.05 [get_ports {prdata[20]}]
set_load -pin_load 0.05 [get_ports {prdata[19]}]
set_load -pin_load 0.05 [get_ports {prdata[18]}]
set_load -pin_load 0.05 [get_ports {prdata[17]}]
set_load -pin_load 0.05 [get_ports {prdata[16]}]
set_load -pin_load 0.05 [get_ports {prdata[15]}]
set_load -pin_load 0.05 [get_ports {prdata[14]}]
set_load -pin_load 0.05 [get_ports {prdata[13]}]
set_load -pin_load 0.05 [get_ports {prdata[12]}]
set_load -pin_load 0.05 [get_ports {prdata[11]}]
set_load -pin_load 0.05 [get_ports {prdata[10]}]
set_load -pin_load 0.05 [get_ports {prdata[9]}]
set_load -pin_load 0.05 [get_ports {prdata[8]}]
set_load -pin_load 0.05 [get_ports {prdata[7]}]
set_load -pin_load 0.05 [get_ports {prdata[6]}]
set_load -pin_load 0.05 [get_ports {prdata[5]}]
set_load -pin_load 0.05 [get_ports {prdata[4]}]
set_load -pin_load 0.05 [get_ports {prdata[3]}]
set_load -pin_load 0.05 [get_ports {prdata[2]}]
set_load -pin_load 0.05 [get_ports {prdata[1]}]
set_load -pin_load 0.05 [get_ports {prdata[0]}]
set_load -pin_load 0.05 [get_ports {pready}]
set_load -pin_load 0.05 [get_ports {rfid_tx_bit}]
# Warning: Libcell power domain derates are skipped!

# Set latency for io paths.
# -origin useful_skew
set_clock_latency 1.13998 [get_clocks {clk}]
# Set propagated on clock sources to avoid removing latency for IO paths.
set_propagated_clock  [get_ports {clk}]
set_clock_uncertainty -setup 2 [get_clocks {clk}]
set_clock_uncertainty -hold 0.2 [get_clocks {clk}]
set_clock_transition 0.3 [get_clocks {clk}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 257; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 258
set_input_transition 0.5 [get_ports {psel}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 259; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 260
set_input_transition 0.5 [get_ports {penable}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 261; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 262
set_input_transition 0.5 [get_ports {pwrite}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 263; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 264
set_input_transition 0.5 [get_ports {paddr[31]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 265; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 266
set_input_transition 0.5 [get_ports {paddr[30]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 267; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 268
set_input_transition 0.5 [get_ports {paddr[29]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 269; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 270
set_input_transition 0.5 [get_ports {paddr[28]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 271; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 272
set_input_transition 0.5 [get_ports {paddr[27]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 273; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 274
set_input_transition 0.5 [get_ports {paddr[26]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 275; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 276
set_input_transition 0.5 [get_ports {paddr[25]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 277; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 278
set_input_transition 0.5 [get_ports {paddr[24]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 279; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 280
set_input_transition 0.5 [get_ports {paddr[23]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 281; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 282
set_input_transition 0.5 [get_ports {paddr[22]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 283; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 284
set_input_transition 0.5 [get_ports {paddr[21]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 285; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 286
set_input_transition 0.5 [get_ports {paddr[20]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 287; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 288
set_input_transition 0.5 [get_ports {paddr[19]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 289; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 290
set_input_transition 0.5 [get_ports {paddr[18]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 291; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 292
set_input_transition 0.5 [get_ports {paddr[17]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 293; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 294
set_input_transition 0.5 [get_ports {paddr[16]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 295; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 296
set_input_transition 0.5 [get_ports {paddr[15]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 297; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 298
set_input_transition 0.5 [get_ports {paddr[14]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 299; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 300
set_input_transition 0.5 [get_ports {paddr[13]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 301; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 302
set_input_transition 0.5 [get_ports {paddr[12]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 303; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 304
set_input_transition 0.5 [get_ports {paddr[11]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 305; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 306
set_input_transition 0.5 [get_ports {paddr[10]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 307; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 308
set_input_transition 0.5 [get_ports {paddr[9]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 309; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 310
set_input_transition 0.5 [get_ports {paddr[8]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 311; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 312
set_input_transition 0.5 [get_ports {paddr[7]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 313; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 314
set_input_transition 0.5 [get_ports {paddr[6]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 315; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 316
set_input_transition 0.5 [get_ports {paddr[5]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 317; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 318
set_input_transition 0.5 [get_ports {paddr[4]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 319; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 320
set_input_transition 0.5 [get_ports {paddr[3]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 321; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 322
set_input_transition 0.5 [get_ports {paddr[2]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 323; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 324
set_input_transition 0.5 [get_ports {paddr[1]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 325; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 326
set_input_transition 0.5 [get_ports {paddr[0]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 327; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 328
set_input_transition 0.5 [get_ports {pwdata[31]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 329; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 330
set_input_transition 0.5 [get_ports {pwdata[30]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 331; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 332
set_input_transition 0.5 [get_ports {pwdata[29]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 333; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 334
set_input_transition 0.5 [get_ports {pwdata[28]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 335; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 336
set_input_transition 0.5 [get_ports {pwdata[27]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 337; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 338
set_input_transition 0.5 [get_ports {pwdata[26]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 339; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 340
set_input_transition 0.5 [get_ports {pwdata[25]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 341; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 342
set_input_transition 0.5 [get_ports {pwdata[24]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 343; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 344
set_input_transition 0.5 [get_ports {pwdata[23]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 345; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 346
set_input_transition 0.5 [get_ports {pwdata[22]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 347; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 348
set_input_transition 0.5 [get_ports {pwdata[21]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 349; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 350
set_input_transition 0.5 [get_ports {pwdata[20]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 351; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 352
set_input_transition 0.5 [get_ports {pwdata[19]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 353; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 354
set_input_transition 0.5 [get_ports {pwdata[18]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 355; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 356
set_input_transition 0.5 [get_ports {pwdata[17]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 357; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 358
set_input_transition 0.5 [get_ports {pwdata[16]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 359; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 360
set_input_transition 0.5 [get_ports {pwdata[15]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 361; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 362
set_input_transition 0.5 [get_ports {pwdata[14]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 363; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 364
set_input_transition 0.5 [get_ports {pwdata[13]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 365; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 366
set_input_transition 0.5 [get_ports {pwdata[12]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 367; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 368
set_input_transition 0.5 [get_ports {pwdata[11]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 369; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 370
set_input_transition 0.5 [get_ports {pwdata[10]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 371; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 372
set_input_transition 0.5 [get_ports {pwdata[9]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 373; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 374
set_input_transition 0.5 [get_ports {pwdata[8]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 375; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 376
set_input_transition 0.5 [get_ports {pwdata[7]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 377; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 378
set_input_transition 0.5 [get_ports {pwdata[6]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 379; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 380
set_input_transition 0.5 [get_ports {pwdata[5]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 381; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 382
set_input_transition 0.5 [get_ports {pwdata[4]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 383; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 384
set_input_transition 0.5 [get_ports {pwdata[3]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 385; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 386
set_input_transition 0.5 [get_ports {pwdata[2]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 387; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 388
set_input_transition 0.5 [get_ports {pwdata[1]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 389; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 390
set_input_transition 0.5 [get_ports {pwdata[0]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 391; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 392
set_input_transition 0.5 [get_ports {rfid_rx_bit}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 53; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 54
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {psel}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {psel}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 55; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 56
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {penable}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {penable}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 57; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 58
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwrite}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwrite}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 59; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 60
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[31]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[31]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 61; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 62
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[30]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[30]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 63; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 64
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[29]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[29]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 65; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 66
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[28]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[28]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 67; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 68
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[27]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[27]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 69; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 70
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[26]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[26]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 71; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 72
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[25]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[25]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 73; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 74
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[24]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[24]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 75; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 76
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[23]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[23]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 77; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 78
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[22]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[22]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 79; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 80
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[21]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[21]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 81; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 82
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[20]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[20]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 83; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 84
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[19]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[19]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 85; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 86
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[18]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[18]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 87; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 88
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[17]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[17]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 89; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 90
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[16]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[16]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 91; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 92
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[15]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[15]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 93; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 94
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[14]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[14]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 95; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 96
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[13]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[13]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 97; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 98
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[12]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[12]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 99; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 100
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[11]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[11]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 101; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 102
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[10]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[10]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 103; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 104
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[9]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[9]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 105; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 106
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[8]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[8]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 107; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 108
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[7]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[7]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 109; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 110
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[6]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[6]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 111; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 112
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[5]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[5]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 113; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 114
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[4]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[4]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 115; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 116
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[3]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[3]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 117; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 118
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[2]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[2]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 119; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 120
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[1]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[1]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 121; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 122
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {paddr[0]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {paddr[0]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 123; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 124
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[31]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[31]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 125; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 126
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[30]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[30]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 127; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 128
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[29]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[29]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 129; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 130
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[28]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[28]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 131; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 132
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[27]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[27]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 133; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 134
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[26]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[26]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 135; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 136
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[25]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[25]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 137; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 138
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[24]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[24]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 139; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 140
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[23]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[23]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 141; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 142
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[22]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[22]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 143; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 144
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[21]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[21]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 145; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 146
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[20]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[20]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 147; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 148
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[19]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[19]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 149; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 150
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[18]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[18]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 151; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 152
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[17]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[17]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 153; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 154
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[16]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[16]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 155; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 156
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[15]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[15]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 157; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 158
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[14]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[14]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 159; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 160
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[13]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[13]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 161; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 162
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[12]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[12]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 163; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 164
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[11]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[11]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 165; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 166
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[10]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[10]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 167; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 168
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[9]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[9]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 169; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 170
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[8]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[8]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 171; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 172
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[7]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[7]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 173; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 174
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[6]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[6]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 175; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 176
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[5]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[5]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 177; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 178
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[4]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[4]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 179; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 180
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[3]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[3]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 181; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 182
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[2]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[2]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 183; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 184
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[1]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[1]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 185; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 186
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {pwdata[0]}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {pwdata[0]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 189; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 190
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[31]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[31]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 191; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 192
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[30]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[30]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 193; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 194
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[29]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[29]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 195; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 196
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[28]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[28]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 197; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 198
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[27]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[27]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 199; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 200
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[26]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[26]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 201; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 202
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[25]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[25]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 203; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 204
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[24]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[24]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 205; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 206
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[23]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[23]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 207; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 208
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[22]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[22]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 209; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 210
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[21]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[21]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 211; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 212
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[20]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[20]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 213; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 214
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[19]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[19]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 215; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 216
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[18]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[18]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 217; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 218
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[17]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[17]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 219; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 220
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[16]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[16]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 221; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 222
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[15]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[15]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 223; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 224
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[14]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[14]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 225; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 226
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[13]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[13]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 227; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 228
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[12]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[12]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 229; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 230
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[11]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[11]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 231; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 232
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[10]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[10]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 233; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 234
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[9]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[9]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 235; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 236
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[8]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[8]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 237; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 238
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[7]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[7]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 239; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 240
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[6]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[6]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 241; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 242
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[5]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[5]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 243; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 244
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[4]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[4]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 245; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 246
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[3]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[3]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 247; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 248
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[2]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[2]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 249; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 250
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[1]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[1]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 251; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 252
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {prdata[0]}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {prdata[0]}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 253; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 254
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {pready}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {pready}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 187; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 188
set_input_delay -clock [get_clocks {clk}] -min 0 [get_ports {rfid_rx_bit}]
set_input_delay -clock [get_clocks {clk}] -max 7 [get_ports {rfid_rx_bit}]
# /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 255; \
#   /storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc, line 256
set_output_delay -clock [get_clocks {clk}] -min 0 [get_ports {rfid_tx_bit}]
set_output_delay -clock [get_clocks {clk}] -max 4 [get_ports {rfid_tx_bit}]
set_max_transition 3 [current_design]
set_max_capacitance 2 [current_design]
