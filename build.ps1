param(
    [string]$Pack="$PSScriptRoot/examples/sprout",
    [switch]$Test,[switch]$Headless,[switch]$RenderSheet
)
$ErrorActionPreference='Stop'
function Assert-Build { if($LASTEXITCODE){throw "Build step failed ($LASTEXITCODE)"} }
$packDir=(Resolve-Path -LiteralPath $Pack).Path
$pet=Get-Content -Raw -Encoding utf8 -LiteralPath "$packDir/pet.json" | ConvertFrom-Json
$id=$pet.id
$name=$pet.displayName
$sheet=$pet.spritesheetPath
if($id -isnot [string] -or $id -cnotmatch '\A[a-z][a-z0-9-]{1,47}\z' -or $id -match '^(con|prn|aux|nul|com[1-9]|lpt[1-9])$'){throw 'Invalid pet id'}
if($name -isnot [string] -or $name -cnotmatch '\A[\p{L}\p{N}·_-]{1,24}\z'){throw 'Invalid display name'}
if($sheet -isnot [string] -or $sheet -cnotmatch '\A[a-zA-Z0-9_-]{1,64}\.webp\z' -or $pet.spriteVersionNumber -ne 2){throw 'Expected a sprite v2 WebP basename'}
$version="1.0.0"
$folder="Codex-3D-Pet-$id"
$mutex="Codex3D.$id"
$window="Codex3D.$id.Renderer"
# Existing releases may opt into their original Windows application identity.
if(Test-Path -LiteralPath "$packDir/identity.json"){
    $identity=Get-Content -Raw -Encoding utf8 -LiteralPath "$packDir/identity.json" | ConvertFrom-Json
    $version=$identity.version
    if($version -isnot [string] -or $version -cnotmatch '\A[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}\z'){throw 'Invalid pack version'}
    $folder=$identity.folder
    $mutex=$identity.mutex
    $window=$identity.window
    foreach($field in $folder,$mutex,$window){
        if($field -isnot [string] -or $field -cnotmatch '\A[A-Za-z][A-Za-z0-9._-]{2,62}[A-Za-z0-9]\z'){throw 'Invalid identity'}
    }
    if($folder -notmatch '^[a-z0-9-]+-Codex-Pet$'){throw 'Invalid legacy directory'}
}
$notice=Test-Path -LiteralPath "$packDir/NOTICE.md" -PathType Leaf
$work="$PSScriptRoot/out/$id"
New-Item -Type Directory -Force -Path $work | Out-Null
Push-Location -LiteralPath $work
try {
    Copy-Item -LiteralPath "$PSScriptRoot/LICENSE","$PSScriptRoot/src/pet.hlsl","$PSScriptRoot/src/assets.rc","$packDir/pet.bin","$packDir/pet.json" -Destination . -Force
    $rc=(Get-Content -Raw assets.rc).Replace('1.0.0',$version).Replace('1,0,0,0',($version.Replace('.',',')+',0'))
    Set-Content assets.rc -Value $rc -Encoding ascii
    if(Test-Path -LiteralPath "$packDir/pet.hlsl" -PathType Leaf){
        Copy-Item -LiteralPath "$packDir/pet.hlsl" -Destination . -Force
    }
    if($notice){Copy-Item -LiteralPath "$packDir/NOTICE.md" -Destination . -Force}
    @"
#pragma once
#define PET_NAME L"$name"
#define PET_CLASS L"$window"
#define PET_MUTEX L"Local\\$mutex"
"@ | Set-Content profile.hpp -Encoding utf8
    @"
[assembly: System.Reflection.AssemblyVersion("$version.0")]
static class Pack {
    public const string Version="$version";
    public const string Name="$name", Id="$id", Folder="$folder", Sheet="$sheet";
    public static readonly bool Notice=$($notice.ToString().ToLowerInvariant());
}
"@ | Set-Content Pack.cs -Encoding utf8
    $src=Join-Path $PSScriptRoot src
    g++ -O2 -static "$src/shaders.cpp" -o shaders.exe -ld3dcompiler_47
    Assert-Build
    & ./shaders.exe
    Assert-Build
    $flags=@('-I.','-O2','-std=c++17','-DUNICODE','-D_UNICODE','-finput-charset=UTF-8','-static','-s','assets.o','-ld3d11','-ldxgi','-ldxguid','-lwindowscodecs','-lole32','-loleaut32','-luuid','-lgdi32','-luser32','-lshell32','-lpsapi','-lwtsapi32','-Wl,--dynamicbase,--nxcompat')
    if($RenderSheet){
        windres assets.rc -O coff -o assets.o
        Assert-Build
        g++ "$src/atlas.cpp" -o atlas.exe @flags
        Assert-Build
        & ./atlas.exe
        Assert-Build
        python "$PSScriptRoot/tools/sheet.py" $packDir
        Assert-Build
    }
    Copy-Item -LiteralPath "$packDir/face.ico","$packDir/$sheet" -Destination . -Force
    windres -DFINAL_ICON assets.rc -O coff -o assets.o
    Assert-Build
    g++ "$src/hybrid.cpp" -municode -mwindows -o PetHost.exe @flags
    Assert-Build
    if($Test){
        $cases=@('status_test')
        if(!$Headless){$cases+='typing_test','integration'}
        foreach($caseName in $cases){
            g++ "$src/$caseName.cpp" -o "$caseName.exe" @flags
            Assert-Build
            & "./$caseName.exe"
            Assert-Build
        }
    }
    $compiler="$env:windir/Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    $options=@('/nologo','/platform:x64','/codepage:65001','/optimize+','/win32icon:face.ico','/resource:pet.json,pet.json',"/resource:$sheet,$sheet",'/resource:PetHost.exe,PetHost.exe','/resource:LICENSE,LICENSE')
    if($notice){$options+='/resource:NOTICE.md,NOTICE.md'}
    & $compiler @options /target:winexe "/out:$id-Setup-x64.exe" "$src\Setup.cs" Pack.cs
    Assert-Build
    if($Test){
        & $compiler @options /define:TEST /out:setup_test.exe "$src\Setup.cs" Pack.cs
        Assert-Build
        & ./setup_test.exe
        Assert-Build
    }
    Write-Output "$work/$id-Setup-x64.exe"
} finally { Pop-Location }
