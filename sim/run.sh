#!/usr/bin/env bash
# Analyse every source with GHDL and run every self-checking testbench.
# Usage: sim/run.sh [--std=93|08] [--waves]   (waves go to build/<tb>.vcd)
# Run a subset with TBS, e.g.: TBS=gradateur_tb sim/run.sh --waves
set -euo pipefail
cd "$(dirname "$0")/.."

STD=93
WAVES=0
for arg in "$@"; do
  case "$arg" in
    --std=*) STD="${arg#--std=}" ;;
    --waves) WAVES=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

WORK="build/std$STD"
mkdir -p "$WORK"
GHDL=(ghdl)
FLAGS=(--std="$STD" --workdir="$WORK")

# Dependency order: leaves first, then the tops, then the testbenches.
# The Vivado project folders (sources_1, sim_1) are used as they are.
SOURCES=(
  N_divider.vhd
  sources_1/new/compteur8bits.vhd sources_1/new/comparateur.vhd sources_1/new/gradateur.vhd
  sim_1/new/compteur8bits_tb.vhd sim_1/new/N_divider_tb.vhd sim_1/new/gradateur_tb.vhd
)
TESTBENCHES=(${TBS:-compteur8bits_tb N_divider_tb gradateur_tb})

for f in "${SOURCES[@]}"; do
  echo "analyse  $f"
  "${GHDL[@]}" -a "${FLAGS[@]}" "$f"
done

fail=0
for tb in "${TESTBENCHES[@]}"; do
  echo "== run  $tb (VHDL-$STD)"
  "${GHDL[@]}" -e "${FLAGS[@]}" "$tb"
  run_opts=(--assert-level=failure --ieee-asserts=disable-at-0)
  if [ "$WAVES" = 1 ]; then run_opts+=(--vcd="build/$tb.vcd"); fi
  if ! "${GHDL[@]}" -r "${FLAGS[@]}" "$tb" "${run_opts[@]}"; then
    echo "!! $tb FAILED"
    fail=1
  fi
done
exit "$fail"
