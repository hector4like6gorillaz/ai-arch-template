# Helpers de DevFlow — equivalente funcional de df.sh, no una traducción literal.

function DF-LockTake {
    param([string]$Name, [string]$Label)
    $path = ".locks\$Name"
    if (Test-Path $path) {
        Write-Host "Tomado: $(Get-Content $path)"
        return $false
    }
    try {
        New-Item -Path $path -ItemType File -Value "$Label · $(Get-Date -Format 'HH:mm')" -ErrorAction Stop | Out-Null
        return $true
    } catch {
        Write-Host "Colisión al tomar el lock"
        return $false
    }
}

function DF-LockRelease {
    param([string]$Name)
    Remove-Item -Path ".locks\$Name" -Force -ErrorAction SilentlyContinue
}

function DF-WorktreeNew {
    param([string]$Repo, [string]$Task, [string]$Slug, [string]$Base)
    git -C $Repo fetch origin
    git -C $Repo checkout $Base
    git -C $Repo pull --ff-only
    git -C $Repo worktree add -b "fix/$Task-$Slug" "../$Repo-$Task" $Base
}
