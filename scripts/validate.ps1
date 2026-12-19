# Validates the private database path from a Windows machine on the tailnet.
# Usage:  .\scripts\validate.ps1 -DbHost <endpoint>
# Run it once with Tailscale ON (expect True) and once with it OFF (expect a timeout).
param(
  [Parameter(Mandatory = $true)][string]$DbHost,
  [int]$Port = 5432
)

Write-Host "== Tailscale state =="
Write-Host ((tailscale status --json | ConvertFrom-Json).BackendState)

Write-Host "== DNS =="
Resolve-DnsName $DbHost -Type A | Where-Object Type -eq 'A' | Select-Object Name, IPAddress | Format-Table -AutoSize | Out-Host

Write-Host "== TCP test on port $Port =="
Test-NetConnection $DbHost -Port $Port -WarningAction SilentlyContinue | Select-Object ComputerName, RemoteAddress, InterfaceAlias, SourceAddress, TcpTestSucceeded | Format-List | Out-Host
