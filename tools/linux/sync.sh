#!/bin/bash
# Copies the repo's sources (no build outputs) from this laptop to the Ubuntu VM (~/Github/GMFracture).
# sync.sh core copies only the C++ sources and the tests.
set -e
cd "$(dirname "$0")/../../.."
FROM=GMFracture
[ "$1" = core ] && FROM="GMFracture/tests GMFracture/source/GMFracture_gml/extensions/GMFracture/source/src"
tar cf - --exclude=out --exclude='_work*' --exclude='GMFracture.dll' --exclude='libGMFracture.dylib' --exclude='libGMFracture.so' --exclude='GMFracture.zip' \
  --exclude='GMFracture*.xcframework' --exclude='*.wasm' --exclude=.git $FROM | ssh ubuntuvm 'mkdir -p ~/Github && cd ~/Github && tar xf -' 2>/dev/null
