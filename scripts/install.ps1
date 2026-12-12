# Installs trn.exe to %LOCALAPPDATA%\trn and adds it to the user PATH.
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1 [path\to\trn.exe]
param([string]$Exe = (Join-Path $PSScriptRoot 'trn.exe'))
$ErrorActionPreference = 'Stop'

$dir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'trn'
New-Item -ItemType Directory -Force $dir | Out-Null
Copy-Item -LiteralPath $Exe (Join-Path $dir 'trn.exe') -Force

# Raw registry, not [Environment]::*EnvironmentVariable: those expand %VARS% for good.
$key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
$path = $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
if (($path -split ';') -notcontains $dir) {
  $key.SetValue('Path', ("$path".TrimEnd(';') + ';' + $dir).TrimStart(';'), 'ExpandString')
  # Notifies open apps (WM_SETTINGCHANGE), which the raw write doesn't.
  [Environment]::SetEnvironmentVariable('TRN_INSTALL', '1', 'User')
  [Environment]::SetEnvironmentVariable('TRN_INSTALL', $null, 'User')
}

Write-Host "Installed $dir\trn.exe; open a new terminal to use trn"
