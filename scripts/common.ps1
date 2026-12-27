Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Get-Record([string]$Tag){
 if($Tag -cnotmatch '^v[0-9]+\.[0-9]+\.[0-9]+$'){throw 'Unapproved release tag'}
 $path=Join-Path $PSScriptRoot "../versions/$Tag.json"
 if(!(Test-Path -LiteralPath $path -PathType Leaf)){throw 'Unapproved release tag'}
 $m=Get-Content -LiteralPath $path -Raw|ConvertFrom-Json -AsHashtable
 if($m.ollama -cne $Tag -or $m.llama -cnotmatch '^b[0-9]+$' -or
   $m.ollamaCommit -cnotmatch '^[0-9a-f]{40}$' -or $m.llamaCommit -cnotmatch '^[0-9a-f]{40}$' -or
   $m.packages['oll.zip'].source -cne "https://codeload.github.com/ollama/ollama/zip/$($m.ollamaCommit)" -or
   $m.packages['ll.zip'].source -cne "https://codeload.github.com/ggml-org/llama.cpp/zip/$($m.llamaCommit)" -or
   $m.build.preset -ne 'llama_cuda_v13_windows' -or $m.build.architectures -ne '75'){throw 'Version lock mismatch'}
 foreach($v in $m.packages.Values){
  if($v.source -cnotmatch '^https://(codeload\.github\.com|developer\.download\.nvidia\.com|files\.pythonhosted\.org)/[-A-Za-z0-9_./]+$' -or $v.sha256 -notmatch '^[0-9a-f]{64}$'){throw 'Untrusted archive'}
 }
 return $m
}
function Assert-Hash([string]$Path,[string]$Expected){
 if($Expected -notmatch '^[0-9a-f]{64}$' -or (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected){throw 'SHA256 mismatch'}
}
function Assert-Port([int]$Port){
 if($Port -lt 11436 -or $Port -gt 11999){throw 'Use an isolated loopback port in 11436..11999'}
}
function New-Workspace([string]$Parent){
 if(!$IsWindows -or ![Environment]::Is64BitProcess -or ![io.path]::IsPathFullyQualified($Parent)){throw 'Windows x64 and absolute lab path required'}
 $p=Get-Item -LiteralPath $Parent
 if(!$p.PSIsContainer -or $p.FullName -notmatch '^[A-Za-z]:\\.+'){throw 'Use local scratch folder'}
 for($q=$p;$null -ne $q;$q=$q.Parent){if($q.Attributes -band [io.fileattributes]::ReparsePoint){throw 'No links'}}
 $dest=Join-Path $p.FullName ('sm75-'+[guid]::NewGuid().ToString('N').Substring(0,12))
 (New-Item -Path $dest -ItemType Directory).FullName
}
function Assert-Native([string]$Step){if($LASTEXITCODE -ne 0){throw "$Step failed ($LASTEXITCODE)"}}
