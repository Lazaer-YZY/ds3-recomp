# PowerShell 7 on Windows. The output folder is local to this tool.
param([string]$ndk=$env:ANDROID_NDK_HOME)
$ErrorActionPreference='Stop'
if(!$ndk){throw 'Set ANDROID_NDK_HOME or specify -ndk'}
$ndk=(Resolve-Path $ndk).Path
function Get-PinnedFile($url,$file,$sha) {
    if(!(Test-Path $file)){Invoke-WebRequest -Uri $url -OutFile $file}
    if((Get-FileHash $file).Hash -ne $sha){throw "Unexpected SHA256 for $file"}
}
Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Force out/bb/gpu/shim|Out-Null
    $base='https://raw.githubusercontent.com/ducvd89/Bloodborne-Android/1600cc0967871e61090c4b4f1bbf547c4c517ea4/gpu/shim'
    Get-PinnedFile "$base/vk_driver_loader.cpp" out/bb/gpu/shim/vk_driver_loader.cpp 'bfad18fc3f1819adbcd57170519cfee6205f09b31e48cc548c54c8d644d140f5'
    Get-PinnedFile "$base/vk_driver_loader.h" out/bb/gpu/shim/vk_driver_loader.h 'df68526ac0689d652a424f3d89fbdb7b0feb6380c3c9a5a74eeb1533cd0d7811'
    Get-PinnedFile 'https://github.com/ducvd89/Bloodborne-Android/releases/download/panvk-android-v3.2-2a9358a/PanVK-android-v3.2-universal-2a9358a.zip' out/PanVK.zip '68d4eccc1442cb0bef08228c90127388e68bf6087898abc492c717b9a06ca61f'
    $stage='out/pack-'+[guid]::NewGuid().ToString('N')
    Expand-Archive out/PanVK.zip $stage
    $shader="$ndk/shader-tools/windows-x86_64"
    & "$shader/glslc.exe" -O decode.comp -o out/decode.spv
    if($LASTEXITCODE){throw 'glslc failed'}
    & "$shader/spirv-val.exe" out/decode.spv
    if($LASTEXITCODE){throw 'Invalid SPIR-V'}
    $data=[IO.File]::ReadAllBytes("$pwd/out/decode.spv")
    ('alignas(4) static const unsigned char code[]={' + ($data -join ',') + '};') | Set-Content out/shader.h
    & "$ndk/toolchains/llvm/prebuilt/windows-x86_64/bin/clang++.exe" --target=aarch64-linux-android35 -std=c++17 -shared -fPIC -O2 -static-libstdc++ '-Wl,-z,max-page-size=16384' '-Wl,--no-undefined' -s -Iout bc6.cpp -o "$stage/libbc6.so" -ldl
    if($LASTEXITCODE){throw 'NDK failed'}
    Copy-Item meta.json,bcdec-LICENSE.txt $stage -Force
    Compress-Archive "$stage/*" out/PanVK-G720-BC6.zip -Force
    Get-FileHash "$stage/*.so",out/PanVK-G720-BC6.zip
} finally { Pop-Location }
