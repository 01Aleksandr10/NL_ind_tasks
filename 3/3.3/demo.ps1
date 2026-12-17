param([ValidateSet('normal','small','error','server')][string]$Case='normal')
$ErrorActionPreference='Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
  $demoOut=Join-Path 'out' ('demo-'+$Case+'-'+[Guid]::NewGuid().ToString('N').Substring(0,8))
  New-Item -ItemType Directory -Path $demoOut -Force | Out-Null
  if($Case -eq 'server'){throw 'This task has no TCP server'}
  $demoConfig=Join-Path $demoOut 'config.cfg'
  Copy-Item -LiteralPath ('examples/'+$Case+'.cfg') -Destination $demoConfig
  switch($Case){
    'normal' { & (Join-Path $PSScriptRoot 'run.ps1') $demoConfig 'examples/normal.commands.txt' }
    'small' { & (Join-Path $PSScriptRoot 'run.ps1') $demoConfig 'examples/small.commands.txt' }
    'error' { & (Join-Path $PSScriptRoot 'run.ps1') $demoConfig 'examples/error.commands.txt' }
  }
  $code=$LASTEXITCODE
  Write-Host ('Output directory: '+$demoOut)
  if($null -eq $code){$code=0}
} finally {Pop-Location}
exit $code
