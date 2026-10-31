#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for tb in tb_camera_gen_pattern tb_camera_gen_timing tb_camera_gen_trigger tb_camera_test_gen tb_camera_test_gen_bd; do
    echo "[RUN] $tb"
    "$DIR/run_vivado.sh" sim "$tb"
done
echo "ALL CAMERA TEST GENERATOR V1 TESTBENCHES PASSED"
