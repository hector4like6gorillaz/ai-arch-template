# Enciende los hooks versionados de este workspace en esta copia del repo
# (equivalente funcional de install-hooks.sh, no una traducción literal).
# Se corre una vez por clon:  pwsh -File scripts/install-hooks.ps1
$ErrorActionPreference = "Stop"

$raiz = (git rev-parse --show-toplevel)
Set-Location $raiz

if (-not (Test-Path ".githooks")) {
  Write-Error "No encuentro .githooks/ en $raiz - ¿estás parado en el repo de workflow?"
}

git config core.hooksPath .githooks

$ws = Split-Path -Leaf $raiz
Write-Host "Hooks activos en $raiz -> $(git config core.hooksPath)"
Write-Host "Desde ahora, en $ws las ramas protegidas de devflow.config.yml no aceptan commits ni pushes directos. Rama + PR."
Write-Host ""
Write-Host "NOTA: los hooks de .githooks/ son bash. En Windows corren dentro de Git Bash, que"
Write-Host "viene con Git for Windows - no hace falta instalar nada mas."
