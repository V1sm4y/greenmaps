param(
  [switch]$IncludeDesktop
)

$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue

if (-not $flutterCommand) {
  throw "Flutter is not installed or not on PATH. Install Flutter first, then rerun this script."
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("ecoroute-bootstrap-" + [guid]::NewGuid())
$pathsToPreserve = @(
  'lib',
  'test',
  'pubspec.yaml',
  'analysis_options.yaml',
  'README.md',
  '.gitignore'
)

New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null

foreach ($relativePath in $pathsToPreserve) {
  $sourcePath = Join-Path $projectRoot $relativePath
  if (-not (Test-Path -LiteralPath $sourcePath)) {
    continue
  }

  $backupPath = Join-Path $tempRoot $relativePath
  $backupParent = Split-Path -Parent $backupPath
  if ($backupParent) {
    New-Item -ItemType Directory -Force -Path $backupParent | Out-Null
  }

  Copy-Item -LiteralPath $sourcePath -Destination $backupPath -Recurse -Force
}

try {
  Set-Location $projectRoot

  $platforms = if ($IncludeDesktop) {
    'android,ios,windows'
  }
  else {
    'android,ios'
  }

  & flutter create --platforms=$platforms --project-name ecoroute .
  if ($LASTEXITCODE -ne 0) {
    throw "flutter create failed."
  }

  $androidManifest = Join-Path $projectRoot 'android\app\src\main\AndroidManifest.xml'
  if (Test-Path -LiteralPath $androidManifest) {
    $manifestContent = Get-Content -LiteralPath $androidManifest -Raw
    if ($manifestContent -notmatch 'android.permission.INTERNET') {
      $updatedManifest = $manifestContent -replace '<application', "<uses-permission android:name=`"android.permission.INTERNET`" />`r`n`r`n    <application"
      Set-Content -LiteralPath $androidManifest -Value $updatedManifest
    }
  }

  foreach ($relativePath in $pathsToPreserve) {
    $backupPath = Join-Path $tempRoot $relativePath
    if (-not (Test-Path -LiteralPath $backupPath)) {
      continue
    }

    $targetPath = Join-Path $projectRoot $relativePath
    if (Test-Path -LiteralPath $targetPath) {
      Remove-Item -LiteralPath $targetPath -Recurse -Force
    }

    $targetParent = Split-Path -Parent $targetPath
    if ($targetParent) {
      New-Item -ItemType Directory -Force -Path $targetParent | Out-Null
    }

    Copy-Item -LiteralPath $backupPath -Destination $targetPath -Recurse -Force
  }

  & flutter pub get
  if ($LASTEXITCODE -ne 0) {
    throw "flutter pub get failed."
  }

  Write-Host ""
  Write-Host "EcoRoute is ready."
  Write-Host "Next step: flutter run"
}
finally {
  if (Test-Path -LiteralPath $tempRoot) {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force
  }
}
