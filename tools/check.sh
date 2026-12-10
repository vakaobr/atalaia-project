#!/bin/sh
# SPDX-FileCopyrightText: 2026 The Atalaia contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Checks the generated protocol files, the project page and the formatting, builds the core, runs its tests, the
# simulator's tests, every game mode's tests, the field controller's tests
# (against the C host modem, the C host box, the C host pod and a private Mosquitto) and
# the site server's tests that need no database (settings, ids, the shared Python): the same
# checks as CI (apart from the JSON Schema and licensing checks, which need
# extra tools, the firmware jobs: tools/docker_fw.py, the site server on
# PostgreSQL: tools/docker_server.py, the GM console's
# browser tests: tools/docker_console.py, and the app's Dart checks and
# Android builds: tools/docker_app.py, since this image has no Dart; the
# controller's tests below do check the Python side of the app's shared chrono
# and token vectors, and the simulator's tests its ctypes structs against the FFI stub).
# Run from the repository root, natively or in the dev container (see
# tools/dev/Dockerfile).
set -eu
export ATALAIA_REQUIRE_ALL=1
BUILD="${BUILD:-build}"
python3 tools/protogen.py --check
python3 tools/field_frame_vectors.py --check
python3 tools/pairing_vectors.py --check
# The ATAK emitter's CoT, byte for byte on both controllers (PE24 slice S7).
python3 tools/atak_xml_vectors.py --check
python3 tools/mode_package_vectors.py --check
# A game session's GPX and CSV exports, written twice (the app's Dart and this Python), byte for byte (draft RFC player profile, increment 8).
python3 tools/session_export_vectors.py --check
# The I/O pod's settings over CMD pod (decision PODC): the pod's C, both controllers and the vectors agree.
python3 tools/pod_config_vectors.py --check
# The Field Box's iBeacon (decisions BBC): the UUID, the advertisement bytes and the interval, from hashlib alone.
python3 tools/box_beacon_vectors.py --check
# The expansion port's protocol v1 (draft RFC "The expansion port", EXP-9): CRC-8, frames, lease timelines.
python3 tools/expansion_vectors.py --check
# The scenario compiler's Unicode classes (core/scenario/unicode.lua, decision PE24-109).
python3 tools/scenario_unicode.py --check
python3 tools/build_site.py --check
# Every translation against English; a language still being translated only warns (P5H-2).
python3 tools/i18n_check.py
# The box's fonts carry exactly the letters of its texts, Chinese included (P5K-3).
python3 tools/gen_box_fonts.py --check
python3 tools/check_wiring.py
# The listen-before-talk bench gate's report tool, on a made-up log (decision SL-25).
python3 tools/bench_lbt_gate.py --selftest
# The bench's NTAG writer over a box's USB console, against a fake box (NFCW-6; it opens no port).
python3 tools/nfc_write.py --selftest
# The projected score's bench report, on a made-up log (decision BSC-2).
python3 tools/bench_projected_score.py --selftest
# The hardened release's checks (sdkconfig.release against a build, the sizes), on made-up files.
python3 tools/secure_boot_sign.py --selftest
# The hardened burn procedure's planning and guards, with a fake device (it opens no port).
python3 tools/hardened_burn.py --selftest
if command -v clang-format > /dev/null 2>&1 && command -v stylua > /dev/null 2>&1; then
    sh tools/format.sh --check
else
    echo "check.sh: skipping the formatting check (clang-format or stylua missing; the dev container has both)"
fi
cmake -S core -B "$BUILD" -DCMAKE_BUILD_TYPE=Debug -DATALAIA_SHARED=ON -DATALAIA_STUB=ON
cmake --build "$BUILD"
ctest --test-dir "$BUILD" --output-on-failure
# The expansion port's module core (firmware/module-core/): its vectors and state machine.
cmake -S firmware/module-core -B "$BUILD/module-core" -DCMAKE_BUILD_TYPE=Debug
cmake --build "$BUILD/module-core"
ctest --test-dir "$BUILD/module-core" --output-on-failure
# The I2C output module's portable firmware (firmware/output-module/), on the module core.
cmake -S firmware/output-module -B "$BUILD/output-module" -DOUTPUT_MODULE_HOST_TESTS=ON -DCMAKE_BUILD_TYPE=Debug
cmake --build "$BUILD/output-module"
ctest --test-dir "$BUILD/output-module" --output-on-failure
export ATALAIA_CORE_LIB="$(cd "$BUILD" && pwd)/libatalaia_core.so"
# The FFI stub: the simulator's ctypes structs are checked against its layout report.
export ATALAIA_CORE_STUB_LIB="$(cd "$BUILD" && pwd)/libatalaia_core_stub.so"
cmake -S firmware/esp32/test/modem_host -B "$BUILD/modem_host" -DCMAKE_BUILD_TYPE=Debug
cmake --build "$BUILD/modem_host"
export ATALAIA_MODEM_HOST="$(cd "$BUILD/modem_host" && pwd)/modem_host"
cmake -S firmware/esp32/test/box_host -B "$BUILD/box_host" -DCMAKE_BUILD_TYPE=Debug
cmake --build "$BUILD/box_host"
export ATALAIA_BOX_HOST="$(cd "$BUILD/box_host" && pwd)/box_host"
cmake -S firmware/esp32/test/pod_host -B "$BUILD/pod_host" -DCMAKE_BUILD_TYPE=Debug
cmake --build "$BUILD/pod_host"
export ATALAIA_POD_HOST="$(cd "$BUILD/pod_host" && pwd)/pod_host"
cd simulator
python3 -m unittest discover -s tests
python3 -m atalaia_sim test
cd ../controller
python3 -m unittest discover -s tests
# The site server's plain-Python tests (decision P4R17); the rest need PostgreSQL 16
# and the server's own image: python3 tools/docker_server.py test.
cd ../server
python3 -m unittest tests.test_config tests.test_ids tests.test_shared_imports tests.test_chrono_verify tests.test_feeds \
    tests.test_import_format tests.test_firmware tests.test_backup_crypt
# The mode registry's template and its CI's commands on a sample submission (phase 5 plan
# phase 8); its JSON Schema and REUSE steps need tools this image lacks and run in CI's
# registry-template job.
cd ../registry
python3 -m unittest discover -s tests
