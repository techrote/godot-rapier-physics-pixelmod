param(
    [string]$OutputDirectory = "pixelmod-artifact",
    [switch]$Profiling,
    [switch]$UseExistingLock
)
$ErrorActionPreference = "Stop"
$features = "single-dim2,serde-serialize,parallel,register-docs,api-4-7"
if ($Profiling) { $features += ",profiling" }
$salva = "bf9d35f009b72812d297782a65563fca4df71c71"
function Invoke-Checked([scriptblock]$Command) {
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "Native command failed: $LASTEXITCODE" }
}
if (-not $UseExistingLock) { Invoke-Checked { cargo +1.100.1 update -p salva2d } }
# Confirm the actual resolved crate, not just the requested patch.
$metadataText = cargo +1.100.1 metadata --locked --format-version 1 --no-default-features --features $features
if ($LASTEXITCODE -ne 0) { throw "Cargo metadata failed" }
$metadata = ($metadataText -join "`n") | ConvertFrom-Json
$salvaPackages = @($metadata.packages | Where-Object { $_.name -eq "salva2d" })
if ($salvaPackages.Count -ne 1 -or $salvaPackages[0].version -ne "0.10.0" -or $salvaPackages[0].source -cne "git+https://github.com/techrote/salvaformance?rev=$salva#$salva") {
    throw "Wrong Salva package source: $($salvaPackages | Select-Object name,version,source | ConvertTo-Json -Compress)"
}
Invoke-Checked { cargo +1.100.1 build --locked --release --features $features }
New-Item -ItemType Directory -Force $OutputDirectory | Out-Null
if ($IsWindows -or $env:OS -eq "Windows_NT") {
    $source = "target/release/godot_rapier.dll"
    $name = "libgodot_rapier.windows.x86_64-pc-windows-msvc.dll"
} elseif ($IsLinux) {
    $source = "target/release/libgodot_rapier.so"
    $name = "libgodot_rapier.linux.x86_64-unknown-linux-gnu.so"
} else {
    throw "Unsupported platform"
}
$binary = Join-Path $OutputDirectory $name
Copy-Item $source $binary -Force
Copy-Item Cargo.lock (Join-Path $OutputDirectory "Cargo.lock") -Force
$hash = (Get-FileHash -Algorithm SHA256 $binary).Hash.ToLowerInvariant()
"$hash  $name" | Set-Content -Encoding ascii (Join-Path $OutputDirectory "SHA256SUMS")
$addon = (git rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0) { throw "Cannot resolve addon source" }
$manifest = [ordered]@{
    status = "EXPERIMENTAL / HOLD - owner evaluation only"
    addon_revision = $addon
    addon_base = "172c66f5a88bf1164c2b8cf2d775ed889edefd75"
    salva_revision = $salva
    salva_version = "0.10.0"
    salva_source = $salvaPackages[0].source
    features = $features
    rustc = (rustc +1.100.1 -Vv) -join "`n"
    cargo = (cargo +1.100.1 -V) -join "`n"
    runner_os = $env:RUNNER_OS
    binary = $name
    sha256 = $hash
    cargo_lock_sha256 = (Get-FileHash -Algorithm SHA256 Cargo.lock).Hash.ToLowerInvariant()
}
$manifest | ConvertTo-Json | Set-Content -Encoding utf8 (Join-Path $OutputDirectory "provenance.json")
Copy-Item LICENSE (Join-Path $OutputDirectory "LICENSE-godot-rapier") -Force
Copy-Item THIRDPARTY.txt $OutputDirectory -Force
Copy-Item docs/perf/LICENSE-salva (Join-Path $OutputDirectory "LICENSE-salva") -Force
Write-Host "Evaluation binary SHA256: $hash"
