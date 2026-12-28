param([string[]]$abi_list = @("arm64-v8a", "armeabi-v7a", "x86_64", "x86"))
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$tools = "$env:ANDROID_NDK_HOME/toolchains/llvm/prebuilt/windows-x86_64/bin"
$target = if ($env:CARGO_TARGET_DIR) { $env:CARGO_TARGET_DIR } else { "target" }
$abis = [ordered]@{
    "arm64-v8a"   = @("aarch64-linux-android", "aarch64-linux-android26")
    "armeabi-v7a" = @("armv7-linux-androideabi", "armv7a-linux-androideabi26")
    "x86_64"      = @("x86_64-linux-android", "x86_64-linux-android26")
    "x86"         = @("i686-linux-android", "i686-linux-android26")
}

function Invoke-Tool {
    $program, $rest = $args
    & $program @rest
    if ($LASTEXITCODE) { throw "$program failed" }
}

Remove-Item -Recurse -Force dist -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force dist | Out-Null
$triples = @()
foreach ($abi in $abi_list) {
    $triple, $clang = $abis[$abi]
    $name = $triple.ToUpper().Replace("-", "_")
    Set-Item "env:CARGO_TARGET_${name}_LINKER" "$tools/$clang-clang.cmd"
    $triples += "--target", $triple
}
Invoke-Tool cargo build --release --lib @triples
foreach ($abi in $abi_list) {
    $built = "$target/$($abis[$abi][0])/release"
    New-Item -ItemType Directory -Force "dist/lib/$abi" | Out-Null
    Copy-Item "$built/libshell.so" "dist/lib/$abi/libshell.so"
}
Invoke-Tool "$env:ANDROID_BUILD_TOOLS/aapt2" compile --dir res -o dist/res.zip
Invoke-Tool "$env:ANDROID_BUILD_TOOLS/aapt2" link -I $env:ANDROID_JAR --manifest AndroidManifest.xml -o dist/base.apk dist/res.zip
Invoke-Tool "$env:ANDROID_BUILD_TOOLS/zipalign" -f 4 dist/base.apk dist/aligned.apk
Invoke-Tool cargo run --release --bin pack -- dist/aligned.apk dist/lib key dist/hakka-manager.apk
