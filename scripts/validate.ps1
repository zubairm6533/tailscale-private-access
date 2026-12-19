# Validates the private database path from a Windows machine on the tailnet.
# Usage:  .\scripts\validate.ps1 -DbHost <endpoint>
# Run it once with Tailscale ON (expect True) and once with it OFF (expect a timeout).
param(
  [Parameter(Mandatory = $true)][string]$DbHost,
  [int]$Port = 5432
)

Write-Host "== Tailscale status =="
tailscale status | Select-Object -First 3

Write-Host "== DNS =="
Resolve-DnsName $DbHost -Type A | Select-Object Name, IPAddress

Write-Host "== TCP test on port $Port =="
Test-NetConnection $DbHost -Port $Port | Select-Object ComputerName, RemoteAddress, InterfaceAlias, SourceAddress, TcpTestSucceeded
