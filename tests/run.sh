#!/bin/bash
# Compiles and runs the tests of the C++ core on Linux or macOS. SAN=1: with the address and undefined behaviour sanitizers
set -e
cd "$(dirname "$0")/.."; S=$PWD/source/GMFracture_gml/extensions/GMFracture/source; O=${OUT:-/tmp/gmfracture_core}; mkdir -p "$O"
c++ -std=c++17 -O2 ${SAN:+-g -fsanitize=address,undefined -fno-sanitize-recover=all} -Wall -Wextra -ffp-contract=off -pthread -I$S/src/core $S/src/core/*.cpp tests/core.cpp -o "$O/core"
"$O/core"
