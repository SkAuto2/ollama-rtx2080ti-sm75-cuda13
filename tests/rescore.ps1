# Recompute the published benchmark summaries from the raw paired results, offline.
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$culture=[Globalization.CultureInfo]::InvariantCulture
function Median([double[]]$Values){
 if(!$Values.Length){throw 'Missing samples'}
 [array]::Sort($Values)
 $mid=[int][Math]::Floor($Values.Length/2)
 if($Values.Length%2){return $Values[$mid]}
 ($Values[$mid-1]+$Values[$mid])/2
}
function Val([string]$s){[double]::Parse($s,$culture)}
function Sample-Median($Rows,[string]$Phase,[string]$Column){
 $values=@(foreach($r in $Rows){if($r.phase -ceq $Phase){Val $r.$Column}})
 Median $values
}
function Input-Rate($Rows,[string]$Prefix){
 $rates=@(foreach($r in $Rows){
  if($r.task.StartsWith($Prefix,[StringComparison]::Ordinal)){
   if($r.input_api -ne $r.input_runner -or !(Val $r.input_ns)){throw 'Unexpected input reuse'}
   1e9*(Val $r.input_api)/(Val $r.input_ns)
  }
 })
 if($rates.Count -ne 6){throw 'Expected six paired inputs'}
 Median $rates
}
$rows=@(Import-Csv -LiteralPath "$PSScriptRoot/../docs/v0.4-paired.csv")
$blocks=@(Import-Csv -LiteralPath "$PSScriptRoot/../docs/v0.4-blocks.csv")
if($rows.Count -ne 414 -or $blocks.Count -ne 9){throw 'Wrong sample size'}
$arms='A','H384','M32'
$seen=@{}
foreach($r in $rows){
 if($r.arm -cnotin $arms -or [int]$r.request -notin (1..46) -or [int]$r.block -notin (1..3)){throw 'Unexpected case'}
 $id="$($r.block).$($r.request)"
 if(!$seen.ContainsKey($id)){$seen[$id]=@{task=$r.task;arms=@()}}
 if($seen[$id].task -cne $r.task -or $r.arm -cin $seen[$id].arms){throw 'Unpaired samples'}
 $seen[$id].arms+=$r.arm
}
foreach($arm in $arms){
 $a=@($rows|Where-Object arm -CEQ $arm)
 $proc=@(foreach($b in $blocks){if($b.arm -ceq $arm){Val $b.proc}})
 $rates=@(foreach($r in $a){
  if($r.task.StartsWith('p15')){
   if([int]$r.generated -ne 256){throw 'Generation length mismatch'}
   1e9*256/(Val $r.generate_ns)
  }
 })
 if($a.Count -ne 138 -or $rates.Count -ne 6 -or $proc.Count -ne 3){throw 'Incomplete arm'}
 [pscustomobject]@{
  Arm=$arm
  RepeatMs=Sample-Median $a repeat full_ms
  DistinctMs=Sample-Median $a tiny full_ms
  JsonMs=Sample-Median $a schema json_ms
  OutputTps=[math]::Round((Median $rates),3)
  Input4kTps=[math]::Round((Input-Rate $a 'p41'),3)
  Input8kTps=[math]::Round((Input-Rate $a 'p82'),3)
  RunnerMiB=Median $proc
 }
}
