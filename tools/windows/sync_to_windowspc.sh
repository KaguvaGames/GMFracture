#!/bin/bash
# Copies the repo (with extgen's generated CMake files, without build outputs) from this laptop to the Windows PC
# ($GM_WIN_WORK\gmfracture\GMFracture, GM_WIN_WORK being C:\gmwork unless set). Run tools/mac/pull_generated.sh first after an extgen run.
set -e
WORK="${GM_WIN_WORK:-C:\\gmwork}"   # work folder on the Windows PC
cd "$(dirname "$0")/../../.."
tar cf - --exclude=out --exclude='_work*' --exclude='GMFracture.dll' --exclude='libGMFracture.dylib' --exclude='libGMFracture.so' --exclude='GMFracture.zip' \
  --exclude='GMFracture*.xcframework' --exclude=.git GMFracture \
  | ssh windowspc "cd /d $WORK\\gmfracture && tar xf -"
