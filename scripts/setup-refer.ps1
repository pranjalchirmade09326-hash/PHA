# Clone all external reference repositories into refer/
$ErrorActionPreference = "Stop"
$referDir = Join-Path $PSScriptRoot "..\refer"
New-Item -ItemType Directory -Force -Path $referDir | Out-Null

$repos = @{
    "fhir-server"     = "https://github.com/naveenraj-g/fhir-server.git"
    "bezs-emr-core"   = "https://github.com/Yazhnimalan/bezs-emr-core.git"
    "bezs-emr-gql"    = "https://github.com/Yazhnimalan/bezs-emr-gql.git"
    "bezs-filenest"   = "https://github.com/Yazhnimalan/bezs-filenest.git"
    "bezs-iam"        = "https://github.com/Yazhnimalan/bezs-iam.git"
    "open-wearables"  = "https://github.com/the-momentum/open-wearables.git"
    "kestra"          = "https://github.com/kestra-io/kestra.git"
    "deepagents"      = "https://github.com/langchain-ai/deepagents.git"
    "langgraph"       = "https://github.com/langchain-ai/langgraph.git"
    "langfuse"        = "https://github.com/langfuse/langfuse.git"
    "mem0"            = "https://github.com/mem0ai/mem0.git"
    "Guardrails"      = "https://github.com/NVIDIA-NeMo/Guardrails.git"
    "refactoragent"   = "https://github.com/Kipla1412/refactoragent.git"
}

foreach ($name in $repos.Keys) {
    $target = Join-Path $referDir $name
    if (Test-Path $target) {
        Write-Host "[skip] $name already exists"
    } else {
        Write-Host "[clone] $name -> $target"
        git clone --depth 1 $repos[$name] $target
    }
}
