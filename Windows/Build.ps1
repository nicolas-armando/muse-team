$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
node Tests/quota.test.cjs
if ($LASTEXITCODE) { exit $LASTEXITCODE }
dotnet publish Windows/MuseTeam.csproj -c Release -o Windows/out/app
if ($LASTEXITCODE) { exit $LASTEXITCODE }
$compiler = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (!(Test-Path $compiler)) { choco install innosetup --version=6.4.3 -y --no-progress }
& $compiler /Qp Windows\Installer.iss
if ($LASTEXITCODE) { exit $LASTEXITCODE }
$setup = (Get-Item Windows\out\*Setup.exe).FullName
$dir = Join-Path $env:RUNNER_TEMP 'MuseTeamTest'
$install = Start-Process $setup -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=$dir" -PassThru -Wait
if ($install.ExitCode) { throw "Installer error $($install.ExitCode)" }
$exe = Join-Path $dir 'MuseTeam.exe'
Copy-Item Windows/Fixture.html $dir
$test = Start-Process $exe -ArgumentList '--self-test' -PassThru
if (!$test.WaitForExit(120000)) { throw "Self-test timed out" }
Get-Content "$env:TEMP\MuseTeam-test.txt"
if ($test.ExitCode) { throw "Self-test error $($test.ExitCode)" }
$uninstall = Start-Process (Join-Path $dir 'unins000.exe') -ArgumentList '/VERYSILENT /NORESTART' -PassThru -Wait
if ($uninstall.ExitCode -or (Test-Path $exe)) { throw "Uninstall failed" }
Get-FileHash $setup -Algorithm SHA256
