# Builds a clean "deploy" folder with only the files the live store needs.
# Drag the "deploy" folder (not the whole project) onto Netlify's Deploys page.
#
# Run it from PowerShell:
#   powershell -ExecutionPolicy Bypass -File C:\Users\gadee\abaq\make-deploy.ps1
#
# Left out on purpose: .git (code history), server.js, package.json, README.md,
# the supabase folder (database setup) and anything else that is not a page,
# script, style or image of the store.

$ErrorActionPreference = "Stop"
$project = $PSScriptRoot
$deploy  = Join-Path $project "deploy"

# Top-level files the site serves: pages, styles and browser scripts.
$exclude = @("server.js", "make-deploy.ps1")
$files = Get-ChildItem -Path $project -File |
  Where-Object { $_.Extension -in @(".html", ".css", ".js") -and $_.Name -notin $exclude }

if (-not (Test-Path (Join-Path $project "supabase-client.js"))) {
  throw "supabase-client.js is missing. The store cannot load stock without it."
}

# Start from an empty deploy folder each time.
if (Test-Path $deploy) { Remove-Item -Recurse -Force $deploy }
New-Item -ItemType Directory -Path $deploy | Out-Null

foreach ($f in $files) { Copy-Item $f.FullName -Destination $deploy }
Copy-Item (Join-Path $project "images") -Destination $deploy -Recurse

$count = (Get-ChildItem -Path $deploy -Recurse -File).Count
Write-Host ""
Write-Host "Deploy folder ready: $deploy ($count files)" -ForegroundColor Green
Write-Host "Copied:" ($files.Name -join ", ") "and the images folder."
Write-Host "Now drag the 'deploy' folder onto your site's Deploys page on app.netlify.com."
