# Runs on an administrator Windows test runner, not on the installed user's desktop.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
foreach($file in Get-ChildItem (Join-Path $repo 'windows') -Filter '*.ps1'){
 $tokens=$null;$errors=$null
 $null=[System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
 if($errors.Count){throw ($file.Name+': '+($errors.Message -join '; '))}
}
. (Join-Path $repo 'windows\vss-protocol.ps1')
$key='b'*64
foreach($bad in @(
 @{protocol=1;client=$key;action='execute';command='cmd.exe'},
 @{protocol=1;client=$key;action='cleanup';ledger='C:\Windows'},
 @{protocol=1;client='..\..';action='cleanup'},
 @{protocol=1;client=$key;action='create';volume='\\server\share'},
 @{protocol=1;client=$key;action='delete';id='invalid'},
 @{protocol=2;client=$key;action='probe'}
)){
 $rejected=$false;try{$null=ConvertTo-VssCommand ([pscustomobject]$bad)}catch{$rejected=$true}
 if(-not $rejected){throw 'Pedido privilegiado indevido foi aceito.'}
}
$userName='bkd'+[guid]::NewGuid().ToString('N').Substring(0,12)
$passwordText='A7!'+[guid]::NewGuid().ToString('N')
$password=ConvertTo-SecureString $passwordText -AsPlainText -Force
$env:BACKUPDESK_TEST_STAGE='create-user'
$user=New-LocalUser -Name $userName -Password $password -PasswordNeverExpires -AccountNeverExpires
$sid=$user.SID.Value
$component=Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'BackupDesk VSS\master'
$testRoot=Join-Path $env:PUBLIC ('BackupDesk-Test-'+[guid]::NewGuid().ToString('N'))
$testTask='BackupDesk-StandardUser-Test-'+$userName
$env:BACKUPDESK_VSS_PRODUCT='master';$env:BACKUPDESK_VSS_OWNER_SID=$sid;$env:BACKUPDESK_VSS_REMOVE='0'
$powerShell=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
try{
 # This is an ephemeral CI runner. Ensure the test volume has an existing journal;
 # production code only queries it and never creates, deletes or resizes it.
 $testVolume=[IO.Path]::GetPathRoot($testRoot).Substring(0,2)
 & fsutil.exe usn queryjournal $testVolume *> $null
 if($LASTEXITCODE -ne 0){& fsutil.exe usn createjournal m=33554432 a=8388608 $testVolume | Out-Null;if($LASTEXITCODE -ne 0){throw 'Não foi possível preparar o diário USN do volume de teste.'}}
 if(-not (Get-LocalGroupMember -SID 'S-1-5-32-545' | Where-Object {$_.SID.Value -eq $sid})){Add-LocalGroupMember -SID 'S-1-5-32-545' -Member $userName}
 New-Item -ItemType Directory -Path $component -Force | Out-Null
 foreach($file in @('install-vss-component.ps1','vss-broker.ps1','vss-protocol.ps1','vss-io.ps1','usn-native.ps1','vss.ps1')){Copy-Item -LiteralPath (Join-Path $repo ('windows\'+$file)) -Destination $component -Force}
 $env:BACKUPDESK_TEST_STAGE='install-component'
 & $powerShell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $component 'install-vss-component.ps1')
 if($LASTEXITCODE -ne 0){throw 'Instalação do componente falhou.'}
 $task=Get-ScheduledTask -TaskName ('BackupDeskVSS-master-'+$sid)
 if($task.Principal.UserId -notin @('SYSTEM','S-1-5-18')){throw 'A conta do componente não é SYSTEM.'}
 New-Item -ItemType Directory -Path (Join-Path $testRoot 'agent\windows') -Force | Out-Null
 foreach($file in @('background.mjs','usn-cache.mjs','disk-backup.mjs','restic-backup.mjs','restic-runner.mjs','restic-local-transport.mjs','backup-control.mjs','restic-policy.mjs','restic-release.mjs','crypto-vault.mjs','encrypted-files.mjs','backup-repository.mjs','repository-catalog.mjs','bandwidth.mjs','filesystem.mjs','vss.mjs')){Copy-Item -LiteralPath (Join-Path $repo $file) -Destination (Join-Path $testRoot 'agent')}
 Copy-Item -LiteralPath (Join-Path $repo 'windows\encrypted-backup-check.mjs') -Destination (Join-Path $testRoot 'agent\windows-encrypted-backup.mjs')
 Copy-Item -LiteralPath (Join-Path $repo 'windows\usn-check.mjs') -Destination (Join-Path $testRoot 'agent\usn-check.mjs')
 Copy-Item -LiteralPath (Join-Path $repo 'windows\restic.exe') -Destination (Join-Path $testRoot 'agent\windows')
 Copy-Item -LiteralPath (Join-Path $repo 'windows\protect-key.ps1') -Destination (Join-Path $testRoot 'agent\windows')
 Copy-Item -LiteralPath (Join-Path $repo 'windows\vss-client.ps1') -Destination (Join-Path $testRoot 'agent\windows')
 Copy-Item -LiteralPath (Join-Path $repo 'windows\vss-io.ps1') -Destination (Join-Path $testRoot 'agent\windows')
 foreach($file in @('usn-native.ps1','usn-files.ps1')){Copy-Item -LiteralPath (Join-Path $repo ('windows\'+$file)) -Destination (Join-Path $testRoot 'agent\windows')}
 Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'windows-vss-user.ps1') -Destination (Join-Path $testRoot 'run.ps1')
 Copy-Item -LiteralPath (Get-Command node.exe).Source -Destination (Join-Path $testRoot 'node.exe')
 $acl=Get-Acl -LiteralPath $testRoot
 $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($user.SID,'Modify','ContainerInherit,ObjectInherit','None','Allow')))
 Set-Acl -LiteralPath $testRoot -AclObject $acl
 # Exercise a real cold restart longer than the old 20-second connect window.
 $brokerFile=Join-Path $component 'vss-broker.ps1'
 $delayed=[IO.File]::ReadAllText($brokerFile,[Text.Encoding]::UTF8).Replace('$ErrorActionPreference=''Stop''',('Start-Sleep -Seconds 25'+"`r`n"+'$ErrorActionPreference=''Stop'''))
 [IO.File]::WriteAllText($brokerFile,$delayed,(New-Object Text.UTF8Encoding($true)))
 # Reproduce a component stopped after installation; the standard user must recover it on demand.
 Stop-ScheduledTask -TaskName ('BackupDeskVSS-master-'+$sid)
 for($i=0;$i -lt 40;$i++){if((Get-ScheduledTask -TaskName ('BackupDeskVSS-master-'+$sid)).State -ne 'Running'){break};Start-Sleep -Milliseconds 250}
 $env:BACKUPDESK_TEST_STAGE='launch-standard-user'
 Start-Service seclogon
 $info=New-Object System.Diagnostics.ProcessStartInfo
 $info.FileName=$powerShell;$info.Arguments='-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+(Join-Path $testRoot 'run.ps1')+'"'
 $info.UserName=$userName;$info.Domain=$env:COMPUTERNAME;$info.Password=$password;$info.LoadUserProfile=$true
 $info.UseShellExecute=$false;$info.CreateNoWindow=$true;$info.WorkingDirectory=$testRoot
 # A child started with alternate credentials otherwise inherits the runner administrator's TEMP.
 # Give the real standard-user process a writable temporary folder, as in a normal Windows logon.
 $userTemp=Join-Path $testRoot 'user-temp'
 New-Item -ItemType Directory -Path $userTemp -Force | Out-Null
 $info.EnvironmentVariables['TEMP']=$userTemp;$info.EnvironmentVariables['TMP']=$userTemp
 $info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
 $child=New-Object System.Diagnostics.Process;$child.StartInfo=$info
 try{
  [void]$child.Start();$output=$child.StandardOutput.ReadToEndAsync();$errors=$child.StandardError.ReadToEndAsync()
  # The suite now exercises ten additional real VSS backups for USN reuse.
  # Keep production worker deadlines unchanged; allow the expanded CI suite time.
  if(-not $child.WaitForExit(720000)){$child.Kill();throw 'O teste do usuário comum excedeu o prazo.'}
  $clientOutput=$output.GetAwaiter().GetResult();$clientErrors=$errors.GetAwaiter().GetResult()
  $resultFile=Join-Path $testRoot 'result.json'
  if(-not (Test-Path -LiteralPath $resultFile)){throw ('O cliente de teste não iniciou: '+$errors.GetAwaiter().GetResult()+' '+$output.GetAwaiter().GetResult())}
 }finally{$child.Dispose()}
 $env:BACKUPDESK_TEST_STAGE='read-user-result'
 if(-not (Test-Path -LiteralPath $resultFile)){throw 'O cliente de teste não concluiu dentro do prazo.'}
 $result=Get-Content -Raw -LiteralPath $resultFile | ConvertFrom-Json
 if(-not $result.success){throw ($result.error+' '+$result.stack+' '+$clientErrors+' '+$clientOutput)}
 if(-not $result.nonAdministrator){throw 'O cliente de teste não comprovou execução sem administrador.'}
 'Windows: usuário comum, tarefa SYSTEM, pipe autenticado, arquivo bloqueado, motor VSS e limpeza: OK.'
 'PST real com Outlook aberto não foi validado.'
}catch{$env:BACKUPDESK_TEST_FAILURE_STAGE=$env:BACKUPDESK_TEST_STAGE;throw}
finally{
 if(Get-ScheduledTask -TaskName $testTask -ErrorAction SilentlyContinue){Stop-ScheduledTask -TaskName $testTask;Unregister-ScheduledTask -TaskName $testTask -Confirm:$false}
 if(Test-Path -LiteralPath (Join-Path $component 'install-vss-component.ps1')){
  $env:BACKUPDESK_VSS_REMOVE='1'
  & $powerShell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $component 'install-vss-component.ps1')
  if($LASTEXITCODE -ne 0){Write-Error 'Limpeza do componente de teste falhou.'}
 }
 Remove-LocalUser -Name $userName -ErrorAction SilentlyContinue
 if(Test-Path -LiteralPath $testRoot){Remove-Item -LiteralPath $testRoot -Recurse -Force}
}
