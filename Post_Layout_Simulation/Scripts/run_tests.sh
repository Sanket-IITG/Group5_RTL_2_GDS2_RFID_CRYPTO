#!/bin/bash
# =============================================================================
# run_tests.sh  --  STEP 4: POST-LAYOUT (gate-level) regression in Xcelium
#
# Same usage and same pass/fail logic as the RTL version:
#   ./run_tests.sh unit | integration | all | <tb_name>
#
# Changes from the RTL script (and why):
#   1. RTL file replaced by GL_NETLIST + PDK_VERILOG (+ pg_supply.sv).
#   2. Timing back-annotation added.  DEFAULT = SDF via -sdf_cmd_file.
#      -spef_mapping is used ONLY if this xrun's help lists it (I could not
#      confirm that flag exists -- see ANNOTATE below).
#   3. 'set -e' removed: one failing test no longer aborts the regression.
#   4. SPEF_FILE / SDF variables at the top.
#   5. Refuses to run unless calibre_run/LVS_STATUS = PASS.
#   6. Tests that CANNOT elaborate on a flat gate-level netlist are SKIPPED
#      with the reason printed (testbench files themselves are untouched).
#
# Options (environment variables):
#   SIM_CORNER=ss|ff   which corner's SDF to annotate          (default ss)
#   ANNOTATE=sdf|spef  back-annotation method                  (default sdf)
#   NO_TCHK=1          add -notimingchecks (debug X-propagation only)
#   FORCE_GL=1         try to run the "skipped" testbenches anyway
#   FORCE=1            skip the LVS gate (debug only)
#
# Place this file where the RTL run_tests.sh lives (the folder that has
# ../tb and waves.tcl next to it). Keep the old one as run_tests_rtl.sh.
# =============================================================================
# (no 'set -e' -- intentional, see change 3)

KIT="/storage/EE5239G5/signoff_kit"          # where signoff_config.sh lives
source "${KIT}/signoff_config.sh"

TB_DIR="../tb"

# ---- 1. Gate-level sources -------------------------------------------------
GL_NETLIST="/storage/EE5239G5/icc2_run/results/crypto_rfid_top_pnr.v"
# PDK std-cell Verilog models: verilog/vcs_sim_model/ (from discover_report).
# One file -> passed as is; one file per cell -> passed as -y DIR +libext+.v.
# Set PDK_VERILOG in signoff_config.sh to force one specific file.
resolve_pdk_verilog
PG_SUPPLY="$(cd "$(dirname "$0")" && pwd)/pg_supply.sv"

# ---- 5. Parasitics / delays ------------------------------------------------
SPEF_FILE="/storage/EE5239G5/icc2_run/results/crypto_rfid_top_spef.typ_125.spef"
SIM_CORNER="${SIM_CORNER:-ss}"
ANNOTATE="${ANNOTATE:-sdf}"

# SDF choice: PrimeTime-written SDF first (computed with the real ss/ff .db),
# ICC2 SDF only as a fallback. ICC2's ss and ff SDFs are IDENTICAL apart from
# the header comment -- both corners were timed with the same library in ICC2.
SDF_PT="${PT_DIR}/outputs/crypto_rfid_top_${SIM_CORNER}_signoff.sdf"
SDF_ICC2="${RESULTS}/crypto_rfid_top_${SIM_CORNER}.sdf"
if   [ -f "$SDF_PT" ];   then SDF_FILE="$SDF_PT"
elif [ -f "$SDF_ICC2" ]; then SDF_FILE="$SDF_ICC2"
     echo "WARNING: using ICC2 SDF ($SDF_ICC2); ss and ff are identical in it. Run Step 3 first for real corner SDFs."
else die "no SDF found for corner ${SIM_CORNER}"; fi
[ "$SIM_CORNER" = ff ] && MTM="MINIMUM" || MTM="MAXIMUM"

# ---- LVS gate ----------------------------------------------------------------
if [ "${FORCE:-0}" != 1 ]; then
    [ "$(cat "${CAL_DIR}/LVS_STATUS" 2>/dev/null)" = PASS ] \
      || die "LVS is not PASS (${CAL_DIR}/LVS_STATUS). Post-layout sim on an unverified netlist is meaningless."
fi
need "$GL_NETLIST"; need "$PG_SUPPLY"

# ---- Decide the annotation method once ---------------------------------------
if [ "$ANNOTATE" = spef ]; then
    if ( xrun -helpall 2>&1 || xrun -help 2>&1 ) | grep -q -- '-spef_mapping'; then
        echo "  -> xrun lists -spef_mapping: using SPEF annotation"
    else
        echo "  -> xrun does NOT list -spef_mapping on this install: falling back to SDF"
        ANNOTATE=sdf
    fi
fi

# Compile the SDF once (xmsdfc). If xmsdfc is unavailable/fails, point the
# command file at the raw .sdf -- recent elaborators compile it on the fly
# (not confirmed for your version; the elaboration log will tell you).
SDF_BUILD="$(pwd)/sdf_build"; mkdir -p "$SDF_BUILD"
SDF_COMPILED="${SDF_BUILD}/$(basename "$SDF_FILE").X"
if [ "$ANNOTATE" = sdf ] && { [ ! -f "$SDF_COMPILED" ] || [ "$SDF_FILE" -nt "$SDF_COMPILED" ]; }; then
    if command -v xmsdfc >/dev/null && \
       xmsdfc "$SDF_FILE" -output "$SDF_COMPILED" > "${SDF_BUILD}/xmsdfc.log" 2>&1; then
        echo "  -> SDF compiled: $SDF_COMPILED"
    else
        echo "  -> xmsdfc unavailable/failed (see ${SDF_BUILD}/xmsdfc.log); using raw SDF"
        SDF_COMPILED="$SDF_FILE"
    fi
fi
echo "  -> Corner ${SIM_CORNER} | annotate=${ANNOTATE} | SDF=${SDF_FILE} (${MTM})"

UNIT_TESTS=(
    tb_present_sbox
    tb_present_pbox
    tb_present_80_cipher
    tb_dbb_oversampler
    tb_dbb_decoder
)

INTEGRATION_TESTS=(
    tb_crypto_rfid_top_mode2
    tb_crypto_rfid_top_mode0
    tb_crypto_rfid_top_mode1
    tb_mode1_group_a
    tb_mode1_group_b
    tb_mode1_group_c
    tb_mode1_group_d
    tb_mode_switching_permutations
)

# ---- 6. Gate-level capability ------------------------------------------------
# crypto_rfid_top_pnr.v contains ONE module (crypto_rfid_top, flattened).
#  - unit TBs instantiate present_sbox / dbb_decoder / ... -> modules don't exist
#  - group a-d TBs read dut.decoder_inst.*, dut.rst_n_sync, dut.loopback_shift ...
#    -> those hierarchical names don't exist after flattening
# Only these four drive and check the top-level ports alone:
GL_RUNNABLE=" tb_crypto_rfid_top_mode0 tb_crypto_rfid_top_mode1 tb_crypto_rfid_top_mode2 tb_mode_switching_permutations "

skip_reason() {
    case "$1" in
        tb_present_*|tb_dbb_*) echo "instantiates a sub-module that does not exist in the flat gate-level netlist" ;;
        tb_mode1_group_*)      echo "uses white-box probes (dut.decoder_inst.*, dut.loopback_shift ...) that do not exist after flattening" ;;
        *)                     echo "not in the gate-level-capable list" ;;
    esac
}

run_one() {
    local tb_name=$1
    local run_dir="run_${tb_name}"
    if [[ "$GL_RUNNABLE" != *" ${tb_name} "* ]] && [ "${FORCE_GL:-0}" != 1 ]; then
        echo ">>> ${tb_name}: SKIPPED at gate level -- $(skip_reason "$tb_name") (FORCE_GL=1 to try anyway)"
        return
    fi
    mkdir -p "${run_dir}"
    echo "=============================================="
    echo "Running ${tb_name} (post-layout, ${SIM_CORNER}) ..."
    echo "=============================================="

    local annot=()
    if [ "$ANNOTATE" = spef ]; then
        annot=(-spef_mapping "${SPEF_FILE}")
    else
        # SDF command file: annotate the DUT instance inside this testbench
        cat > "${run_dir}/sdf.cmd" <<EOF
COMPILED_SDF_FILE = "${SDF_COMPILED}",
SCOPE = ${tb_name}.dut,
LOG_FILE = "sdf_annotate.log",
MTM_CONTROL = "${MTM}";
EOF
        annot=(-sdf_cmd_file sdf.cmd)
    fi
    local tchk=()
    [ "${NO_TCHK:-0}" = 1 ] && tchk=(-notimingchecks)

    (
        cd "${run_dir}" || exit 1
        xrun -sv -access +rwc -timescale 1ns/1ps \
            "${GL_NETLIST}" \
            "${PDK_SRC[@]}" \
            "${PG_SUPPLY}" \
            "../${TB_DIR}/${tb_name}.sv" \
            -top "${tb_name}" \
            "${annot[@]}" "${tchk[@]}" ${SIM_DEFINES} \
            -input ../waves.tcl \
            -l "${tb_name}.log"
    )
    # ---- pass/fail logic: unchanged from the RTL script ----
    if grep -q "FAILURE" "${run_dir}/${tb_name}.log" 2>/dev/null; then
        echo ">>> ${tb_name}: FAILURES FOUND -- see ${run_dir}/${tb_name}.log"
    elif grep -q "ALL CASES PASSED" "${run_dir}/${tb_name}.log" 2>/dev/null; then
        echo ">>> ${tb_name}: ALL CASES PASSED"
    else
        echo ">>> ${tb_name}: could not determine pass/fail from log -- check ${run_dir}/${tb_name}.log manually"
    fi
    # Annotation proof (info only)
    if [ -f "${run_dir}/sdf_annotate.log" ]; then
        echo "    SDF: $(grep -i -E 'annotat' "${run_dir}/sdf_annotate.log" | tail -1)"
    fi
    grep -i -E 'SDF|SPEF' "${run_dir}/${tb_name}.log" | grep -i -E 'annotat|loaded|error|warn' | head -3 | sed 's/^/    /'
}

case "$1" in
    unit)
        for t in "${UNIT_TESTS[@]}"; do run_one "$t"; done
        ;;
    integration)
        for t in "${INTEGRATION_TESTS[@]}"; do run_one "$t"; done
        ;;
    all)
        for t in "${UNIT_TESTS[@]}" "${INTEGRATION_TESTS[@]}"; do run_one "$t"; done
        ;;
    "")
        echo "Usage: $0 {unit|integration|all|<tb_name>}"
        exit 1
        ;;
    *)
        run_one "$1"
        ;;
esac
