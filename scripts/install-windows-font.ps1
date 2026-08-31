[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SourceDirectory
)

$ErrorActionPreference = "Stop"
$fontFiles = @(
    @{ File = "JetBrainsMonoNerdFont-Regular.ttf"; Name = "JetBrainsMono Nerd Font Regular (TrueType)" },
    @{ File = "JetBrainsMonoNerdFont-Bold.ttf"; Name = "JetBrainsMono Nerd Font Bold (TrueType)" },
    @{ File = "JetBrainsMonoNerdFont-Italic.ttf"; Name = "JetBrainsMono Nerd Font Italic (TrueType)" },
    @{ File = "JetBrainsMonoNerdFont-BoldItalic.ttf"; Name = "JetBrainsMono Nerd Font Bold Italic (TrueType)" }
)

$fontsDirectory = Join-Path $env:WINDIR "Fonts"
$fontsRegistry = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts"

foreach ($font in $fontFiles) {
    $source = Join-Path $SourceDirectory $font.File
    $destination = Join-Path $fontsDirectory $font.File

    if (-not (Test-Path $source)) {
        throw "Fonte não encontrada: $source"
    }

    Copy-Item -LiteralPath $source -Destination $destination -Force
    New-ItemProperty -Path $fontsRegistry -Name $font.Name -Value $font.File -PropertyType String -Force | Out-Null
}

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class FontRefresh {
    [DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
    public static extern int AddFontResource(string path);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr SendMessage(IntPtr hWnd, uint message, IntPtr wParam, IntPtr lParam);
}
"@

foreach ($font in $fontFiles) {
    [FontRefresh]::AddFontResource((Join-Path $fontsDirectory $font.File)) | Out-Null
}

[FontRefresh]::SendMessage([IntPtr]0xffff, 0x001D, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
Write-Host "JetBrainsMono Nerd Font instalada com sucesso." -ForegroundColor Green
