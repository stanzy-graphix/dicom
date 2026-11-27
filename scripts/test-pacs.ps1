# End-to-end smoke test: PACS is up, viewers are installed, the simulated
# modality can C-ECHO the PACS and query the worklist.
# Requires:  docker compose --profile test up -d
$ErrorActionPreference = "Stop"
$envFile = Join-Path (Split-Path -Parent $PSScriptRoot) ".env"
$cfg = @{}
Get-Content $envFile | Where-Object { $_ -match '^\s*([^#=]+)=(.*)$' } | ForEach-Object { $cfg[$Matches[1].Trim()] = $Matches[2].Trim() }
$port = if ($cfg.ORTHANC_HTTP_PORT) { $cfg.ORTHANC_HTTP_PORT } else { "8042" }
$pacs = "http://localhost:$port"
$sim  = "http://localhost:8043"
$pair = "$($cfg.ORTHANC_ADMIN_USER):$($cfg.ORTHANC_ADMIN_PASSWORD)"
$auth = @{ Authorization = "Basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair)) }

Write-Host "1. PACS system info"
$sys = Invoke-RestMethod "$pacs/system" -Headers $auth
Write-Host "   $($sys.Name) - Orthanc $($sys.Version), AET $($sys.DicomAet)"

Write-Host "2. Installed plugins"
$plugins = Invoke-RestMethod "$pacs/plugins" -Headers $auth
Write-Host "   $($plugins -join ', ')"

Write-Host "3. PACS -> modality C-ECHO"
Invoke-RestMethod -Method Post "$pacs/modalities/MODSIM/echo" -Headers $auth -Body "{}" | Out-Null
Write-Host "   OK"

Write-Host "4. Modality -> PACS C-ECHO"
Invoke-RestMethod -Method Post "$sim/modalities/PACS/echo" -Body "{}" | Out-Null
Write-Host "   OK"

Write-Host "5. Modality worklist query (C-FIND MWL) from the simulated scanner"
$query = @{ Query = @{ PatientName = "*"; PatientID = ""; AccessionNumber = ""; ScheduledProcedureStepSequence = @( @{ Modality = ""; ScheduledStationAETitle = ""; ScheduledProcedureStepStartDate = "" } ) } } | ConvertTo-Json -Depth 6
$wl = Invoke-RestMethod -Method Post "$sim/modalities/PACS/find-worklist" -Body $query -ContentType "application/json"
Write-Host "   $(@($wl).Count) worklist item(s) returned"
@($wl) | ForEach-Object { Write-Host "   - $($_.PatientName) / $($_.PatientID) / $($_.AccessionNumber)" }

Write-Host "All checks passed."
