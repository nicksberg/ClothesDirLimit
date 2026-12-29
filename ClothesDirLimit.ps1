# ClothesDirLimit - raises the GTA San Andreas player.img directory limit from 550 to 1024 entries
# Copyright (C) 2026 nicksberg and Claude
# SPDX-License-Identifier: GPL-3.0-only
#
# This program is free software: you can redistribute it and/or modify it under the terms of the
# GNU General Public License version 3 as published by the Free Software Foundation.
# It is distributed WITHOUT ANY WARRANTY; see <https://www.gnu.org/licenses/gpl-3.0.html>.
# Additional term under section 7(b): keep the original authors' names (nicksberg and Claude)
# in the source and in the documentation of copies and modified versions.
param([string]$OutFile)
$ErrorActionPreference='Stop'
# Tiny 32-bit DLL: raises the player.img directory capacity from 550 to 1024 entries.
# RVAs: .text 1000, .rdata 2000 (imports), .data 3000 (old-protect + 1024*32 buffer), .reloc C000
$c=New-Object Collections.Generic.List[byte]
function Add-B([string]$hex){foreach($x in ($hex -split '\s+')){if($x){$script:c.Add([Convert]::ToByte($x,16))}}}
function Add-D([uint32]$v){$script:c.AddRange([BitConverter]::GetBytes($v))}
$exits=@()
function Add-JneExit{Add-B '0F 85';$script:exits+=$script:c.Count;Add-D 0}
$IAT_READ=0x2060;$IAT_PROT=0x2064;$OLD=0x3000;$BUF=0x3010
Add-B '83 7C 24 08 01'                 # cmp [esp+8],DLL_PROCESS_ATTACH
Add-B '75 00';$skip=$c.Count           # jne done
Add-B '60'                             # pushad
Add-B 'E8 00 00 00 00';$K=0x1000+$c.Count
Add-B '5B'                             # pop ebx = base+K
$sites=@(@(0x5A4190,0x5A4195),@(0x5A69E3,0x5A69E8))
foreach($s in $sites){                 # IsBadReadPtr(site,10) must be 0
  Add-B '6A 0A 68';Add-D $s[0];Add-B 'FF 93';Add-D ($IAT_READ-$K);Add-B '85 C0';Add-JneExit
}
foreach($s in $sites){                 # exact original instructions only
  Add-B '81 3D';Add-D $s[0];Add-D ([uint32]3150825576);Add-JneExit   # 68 C8 CD BB
  Add-B '81 3D';Add-D $s[1];Add-D 0x00022668;Add-JneExit             # 68 26 02 00
}
foreach($s in $sites){
  Add-B '8D 83';Add-D ($OLD-$K);Add-B '50 6A 40 6A 0A 68';Add-D $s[0];Add-B 'FF 93';Add-D ($IAT_PROT-$K)  # VirtualProtect RWX
  Add-B '85 C0 0F 84';$exits+=$c.Count;Add-D 0
  Add-B '8D 83';Add-D ($BUF-$K);Add-B 'A3';Add-D ($s[0]+1)           # push imm32 -> new buffer
  Add-B 'C7 05';Add-D ($s[1]+1);Add-D 1024                           # push imm32 -> 1024
  Add-B '8D 83';Add-D ($OLD-$K);Add-B '50 FF 30 6A 0A 68';Add-D $s[0];Add-B 'FF 93';Add-D ($IAT_PROT-$K)  # restore
}
$exit=$c.Count
Add-B '61'                             # popad
$done=$c.Count
Add-B 'B8 01 00 00 00 C2 0C 00'        # return TRUE
$code=$c.ToArray()
if($done-$skip -gt 127){                # short jump cannot reach: rebuild as near jump
  $n=New-Object Collections.Generic.List[byte]
  $n.AddRange([byte[]]$code[0..4]);$n.AddRange([byte[]](0x74,0x08,0xB8,1,0,0,0,0xC2,0x0C,0))   # je +8 ; mov eax,1 ; ret 12
  $n.AddRange([byte[]]$code[$skip..($code.Length-1)]);$shift=$n.Count-$code.Length
  $code=$n.ToArray()
}else{$code[$skip-1]=$done-$skip;$shift=0}
foreach($e in $exits){[BitConverter]::GetBytes([int]($exit-$e-4)).CopyTo($code,$e+$shift)}
# K moved by $shift: correct every [ebx+disp32]
if($shift){
  for($i=0;$i -lt $code.Length-5;$i++){
    if(($code[$i] -eq 0xFF -and $code[$i+1] -eq 0x93) -or ($code[$i] -eq 0x8D -and $code[$i+1] -eq 0x83)){
      [BitConverter]::GetBytes([int]([BitConverter]::ToInt32($code,$i+2)-$shift)).CopyTo($code,$i+2);$i+=5}
  }
}
$img=New-Object byte[] 0x800
function Put-D($o,[uint32]$v){[BitConverter]::GetBytes($v).CopyTo($script:img,$o)}
function Put-W($o,[uint16]$v){[BitConverter]::GetBytes($v).CopyTo($script:img,$o)}
function Put-S($o,$s){[Text.Encoding]::ASCII.GetBytes($s).CopyTo($script:img,$o)}
Put-S 0 'MZ';Put-D 0x3C 0x40;Put-S 0x40 'PE'
Put-W 0x44 0x14C;Put-W 0x46 4;Put-W 0x54 0xE0;Put-W 0x56 0x2102
$o=0x58
Put-W $o 0x10B;Put-D ($o+4) 0x200;Put-D ($o+8) 0x400;Put-D ($o+12) 0x9000;Put-D ($o+16) 0x1000;Put-D ($o+20) 0x1000;Put-D ($o+24) 0x2000
Put-D ($o+28) 0x10000000;Put-D ($o+32) 0x1000;Put-D ($o+36) 0x200;Put-W ($o+40) 5;Put-W ($o+48) 5
Put-D ($o+56) 0xD000;Put-D ($o+60) 0x200;Put-W ($o+68) 2
Put-D ($o+72) 0x100000;Put-D ($o+76) 0x1000;Put-D ($o+80) 0x100000;Put-D ($o+84) 0x1000;Put-D ($o+92) 16
$d=$o+96
Put-D ($d+8) 0x2000;Put-D ($d+12) 40; Put-D ($d+40) 0xC000;Put-D ($d+44) 12; Put-D ($d+96) 0x2060;Put-D ($d+100) 12
$s=$o+0xE0
function Put-Sec($i,$n,$vs,$va,$rs,$rp,[uint32]$f){$q=$s+40*$i;Put-S $q $n;Put-D ($q+8) $vs;Put-D ($q+12) $va;Put-D ($q+16) $rs;Put-D ($q+20) $rp;Put-D ($q+36) $f}
Put-Sec 0 '.text' $code.Length 0x1000 0x200 0x200 0x60000020
Put-Sec 1 '.rdata' 0x100 0x2000 0x200 0x400 ([uint32]3221225536)
Put-Sec 2 '.data' 0x8010 0x3000 0 0 ([uint32]3221225600)
Put-Sec 3 '.reloc' 12 0xC000 0x200 0x600 0x42000040
if($code.Length -gt 0x200){throw 'code too large'}
$code.CopyTo($img,0x200)
Put-D 0x400 0x2050;Put-D 0x40C 0x2090;Put-D 0x410 0x2060
Put-D 0x450 0x2070;Put-D 0x454 0x2080;Put-D 0x460 0x2070;Put-D 0x464 0x2080
Put-S 0x472 'IsBadReadPtr';Put-S 0x482 'VirtualProtect';Put-S 0x492 ''
Put-S 0x4A0 'KERNEL32.dll';Put-D 0x40C 0x20A0
Put-D 0x600 0x1000;Put-D 0x604 12
[IO.File]::WriteAllBytes($OutFile,$img)
"written $($img.Length) bytes, code $($code.Length), shift $shift"
