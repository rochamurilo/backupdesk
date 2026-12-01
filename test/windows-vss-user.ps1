$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot 'agent')
$key='b'*64
try{
$sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$env:BACKUPDESK_VSS_PRODUCT='master'
$clientScript=Join-Path $PSScriptRoot 'agent\windows\vss-client.ps1'
$powerShell=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$fixture=Join-Path $PSScriptRoot ('backupdesk-vss-'+[guid]::NewGuid().ToString('N')+'.pst')
$handle=$null;$snapshot=$null
function Invoke-Client($Request){
 $Request.protocol=1;if(-not $Request.client){$Request.client=$key}
 $env:BACKUPDESK_VSS_REQUEST=$Request | ConvertTo-Json -Compress
 $out=& $powerShell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $clientScript 2>&1
 if($LASTEXITCODE -ne 0){throw ($out -join "`n")}
 return (($out -join "`n") | ConvertFrom-Json)
}
try{
 $principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent());if($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'O cliente de teste não pode executar como administrador.'}
 $cold=[Diagnostics.Stopwatch]::StartNew();$started=Invoke-Client @{action='cleanup'};$cold.Stop()
 if(-not $started.cleaned -or -not $started.component_restarted -or $cold.ElapsedMilliseconds -lt 24000){throw 'O usuário comum não aguardou a inicialização lenta do componente.'}
 $probe=Invoke-Client @{action='probe'};if(-not $probe.automatic){throw 'Componente não responde após inicialização lenta.'}
 $scheduler=New-Object -ComObject 'Schedule.Service';$scheduler.Connect();$registered=$scheduler.GetFolder('\').GetTask('BackupDeskVSS-master-'+$sid)
 $refused=$false;try{$registered.SetSecurityDescriptor($registered.GetSecurityDescriptor(4),0)}catch{$refused=$true}
 if(-not $refused){throw 'Usuário comum conseguiu alterar a permissão da tarefa SYSTEM.'}
 $protectedBroker=Join-Path $env:ProgramFiles 'BackupDesk VSS\master\vss-broker.ps1'
 $refused=$false;try{[IO.File]::AppendAllText($protectedBroker,"`n# security-test")}catch{$refused=$true}
 if(-not $refused){throw 'Usuário comum conseguiu escrever no script SYSTEM.'}
 # A client that connects but never sends JSON must not hold the broker forever.
 # Keep that connection open while asking a second client to probe the service.
 $stalled=New-Object IO.Pipes.NamedPipeClientStream('.',('BackupDeskVSS-v1-master-'+$sid),[IO.Pipes.PipeDirection]::InOut,[IO.Pipes.PipeOptions]::Asynchronous)
 try{
  $stalled.Connect(2000);Start-Sleep -Seconds 11
  if(-not (Invoke-Client @{action='probe'}).automatic){throw 'Cliente sem solicitação bloqueou o componente.'}
 }finally{$stalled.Dispose()}
 $env:BACKUPDESK_TEST_ROOT=$PSScriptRoot
 & (Join-Path $PSScriptRoot 'node.exe') (Join-Path $PSScriptRoot 'agent\usn-check.mjs')
 if($LASTEXITCODE -ne 0){throw 'A integração nativa USN não passou.'}
 $payload=[Text.Encoding]::UTF8.GetBytes('Arquivo de teste bloqueado; não é um PST real do Outlook.')
 [IO.File]::WriteAllBytes($fixture,$payload)
 [IO.File]::SetLastWriteTimeUtc($fixture,[datetime]'2025-06-15T11:12:13Z')
 $handle=[IO.File]::Open($fixture,[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 $blocked=$false;try{$null=[IO.File]::ReadAllBytes($fixture)}catch{$blocked=$true};if(-not $blocked){throw 'Arquivo de teste não foi bloqueado.'}
 $volume=[IO.Path]::GetPathRoot($fixture)
 $snapshot=Invoke-Client @{action='create';volume=$volume}
 $env:BACKUPDESK_TEST_SNAPSHOT=$snapshot.device+'\'+$fixture.Substring($volume.Length)
 $env:BACKUPDESK_TEST_CONTENT=[Convert]::ToBase64String($payload)
 & (Join-Path $PSScriptRoot 'node.exe') --input-type=module -e "import {readFile,stat} from 'node:fs/promises';import assert from 'node:assert/strict';assert.equal((await readFile(process.env.BACKUPDESK_TEST_SNAPSHOT)).toString('base64'),process.env.BACKUPDESK_TEST_CONTENT);console.log('Snapshot real leu arquivo bloqueado: OK')"
 if($LASTEXITCODE -ne 0){throw 'Não foi possível ler o snapshot real.'}
 $refused=$false;try{$null=Invoke-Client @{action='delete';id=$snapshot.id;client=('c'*64)}}catch{$refused=$true}
 if(-not $refused){throw 'Outra instalação conseguiu remover o snapshot.'}
 $refused=$false;try{$null=Invoke-Client @{action='usn';id=$snapshot.id;client=('c'*64)}}catch{$refused=$true}
 if(-not $refused){throw 'Outra instalação conseguiu consultar o diário do snapshot.'}
 $removedId=$snapshot.id;$null=Invoke-Client @{action='delete';id=$snapshot.id};$snapshot=$null
 $env:BACKUPDESK_TEST_SOURCE=$fixture
 $env:BACKUPDESK_TEST_DEST=Join-Path $PSScriptRoot ('backupdesk-destination-'+[guid]::NewGuid().ToString('N'))
 New-Item -ItemType Directory -Path $env:BACKUPDESK_TEST_DEST | Out-Null
 & (Join-Path $PSScriptRoot 'node.exe') (Join-Path $PSScriptRoot 'agent\windows-encrypted-backup.mjs')
 if($LASTEXITCODE -ne 0){throw 'O motor de backup VSS falhou.'}
 $null=Invoke-Client @{action='cleanup'}
 'Windows: tarefa SYSTEM, pipe autenticado, snapshot de arquivo bloqueado, isolamento e limpeza: OK.'
 'A recuperação lógica de um PST real com Outlook aberto não foi testada.'
}finally{
 if($handle){$handle.Dispose()}
 if($snapshot){try{$null=Invoke-Client @{action='delete';id=$snapshot.id}}catch{Write-Warning $_}}
 if($env:BACKUPDESK_TEST_DEST -and (Test-Path -LiteralPath $env:BACKUPDESK_TEST_DEST)){Remove-Item -LiteralPath $env:BACKUPDESK_TEST_DEST -Recurse -Force}
 if(Test-Path -LiteralPath $fixture){Remove-Item -LiteralPath $fixture -Force}
}

 @{success=$true;nonAdministrator=$true} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'result.json') -Encoding UTF8
}catch{
 @{success=$false;error=$_.Exception.Message;stack=$_.ScriptStackTrace} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'result.json') -Encoding UTF8
 exit 1
}
