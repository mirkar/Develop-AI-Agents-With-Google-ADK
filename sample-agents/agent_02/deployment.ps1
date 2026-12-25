$ErrorActionPreference = 'Stop'

$envPath = Join-Path $PSScriptRoot '.env'
if (-not (Test-Path -LiteralPath $envPath -PathType Leaf)) {
  throw "Agent configuration file not found: $envPath"
}

$envContent = [System.IO.File]::ReadAllText($envPath)
$projectEntries = [regex]::Matches($envContent, '(?m)^[ \t]*(?:export[ \t]+)?GOOGLE_CLOUD_PROJECT[ \t]*=')
if ($projectEntries.Count -ne 1) {
  throw 'The agent .env must contain exactly one GOOGLE_CLOUD_PROJECT entry.'
}

$projectPattern = '[a-z][a-z0-9-]{4,28}[a-z0-9]'
$projectMatch = [regex]::Match($envContent, "(?m)^[ \t]*(?:export[ \t]+)?GOOGLE_CLOUD_PROJECT[ \t]*=[ \t]*(?:""(?<id>$projectPattern)""|'(?<id>$projectPattern)'|(?<id>$projectPattern))[ \t]*(?:#[^\r\n]*)?\r?$")
if (-not $projectMatch.Success) {
  throw 'GOOGLE_CLOUD_PROJECT in the agent .env must be a valid Google Cloud project ID.'
}

$previousPythonEncoding = [Environment]::GetEnvironmentVariable('PYTHONIOENCODING', 'Process')
$previousConsoleEncoding = [Console]::OutputEncoding
$previousErrorActionPreference = $ErrorActionPreference
try {
  $env:PYTHONIOENCODING = 'utf-8'
  [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
  $ErrorActionPreference = 'Continue'

  adk deploy agent_engine `
    "--project=$($projectMatch.Groups['id'].Value)" `
    --region="us-west1" `
    --display_name="Initial samples agent_02" `
    $PSScriptRoot 2>&1 | ForEach-Object { "$_" } | Tee-Object -Variable deploymentOutput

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
$envContent = [System.IO.File]::ReadAllText($envPath)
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
