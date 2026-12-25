$ErrorActionPreference = 'Stop'

$previousPythonEncoding = [Environment]::GetEnvironmentVariable('PYTHONIOENCODING', 'Process')
$previousConsoleEncoding = [Console]::OutputEncoding
$previousErrorActionPreference = $ErrorActionPreference
try {
  $env:PYTHONIOENCODING = 'utf-8'
  [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
  $ErrorActionPreference = 'Continue'

  adk deploy agent_engine `
    --project="gen-lang-client-0737657108" `
    --region="us-west1" `
    --display_name="Initial samples agent_01" `
    $PWD.Path 2>&1 | ForEach-Object { "$_" } | Tee-Object -Variable deploymentOutput

  $deploymentExitCode = $LASTEXITCODE
} finally {
  $ErrorActionPreference = $previousErrorActionPreference
  [Console]::OutputEncoding = $previousConsoleEncoding
  [Environment]::SetEnvironmentVariable('PYTHONIOENCODING', $previousPythonEncoding, 'Process')
}

if ($deploymentExitCode -ne 0) {
  exit $deploymentExitCode
}

$deploymentText = $deploymentOutput -join [Environment]::NewLine
$resourceMatch = [regex]::Match($deploymentText, '(?im)^Deployed to Agent Platform:\s*projects/[^/\s]+/locations/[^/\s]+/reasoningEngines/(\d+)\s*$')
if (-not $resourceMatch.Success) {
  throw 'Deployment succeeded, but the Agent Platform resource ID could not be found in the deployment output.'
}

$resourceId = $resourceMatch.Groups[1].Value
$envPath = Join-Path $PSScriptRoot '.env'
$envContent = if (Test-Path -LiteralPath $envPath) {
  [System.IO.File]::ReadAllText($envPath)
} else {
  ''
}

$resourceIdPattern = '(?m)^[ \t]*RESOURCE_ID[ \t]*=.*$'
if ([regex]::IsMatch($envContent, $resourceIdPattern)) {
  $envContent = [regex]::Replace($envContent, $resourceIdPattern, "RESOURCE_ID=$resourceId")
} else {
  if ($envContent.Length -gt 0 -and $envContent -notmatch '(\r\n|\n|\r)$') {
    $envContent += [Environment]::NewLine
  }
  $envContent += "RESOURCE_ID=$resourceId"
}

[System.IO.File]::WriteAllText($envPath, $envContent, [System.Text.UTF8Encoding]::new($false))
Write-Output "Saved RESOURCE_ID=$resourceId to $envPath"
