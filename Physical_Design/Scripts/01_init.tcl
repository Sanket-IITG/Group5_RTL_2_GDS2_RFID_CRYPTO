# =============================================================================
# 01_init.tcl  --  Design import for crypto_rfid_top (ICC2)
# =============================================================================
set DESIGN   "crypto_rfid_top"
set NETLIST  "/storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top_netlist.v"
set SDC      "/storage/EE5239G5/synthesis/dc_run/outputs/crypto_rfid_top.sdc"
set OUT_DIR  "/storage/EE5239G5/icc2_run/results"
set NLIB     "${OUT_DIR}/${DESIGN}.nlib"

set PDK      "/storage/PDK_iitg/SCLPDK_V3.0_KIT/scl180"
set KIT      "$PDK/digital_pnr_kit/snps/non_rh/4M1L"
set TF       "$KIT/SCL_4LM.tf"
set REF_NDM  "/storage/EE5239G5/icc2_run/scl180_fs120.ndm"
set TLUP     "$KIT/SCL_TLUPLUS_4M1L_TYP.tlup"
set TLUP_MAP "$KIT/SCL_TLUPLUS_4M1L.map"

foreach f [list $TF $REF_NDM $NETLIST $SDC] {
    if {![file exists $f]} { puts "ERROR: missing $f" ; exit 1 }
}

file mkdir $OUT_DIR

create_lib -technology $TF -ref_libs [list $REF_NDM] $NLIB

read_verilog -top $DESIGN $NETLIST
current_block $DESIGN
link_block

if {[file exists $TLUP] && [file exists $TLUP_MAP]} {
    read_parasitic_tech -tlup $TLUP -layermap $TLUP_MAP -name typ
}
create_mode func
create_corner ss
create_corner ff
create_scenario -name func_ss -mode func -corner ss
create_scenario -name func_ff -mode func -corner ff

foreach s {func_ss func_ff} {
    current_scenario $s
    read_sdc $SDC
}

save_block -as ${DESIGN}_init
puts "  -> Design loaded and linked: ${DESIGN}"
