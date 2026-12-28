#!/bin/bash
# Copies the repo's sources (no build outputs) from this laptop to the Mac mini (~/Github/GMFracture).
set -e
cd "$(dirname "$0")/../../.."
tar cf - --exclude=out --exclude='_work*' --exclude='GMFracture.dll' --exclude='libGMFracture.dylib' --exclude='libGMFracture.so' --exclude='GMFracture.zip' \
  --exclude='GMFracture*.xcframework' --exclude='GMFracture/source/code_gen' --exclude='CMakePresets.json' --exclude=cmake --exclude=.git GMFracture \
  | ssh macmini 'mkdir -p ~/Github && cd ~/Github && tar xf -'
