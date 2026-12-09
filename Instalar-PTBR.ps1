$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
$work=$null
try{
 if(![Environment]::Is64BitOperatingSystem){throw 'Este pacote requer Windows de 64 bits.'}
 $dest=Join-Path $env:LOCALAPPDATA 'Bakugan NK'
 $arc=Join-Path $dest 'game\PS3_GAME\USRDIR\d00.arc'
 $launcher=Join-Path $dest 'BakuganLauncher.exe'
 $cjs=Join-Path $PSScriptRoot 'aplicar-ptbr.cjs'
 $json=Join-Path $PSScriptRoot 'textos-nk.json'
 if(!(Test-Path -LiteralPath $cjs) -or !(Test-Path -LiteralPath $json)){throw 'Extraia todos os arquivos do ZIP antes de abrir.'}
 $final='719bca3102e8ad212f57fe583c113aac0161c2e4fba9cf44a44cb5619c387422'
 function Get-BankHash {
   if(!(Test-Path -LiteralPath $arc)){return ''}
   $f=[IO.File]::OpenRead($arc)
   try {
     if($f.Length -ne 1891523888){return ''}
     $f.Position=813612576
     $b=New-Object byte[] 308224
     $i=0
     while($i -lt $b.Length){$n=$f.Read($b,$i,$b.Length-$i);if(!$n){return ''};$i+=$n}
     $sha=[Security.Cryptography.SHA256]::Create()
     try{return ([BitConverter]::ToString($sha.ComputeHash($b))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
   }finally{$f.Dispose()}
 }
 if((Get-BankHash) -ne $final -or !(Test-Path -LiteralPath $launcher)){
   $iso=$null
   if(!(Test-Path -LiteralPath $arc) -or !(Test-Path -LiteralPath $launcher)){
     $pick=New-Object System.Windows.Forms.OpenFileDialog
     try{
       $pick.Title='Selecione sua ISO de PS3 (BLUS30356)';$pick.Filter='Imagem ISO (*.iso)|*.iso';$pick.CheckFileExists=$true
       if($pick.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){exit 0}
       $iso=$pick.FileName
     }finally{$pick.Dispose()}
   }
   [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
   $ProgressPreference='SilentlyContinue'
   $work=Join-Path ([IO.Path]::GetTempPath()) ('BakuganNK-'+[Guid]::NewGuid().ToString('N'))
   New-Item -Path $work -ItemType Directory | Out-Null
   if($iso){
     $zip=Join-Path $work 'recomp.zip'
     $url='https://github.com/Mauryln/Bakugan-Battle-Brawlers-PS3-recomp/releases/download/v1.5.2.7/Bakugan-Battle-Brawlers-Recomp-1.5.2.7-win64.zip'
     Write-Host 'Baixando e verificando o port oficial...'
     Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zip
     if((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne '6036fee2f1ff536da64d7d37dac059304779c777e7638e4e2992d43ff1712ffe'){throw 'Hash do port incorreto. Download não utilizado.'}
     Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $work 'port')
     $setup=Get-ChildItem -LiteralPath (Join-Path $work 'port') -Recurse -Filter 'BakuganSetup.exe' -File | Where-Object {Test-Path -LiteralPath (Join-Path $_.DirectoryName 'payload')} | Select-Object -First 1
     if(!$setup){throw 'Instalador oficial não encontrado.'}
     Write-Host 'Preparando sua cópia do jogo. Isso pode levar alguns minutos...'
     $argsISO='--silent --iso "'+$iso+'" --dir "'+$dest+'"'
     $run=Start-Process -FilePath $setup.FullName -ArgumentList $argsISO -WorkingDirectory $setup.DirectoryName -Wait -PassThru
     if($run.ExitCode -ne 0 -or !(Test-Path -LiteralPath $arc) -or !(Test-Path -LiteralPath $launcher)){throw 'A instalação oficial não foi concluída. Confira se sua ISO é BLUS30356.'}
   }
   $h=Get-BankHash
   if($h -notin @($final,'a7dd7c9d685683f9e174d824ccac9df93d06999b7104091c44aa6d1ed3f499be','fa6008f653d7d00ae689b70d86e52dcd3294fbacb7bd2208ccb34acb8040de5d')){throw 'Esta edição não é compatível com o patch. Use BLUS30356.'}
   if($h -ne $final){
     $v='v24.23.0'
     $base="https://nodejs.org/dist/$v"
     $node=Join-Path $work 'node.exe'
     $sum=Join-Path $work 'SHASUMS256.txt'
     Write-Host 'Baixando o Node.js portátil para aplicar a tradução...'
     Invoke-WebRequest -UseBasicParsing -Uri "$base/SHASUMS256.txt" -OutFile $sum
     $manifest=[IO.File]::ReadAllText($sum)
     $match=[regex]::Match($manifest,'(?m)^([a-fA-F0-9]{64})[ \t]+\*?win-x64/node\.exe[ \t]*\r?$')
     if(!$match.Success){throw 'O Node.js portátil não consta no manifesto oficial.'}
     Invoke-WebRequest -UseBasicParsing -Uri "$base/win-x64/node.exe" -OutFile $node
     if((Get-FileHash -LiteralPath $node -Algorithm SHA256).Hash -ne $match.Groups[1].Value){throw 'Hash incorreto do Node.js.'}
     & $node $cjs $arc
     if($LASTEXITCODE -ne 0 -or (Get-BankHash) -ne $final){throw 'A tradução não foi aplicada.'}
   }
 }
 Write-Host 'Tradução pronta. No launcher, mantenha English e clique em Play.'
 Start-Process -FilePath $launcher -WorkingDirectory $dest
}catch{
 [void][System.Windows.Forms.MessageBox]::Show($_.Exception.Message,'Bakugan PT-BR NK')
 exit 1
}finally{
 if($work){
   $root=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')+'\'
   $clean=[IO.Path]::GetFullPath($work)
   if($clean.StartsWith($root,[StringComparison]::OrdinalIgnoreCase) -and (Split-Path $clean -Leaf) -match '^BakuganNK-[a-f0-9]{32}$'){ Remove-Item -LiteralPath $clean -Recurse -Force -ErrorAction SilentlyContinue }
 }
}