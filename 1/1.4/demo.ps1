param([ValidateSet('normal','small','error','server')][string]$Case='normal')
$ErrorActionPreference='Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
  $demoOut=Join-Path 'out' ('demo-'+$Case+'-'+[Guid]::NewGuid().ToString('N').Substring(0,8))
  New-Item -ItemType Directory -Path $demoOut -Force | Out-Null
  if($Case -eq 'server'){throw 'This task has no TCP server'}
  switch($Case){
    'normal' { & (Join-Path $PSScriptRoot 'run.ps1') 'examples/normal.txt' 'cat' '3' '4' }
    'small' { & (Join-Path $PSScriptRoot 'run.ps1') 'examples/small.txt' 'cat' '3' '4' }
    'error' { & (Join-Path $PSScriptRoot 'run.ps1') 'examples/error.txt' 'cat' '3' '4' }
  }
  $code=$LASTEXITCODE
  Write-Host ('Output directory: '+$demoOut)
  if($null -eq $code){$code=0}
} finally {Pop-Location}
exit $code
