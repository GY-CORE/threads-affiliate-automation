$ErrorActionPreference = 'Stop'
function Run([string]$exe, [string[]]$argv) {
    Write-Host "+ $exe $($argv -join ' ')"
    & $exe @argv
    if ($LASTEXITCODE -ne 0) { throw "명령 실패($LASTEXITCODE): $exe $($argv -join ' ')" }
}
if (-not (Test-Path -LiteralPath './package.json')) { throw 'package.json이 없습니다.' }
if ((Test-Path -LiteralPath './package-lock.json') -or (Test-Path -LiteralPath './npm-shrinkwrap.json')) {
    Run 'npm.cmd' @('ci', '--ignore-scripts')
}
else {
    Run 'npm.cmd' @('install', '--ignore-scripts', '--no-package-lock')
}
Get-ChildItem -Recurse -File -Filter 'package.json' |
    Where-Object { $_.FullName -notmatch '[\\/]node_modules[\\/]' } |
    ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json | Out-Null }
Get-ChildItem -Recurse -File |
    Where-Object { $_.Extension -in '.js', '.mjs', '.cjs' -and $_.FullName -notmatch '[\\/](node_modules|\.git)[\\/]' } |
    ForEach-Object {
        $source = Get-Content -LiteralPath $_.FullName -Raw
        if ($_.Extension -eq '.js' -and $source -match '(?m)^\s*(import|export)\s') {
            Write-Host "+ node --check --input-type=module < $($_.FullName)"
            $source | & node --check --input-type=module
            if ($LASTEXITCODE -ne 0) { throw "ES module 문법 검사 실패: $($_.FullName)" }
        }
        else { Run 'node' @('--check', $_.FullName) }
    }
