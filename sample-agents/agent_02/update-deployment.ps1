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

$resourceIdEntries = [regex]::Matches($envContent, '(?m)^[ \t]*(?:export[ \t]+)?RESOURCE_ID[ \t]*=')
if ($resourceIdEntries.Count -ne 1) {
  throw 'The agent .env must contain exactly one RESOURCE_ID entry.'
}

$resourceMatch = [regex]::Match($envContent, '(?m)^[ \t]*(?:export[ \t]+)?RESOURCE_ID[ \t]*=[ \t]*(?:"(?<id>\d+)"|''(?<id>\d+)''|(?<id>\d+))[ \t]*(?:#[^\r\n]*)?\r?$')
if (-not $resourceMatch.Success) {
  throw 'RESOURCE_ID in the agent .env must be a numeric Agent Engine ID.'
}

adk deploy agent_engine `
  "--project=$($projectMatch.Groups['id'].Value)" `
  --region="us-west1" `
  "--agent_engine_id=$($resourceMatch.Groups['id'].Value)" `
  --display_name="Initial samples agent_02" `
  $PSScriptRoot

exit $LASTEXITCODE
