# Pictures of the demo on the Windows PC, after fr_run.ps1 has built it: into <Work>\show.
#   fr_show.ps1 -Work <folder> [-Look "x,y,z,yaw,pitch;..."]     without -Look: the film, 30 pictures for each second
# Started from SSH it makes a task in the desktop session of the user (a game can't open a window otherwise).
param([string]$Work, [string]$Look = '', [switch]$Task)
$ErrorActionPreference = 'Stop'
$save = Join-Path $env:LOCALAPPDATA 'GMFracture\show'
if (-not $Task) {
    $cmd = "powershell -NoProfile -WindowStyle Minimized -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Work `"$Work`" -Look `"$Look`" -Task"
    Set-Content "$Work\show.cmd" $cmd -Encoding ascii
    Remove-Item "$Work\show_done.txt" -ErrorAction SilentlyContinue
    schtasks /Create /TN GMFractureShow /TR "$Work\show.cmd" /SC ONCE /ST 23:59 /IT /F | Out-Null
    schtasks /Run /TN GMFractureShow | Out-Null
    for ($i = 0; $i -lt 9000 -and -not (Test-Path "$Work\show_done.txt"); $i++) { Start-Sleep -Milliseconds 400 }
    schtasks /Delete /TN GMFractureShow /F | Out-Null
    Get-Content "$Work\show_done.txt"
    exit
}
Get-ChildItem $save -Filter *.png -ErrorAction SilentlyContinue | Remove-Item -Confirm:$false
$env:GMFRACTURE_SHOW = '1'; $env:GMFRACTURE_LOOK = $Look
$rt = (Get-ChildItem 'C:\ProgramData\GameMakerStudio2\Cache\runtimes' -Directory | Sort-Object Name | Select-Object -Last 1).FullName
$bin = (Get-ChildItem $Work -Recurse -Filter data.win | Select-Object -First 1).DirectoryName
$run = Get-ChildItem "$rt\windows" -Recurse -Filter Runner.exe | Where-Object { $_.FullName -match 'x64' } | Select-Object -First 1
$p = Start-Process -FilePath $run.FullName -ArgumentList "-game `"$bin\data.win`"" -WorkingDirectory $bin -PassThru
if (-not $p.WaitForExit(3400000)) { $p.Kill() }
"$((Get-ChildItem $save -Filter *.png).Count) pictures in $save" | Set-Content "$Work\show_done.txt"
