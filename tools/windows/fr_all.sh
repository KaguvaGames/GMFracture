#!/bin/bash
# From the laptop: copy to the Windows PC, build the DLL there and run the self-test. bash tools/windows/fr_all.sh [nobuild]
cd "$(dirname "$0")/../.."; W='C:\gmx\gmfracture'; q() { grep -v "WARNING: conn\|vulnerable\|upgraded"; }
GM_WIN_WORK='C:\gmx' bash tools/windows/sync_to_windowspc.sh 2>&1 | q
P='powershell -NoProfile -ExecutionPolicy Bypass'
if [ "$1" != nobuild ]; then ssh -o BatchMode=yes windowspc "$P -File $W\\GMFracture\\tools\\windows\\fr_build.ps1 -Root $W\\GMFracture" 2>&1 | q | grep -i "error\|warning\|\.dll\|built" | head -30; fi
ssh -o BatchMode=yes windowspc "$P -File $W\\GMFracture\\tools\\windows\\fr_task.ps1 -Root $W\\GMFracture -Work $W\\work" 2>&1 | q | tail -${LINES_OUT:-70}
