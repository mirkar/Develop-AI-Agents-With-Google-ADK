$ErrorActionPreference = 'Stop'

$envPath = Join-Path $PSScriptRoot '.env'
if (-not (Test-Path -LiteralPath $envPath -PathType Leaf)) {
  throw "Agent configuration file not found: $envPath"
}

$envContent = [System.IO.File]::ReadAllText($envPath)
$resourceIdEntries = [regex]::Matches($envContent, '(?m)^[ \t]*(?:export[ \t]+)?RESOURCE_ID[ \t]*=')
if ($resourceIdEntries.Count -ne 1) {
  throw 'The agent .env must contain exactly one RESOURCE_ID entry.'
}

$resourceMatch = [regex]::Match($envContent, '(?m)^[ \t]*(?:export[ \t]+)?RESOURCE_ID[ \t]*=[ \t]*(?:"(?<id>\d+)"|''(?<id>\d+)''|(?<id>\d+))[ \t]*(?:#[^\r\n]*)?\r?$')
if (-not $resourceMatch.Success) {
  throw 'RESOURCE_ID in the agent .env must be a numeric Agent Engine ID.'
}

adk deploy agent_engine `
  --project="gen-lang-client-0737657108" `
  --region="us-west1" `
  "--agent_engine_id=$($resourceMatch.Groups['id'].Value)" `
  --display_name="Initial samples agent_01" `
  $PSScriptRoot

exit $LASTEXITCODE
