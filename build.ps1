param([switch]$Dev, [switch]$Raw, [switch]$Verify)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Force -Path build,dist | Out-Null
    if (([int]($Verify.IsPresent)+[int]($Dev.IsPresent)+[int]($Raw.IsPresent)) -gt 1) {
        throw 'Use -Dev, -Verify or -Raw separately.'
    }
    $vc = Get-ChildItem 'C:\Program Files*\Microsoft Visual Studio\*\*\VC\Auxiliary\Build\vcvars64.bat' | Sort-Object FullName -Descending | Select-Object -First 1
    if (!$vc) { throw 'Install Visual Studio Build Tools with Desktop development with C++.' }
    $mode = if ($Dev) {'dev'} elseif ($Raw) {'raw'} else {'release'}
    python tools\pack.py $mode
    if ($LASTEXITCODE) {throw 'Shader generation failed'}
    $argsCl = '/nologo /std:c++17 /O1 /Oi /GS- /GR- /fp:fast /permissive- /Ibuild /Fobuild\host.obj src\host.cpp'
    $libs = 'build\clock.obj opengl32.lib gdi32.lib user32.lib winmm.lib kernel32.lib cabinet.lib'
    if ($Verify) {
        $argsCl += ' /DDEV /DEMBED /Febuild\verify.exe /link /incremental:no /subsystem:console'
    } elseif ($Dev) {
        $argsCl += ' /DDEV /Fedist\Pelican-dev.exe /link /incremental:no /subsystem:console'
    } else {
        $binary = if ($Raw) {'build\Pelican-raw.exe'} else {'build\Pelican.exe'}
        $argsCl += " /Zl /Fe$binary /link /entry:entry /nodefaultlib /incremental:no /opt:ref,icf /subsystem:windows /merge:.rdata=.text /merge:.pdata=.text /filealign:512 /map:build\pelican.map /Brepro"
    }
    $argsCl += ' /implib:build\host.lib'
    $compile = 'call "' + $vc.FullName + '" >nul && ml64 /nologo /c /Fobuild\clock.obj src\clock.asm && cl ' + $argsCl + ' ' + $libs
    & $env:ComSpec /d /c $compile
    if ($LASTEXITCODE) {throw "Compilation failed ($LASTEXITCODE)"}
    if (!$Verify -and $mode -eq 'release') {
        $size = (Get-Item -LiteralPath $binary).Length
        if ($size -gt 20480) {throw "Size limit exceeded ($size bytes)"}
        Copy-Item -LiteralPath $binary -Destination dist\Pelican-20K.exe
        $binary = 'dist\Pelican-20K.exe'
    }
    if (!$Dev -and !$Verify) { Write-Host "$binary $((Get-Item -LiteralPath $binary).Length) bytes" }
} finally { Pop-Location }
