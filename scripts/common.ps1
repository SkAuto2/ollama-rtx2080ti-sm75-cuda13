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

function Get-LongContextRecord([string]$Tag){
 if($Tag -cne 'v0.40.26'){throw 'LongContext requires v0.40.26'}
 $upstream=Get-Record $Tag
 $record=Get-Content -LiteralPath "$PSScriptRoot\..\versions\v0.40.26-long.json" -Raw | ConvertFrom-Json -AsHashtable
 if($record.ollama -cne $Tag -or $record.ollamaCommit -cne $upstream.ollamaCommit -or
    $record.llamaCommit -cne $upstream.llamaCommit -or $record.target -cne 'SM75' -or
    $record.cuda -cne $upstream.build.nvcc -or $record.minColumns -ne 384 -or
    $record.dllSha256 -notmatch '^[a-f0-9]{64}$'){throw 'LongContext version lock mismatch'}
 Assert-Hash "$PSScriptRoot\..\patches\sm75-prefill.patch" $record.patchSha256
 return $record
}
function Add-LongContextPatch([string]$Tag,[string]$SourceRoot){
 $entry=Get-LongContextRecord $Tag
 $unit=Join-Path $SourceRoot 'ggml\src\ggml-cuda\mmq.cu'
 $patch="$PSScriptRoot\..\patches\sm75-prefill.patch"
 Assert-Hash $unit $entry.originalSource
 git -C $SourceRoot apply --check $patch
 Assert-Native 'Check long-context patch'
 git -C $SourceRoot apply $patch
 Assert-Native 'Apply long-context patch'
 Assert-Hash $unit $entry.patchedSource
 git -C $SourceRoot apply --reverse --check $patch
 Assert-Native 'Check inverse long-context patch'
}

function Get-CompactRecord([string]$Tag){
 if($Tag -cne 'v0.40.26'){throw 'CompactLongContext requires v0.40.26'}
 $parent=Get-LongContextRecord $Tag
 $r=Get-Content -LiteralPath "$PSScriptRoot\..\versions\v0.40.26-compact.json" -Raw|ConvertFrom-Json -AsHashtable
 if($r.ollama -cne $Tag -or $r.ollamaCommit -cne $parent.ollamaCommit -or
    $r.llamaCommit -cne $parent.llamaCommit -or $r.llama -cne $parent.llama -or
    $r.cuda -cne $parent.cuda -or $r.target -cne 'SM75' -or $r.minColumns -ne 384 -or
    $r.feature -cne 'CompactLongContext' -or $r.tileBudgetMiB -ne 32 -or
    $r.basePatch -ne $parent.patchSha256 -or $r.dllSha256 -notmatch '^[a-f0-9]{64}$' -or
    ($r.changes.unit -join ',') -cne 'mm.cu'){throw 'CompactLongContext version lock mismatch'}
 Assert-Hash "$PSScriptRoot\..\patches\sm75-compact.patch" $r.patchSha256
 return $r
}
function Add-CompactPatch([string]$Tag,[string]$SourceRoot){
 $r=Get-CompactRecord $Tag
 $parent=Get-LongContextRecord $Tag
 $dir=Join-Path $SourceRoot 'ggml\src\ggml-cuda'
 Assert-Hash "$dir\mmq.cu" $parent.patchedSource
 foreach($c in $r.changes){Assert-Hash (Join-Path $dir $c.unit) $c.before}
 $patch="$PSScriptRoot\..\patches\sm75-compact.patch"
 git -C $SourceRoot apply --check $patch
 Assert-Native 'Check compact patch'
 git -C $SourceRoot apply $patch
 Assert-Native 'Apply compact patch'
 foreach($c in $r.changes){Assert-Hash (Join-Path $dir $c.unit) $c.after}
 git -C $SourceRoot apply --reverse --check $patch
 Assert-Native 'Validate compact patch reversal'
}
