. "$PSScriptRoot/../scripts/common.ps1"
function Reject([scriptblock]$work,[string]$reason){
 try{& $work|Out-Null}catch{if($_.Exception.Message -notlike "*$reason*"){throw};return}
 throw "Did not reject $reason"
}
foreach($p in Get-ChildItem "$PSScriptRoot/../scripts","$PSScriptRoot" -Filter '*.ps1'){
 $e=$null;[void][Management.Automation.Language.Parser]::ParseFile($p.FullName,[ref]$null,[ref]$e)
 if($e){throw $e[0].Message}
}
$m=Get-Record v0.40.26
if($m.reference.bytes -ne 73636352 -or $m.reference.elf75 -ne 173 -or $m.reference.sha256.Length -ne 64){throw 'Bad reference'}
Reject {Get-Record v0.40.27} 'Unapproved release'
Reject {Get-Record '../v0.40.26'} 'Unapproved release'
Reject {Get-Record 'v0.40.26;echo'} 'Unapproved release'
Reject {Assert-Hash $PSCommandPath ('a'*64)} 'SHA256 mismatch'
foreach($port in 11434,11435,8888,9999,55432,0){
 Reject {& "$PSScriptRoot/../scripts/bench.ps1" -Lab unused -Runtime unused -Models unused -Model fake -Digest ('0'*64) -Port $port} 'isolated loopback'
}
Assert-Port 11436
Write-Output 'PASS syntax, allowlist, version, traversal, injection, SHA256, 6 denied ports, lab port'

$long=Get-LongContextRecord v0.40.26
if($long.dllSha256 -eq $m.reference.sha256 -or $long.elf75 -ne 173 -or $long.ptx75 -ne 173){throw 'Bad SM75 reference'}
Reject {Get-LongContextRecord v0.40.25} 'LongContext requires'
Reject {Get-LongContextRecord '../v0.40.26'} 'LongContext requires'
Write-Output 'PASS long-context version and patch checks'
Reject {& "$PSScriptRoot/../scripts/bench.ps1" -Lab unused -Runtime unused -Models unused -Model fake -Digest ('0'*64) -LongPrompts -Context 512} 'LongPrompts requires'
Reject {& "$PSScriptRoot/../scripts/bench.ps1" -Lab unused -Runtime unused -Models unused -Model fake -Digest ('0'*64) -ShortPrompts -Context 512} 'ShortPrompts requires'
Reject {& "$PSScriptRoot/../scripts/bench.ps1" -Lab unused -Runtime unused -Models unused -Model fake -Digest ('0'*64) -ShortPrompts -Port 11435} 'isolated loopback'
Write-Output 'PASS short bench constraints'
$c=Get-CompactRecord v0.40.26
if($c.elf75 -ne 173 -or $c.ptx75 -ne 173 -or $c.dllSha256 -in @($m.reference.sha256,$long.dllSha256)){throw 'Bad compact reference'}
Reject {Get-CompactRecord 'v0.40.27'} 'CompactLongContext requires'
Reject {& "$PSScriptRoot/../scripts/build.ps1" -Lab unused -LongContext -CompactLongContext} 'Choose one context variant'
Write-Output 'PASS compact lock, patch and distinct build modes'
