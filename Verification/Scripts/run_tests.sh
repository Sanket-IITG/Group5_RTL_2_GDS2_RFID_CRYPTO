#!/bin/bash
# =============================================================================
# run_tests.sh
# Runs each testbench individually through Xcelium (xrun), one at a time,
# each producing its own log file and its own waveform database (so failures
# in one test don't clobber another's waveforms).
#
# Usage:
#   ./run_tests.sh unit          # runs the 5 fast unit-level testbenches
#   ./run_tests.sh integration   # runs the 2 slower integration testbenches
#   ./run_tests.sh all           # runs everything
#   ./run_tests.sh <tb_name>     # runs just one named testbench
#
# View waveforms afterward, e.g.:
#   simvision run_present_80_cipher/waves.shm/waves.trn
# (exact SimVision invocation may differ by site/tool-version -- adjust as
# needed; I don't have a real Xcelium install to confirm this verbatim.)
#
# NOTE: this is a first-pass script written without access to a real Xcelium
# installation. Expect to need small adjustments (license setup, xrun flags
# your site requires, etc.) on first run -- that's normal, not a sign
# something is fundamentally wrong with the testbenches themselves.
# =============================================================================
set -e

RTL_DIR="../rtl"
TB_DIR="../tb"
RTL_FILE="${RTL_DIR}/crypto_rfid_subsystem_FINAL_v2.v"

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

run_one() {
    local tb_name=$1
    local run_dir="run_${tb_name}"
    mkdir -p "${run_dir}"
    echo "=============================================="
    echo "Running ${tb_name} ..."
    echo "=============================================="
    (
        cd "${run_dir}"
        xrun -sv -access +rwc -timescale 1ns/1ps \
            "../${RTL_FILE}" \
            "../${TB_DIR}/${tb_name}.sv" \
            -top "${tb_name}" \
            -input ../waves.tcl \
            -l "${tb_name}.log"
    )
    if grep -q "FAILURE" "${run_dir}/${tb_name}.log" 2>/dev/null; then
        echo ">>> ${tb_name}: FAILURES FOUND -- see ${run_dir}/${tb_name}.log"
    elif grep -q "ALL CASES PASSED" "${run_dir}/${tb_name}.log" 2>/dev/null; then
        echo ">>> ${tb_name}: ALL CASES PASSED"
    else
        echo ">>> ${tb_name}: could not determine pass/fail from log -- check ${run_dir}/${tb_name}.log manually"
    fi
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
