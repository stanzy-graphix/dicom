# Creates a worklist (.wl) entry in the "worklists" Docker volume that Orthanc serves.
# Uses a throwaway Python container; nothing needs to be installed locally.
# Any arguments are passed to make_worklist.py, e.g.:
#   .\scripts\new-worklist.ps1 --patient-name "OKAFOR^ADA" --patient-id P1234 --modality MR
# List entries:   docker compose exec orthanc ls -l /var/lib/orthanc/worklists
# Remove one:     docker compose exec orthanc rm /var/lib/orthanc/worklists/<ACCESSION>.wl
$script = Join-Path $PSScriptRoot "make_worklist.py"
Get-Content -Raw $script | docker run -i --rm `
    -v orthanc-pacs_worklists:/worklists `
    python:3.12-slim `
    sh -c 'pip install -q --disable-pip-version-check --root-user-action=ignore pydicom >/dev/null && python - "$@"' sh @args
