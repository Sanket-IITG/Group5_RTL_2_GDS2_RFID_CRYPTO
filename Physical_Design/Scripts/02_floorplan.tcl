# =============================================================================
# 02_floorplan.tcl  --  Floorplan for crypto_rfid_top (ICC2)
# =============================================================================
set DESIGN   "crypto_rfid_top"
set OUT_DIR  "/storage/EE5239G5/icc2_run/results"
set PDK      "/storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180"
set TECH_LEF "$PDK/stdcell/fs120/4M1IL/lef/scl18fs120_tech.lef"

# Set routing directions from tech LEF
set ROUTE_LAYERS {M1 M2 M3 TOP_M}
array unset DIR
if {[file exists $TECH_LEF]} {
    set fh [open $TECH_LEF r] ; set cur "" ; set type "" ; set order {}
    while {[gets $fh line] >= 0} {
        if {[regexp {^\s*LAYER\s+(\S+)} $line -> nm]} { set cur $nm ; set type "" ; continue }
        if {$cur ne "" && [regexp {^\s*TYPE\s+(\S+)} $line -> t]} { set type $t }
        if {$cur ne "" && $type eq "ROUTING" && [regexp {^\s*DIRECTION\s+(\S+)} $line -> d]} {
            lappend order [list $cur [string tolower $d]]
        }
        if {[regexp {^\s*END\s+(\S+)} $line -> nm] && $nm eq $cur} { set cur "" }
    }
    close $fh
    set i 0
    foreach l $ROUTE_LAYERS {
        set hit [lsearch -index 0 -inline $order $l]
        if {$hit ne ""} { set DIR($l) [lindex $hit 1] } elseif {$i < [llength $order]} { set DIR($l) [lindex $order $i 1] }
        incr i
    }
}
foreach l $ROUTE_LAYERS {
    if {[info exists DIR($l)]} {
        set_attribute [get_layers $l] routing_direction $DIR($l)
    }
}

# Floorplan
initialize_floorplan \
    -control_type core \
    -core_utilization 0.60 \
    -core_offset {20 20 20 20} \
    -shape R \
    -site_def unit

# Pin placement (sides: 1=left, 2=bottom, 3=right, 4=top)
set_individual_pin_constraints -ports [get_ports {clk rst_n}] -sides 4
set_individual_pin_constraints -ports [get_ports {psel penable pwrite}] -sides 1
set_individual_pin_constraints -ports [get_ports {paddr pwdata prdata pready}] -sides 2
set_individual_pin_constraints -ports [get_ports {rfid_rx_bit rfid_tx_bit}] -sides 3
place_pins -self



save_block -as ${DESIGN}_fp
puts "  -> Floorplan done"
