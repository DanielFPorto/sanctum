[CmdletBinding()]
param(
    [ValidateSet("WindowsTerminal", "Alacritty", "Both", "None")]
    [string]$Terminal = "WindowsTerminal"
)

$ErrorActionPreference = "Stop"
$distribution = "Ubuntu-24.04"

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Administrator)) {
    throw "Abra o PowerShell como Administrador e execute este script novamente."
}

Write-Host "Atualizando o WSL..." -ForegroundColor Cyan
& wsl.exe --update
if ($LASTEXITCODE -ne 0) {
    throw "Não foi possível atualizar o WSL (código $LASTEXITCODE)."
}

$installedDistributions = @(& wsl.exe --list --quiet) -replace "`0", ""
if ($installedDistributions -notcontains $distribution) {
    Write-Host "Instalando $distribution..." -ForegroundColor Cyan
    & wsl.exe --install --distribution $distribution --no-launch
    if ($LASTEXITCODE -ne 0) {
        throw "Não foi possível instalar $distribution (código $LASTEXITCODE)."
    }

    Write-Host "O Windows pode pedir uma reinicialização." -ForegroundColor Yellow
} else {
    Write-Host "$distribution já está instalado." -ForegroundColor Green
}

$packages = switch ($Terminal) {
    "WindowsTerminal" { @("Microsoft.WindowsTerminal") }
    "Alacritty" { @("Alacritty.Alacritty") }
    "Both" { @("Microsoft.WindowsTerminal", "Alacritty.Alacritty") }
    default { @() }
}

if ($packages.Count -gt 0) {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) {
        Write-Warning "winget não foi encontrado. Instale/atualize o App Installer pela Microsoft Store e rode este script novamente para instalar o terminal."
    } else {
        foreach ($package in $packages) {
            Write-Host "Instalando ou atualizando $package..." -ForegroundColor Cyan
            & winget.exe install --id $package --exact --accept-package-agreements --accept-source-agreements
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "winget retornou o código $LASTEXITCODE para $package."
            }
        }
    }
}

if ($Terminal -in @("Alacritty", "Both")) {
    $alacrittySource = Join-Path $PSScriptRoot "config\alacritty\alacritty-windows.toml"
    $alacrittyDirectory = Join-Path $env:APPDATA "alacritty"
    $alacrittyConfig = Join-Path $alacrittyDirectory "alacritty.toml"

    if ((Test-Path $alacrittySource) -and -not (Test-Path $alacrittyConfig)) {
        New-Item -ItemType Directory -Path $alacrittyDirectory -Force | Out-Null
        Copy-Item -LiteralPath $alacrittySource -Destination $alacrittyConfig
        Write-Host "Configuração inicial do Alacritty criada em $alacrittyConfig." -ForegroundColor Green
    }

    Write-Warning "Instale JetBrainsMono Nerd Font no Windows; fontes instaladas dentro do WSL não ficam disponíveis ao Alacritty."
}

Write-Host ""
Write-Host "Próxima etapa:" -ForegroundColor Green
Write-Host "1. Reinicie o Windows se solicitado."
Write-Host "2. Abra $distribution e crie seu usuário Linux."
Write-Host "3. Dentro do Ubuntu, execute os comandos da seção Windows/WSL do README."
