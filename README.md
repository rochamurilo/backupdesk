# BackupDesk — versões de teste
Versão 0.38.0: USN integrado às correções VSS, sem expiração fixa dos hashes e com auditoria Restic em partições diárias. [Comportamento, limites e instalação](docs/usn-release-0.38.0.md). Os links antigos abaixo pertencem à versão publicada anteriormente.

[Baixar Master Windows x64](https://raw.githubusercontent.com/rochamurilo/backupdesk/main/dist/BackupDesk-Master-0.37.0-x64.exe)

Atualizar uma instalação existente: [Client](https://raw.githubusercontent.com/rochamurilo/backupdesk/main/dist/BackupDesk-Atualizacao-Client-0.37.0-x64.exe) · [Master](https://raw.githubusercontent.com/rochamurilo/backupdesk/main/dist/BackupDesk-Atualizacao-Master-0.37.0-x64.exe).

[Começar na Locaweb: contratação, instalação e primeiro client](deploy/LOCAWEB-PASSO-A-PASSO.md)

## Criar ou ajustar uma rotina

Na aba **Preferências**, selecione o computador e cadastre uma ou mais pastas de destino (local, HD externo/USB ou rede). Todas as rotinas desse computador usam esses destinos automaticamente. O caminho pertence ao computador selecionado. No master local, Selecionar pasta abre a janela do Windows; para um client remoto, informe o caminho acessível naquela máquina. Depois, na aba **Backup**, escolha computador, dias, horário e pastas/arquivos de origem; não há seleção de destino por rotina.

Salve e use **Fazer backup agora** para testar. O agendador usa o horário local do computador e executa cada rotina no máximo uma vez por dia agendado; dias perdidos com o computador desligado ainda não são recuperados automaticamente. Rotinas antigas podem ser ajustadas em **Editar**. Elas conservam o armazenamento legado até serem alteradas; não são movidas automaticamente. Para atualizar clients já instalados, use **Baixar Atualização → Atualização do Client**. Para computadores novos, use **Baixar Client Windows**. Agentes antigos não recebem rotinas com esses destinos.

O motor em disco grava versões completas ou diferenciais em `DESTINO/BackupDesk/ID-COMPUTADOR/ID-ROTINA/ID-EXECUÇÃO`. Cada versão tem manifest.json com o catálogo lógico completo, hashes SHA-256 e referências à base completa. A pasta files contém apenas o conteúdo gravado naquela execução. Diretórios .partial-* são execuções incompletas e não são apresentados como backups válidos. O catálogo e os status continuam no master; os conteúdos desses backups ficam somente no destino escolhido.

Não apaga versões anteriores. Não há retenção automática, compressão nem deduplicação nesta versão. Antes de executar, calcula espaço para os arquivos que serão gravados e confirma acesso de gravação, bloqueia destino dentro da origem e não cria outro destino se o HD/rede estiver indisponível. Usa cópia em fluxo, verifica integridade e detecta alterações no arquivo durante a leitura. Copia arquivos grandes sem o limite antigo de 16 MiB; o armazenamento legado por upload continua limitado.

## Restaurar

Na aba Restauração, selecione computador, local onde os backups estão salvos, dia no calendário e horário. A lista mostra todos os arquivos do último backup concluído até aquele momento, sem misturar destinos ou incluir versões futuras. Para cópias em disco, escolha uma pasta de recuperação e o arquivo. O agente recupera para `PASTA/BackupDesk-Restaurado/ID-TAREFA`, verifica hashes e não sobrescreve o original. Os backups antigos do armazenamento interno continuam podendo ser baixados pelo navegador. Não é possível recuperar de um disco que não esteja conectado ou de um client que esteja offline.

## Outlook e limitações

No Windows, os backups em disco usam VSS automaticamente para ler o snapshot do volume, com as condições descritas abaixo. Ainda não oferece consistência da aplicação validada nem backup de caixas Microsoft 365. OST é cache e não deve ser considerado o backup principal da caixa postal. Falhas durante cópia preservam versões anteriores.

Use dados de teste. Novas cópias em disco são criptografadas. Ainda não há instalador assinado, serviço do agente antes do login, alertas por email, revogação abrangente de credenciais ou retenção automática de backups. A autenticação remota ainda precisa de endurecimento. A preparação de hospedagem usa HTTPS e autenticação, mas requer validação de implantação, conectividade e recuperação antes de produção. Não usar como única cópia de dados de produção. Consulte [critérios de validação](BACKUP-VALIDATION.md).

## Instalar e abrir

Instale na mesma pasta para preservar dados e configurações. O instalador pede sua autorização Windows uma vez antes da atualização e encerra automaticamente apenas os processos que usam o node.exe daquela pasta, inclusive versões elevadas. Supervisores são encerrados antes dos agentes; nenhum arquivo do aplicativo é substituído se a liberação falhar. Um backup em execução pode ser interrompido; versões concluídas e cadastros são preservados. Pesquise **BackupDesk** no menu Iniciar; o atalho inicia o aplicativo e aguarda o painel antes de abrir o navegador. Também pode usar Win+R: `%LOCALAPPDATA%\BackupDesk\BackupDesk.exe`.

O painel local abre sem senha. Master e client funcionam em segundo plano e iniciam ao entrar na sessão Windows por tarefa de logon do usuário normal, com HKCU Run como alternativa. O componente VSS inicia no boot; painel e agente iniciam ao entrar no Windows, sem abrir o navegador. Fechar o navegador não encerra o trabalho. O supervisor tenta reiniciar processos que falharem. Logs em `data/startup.log` e `data/launcher.log`; no client, `data/agent.log`. A desinstalação remove as tarefas e a entrada Run da própria instalação e preserva os dados e destinos externos.

No master, **Vincular client** gera o token. Instale o client baixado no próprio master e configure token e URL HTTPS acessível. 127.0.0.1 só atende o mesmo computador. A API escuta no loopback por padrão e acessos pela rede continuam autenticados. O client não instala painel administrativo.

## Desenvolvimento

Node.js 24, sem pacotes externos: `npm start` inicia master e agente local; `npm test` executa testes. `node server.mjs` roda somente a API. `DATA_DIR`, `HOST`, `PORT` e `ADMIN_PASSWORD` (primeira criação) são opcionais. Copiar manifestos/configurações contendo dados pessoais ou tokens para o Git é proibido.

Compilar no Linux: NSIS, curl, unzip, ripgrep e sha256sum; execute `bash windows/build.sh`. O runtime oficial Node.js 24.19.0 é validado por SHA-256; o script gera client e master com client embutido. `MAKENSIS`/`NSISDIR` selecionam compilador extraído localmente. Instaladores e diálogos nativos precisam de validação no Windows real. Testes Linux exercitam cópia/restauração, arquivos grandes, versões, corrupção, migração, destino indisponível, agentes e agendamento. USB e SMB reais não foram validados neste ambiente.


## Rotinas e PST aberto — 0.8.1

As rotinas têm Ativar/Desativar e Excluir. Desativar bloqueia novas execuções agendadas e manuais; não interrompe uma cópia que já iniciou. Excluir é lógico: oculta a rotina, cancela seus backups ainda na fila e preserva arquivos, catálogo e restauração das versões existentes. Ativar novamente permite as próximas execuções elegíveis; não refaz automaticamente uma rotina já concluída no dia.

VSS é **experimental** e obrigatório nos backups em disco do Windows, sem caixa de seleção. O componente automático é instalado com autorização UAC uma vez por instalação/atualização. Ele inicia com o Windows e atende os pedidos de snapshot sem elevar ou reiniciar o painel e o agente. Não é necessário abrir modo administrador para cada backup. O programa não fecha o Outlook. Os atalhos antigos de modo administrador são removidos na atualização.

O componente é uma tarefa de inicialização do Agendador de Tarefas, executada como SYSTEM; não é um serviço que execute todo o aplicativo como administrador. Seu código fica em `Program Files/BackupDesk VSS/master` ou `client`, com gravação restrita a Administradores e SYSTEM. O pipe local aceita somente o SID cadastrado na instalação. O cliente verifica que o pipe pertence a SYSTEM. O protocolo permite somente consultar disponibilidade, criar snapshot de volume local NTFS e remover snapshots registrados pela própria instalação. Não aceita comandos, scripts, caminhos de ledger nem leitura arbitrária de arquivos como SYSTEM. O painel e a cópia para destinos locais/USB/rede continuam no usuário normal. A desinstalação remove a tarefa daquele usuário/produto e seus snapshots próprios; scripts compartilhados protegidos podem permanecer para outros usuários.

O helper usa Win32_ShadowCopy com contexto ClientAccessible, sem writers: snapshots por volume, não um conjunto atômico de vários volumes. Não faz fallback para ler o PST vivo se VSS falhar. Origens UNC/SMB não suportam snapshot local; use origem local ou snapshot no servidor.

**Consistência do volume não comprova integridade lógica do PST.** Manifesto, histórico e resultado exibem `vss-crash-consistent-no-writers`. Valide um PST restaurado no Outlook antes de confiar no backup de um arquivo aberto; o Outlook não é validado automaticamente. O teste Windows automatizado usa um arquivo bloqueado de teste, não um PST real com Outlook.

Se o componente automático estiver indisponível, o erro é registrado na execução. Reinstale e autorize o componente. Nenhum botão no painel solicita elevação ou reinício. Atualize também os clients para obter esse fluxo.

O andamento aparece no topo: fila, preparação, VSS, cópia, verificação e resultado. O percentual mede os bytes processados na cópia e verificação; a conclusão só aparece após finalizar. Leitura das pastas e criação VSS usam barra indeterminada.

Cada rotina tem uma tentativa automática por dia elegível, mesmo se falhar ou o agente reiniciar. Outras rotinas continuam sendo processadas. Após corrigir uma falha, use Fazer backup agora para nova tentativa manual. Falhas anteriores permanecem no histórico.

A validação nativa em Windows é executada pelo workflow `Windows VSS component`: tarefa SYSTEM, comunicação autenticada, arquivo bloqueado, motor de backup e limpeza. O resultado do workflow deve ser consultado antes de considerar essa parte validada. Ele não substitui o teste de recuperação do PST real.

Validação nativa concluída: [Windows VSS component — execução 41705150814](https://github.com/rochamurilo/backupdesk/actions/runs/41705150814). Uma conta comum copiou um arquivo bloqueado usando o componente SYSTEM, verificou a cópia e testou isolamento/limpeza. Não valida integridade lógica de PST real com Outlook.

0.8.1: encerramento para atualização é executado pelo helper do instalador elevado, por caminho exato do executável e com conferência no handle do processo. Não depende de RmShutdown e não encerra outros Node.js. Uma trava temporária bloqueia reinícios durante a troca dos arquivos e expira em 15 minutos se o instalador for interrompido. Ao concluir, o aplicativo é iniciado em segundo plano mesmo sem abrir o navegador.

Validação 0.8.1: 29 testes locais passaram, incluindo bloqueio de reinício durante atualização e expiração da trava. O código PowerShell e o trecho C# foram compilados/verificados. O teste nativo de encerramento e registro da inicialização está no [workflow Windows](https://github.com/rochamurilo/backupdesk/actions/runs/41864928672); na publicação ele ainda aguardava executor, portanto esse novo fluxo não deve ser considerado validado nativamente até a conclusão desse teste.

## Salvar rotinas e avisos — 0.8.2
Depois de salvar, o formulário continua em Editar rotina e o botão passa a Salvar alterações. Cliques repetidos e reenvio da mesma configuração não criam novas cópias. Para cadastrar outra rotina, use Nova rotina; os campos são limpos. A ação Remover cópias idênticas mantém a rotina mais antiga, cancela as tarefas duplicadas ainda na fila e preserva os backups e o histórico. Rotinas com parâmetros ou situação diferentes não são removidas.

Somente o andamento ativo permanece fixado no topo. Uma falha de cópia comum, quando a rotina já foi alterada para VSS, aparece como tentativa anterior, recolhida e sem encobrir o formulário. Fechar aviso oculta esse resultado na sessão do navegador; novas execuções e novas falhas continuam visíveis. Histórico e contagem de falhas não são apagados. Alterar a configuração não comprova que um backup foi feito: execute novamente e valide a restauração.

Verificação de interface: `npm run test:browser` (Chromium instalado; CHROMIUM_BIN permite escolher o executável).

Validação 0.8.2: 30 testes locais e a checagem Chromium passaram. O [workflow Windows 41870736621](https://github.com/rochamurilo/backupdesk/actions/runs/41870736621) também passou, incluindo o encerramento por caminho exato, preservação de outros Node.js, tarefa de logon no usuário normal e o componente VSS. A falha anterior do teste de inicialização foi corrigida comparando os caminhos após a mesma normalização usada no registro da tarefa.

## VSS obrigatório no Windows — 0.8.3
Não há caixa de seleção nem opção de desativação. Rotinas de disco existentes no Windows são migradas, a API ignora pedidos de desativação e comandos antigos em fila recebem a política atual. O agente e o motor também impõem VSS no Windows, mesmo com um payload antigo falso. Falha de VSS não usa cópia do arquivo vivo como alternativa. Origens precisam de snapshot local NTFS; destino continua podendo ser local, USB ou rede. O armazenamento legado por upload continua disponível para restauração, mas novas execuções Windows exigem escolher uma pasta de destino em disco. Linux não dispõe de VSS do Windows e conserva sua cópia verificada.

O formulário de rotinas mostra somente campos, rótulos e ações; os textos explicativos da área de origem/destino/VSS foram removidos. Erros reais, integridade e observações de recuperação continuam registrados no resultado e no histórico. Snapshots sem writers ainda não comprovam integridade lógica do PST: valide a cópia restaurada no Outlook.

Validação 0.8.3: 31 testes locais e checagem Chromium passaram. O [workflow Windows 41876030759](https://github.com/rochamurilo/backupdesk/actions/runs/41876030759) passou, incluindo cópia de arquivo bloqueado como usuário comum mesmo com useVss:false, comprovando a imposição no motor Windows. PST real com Outlook continua sujeito ao teste de restauração descrito acima.


## Diferenciais e calendário — 0.9.0

Antes de cada backup em disco, o agente procura a versão **completa concluída nos últimos cinco dias corridos**, da mesma máquina, mesmas origens normalizadas e mesmo destino real. Uma rotina diferente pode reutilizar a base quando esses três itens são iguais. Execuções incompletas ou não confirmadas no catálogo do master não são usadas como base. Sem base válida, faz um completo. Diferenciais não renovam o prazo do completo.

A base é conferida por tamanho e SHA-256. O diferencial compara o conteúdo atual com o **completo**, não com o diferencial anterior: grava todos os arquivos novos ou diferentes desde a base. Arquivos iguais apontam para o completo; arquivos removidos ficam ausentes no catálogo daquela versão. A comparação usa hash, inclusive quando tamanho e data de modificação coincidem. PST alterado é copiado inteiro; não há diferencial por blocos. No Windows, a leitura continua obrigatoriamente no snapshot VSS.

O espaço exigido é calculado pelos arquivos novos/alterados, com margem para metadados. Uma base ausente ou corrompida impede seu reaproveitamento e provoca um novo completo verificado. Falhas de destino nunca desviam a gravação para outra pasta. A verificação da base e a comparação também aparecem no andamento.

Cada diferencial preserva um catálogo completo e depende somente de seu completo e dos próprios arquivos gravados. A restauração resolve essas referências e verifica os hashes antes e depois da cópia. **Não apague ou mova pastas do repositório manualmente:** os diferenciais precisam da base. Não existe política automática de retenção. Um arquivo excluído na origem deixa de aparecer nas versões seguintes, mas continua recuperável nas anteriores. Se todas as origens ficarem vazias, a versão vazia é registrada; origem inacessível é falha.

O calendário de restauração usa horários locais e o instante de conclusão. Selecionar um dia sem backup usa a última versão disponível até o horário escolhido. Antes do primeiro backup, não há arquivos disponíveis. O histórico mostra somente as últimas dez execuções; o catálogo completo e os conteúdos antigos são preservados para o calendário e a restauração. A lista mostra o volume físico gravado; o ponto de restauração mostra o volume lógico de todos os arquivos.

A observação genérica de PST deixa de aparecer como alerta operacional em todo backup VSS. Apenas versões que contêm PST/OST registram a condição em **Verificação do PST**, recolhida. SHA-256 confirma a integridade da cópia; `outlook: not-tested` informa que a abertura no Outlook não foi testada. Isso não é apresentado como falha da cópia nem como validação lógica concluída. Observações antigas continuam nos dados e aparecem nos detalhes; erros reais permanecem visíveis. VSS sem writers não substitui o teste de restauração de um PST real. ScanPST é ferramenta de reparação e pode remover estruturas danificadas; o programa não a executa sobre o original ou o repositório.

Atualize master e clients para 0.9.0 antes de restaurar diferenciais. Os completos v1 continuam restauráveis e podem servir de base quando origem/destino coincidem. Backups do armazenamento legado por upload continuam disponíveis na restauração.

Validação 0.9.0: a suíte local, a checagem Chromium e os testes adicionais de catálogo/restauração passaram. O [workflow Windows 41884357162](https://github.com/rochamurilo/backupdesk/actions/runs/41884357162) passou no código final: VSS automático como usuário comum, cópia de arquivo bloqueado, diferencial em outra rotina do mesmo conjunto, restauração verificada, isolamento/limpeza e atualização/inicialização. O arquivo bloqueado é uma fixture de teste; a integridade lógica de um PST real com Outlook não foi validada.


## Restauração e client identificado — 0.10.0

O seletor **Local dos backups** mostra somente o destino de armazenamento. Origens diferentes no mesmo local ficam reunidas nessa seleção: o calendário encontra a última versão concluída de cada origem até o horário escolhido e lista os arquivos de cada conjunto, sem misturar os conteúdos de arquivos homônimos. Destinos diferentes permanecem separados. Versões vazias respeitam as exclusões, sem ressuscitar arquivos de versões anteriores.

**Destino** abre o seletor da pasta que receberá o arquivo restaurado. A ação na interface é individual pelo botão Restaurar arquivo; o botão Restaurar todos foi removido. O cabeçalho não exibe o slogan anterior.

Cada arquivo mostra a data de modificação da origem (LastWriteTime no Windows), separada da data da execução. A informação fica no catálogo e no manifesto e é preservada na cópia e na restauração, respeitando a precisão do sistema de arquivos. Diferenciais usam a data atual da origem mesmo quando o conteúdo não mudou e continua na base. Backups 0.9.0 locais recuperam essa informação do manifesto. Versões antigas sem o metadado mostram **data não registrada**; não se usa a data da cópia ou do backup como se fosse a original. Manifestos antigos inacessíveis só podem ter a data recuperada quando o armazenamento voltar a estar disponível.

**Baixar client Windows** pede o nome do computador e gera um .exe com nome, ID, token restrito de agente e endereço do master (quando informado) incorporados ao próprio arquivo. O nome também acompanha o arquivo baixado. Renomear o .exe não altera sua identificação. A identificação é validada antes de gravar agent-config.json e uma atualização da mesma identidade preserva o ID da instalação. Instaladores genéricos preservam a configuração existente. Um instalador de outra identidade não substitui silenciosamente um vínculo existente. Downloads repetidos do mesmo nome pelo mesmo proprietário reaproveitam o cadastro; nomes não criam rotinas nem registram sucesso de backup.

O pacote identificado contém uma credencial do computador: entregue-o somente à máquina correspondente e não publique esses instaladores personalizados no GitHub. Apenas o instalador master genérico, com client genérico embutido, é publicado no repositório. O servidor entrega os personalizados apenas a um master autenticado e com Cache-Control: no-store. O payload tem SHA-256 para detectar corrupção; isso não substitui assinatura digital do instalador. O CRC original do NSIS permanece habilitado, pois seu formato permite dados após o bloco verificado.

Se o master já tem endereço HTTPS acessível, informe-o na opção Conexão com o master ao baixar. Sem esse endereço, nome/ID/token já ficam instalados, mas a conexão precisa ser configurada no client; ele informa a pendência em seu log. O client não deve usar 127.0.0.1 para procurar um master em outra máquina. O instalador não abre a API do master na rede nem configura TLS automaticamente. Isso preserva o teste local existente. Um ID de instalação diferencia computadores; copiar o mesmo pacote identificado para outra instalação é recusado após o vínculo inicial. Para outra máquina, gere outro nome/instalador.

A identificação persistente prepara o cadastro para o painel central futuro. **Não foi criado um repositório de logs na internet nesta versão.** Status e históricos continuam no master configurado.

Validação 0.10.0: 48 testes locais e a checagem Chromium passaram. O [workflow Windows 41894450565](https://github.com/rochamurilo/backupdesk/actions/runs/41894450565) passou, incluindo a instalação silenciosa do client extraído do master publicado, com identificação incorporada e arquivo .exe renomeado; atualização preservando o ID e nome com acentos; VSS com arquivo bloqueado; preservação de LastWriteTime na restauração; encerramento e início automático. O download público foi comparado byte a byte com o instalador gerado.


## Preferências e repositórios externos — 0.11.0

A aba **Preferências** reúne destinos e desempenho por computador. Cadastre até dez destinos independentes. Todas as rotinas usam todos os destinos cadastrados; não se trata de uma lista de alternativas. Não são aceitos destinos duplicados ou pastas de destino dentro de outras pastas de destino. Os destinos antigos das rotinas aparecem inicialmente nas preferências, para revisão; ao salvar, a configuração passa a ser centralizada. A API antiga de edição de rotina não pode substituir uma preferência salva. Cadastros, histórico e conteúdos antigos são preservados.

Cada destino recebe sua própria execução, manifesto e decisão completo/diferencial segundo a janela de cinco dias. As cópias são feitas sequencialmente e cada uma usa seu próprio snapshot VSS no Windows; não são uma transação atômica entre discos. Um destino desconectado ou sem espaço gera falha para essa cópia, mas os demais ainda são tentados. O resultado geral indica quantos destinos concluíram e marca falha se algum não concluiu, preservando cópias válidas. Remover um destino das preferências não apaga seus backups. Sem destinos configurados, não existe fallback silencioso para outra pasta.

**Limitar largura de banda** controla bytes de dados no fluxo de transferência. Velocidade de backup limita escrita das cópias; velocidade de leitura/restauração limita leitura dos backups, incluindo conferência da base e integridade. Mbit/s usa 1.000.000 bits por segundo; MB/s corresponde a oito vezes esse valor. Campo vazio significa ilimitado. O controle vale em disco local, USB e rede; não mede nem limita o tráfego total do Windows, o consumo de CPU, metadados de catálogo ou overhead dos protocolos.

A janela usa o horário local do computador que executa a tarefa, início inclusivo e fim exclusivo. Suporta passagem pela meia-noite; horários iguais aplicam o limite durante todo o dia. Fora da janela, a transferência fica ilimitada. O limitador é compartilhado pelos arquivos e destinos da operação. O agente atualiza a política aproximadamente a cada dois segundos, inclusive durante uma cópia. Mudanças na lista de destinos valem para a próxima operação; uma cópia em andamento conserva sua lista inicial. Atualize os clients para 0.11.0: agentes anteriores não recebem tarefas cujo limite ou múltiplos destinos não consigam aplicar.

Na restauração, **Abrir outro local…** permite selecionar a pasta BackupDesk ou a pasta que a contém, em HD externo ou outro armazenamento acessível pelo computador selecionado. O agente lê os manifestos e envia o catálogo em lotes, sem copiar o conteúdo dos arquivos nem alterar o repositório. O calendário e a lista de arquivos passam a incluir as versões encontradas. Isso funciona sem o catálogo original e pode recuperar dados de outra máquina usando o computador onde o disco está conectado. O disco precisa conter backups no formato BackupDesk, não apenas arquivos comuns.

O catálogo importado é separado das execuções de backup; indexar não registra um novo backup bem-sucedido. Reindexação só substitui o catálogo anterior quando termina por inteiro; falhas preservam a consulta anterior. Pastas incompletas e links não são seguidos. Manifestos inválidos são ignorados com observação. Ler o catálogo não verifica todos os terabytes de conteúdo: hashes são conferidos durante a restauração. O índice também avisa quando há diferenciais sem sua base.

A restauração procura a base completa dentro do próprio repositório selecionado. A letra da unidade e o caminho podem mudar; ela não volta ao caminho original ou a outro disco para preencher arquivos que faltam. Sem a base necessária, a restauração falha explicitamente. Originais e versões existentes não são sobrescritos. Prefira copiar todo o diretório BackupDesk para preservar as bases. As permissões do usuário continuam valendo para USB/SMB.

Validação 0.11.0: 54 testes locais e a checagem Chromium passaram. O [workflow Windows 41922120363](https://github.com/rochamurilo/backupdesk/actions/runs/41922120363) passou no pacote publicado: instalação/atualização real do client, identidade persistente, horários do limitador, VSS em arquivo bloqueado com limitação aplicada no fluxo, restauração de diferencial com repositório movido, encerramento para atualização e início automático. O teste integrado com agente também mediu o tempo mínimo de transferência para duas cópias, verificou falha parcial com um disco desconectado, importação em lotes, reindexação sem duplicar catálogo e restauração com o caminho original indisponível. O download público foi comparado byte a byte ao instalador gerado. USB/SMB físicos e PST real com Outlook continuam sujeitos à validação no ambiente de uso.


## Criptografia, acompanhamento e escritório — 0.12.0

Novos backups em disco usam **AES-256-GCM em blocos autenticados**, com nomes aleatórios e catálogo também criptografado. O computador tem sua chave privada protegida por DPAPI no Windows. Cada chave de dados pode ser recuperada tanto pelo computador quanto pelo master, por envelopes RSA-3072/OAEP-SHA256. A chave privada do master não é distribuída aos clients. Atualizações preservam as chaves existentes. O registro exige prova de posse da chave de dados, evitando que outro computador copie um cabeçalho para pedir sua recuperação.

**Antes de depender da nova versão, exporte a recuperação em Preferências.** A senha da conta master está inicialmente em `%LOCALAPPDATA%\BackupDesk\data\initial-admin.txt`. Ela confirma operações de recuperação; o painel local continua abrindo como antes. Escolha outra senha longa para proteger o arquivo exportado e guarde ambos separadamente. Em outra instalação, importe esse arquivo. Para carregar backups criptografados de outro computador no painel local, autorize a recuperação master por 15 minutos antes de iniciar a consulta. Há detalhes em [CRYPTOGRAPHY.md](CRYPTOGRAPHY.md).

O primeiro backup criptografado é completo; não depende de uma base sem criptografia. **Arquivos antigos v1/v2 continuam legíveis e não são convertidos ou apagados automaticamente.** A restauração de formatos antigos permanece disponível. O armazenamento precisa ter espaço para a nova cópia completa.

O agente envia eventos e heartbeat aproximadamente a cada minuto, com fila persistente de relatórios. O master mantém logs por cliente/computador e sinaliza ausência de contato após cinco minutos. Quatro contas/empresas com tokens distintos são exercitadas nos testes. A conta master vê todos; cada conta de cliente vê somente seus dispositivos e cada token de computador só opera sua identificação. Ao gerar um client, selecione seu proprietário. Senhas novas usam scrypt com sal individual; hashes legados são migrados após login válido.

O **Servidor do escritório** é configurado separadamente em Preferências, com URL HTTPS e token exclusivo daquele computador. O receptor disponível em `office-receiver.mjs` mantém repositórios separados por cliente, recebe apenas objetos criptografados, permite retomada por blocos e só confirma versões completas após conferir hashes. A API de agente não apaga nem substitui versões confirmadas. O receptor não tem chaves privadas de recuperação. O envio local + escritório compartilha o limite de banda. A fila persiste e usa tentativas com espera; o indicador do escritório continua pendente ou falho até receber confirmação real. Não se deve confundir o sucesso local com confirmação da cópia remota.

O painel e o receptor foram preparados para execução em Linux/Docker, com Caddy para HTTPS. Consulte [implantação e plano Locaweb](deploy/README.md). Não foram contratados VPS/domínio nem configurado um servidor real do escritório. A recomendação inicial é VPS Linux 4 vCPU / 8 GB RAM / 80–100 GB SSD para controle, e servidor Linux com discos dimensionados para retenção no escritório. Preços e franquias atuais devem ser confirmados na contratação.

Para o cenário completo ainda é necessário definir domínio, conectividade (IP público ou túnel), capacidade e retenção, implantar ambos os serviços e testar com a rede real. MFA, operação autônoma do agendamento com o painel remoto indisponível, rotação abrangente de credenciais e navegação/restauração remota completa são etapas adicionais explicitadas no documento de implantação. A fila de telemetria não deve ser confundida com agendamento offline autônomo.

Validação 0.12.0: 66 testes locais e a checagem Chromium passaram. O [workflow Windows 41945332031](https://github.com/rochamurilo/backupdesk/actions/runs/41945332031) passou no instalador publicado: DPAPI em usuário comum, duas formas de recuperação, VSS com arquivo bloqueado, diferencial criptografado, restauração de repositório movido, preservação de chaves na atualização real do client e início automático. O teste integrado confirmou o recibo no receptor antes de sinalizar a cópia remota, a retomada após perda de ACK e o isolamento de quatro contas de cliente. As imagens Docker Linux do painel e receptor foram construídas; o painel iniciou como usuário sem privilégios, exigiu login online e manteve a chave protegida por senha. O download público foi comparado byte a byte ao pacote gerado. Certificados HTTPS públicos e conectividade entre redes reais dependem da implantação futura; PST real com Outlook continua exigindo teste de recuperação.

## Instalação automática do client — 0.13.0

O botão Vincular client e o cadastro de usuário/senha foram removidos da interface. Baixar client Windows pede somente o nome exclusivo da máquina no painel online; o domínio configurado é incorporado no executável com sua identificação. Depois de instalar e conectar, o agente se apresenta sozinho e aparece no dashboard, atualizado a cada cinco segundos. Um download ainda não instalado não conta como computador ativo. Atualizações mantêm identidade e chaves.

O client executa os backups em pasta local, HD externo ou unidade de rede e reporta ao master na Locaweb, sem depender de cópia adicional no escritório. A coluna dessa cópia só aparece quando utilizada. O agendamento gerenciado ainda consulta o master e requer conectividade para iniciar execuções; não é um agendador totalmente offline.

Consulte o [passo a passo completo da Locaweb](deploy/LOCAWEB-PASSO-A-PASSO.md), da contratação e DNS ao primeiro client. Comece apenas com o painel; o armazenamento do escritório pode ser contratado/preparado depois. Clients instalados por outro master não são transferidos automaticamente para um VPS novo; preserve recuperação e backups antes de migrar.

Validação 0.13.0: 67 testes locais e a checagem Chromium passaram, incluindo painel web vazio, domínio automático no download, ausência do cadastro manual, primeiro contato de um agente real e backup criptografado em destino do tipo rede com relatórios e sem servidor do escritório. O [workflow Windows 41956431394](https://github.com/rochamurilo/backupdesk/actions/runs/41956431394) passou: instalação/atualização real do client com endereço incorporado e chaves preservadas, VSS com arquivo bloqueado, restauração e inicialização automática. A imagem Linux do master foi construída e iniciou com login obrigatório, domínio configurado e client incorporado. A configuração Compose foi validada e o instalador público foi comparado byte a byte. DNS/certificado público na Locaweb e compartilhamento SMB físico dependem da infraestrutura real, ainda não contratada nesta sessão.

## Medidas e andamento — 0.14.0

Tamanhos exibidos usam MB decimais (1 MB = 1.000.000 bytes), inclusive progresso, equipamentos, histórico, restauração e espaço disponível. Os arquivos e catálogos continuam registrando bytes exatos; a alteração é de apresentação. No painel superior aparecem a velocidade em MB/s e o tempo restante estimado da cópia/verificação atual. A velocidade de cópia é medida separadamente da verificação para não contar duas vezes os mesmos dados. Na preparação, sem amostras suficientes ou sem avanço recente, aparece Calculando; finalização não promete um horário exato. A estimativa reinicia quando muda a etapa, total ou destino e pode variar com a carga, rede e VSS. Atualize também os clients para usar a medição feita pelo agente.

Validação 0.14.0: 68 testes locais e a checagem Chromium passaram, incluindo conversão decimal de MB, velocidade por fase sem duplicar verificação, ETA, ausência de estimativa sem amostras/avanço e reinício por destino. O [workflow Windows 42061215967](https://github.com/rochamurilo/backupdesk/actions/runs/42061215967) passou no pacote publicado: instalação/atualização do client, identidade/chaves preservadas, VSS com arquivo bloqueado, restauração e início automático. A imagem Linux do painel foi construída e forneceu o módulo de medidas ao navegador. O download público foi comparado byte a byte ao instalador gerado.

## Nome e chave de segurança — 0.15.0

Baixar client Windows pede somente o nome do computador. No painel web, o endereço já configurado no servidor é incorporado ao instalador, sem campo de endereço. É gerada uma chave aleatória de 256 bits por computador, exibida após o download para anotar ou baixar em texto. Repetir o download do mesmo cadastro mantém a chave. A chave corresponde aos dados criptografados do computador e permite recuperá-los sem o master original; guarde-a fora dos backups e trate também o instalador personalizado como confidencial. Não publique instaladores identificados.

A chave é envolvida com RSA do master no banco e, na instalação, é protegida para as carteiras RSA do computador/master. O segredo em claro não é salvo em agent-config.json. A atualização conserva a chave existente; computadores de versões anteriores usam a chave já registrada, sem converter os arquivos. Se uma instalação antiga ainda não registrou sua carteira, atualize/inicie o agente para depois obter sua chave pelo botão Chave de segurança em Restauração. O registro de carteiras mantém a exigência de prova de posse.

A seção Recuperação do master foi removida de Preferências. Em Restauração, Chave de segurança permite consultar/baixar a chave do computador selecionado. Restaurar arquivos de terceiro abre nome, chave e local dos backups, inicialmente preenchido com o destino selecionado. O computador que fará a leitura precisa ter acesso a esse compartilhamento. Nome e chave válidos carregam somente as versões correspondentes no calendário; chave errada não utiliza a recuperação master como alternativa silenciosa. Diferenciais continuam dependendo da base completa no mesmo repositório.

A chave informada é enviada por HTTPS ao painel e envolvida para a chave pública do computador executor antes de entrar em tarefas/catálogos persistidos. Não fica em texto aberto em jobs, localStorage, sessionStorage ou relatórios. A autorização de restauração fica cifrada para aquele executor junto ao catálogo importado. Atualize o executor para 0.15.0. As APIs de recuperação master anteriores permanecem para compatibilidade administrativa, mas não são necessárias neste novo fluxo.

Um instalador gerado no master local sem domínio/endereço público configurado ainda não tem como alcançar um futuro VPS. Ele gera nome/chave, mas o vínculo online requer o instalador gerado pelo painel web já configurado. Não é usado 127.0.0.1 como se fosse endereço de outra máquina.

Validação 0.15.0: 69 testes locais e a checagem Chromium passaram. O teste portátil recuperou um arquivo de diferencial por nome/chave em outro master, com o servidor original desligado e seus dados removidos, ignorando outro computador no mesmo repositório; chave ou nome errados falharam. O navegador carregou o calendário e os arquivos de terceiros e validou o download em texto da chave, sem os campos antigos de endereço/recuperação em Preferências. O [workflow Windows 42066160496](https://github.com/rochamurilo/backupdesk/actions/runs/42066160496) passou: o instalador real usou a chave fornecida, não a deixou em agent-config.json, preservou chave/identidade na atualização e validou VSS, restauração e início automático. A imagem Linux gerou o instalador com apenas nome e endereço interno automático. O download público foi comparado byte a byte. Compartilhamento SMB físico e infraestrutura Locaweb permanecem sujeitos ao teste no ambiente real.

## Árvore de restauração — 0.16.0

A restauração mostra uma pré-visualização recolhida da estrutura existente na data/hora escolhidas, em vez de uma lista com um botão por arquivo. Abra Visualizar estrutura de pastas e expanda as pastas desejadas ou use Expandir todas as pastas. Marque arquivos ou pastas; o botão Restaurar no topo recebe somente essa seleção, preservando as subpastas. Nenhum arquivo é recuperado ao expandir ou visualizar o catálogo. Alterar o ponto de restauração limpa a seleção quando muda a versão disponível.

Pastas e arquivos com nomes iguais em conjuntos diferentes permanecem separados. Seleção parcial usa checkboxes intermediários; o painel mostra quantidade, tamanho e a data original do arquivo selecionado. Seleções que incluem caminhos fora do catálogo são rejeitadas antes de criar a tarefa. Conjuntos diferentes são recuperados em sequência, em pastas de restauração separadas, sem substituir originais.

O botão Restaurar Arquivos de Terceiro foi ajustado e a ação Restaurar ocupa o canto direito da linha superior. Chave de segurança continua disponível dentro da janela de terceiros, sem botão duplicado no cabeçalho. Os marcadores de sucesso nos calendários são maiores e verde grama.

Validação 0.16.0: 71 testes locais e a checagem Chromium passaram. O navegador validou a árvore inicialmente recolhida, seleção parcial por pasta, data/hora, botões superiores e restauração real de uma subpasta, sem copiar o arquivo fora da seleção. As APIs rejeitaram seleções com caminhos inexistentes, inclusive em repositórios de terceiros, e restauraram subconjuntos de diferenciais. Os arquivos de interface e o módulo de árvore dentro do instalador foram comparados aos fontes finais. O [workflow Windows 42072605257](https://github.com/rochamurilo/backupdesk/actions/runs/42072605257) passou no pacote final, incluindo instalação/atualização, identidade/chaves, VSS, restauração e início automático. A imagem Linux foi construída e o download público foi comparado byte a byte. A pré-visualização usa o catálogo; não abre o conteúdo dos documentos antes da restauração.

## Preferências e calendários — 0.17.0

Preferências agora tem os submenus Geral, Destinos de backup, Preferências de desempenho e Cópia adicional no escritório. Geral mostra o nome, a data de instalação registrada, a versão e o último contato do computador selecionado, além de mostrar/baixar sua chave de segurança para o master. A chave saiu da janela de restauração de terceiros; fica oculta por padrão em Geral, e o campo e a referência usada pela interface são limpos ao sair desse submenu. O botão Restaurar Arquivos de Terceiro ficou menor.

Novos clients registram a data na instalação, e as atualizações preservam esse valor. O cadastro/download do instalador não é usado como data de instalação. Versões anteriores que não registraram o dado mostram Não registrada em versões anteriores; atualizar não inventa uma data original. O master local registra seu primeiro preparo em novas instalações.

Os calendários usam uma função comum para status e dia: data de conclusão quando registrada, senão início. A restauração antes considerava somente sucessos, escondendo falhas; agora inclui falhas e execuções em andamento do computador/local selecionados. Falhas antigas sem destino informado continuam visíveis para aquele computador. O vermelho tem o mesmo tamanho do verde e cor mais intensa. Uma falha não cria ponto restaurável: a árvore continua usando apenas cópias concluídas até a data e hora selecionadas.

Visão geral agrega todos os equipamentos; Restauração respeita computador, local e contexto de terceiros. Por isso filtros diferentes podem ter contagens diferentes. Em repositórios importados sem histórico do master original, só podem ser exibidas as versões existentes e o histórico disponível; não são inventados registros de falha. Cópias importadas já presentes no histórico não duplicam o evento.

Validação 0.17.0: 76 testes locais e a checagem Chromium passaram. Os testes compararam a falha no mesmo dia nos dois calendários, histórico legado sem destino, conclusão após a meia-noite, horário de São Paulo e cópia importada sem duplicação. O navegador validou submenus, chave oculta em Geral com download, limpeza do campo ao sair e ausência da chave na janela de terceiros. A data foi transmitida por um agente real, preservada em novo contato/atualização e mantida desconhecida para configuração antiga sem registro. O [workflow Windows 42080938053](https://github.com/rochamurilo/backupdesk/actions/runs/42080938053) passou, incluindo data original na instalação/atualização real do client, identidade/chaves, VSS, restauração e início automático. A imagem Linux foi construída; os arquivos empacotados e o download público foram comparados aos arquivos finais gerados.


## Preferências e acesso à rede — 0.18.0

Submenus na ordem **Geral**, **Destino do Backup**, **Backup Local** e **Desempenho**. Backup Local mantém as pastas locais/USB/UNC já cadastradas e oferece somente destino, seletor de pasta e usuário/senha opcionais do compartilhamento. Para preservar vários destinos existentes, o campo aceita um caminho por linha. Todas as rotinas continuam herdando esses locais.

Destino do Backup configura o servidor externo por HTTPS; requer o receptor implantado e acessível. A transferência externa permanece uma cópia posterior ao backup local. O monitoramento online não depende desse receptor e funciona sem ele. Renomear o submenu não implanta infraestrutura nem transforma caminhos locais existentes em servidores externos.

As credenciais SMB opcionais são cifradas no banco com chave protegida pelo master e transmitidas cifradas para a chave pública do próprio agente. A API de estado retorna somente usuário e indicação de credencial cadastrada; nunca devolve senha ao navegador. A senha chega ao auxiliar Windows por stdin, sem argumentos de linha de comando. A conta precisa de acesso ao compartilhamento e às permissões NTFS; o painel permanece como usuário comum. Utilize uma conta exclusiva com as permissões necessárias. O uso de credenciais UNC exige o client 0.18.0; em Linux, monte SMB no sistema e informe o caminho montado.

Senha vazia mantém a credencial somente para o mesmo usuário e conjunto de compartilhamentos; alterar o servidor/compartilhamento exige informar a senha novamente. Para remover a credencial salva, limpe usuário e senha e salve. A ferramenta não desconecta sessões SMB de outros programas: se houver conflito com outra conta e a sessão existente não tiver acesso, mostra o erro. Remover a credencial salva não encerra uma sessão de rede já aberta pelo Windows.

Validação 0.18.0: 78 testes locais e a checagem Chromium passaram, incluindo preservação dos destinos, ordem dos submenus, isolamento por computador, senha ausente do estado público/banco/tarefas em texto aberto, troca de compartilhamento sem reaproveitamento da senha e limpeza da credencial. O [workflow Windows 42090327635](https://github.com/rochamurilo/backupdesk/actions/runs/42090327635) passou em todos os trabalhos: autenticação SMB real com usuário dedicado/senha Unicode e gravação/leitura pelo Node após o auxiliar encerrar, VSS, atualização, início automático e instalação identificada. Os arquivos empacotados, o client embutido e o download público foram comparados aos artefatos finais; a imagem web 0.18.0 foi construída e seu runtime/módulo conferidos. A validação não representa implantação na Locaweb nem no servidor externo do escritório.


## Logs em duas pastas — 0.19.0

Em **Preferências → Logs**, selecione o computador e informe **Pasta local** e **Pasta na nuvem**. Cada pasta tem usuário/senha opcionais e independentes, separados também das credenciais do Backup Local. A senha é cifrada no master e entregue cifrada somente ao agente correspondente; fica vazia na interface. Vazio mantém a senha do mesmo usuário/compartilhamento. Alterar o compartilhamento exige informar a senha novamente. Para remover uma credencial, limpe usuário e senha e salve.

Os campos de pasta são caminhos acessíveis naquele computador, nunca URLs. A pasta de nuvem deve estar montada, sincronizada ou disponível por rede/VPN. O master precisa ler a mesma pasta; em **Leitura pelo master**, indique o caminho correspondente no master se ele for diferente (por exemplo, client Windows usando UNC e master Linux usando `/mnt/logs`). Em Linux, monte SMB com as permissões do serviço antes de informar o caminho; o aplicativo não monta compartilhamentos nem solicita elevação. As credenciais da pasta também são usadas para a leitura Windows pelo master; a conta precisa ter as permissões necessárias. Sessões Windows com contas diferentes no mesmo servidor continuam sujeitas ao limite do próprio SMB, sem desconexão forçada de outros programas.

Cada computador grava `BackupDesk-Logs/ID-COMPUTADOR.json`, com publicação inicial e nas mudanças de estado do backup, sem regravação periódica durante ociosidade. O arquivo JSON compacto tem no máximo 128 KiB e até 200 execuções recentes; reduz a janela se necessário para manter o limite. Contém identificação, versão, horários, resultado e volume; não contém senha, chave de recuperação, caminhos dos arquivos de origem nem conteúdo dos arquivos. A assinatura é verificada com a chave pública já registrada pelo computador. Um arquivo de log não cadastra uma identidade desconhecida: o client continua aparecendo automaticamente pelo vínculo existente.

O master consulta as duas pastas aproximadamente a cada minuto ou pelo botão **Atualizar leitura no master**. A Visão Geral combina os registros verificados com as execuções recebidas diretamente, sem duplicá-las. O último status válido permanece quando uma pasta falha ou o arquivo é adulterado; a interface informa a falha em Logs. Nos clients 0.25.0, o arquivo informa o status do último backup, sem presumir conexão atual; a conexão direta é identificada pelas consultas do agente. Logs de versões anteriores conservam a janela de contato de cinco minutos. Os resumos de log são usados para monitoramento; não criam catálogos de arquivos restauráveis.

As duas gravações têm resultados independentes. A publicação usa arquivo temporário e substituição atômica; uma pasta indisponível não interrompe o backup nem impede gravar na outra. O estado recente fica no disco do agente para novas tentativas. Gravação/leitura remota ocorrem em processos separados com tempo limite. A consulta direta ao master e a fila de telemetria continuam funcionando. Esta versão não acrescenta agendamento offline: iniciar novos backups gerenciados continua exigindo alcançar o master.

Atualize master e clients para **0.19.0** para usar Logs. Credenciais SMB de logs no Windows não exigem iniciar o painel como administrador. A instalação e o componente VSS conservam os requisitos de instalação existentes.


## Contadores de resultados — 0.19.0

Na Visão Geral, **Backups concluídos** e **Falhas registradas** contam somente resultados **não lidos dos últimos 30 dias**, pela data de conclusão (ou início, quando o registro legado não informa conclusão). Clique no cartão para listar os resultados desse período e marque cada um como lido. Ao ler todos os itens, o contador fica em zero. O recibo fica salvo no banco por usuário e execução; outros usuários mantêm seus próprios contadores. Ler um item não apaga backup, histórico ou marcadores do calendário. Resultados recebidos por log e pela conexão direta são unidos antes da contagem. O master acumula os resultados verificados dos arquivos, preservando o histórico que já importou mesmo quando o arquivo compacto passa a conter somente registros mais recentes.

As descrições das cores após “Histórico dos últimos 28 dias” e a expressão “horários locais” foram removidas da Visão Geral. Os marcadores coloridos e seu significado permanecem.

Validação 0.19.0: 86 testes locais e a checagem Chromium passaram. Foram cobertos dois destinos de log, credenciais cifradas independentes, assinatura/adulteração, Unicode, limite de tamanho, destino indisponível sem falhar o backup, leitura de status sem telemetria direta, acumulação de histórico e isolamento por usuário. Os cartões de 30 dias foram testados com marcação individual, reinício, deduplicação e chegada posterior do log sem reabrir resultados lidos. O [workflow Windows 42124578006](https://github.com/rochamurilo/backupdesk/actions/runs/42124578006) passou: logs assinados em duas pastas SMB lidos por processos separados, senha Unicode, VSS, atualização, início automático e instalador identificado. O conteúdo empacotado, o client embutido e o download público foram comparados aos arquivos finais; a imagem web foi construída e iniciou com login e estado de logs/notificações. Não houve implantação na Locaweb nem configuração de pastas externas reais.


## Organização das telas — 0.20.0

A navegação usa **Visão Geral**, o título da página de backup é **Opções de Backup**, os cartões/janelas usam **Backups Concluídos** e **Falhas Registradas**, e a descrição lateral é **PROTEÇÃO DE DADOS**. As últimas 10 execuções passaram da Restauração para o menu Backup; **Ver arquivos** abre a Restauração com a versão correspondente selecionada.

O aviso informativo de validação do PST saiu do histórico e da tela de Restauração. Falhas reais não são apagadas nem transformadas em sucesso: sua mensagem é exibida em **Falhas Registradas**, preservando o período de 30 dias e a marcação como lido. A cópia com VSS, a verificação de integridade e os metadados de PST continuam sendo produzidos pelo motor. Clients 0.19.0 continuam compatíveis com Logs; esta reorganização exige atualizar o painel.

Validação 0.20.0: 86 testes locais e a checagem Chromium passaram. O navegador confirmou os títulos/capitalização, o histórico com 10 itens somente em Backup, a navegação de Ver arquivos para a versão selecionada, a ausência do aviso informativo PST e a mensagem de erro real dentro de Falhas Registradas. O [workflow Windows 42125460163](https://github.com/rochamurilo/backupdesk/actions/runs/42125460163) passou em todos os trabalhos, incluindo instalador identificado/atualização, VSS, início automático e logs assinados em duas pastas SMB. Os arquivos empacotados, o client embutido e o download público foram comparados aos artefatos finais; a imagem web 0.20.0 foi construída e seus títulos/versão conferidos.


## Piloto Restic e política de cinco dias — 0.21.0

Ative por computador em **Preferências → Desempenho → Motor de backup → Restic — piloto por blocos**, salve e execute uma rotina em uma pasta de teste. Instalações existentes mantêm o motor anterior; backups antigos permanecem restauráveis. O Restic 0.19.1 é distribuído com versão e SHA-256 fixados e seus avisos de licença. `tools/fetch-restic.sh` prepara os executáveis de desenvolvimento/build; `tools/fetch-restic.ps1` prepara os testes Windows.

No Restic, cada execução é um **snapshot completo lógico** e grava blocos ausentes do repositório. Não significa nova cópia física independente. A política aprovada passa a ser: primeiro snapshot de cada repositório recebe **check --read-data**; repetir na primeira execução elegível após cinco dias desde o último check aprovado. Uma verificação interrompida ou com falha não avança o registro de integridade. Uma execução incompleta não publica um ponto aprovado no catálogo do BackupDesk. O estado de integridade é autenticado/cifrado; ausência, adulteração ou data futura exigem nova verificação. Verificação não é validação interna do PST no Outlook. Não foi acrescentada exclusão automática de versões ou `prune`.

O repositório de blocos fica em `DESTINO/BackupDesk/ID-COMPUTADOR/.restic/ID-CHAVE`; os catálogos criptografados por rotina/execução ficam no layout anterior e referenciam snapshots por ID. Todos os dados necessários devem acompanhar o transporte do disco: copie **toda a pasta BackupDesk, inclusive .restic**. Apagar uma pasta de execução não elimina de maneira controlada os blocos que ela usa; apagar objetos de .restic pode inutilizar várias versões. Nenhuma rotina de limpeza automática foi implementada neste piloto.

O processo Restic usa senha derivada da chave aleatória do computador, com domínio/identificação próprios, transmitida somente no ambiente do processo filho. Não há senha em argumentos, catálogos públicos ou logs. A recuperação pelo master e por nome/chave BD1 continua usando os envelopes atuais e o catálogo versionado novo; nomes, datas e hashes finais de arquivos ficam no catálogo criptografado. Restaurar usa dump em fluxo para arquivo temporário, verifica tamanho/SHA-256 antes de publicar e preserva a data de modificação. Arquivos não selecionados não são restaurados.

O Windows continua usando o auxiliar restrito de VSS já instalado, sem pedir elevação por execução. O instalador encerra apenas Node/Restic da própria instalação ao atualizar; executáveis de outras pastas são preservados.

**Escopo do piloto:** pastas locais, HD externo e compartilhamentos UNC, com repositório independente em cada destino. O envio HTTPS ao receptor antigo do escritório é incompatível e a combinação é bloqueada, em vez de declarar uma cópia remota que não aconteceu. O controle/log online continua funcionando. O limite configurado é aplicado conservadoramente à operação inteira Restic; o horário de ativação/desativação não é reavaliado durante o processo. Limites inferiores a 0,009 Mbit/s são recusados no piloto. A verificação integral pode ler todo o repositório e demorar em rede; reutilizar blocos não garante reduzir na mesma proporção a leitura da origem.

Teste recomendado: primeiro backup, alteração de uma parte de arquivo grande, segundo snapshot com poucos bytes novos, restauração de ambas as versões, restauração em outra instalação pelas duas formas de chave, interrupção/destino indisponível e corrupção de uma cópia de teste. Compare hashes e, para PST, abra uma cópia restaurada no Outlook. Nunca faça o teste de corrupção sobre o único backup válido. Use 7–14 dias de piloto e restaure dados reais antes de trocar todas as máquinas.

O Restic usa o transporte REST oficial por uma conexão autenticada restrita ao próprio computador para limitar as leituras e gravações reais no repositório local/UNC. O formato em disco e as chaves continuam compatíveis. Os limites e os horários acompanham as preferências salvas sem reiniciar a cópia.

O BackupDesk não acrescenta `unlock` nem `--remove-all`: mantém o protocolo normal de locks do próprio Restic. Conflitos são reportados como falha; o teste de interrupção verifica a preservação de locks ativos, a retomada permitida pelo protocolo oficial e a restauração dos snapshots anteriores.

O roteiro detalhado de aprovação do piloto está em [TESTAR-RESTIC.md](TESTAR-RESTIC.md). No Windows, o piloto expõe subpastas do snapshot VSS ao Restic por junctions temporárias do próprio usuário, removidas sem percorrer o alvo. Selecione pastas dentro da unidade; a unidade inteira e arquivos soltos diretamente na raiz exigem o motor anterior neste piloto.

Validação 0.21.0: 90 testes locais e Chromium aprovados, incluindo Restic real, redução de bytes após pequena alteração, verificação na fronteira de cinco dias, falha de integridade sem aprovação do snapshot, recuperação pelo computador/master/BD1, transporte do repositório e interrupção sem remoção forçada de locks. O [workflow Windows 42143493723](https://github.com/rochamurilo/backupdesk/actions/runs/42143493723) passou nos quatro trabalhos: instalação/atualização, VSS e dois compartilhamentos SMB com logs assinados. O teste VSS exercitou Restic como usuário comum com arquivo bloqueado, múltiplas origens, subpastas, repetição sem novo check e restauração master. O teste não substitui a abertura de um PST real restaurado no Outlook.

Conferência do pacote final 0.21.0: [workflow Windows 42144086013](https://github.com/rochamurilo/backupdesk/actions/runs/42144086013) aprovado em todos os trabalhos. Os módulos do instalador foram extraídos e comparados ao código validado, o client embutido foi comparado ao pacote gerado e o SHA-256 do Restic Windows foi conferido. A imagem web final passou em backup real, verificação integral e restauração master. O instalador público foi baixado e comparado byte a byte ao artefato local; SHA-256 `f95cbe0d241b40d2f8f1214ef2a89d94f9fe7b76ed5b1aaf9b3d1ed59a32608b`.


## Client local independente — 0.22.0

O client gerado no master local funciona sem endereço do painel. Ele abre seu próprio painel somente em `127.0.0.1:3001`, guarda rotinas e preferências na própria máquina, executa os agendamentos com o master desligado e inicia ao entrar no Windows. O master mantém a função de acompanhamento pelos logs; para essas máquinas, configure rotinas, destinos, Restic e credenciais de gravação no próprio client. O master não envia comandos pela pasta de logs.

1. Atualize o master para 0.22.0.
2. Em **Preferências → Logs**, selecione a pasta da rede que o master vai consultar, com credenciais de leitura se necessárias. Há duas pastas independentes, local e nuvem/montada.
3. Gere novamente o client pelo botão **Baixar client Windows**, informando o nome da máquina. Instale esse executável na máquina correspondente. Uma atualização da mesma identidade preserva chave, nome, data original e configurações existentes.
4. No atalho **BackupDesk Client**, configure destinos e rotinas. Confira **Preferências → Logs**: os caminhos do master são sugeridos na primeira instalação, sem copiar senhas. Ajuste o caminho acessível pelo client e, se necessário, preencha as credenciais de gravação de cada pasta separadamente. Para máquinas diferentes, prefira caminhos UNC como `\\servidor\LogsBackup`.
5. Execute um backup e confira o arquivo `BackupDesk-Logs/ID-COMPUTADOR.json`. O client atualiza o status a cada minuto e nos backups. O master consulta a mesma pasta a cada minuto e inclui a máquina na Visão Geral após validar o primeiro log.

O arquivo contém status compacto, assinatura e prova de posse da chave escolhida no cadastro; não contém senha de rede, token do agente ou chave BD1 em texto aberto. O master só admite computadores para os quais gerou instalador e valida a prova contra a chave preservada no cadastro. Uma chave pública autodeclarada, um log adulterado ou outro identificador de instalação não autoriza um novo vínculo. O indicador de conexão considera a data de geração do log, sem tornar uma máquina online apenas porque o master releu um arquivo antigo.

O client vê somente sua máquina e não dispõe das funções de cadastrar usuários ou gerar instaladores. As chaves dos backups continuam permitindo recuperação pelo computador e pelo master de origem, inclusive quando o primeiro contato ocorre pela rede de arquivos. Instalações anteriores que já usam endereço incorporado continuam no modo online; instaladores gerados pelo painel web com `BACKUPDESK_PUBLIC_URL` também mantêm conexão automática. Não há campo obrigatório de URL no fluxo local.


Validação final 0.22.0: 91 testes locais e Chromium aprovados. O [workflow Windows 42313661149](https://github.com/rochamurilo/backupdesk/actions/runs/42313661149) passou nos quatro trabalhos: instalação do client, VSS, atualização/início automático e compartilhamentos de rede. O instalador real do client iniciou sem endereço do master, executou backup Restic com VSS, restaurou o conteúdo, publicou os resultados nas duas pastas de logs e preservou a rotina e a identidade na atualização. O teste de funcionamento independente também manteve o master desligado durante backup, restauração e agendamento, confirmou o primeiro vínculo pelos logs e rejeitou chave/instalação divergentes.

Foram comparados 44 arquivos de produção em cada pacote (master/client), conferidos o client embutido e o SHA-256 do Restic Windows. A imagem web passou em backup, verificação integral e restauração master. O download público foi comparado byte a byte ao instalador local; SHA-256 `0ca7ea5c391881c863d7b80538c7ef0b66252f8664cb9e265f817d7b5c8f24e3`.


## Atalhos internos e estado do agendamento — 0.23.0

Links simbólicos e junctions encontrados **dentro** da origem, inclusive os atalhos de compatibilidade de Documentos no Windows, deixam de abortar a cópia. O programa não percorre os links: copia os arquivos reais e registra as exclusões no catálogo criptografado. O histórico de Backup mostra a quantidade e uma lista expansível dos caminhos ignorados; o resultado e o log de rede também informam a exclusão. Para incluir o conteúdo apontado por um link, selecione a pasta real como outra origem. Arquivos `.lnk` comuns continuam sendo copiados como arquivos.

O Restic recebe somente os caminhos dos arquivos aprovados no planejamento, sem percorrer diretórios inteiros que contenham junctions. Origens sem arquivos reais usam apenas um diretório temporário vazio como âncora do snapshot; não recebem dados dos alvos ignorados. Cópias sem arquivos reais continuam informando zero arquivos e as exclusões existentes. Erros reais de leitura/permissão continuam provocando falha.

O estado das tentativas agendadas passa a ser gravado por troca atômica com confirmação em disco. Um arquivo inválido é preservado para diagnóstico e reconstruído usando as tentativas agendadas do próprio computador registradas no painel; execuções manuais não marcam o agendamento como realizado. Isso evita o ciclo de falha de inicialização por JSON interrompido sem repetir uma tentativa já registrada no dia. O disparo e a falha do agendamento passam a incluir data/hora e identificação da rotina no `agent.log`. Também foi corrigido o filtro de compatibilidade que impedia clients Restic anteriores de receber rotinas agendadas de um master atualizado.

Esta correção não altera a inicialização por sessão do Windows nem confirma, sem os logs do equipamento, a causa de uma execução específica ausente. Atualize master e clients para 0.23.0 e teste uma execução manual, a lista de exclusões e a restauração dos arquivos reais. Backups e chaves anteriores permanecem preservados.


Validação final 0.23.0: suíte de 95 testes aprovada, mais a checagem dos motores com origens sobrepostas e exclusões. Chromium confirmou o caminho do link ignorado no histórico e a restauração dos arquivos reais. O [workflow Windows 42659816609](https://github.com/rochamurilo/backupdesk/actions/runs/42659816609) passou nos quatro trabalhos. O teste VSS criou junctions reais de compatibilidade/ciclo e pasta externa, confirmou duas exclusões e restaurou os arquivos corretos nos motores anterior e Restic, como usuário comum; instalação, atualização e logs SMB também passaram.

Os 45 arquivos de produção de cada pacote foram comparados ao código validado, o client embutido foi conferido e a imagem web passou em Restic com link ignorado, check integral e restauração master. O download público é idêntico ao instalador gerado; SHA-256 `9bf3f6d26f2753444bd9d9427a11ee715a3ae432b84bb91aa9e652e16086d6b9`.


## Preservação das chaves durante atualizações — 0.24.0

O instalador do client valida a identidade **antes de parar o aplicativo ou substituir qualquer arquivo instalado**. A atualização abre o cofre existente somente para leitura, confere a chave de dados, o par RSA do computador, o master e a identidade do cadastro. Uma chave diferente, outro cadastro/master ou um cofre ausente, incompleto ou corrompido bloqueiam a atualização; nenhum deles autoriza gerar uma chave de substituição. A pasta registrada do client também é preservada para evitar instalar outra identidade em um segundo destino por engano.

A primeira instalação cria os registros de chave com publicação exclusiva, sem sobrescrever arquivos existentes. A identidade do cofre fica registrada separadamente, e a configuração mantém o identificador da chave e a impressão digital do computador. Instalações anteriores recebem esse registro após validar o cofre, conservando os arquivos de chave originais. O client instalado também exige o cofre existente na inicialização, evitando recriação automática caso um arquivo desapareça.

Um pacote sem identificação pode atualizar um client já configurado usando sua identidade local, mas não configura uma máquina nova. O botão Baixar client Windows continua reaproveitando a chave do cadastro; se o master não conseguir recuperá-la, ele informa o erro em vez de gerar um pacote incompleto. Atualize o master, gere o client com o mesmo cadastro e instale na pasta e no usuário do Windows originais. Não é necessário comparar ou digitar uma chave para autorizar sua troca: a atualização não oferece essa substituição.

Esses bloqueios protegem a atualização do software; não substituem a cópia de recuperação da chave nem restauram um cofre já perdido. Quando a identidade está incompleta, o procedimento é recuperar os dados originais ou restaurar os backups com a chave guardada, não reinicializar a identidade.


Validação final 0.24.0: 103 testes locais e Chromium aprovados. O [workflow Windows 42667059387](https://github.com/rochamurilo/backupdesk/actions/runs/42667059387) passou nos quatro trabalhos. O instalador real recusou um pacote com outra chave antes de substituir o marcador no programa ou encerrar o servidor em execução; configuração e arquivos do cofre conservaram os mesmos hashes. Um cofre incompleto também foi recusado sem recriação do arquivo ausente. A atualização legítima preservou exatamente os arquivos da chave, a identidade, a data original e a rotina, e restaurou o backup anterior pelo Restic. Os testes locais exercitaram a mesma preservação com o motor anterior e a adoção do registro de proteção para instalações antigas sem regravar as chaves.

Foram conferidos os 45 arquivos de produção de cada pacote, o client embutido e todos os módulos/Node/DPAPI do verificador executado antes da instalação. A imagem web passou em backup, verificação integral e restauração master. O download público é idêntico ao instalador gerado; SHA-256 `af890119afb9e1b18dc862b740610d72e8c491fec4995fd691f97eb8e1db8b0a`.


## 0.25.0 — Parada, Velocidade e Logs por Rotina

O botão **Parar Backup** no aviso de andamento atende backups manuais e agendados. A solicitação é recebida pelo agente em sua próxima consulta; arquivos em cópia e processos Restic são interrompidos, seguidos da limpeza VSS. A rotina permanece ativa para o próximo dia. A execução aparece como **Interrompido**, sem entrar em Falhas Registradas nem ficar disponível para restauração. Versões anteriores são preservadas. Para clientes locais monitorados por logs, use o painel do próprio client.

A velocidade é limitada sobre os bytes transferidos, inclusive no repositório Restic em disco/rede, com orçamento compartilhado entre arquivos e destinos e unidades Mbit/s ou MB/s. O fluxo criptografado anterior passa a gravar em pequenos trechos para evitar rajadas de blocos inteiros. O transporte privado Restic só escuta em 127.0.0.1, exige segredo aleatório por processo, permite apenas os objetos do repositório, mantém gravações atômicas e não permite apagar dados de backup.

Logs assinados são publicados no registro inicial e ao iniciar, concluir, falhar ou interromper uma rotina. Não são renovados a cada minuto quando não há mudança. Uma publicação que falhou é tentada novamente sem regravar o destino já entregue. A leitura no master continua automática. Computadores que só reportam por arquivo mostram **Status pelo Último Backup**, pois um log de evento não comprova conexão atual. Atualize master e clients para esta versão.

Títulos e submenus seguem iniciais maiúsculas, incluindo **Equipamentos Protegidos**, **Calendário de Execuções** e **Últimas 10 Execuções**.

Validação local da 0.25.0: 110 testes passaram, incluindo parada pela API em backups manuais e agendados, isolamento entre usuários, preservação de backups anteriores nos dois motores, logs por evento e limite de bytes reais em upload/download do Restic. Chromium validou o botão com backup Restic real e os títulos; foram conferidos 47 arquivos por instalador, os sete módulos de pré-verificação do client e a cópia embutida do instalador. A imagem web realizou backup, verificação integral e restauração.

Validação Windows da 0.25.0: os quatro jobs da [execução 42682698492](https://github.com/rochamurilo/backupdesk/actions/runs/42682698492) passaram. Incluem instalação identificada real, atualização com chaves intactas e restauração anterior, usuário comum/VSS, parada e retomada nos dois motores, autenticação SMB e limite real em repositório UNC. O instalador público foi baixado e conferido com SHA-256 `750e22596321b258e545eb946a352c15ca42c2c02c3f7d9c743e5853f4007546`.


## 0.26.0 — Atualizadores sem Cadastro nem Geração de Chaves

Em **Baixar Atualização**, use **Atualização do Client** nas máquinas que já têm o Client e **Atualização do Master** no computador do painel principal. O mesmo atualizador do Client pode ser utilizado em todas as máquinas já instaladas; ele não contém nome, token de vínculo ou chave de nenhum computador.

- [Atualização do Client 0.26.0](https://raw.githubusercontent.com/rochamurilo/backupdesk/main/dist/BackupDesk-Atualizacao-Client-0.26.0-x64.exe)
- [Atualização do Master 0.26.0](https://raw.githubusercontent.com/rochamurilo/backupdesk/main/dist/BackupDesk-Atualizacao-Master-0.26.0-x64.exe)

Execute com o usuário Windows da instalação e confirme sua pasta original. O atualizador valida a identificação, o cofre e o banco existentes em modo somente leitura antes de encerrar processos ou substituir arquivos. Se faltarem as chaves ou os dados forem inconsistentes, ele bloqueia; não faz primeira instalação, não pede nome/chave e não recria o cofre. No Client, não chama `installEnrollment` nem regrava `agent-config.json`; no Master, não executa `--prepare-master`. A validação é repetida depois da cópia antes de iniciar o aplicativo. Rotinas, destinos, preferências e backups anteriores são preservados.

Para instalar em uma máquina nova, continue usando **Baixar Client Windows**, que cria um cadastro próprio. O painel Master inclui o atualizador genérico do Client para download local, inclusive sem internet; o link do atualizador Master é público. A imagem web também inclui o atualizador Client.

Validação local da 0.26.0: 120 testes passaram. Foram cobertos cofres ausentes/corrompidos, produto incorreto, pacote identificado, instalações locais/online e legadas, download sem cadastro e restauração de backups anteriores nos dois motores. Chromium validou o download sem pedir nome/chave. Foram conferidos 48 arquivos por instalador, 46 arquivos por atualizador e os oito módulos de pré-verificação de cada atualizador, sem chave ou cadastro embutidos. A imagem web realizou backup, verificação integral e restauração; o atualizador Client embutido no instalador e no atualizador Master é idêntico ao pacote validado.

Validação Windows da 0.26.0: os quatro jobs da [execução 42848201472](https://github.com/rochamurilo/backupdesk/actions/runs/42848201472) passaram. Client e Master foram instalados a partir dos pacotes publicados da 0.25.0 e atualizados com os executáveis de atualização da 0.26.0. Os testes compararam os arquivos de chave byte a byte, preservaram configuração/rotinas/preferências e restauraram backups Restic anteriores. Primeira instalação e cofres incompletos foram bloqueados antes de substituir o programa. Os três downloads públicos foram conferidos com os hashes de `dist/SHA256SUMS.txt`.


## 0.27.0 — Busca Recursiva, Chave no Client e Restauração

A leitura aceita o destino configurado e a pasta interna do repositório, inclusive quando ambos se chamam `BackupDesk` (`destino/BackupDesk/BackupDesk`). O leitor reconhece a estrutura, sem exigir que o usuário escolha a pasta interna pelo nome. A procura percorre todos os níveis de subpastas, encontra repositórios em pastas com qualquer nome e elimina cópias repetidas do mesmo backup. Não segue links simbólicos nem percorre os objetos binários internos do Restic. Erros de pasta vazia, chave sem correspondência, nome divergente e catálogo danificado têm mensagens distintas.

Em **Preferências → Geral**, o Client local passa a mostrar, revelar e baixar a própria chave. A API já autorizava essa consulta; o campo estava oculto por uma regra visual reservada ao master. A correção mantém a proibição de consultar chaves de outros computadores e apaga o valor da tela ao sair do submenu. Nenhuma chave é gerada, alterada ou migrada por essa correção.

A ação **Restaurar** fica no rodapé, depois da estrutura de arquivos. Um ícone discreto ao lado do campo da chave permite copiá-la sem revelar o texto na tela. O menu Backup mostra somente as **Últimas 5 Execuções**; o histórico armazenado e as versões disponíveis para restauração continuam completos.

Validação local da 0.27.0: 129 testes passaram. Incluem restauração com a chave original nos motores nativo e Restic, busca em todos os níveis de subpastas, cópias repetidas, permissões, redirecionamentos e diagnóstico de catálogos incompletos. Chromium validou o calendário e a restauração a partir de uma pasta ancestral, o botão no rodapé, as cinco execuções sem perder versões antigas e a cópia da chave mascarada. O Client real exibiu, copiou, revelou e baixou somente sua própria chave, sem alterar o arquivo do cofre. Foram conferidos 48 arquivos de cada instalador; a imagem web passou em backup Restic, verificação integral e restauração.

Validação dos pacotes da 0.27.0: foram conferidos 46 arquivos e oito módulos de pré-verificação em cada atualizador, sem chave ou cadastro embutidos. Os três downloads públicos correspondem aos hashes de `dist/SHA256SUMS.txt`. Os quatro jobs Windows da [execução 42875700404](https://github.com/rochamurilo/backupdesk/actions/runs/42875700404) passaram: instalação real da 0.25.0, atualização de Client e Master para 0.27.0 com arquivos de chave idênticos, restauração dos backups anteriores, descoberta pela pasta raiz com nome Unicode e chave original, VSS e compartilhamento SMB autenticado. O teste PowerShell usa UTF-8 explícito nas requisições e respostas para preservar nomes com acentos.


## 0.28.0 — Volume Selecionado em GB

Em **Visão Geral → Equipamentos Protegidos**, a coluna **Volume Selecionado** substitui **Conexão** e o horário do log. Mostra o tamanho lógico dos arquivos nas origens das rotinas ativas do computador, em GB decimais (1 GB = 1.000.000.000 bytes). A coluna anterior continua mostrando o volume gravado na última execução, em MB. Um diferencial que não grava novos dados conserva o volume selecionado correto.

A medição acontece no início de uma rotina, uma vez para todos os destinos dessa execução. Examina somente metadados de arquivos, sem ler seu conteúdo, e considera todas as rotinas ativas, inclusive as ainda não executadas. A mesma pasta, subpasta ou arquivo selecionado em mais de uma rotina é contado uma única vez; atalhos internos não são percorridos. O horário da medição aparece ao passar o mouse sobre o valor. Se alguma origem não puder ser medida, o painel mostra **Indisponível**, sem apresentar um total parcial como completo.

O valor segue na comunicação direta e nos logs assinados, sem acrescentar gravações periódicas durante a ociosidade. A medição persiste no registro local após reiniciar e o Master usa o valor mais recente entre a API e os logs. Atualize Master e Clients pelos atualizadores e execute uma rotina para obter a primeira medição; computadores sem essa informação mostram **Aguardando medição**. Logs antigos continuam sendo aceitos. Os atualizadores preservam as chaves existentes.

Validação local da 0.28.0: 133 testes passaram, incluindo origens sobrepostas, várias rotinas, destinos múltiplos, cancelamento da medição, unidades decimais, persistência e assinatura do volume no log. A integração real manteve o volume selecionado quando um diferencial gravou zero bytes e incluiu arquivos de outra rotina ainda não executada. A API isola as medições por token do computador. Chromium verificou valores em GB vindos da API e de logs, a ausência de Conexão e o estado de um client antigo sem medição. Foram conferidos 48 arquivos por instalador, 46 por atualizador e oito módulos de pré-verificação, sem cadastro ou chave embutidos; a imagem web passou em backup Restic, verificação integral e restauração.

Validação Windows da 0.28.0: os quatro jobs da [execução 42879421566](https://github.com/rochamurilo/backupdesk/actions/runs/42879421566) passaram. A medição foi verificada com origens sobrepostas, junctions e arquivo aberto com bloqueio exclusivo. O Client instalado a partir da 0.25.0 e atualizado para 0.28.0 mediu as origens e publicou o volume nas duas pastas de logs. Os atualizadores Client e Master mantiveram as chaves byte a byte e restauraram os backups anteriores; VSS e autenticação SMB também passaram. Os três instaladores públicos foram baixados e conferidos com `dist/SHA256SUMS.txt`.


## 0.29.0 — Volume de uma Restauração Completa

**Volume Selecionado** passa a representar o tamanho lógico de uma restauração completa disponível até o momento atual. O cálculo usa o catálogo dos backups concluídos: escolhe o último ponto restaurável de cada conjunto de origens e soma o tamanho de todos os seus arquivos, incluindo os que um diferencial referencia na base completa. Cópias equivalentes em vários destinos contam uma vez, usando o ponto concluído mais recente. A seleção dos pontos é compartilhada com o menu **Restauração**.

Arquivos criados ou alterados na origem só mudam o total após um backup concluído. Uma exclusão reduz o volume quando consta de um novo ponto restaurável; versões anteriores continuam preservadas no calendário. Falhas, execuções em andamento e pontos futuros ficam fora da simulação. Se hoje não houve backup, a simulação usa o último ponto disponível até agora. Rotinas desativadas ou excluídas continuam contribuindo enquanto seus conjuntos permanecem no catálogo restaurável. Conjuntos diferentes mantêm suas estruturas separadas, como na restauração.

A simulação consulta somente metadados do catálogo, sem varrer as pastas atuais, restaurar arquivos em disco ou somar o espaço ocupado pelo repositório. O valor continua em GB decimais. A coluna fica em **Aguardando catálogo** quando não há um catálogo concluído; uma versão vazia válida mostra **0 GB**. Um catálogo com volume inválido mostra **Indisponível**.

O Client consulta a simulação ao iniciar e após concluir cada cópia, e envia o resultado nos logs assinados por evento. Assim, instalações atualizadas com histórico existente podem informar o volume sem exigir um novo backup. O Master calcula o valor para os catálogos que administra e aceita dos logs somente volumes identificados com o novo critério; números da antiga medição das origens não são exibidos como restauráveis. Atualize primeiro o Master e depois os Clients pelos atualizadores, preservando as chaves existentes.

Validação local da 0.29.0: 135 testes passaram. O total simulado foi comparado com os bytes de restaurações reais nos motores nativo e Restic, incluindo arquivo mantido na base, exclusão, inclusão e execução sem mudanças. Mudanças na origem sem novo backup mantiveram o volume do catálogo anterior. Também foram verificados limite de data, falhas e cópias pendentes, cópias em destinos distintos, versões vazias, proveniência assinada e rejeição visual do volume antigo de origens. Chromium validou painel, calendário e seleção dos pontos compartilhada com Restauração. Foram conferidos 48 arquivos por instalador, 46 por atualizador e oito módulos de pré-verificação, sem cadastro ou chave embutidos; a imagem web passou em backup Restic, verificação integral e restauração.

Validação Windows da 0.29.0: os quatro jobs da [execução 42885316841](https://github.com/rochamurilo/backupdesk/actions/runs/42885316841) passaram. O Client instalado a partir da 0.25.0 e atualizado para 0.29.0 disponibilizou o volume de restauração do catálogo anterior antes de executar um novo backup. Após uma nova cópia, as duas pastas de logs receberam o total identificado com o critério de restauração. Os atualizadores Client e Master mantiveram as chaves byte a byte e restauraram os backups anteriores. VSS, atualização de processos e SMB autenticado também passaram. Os três downloads públicos foram conferidos com os hashes de `dist/SHA256SUMS.txt`.


## 0.30.0 — Desempenho, Menu Iniciar e Recuperação VSS

O catálogo é enviado em lotes atômicos e limitados, e o contato do agente deixa de gerar uma escrita no banco por consulta. Os processos locais passam a usar prioridade reduzida. O Restic trabalha com até dois processadores lógicos, um leitor e duas conexões no transporte local. Os limites configurados também controlam a leitura das origens durante o cálculo de hashes. As verificações de integridade e a criptografia continuam habilitadas. Consulte o [relatório comparativo de desempenho](PERFORMANCE.md).

Master e Client ficam disponíveis para pesquisa no Menu Iniciar. O instalador deixa de criar atalhos na Área de Trabalho e remove o atalho antigo do produto durante a atualização.

A atualização registra e repara o componente VSS da conta Windows da instalação. O usuário pode consultar e iniciar a tarefa SYSTEM fixa, sem permissão para alterar sua definição, permissões ou os scripts protegidos. Se o componente estiver parado, o Client tenta iniciá-lo antes de repetir a conexão. Um componente ausente ou desativado pede reparo pelo atualizador. A mensagem exibida filtra o CLIXML de progresso do PowerShell. Falhas VSS continuam impedindo a cópia; o programa preserva a exigência de snapshot para arquivos abertos.

No SERVIDORPB, execute o **Atualizador do Client** na conta e pasta originais e autorize o componente durante a atualização. Depois use **Fazer backup agora** para conferir. O atualizador preserva o cadastro e as chaves existentes. O painel e o agente continuam funcionando como usuário comum.

Validação local: 142 testes e a verificação Chromium passaram. Os quatro jobs da [validação Windows 43029392226](https://github.com/rochamurilo/backupdesk/actions/runs/43029392226) passaram: recuperação do componente parado por usuário comum, proteção dos scripts e da tarefa SYSTEM, arquivo bloqueado, isolamento, limpeza, atualização de processos e SMB autenticado. A instalação real e os atualizadores Client e Master preservaram as chaves byte a byte e restauraram backups anteriores. Os atalhos ficaram no Menu Iniciar, sem ícones na Área de Trabalho, e os processos locais instalados tiveram sua prioridade reduzida confirmada. A amostra de recursos em repouso está no relatório de desempenho.

Pacotes da 0.30.0: 49 arquivos de produção por instalador, 47 por atualizador e oito módulos de pré-verificação foram conferidos contra o código testado. Os cinco scripts de cada componente VSS compilado também foram comparados com as fontes. Os pacotes Client embutidos são idênticos aos executáveis gerados e os atualizadores não contêm identificação ou chave. A imagem web realizou backup Restic, verificação integral e restauração master. Os três executáveis foram baixados dos endereços públicos e conferidos com os hashes de `dist/SHA256SUMS.txt`.

## 0.31.0 — Correção do Encerramento Durante a Atualização

O instalador podia falhar em `VSS setup [stop-application]` com `Access is denied` quando um processo encerrava entre a verificação de seu executável e o comando `TerminateProcess`. No Windows, uma segunda tentativa de encerrar um processo já terminado pode produzir esse erro enquanto seu objeto ainda tiver um handle aberto.

A atualização confirma o término usando o mesmo handle antes de tentar encerrar e depois de uma falha do comando. O erro só é desconsiderado se o processo estiver comprovadamente encerrado. Uma negação real com processo ativo continua interrompendo a atualização; o prazo de encerramento também é verificado. A conferência do caminho no handle, o isolamento por pasta, os arquivos de identidade e a proteção da tarefa VSS permanecem preservados.

O teste Windows reproduziu o erro anterior com chamadas Win32 reais na [execução 43048441405](https://github.com/rochamurilo/backupdesk/actions/runs/43048441405). Com a correção, o teste de encerramento passou na [execução 43048587022](https://github.com/rochamurilo/backupdesk/actions/runs/43048587022), incluindo processo já terminado, término concorrente e bloqueio de uma negação real com processo ativo.

Validação dos pacotes: 142 testes Node e a verificação Chromium passaram. Os quatro jobs da [execução Windows 43050605342](https://github.com/rochamurilo/backupdesk/actions/runs/43050605342) passaram, incluindo instalação real, atualização dos Clients e Master, preservação das chaves byte a byte, restauração de backups anteriores, VSS e SMB autenticado. Os componentes VSS embutidos foram extraídos e comparados com os scripts corrigidos; os atualizadores não têm cadastro ou chave embutidos. Os três downloads públicos foram conferidos com `dist/SHA256SUMS.txt`.

Uma execução inicial do teste completo de atualização atingiu o prazo de 180 segundos. A nova execução aprovou os mesmos executáveis, sem alteração de código ou de pacotes. A [repetição independente 43049556524](https://github.com/rochamurilo/backupdesk/actions/runs/43049556524) também passou nas quatro validações. A causa do primeiro excesso de prazo não foi determinada. O teste agora captura, antes da limpeza, os textos estáticos das janelas do instalador e seus descendentes na VM de testes para diagnosticar eventual repetição; não acessa janelas no computador do usuário.

## 0.32.0 — Agendamento Após Alterar o Horário

Uma tentativa anterior, inclusive com falha, podia consumir o dia inteiro da rotina. Ao alterar o horário para mais tarde no mesmo dia, o agente reconhecia o dia como já tentado e ignorava o novo horário. A 0.32.0 registra os horários já tentados por rotina e data local. Uma mudança de 09h para 23h pode executar às 23h; consultas repetidas, reinício e retorno a um horário já tentado não geram outra cópia naquele horário. A tentativa continua sendo persistida antes de copiar; uma falha não é repetida a cada minuto e uma falha na gravação do estado não inicia o backup.

As novas tentativas guardam no histórico a data e o horário do disparo original. Assim, uma segunda cópia em outro destino, iniciada depois da meia-noite, não consome o agendamento da noite seguinte. A recuperação de estado ausente ou inválido usa esses campos. Arquivos antigos contendo apenas a data são migrados usando o histórico disponível; tentativas antigas sem horário explícito cobrem os horários até o momento em que começaram, permitindo um novo horário posterior. Um registro antigo sem histórico correspondente mantém o bloqueio conservador daquele dia.

O log local registra uma vez o fuso/hora local na inicialização e registra os horários recebidos quando a configuração muda. Não há nova gravação periódica durante a ociosidade. A inicialização Windows continua vinculada à sessão da conta instalada: bloquear a tela ou apenas desconectar o acesso remoto normalmente mantém o agente; fazer logoff encerra os processos da sessão.

Esta correção trata o disparo do agendamento. O erro de remoção de snapshots VSS é uma etapa diferente e deve ser verificado quando a rotina executar. Sem os logs do SERVIDORPB, o caso reproduzido não confirma sozinho a causa da execução específica ausente. Os atualizadores preservam as chaves, as rotinas e os horários existentes.

Validação local: 148 testes Node e a checagem Chromium passaram. Um agente real em Linux migrou o estado antigo, recebeu o novo horário, fez uma cópia criptografada, recuperou um estado inválido sem repetir o slot e restaurou o arquivo. Foram testados falha anterior, mudança para 23h no mesmo dia, retorno a um horário já tentado, reinício, mudança de data, destinos após a meia-noite e falha ao persistir. O disparo das 23h foi simulado no relógio dos testes; não foi observado no SERVIDORPB.

Validação Windows: os quatro jobs da [execução 43260028295](https://github.com/rochamurilo/backupdesk/actions/runs/43260028295) passaram. Os onze testes de agenda e persistência passaram no Windows, e os atualizadores Client e Master preservaram as chaves byte a byte e restauraram backups anteriores. A instalação, o componente VSS com arquivo bloqueado e a autenticação SMB também passaram. Os quatro pacotes foram extraídos e os arquivos de produção, Node, Restic, componentes protegidos e módulos de pré-verificação foram comparados com as fontes testadas; os atualizadores não têm cadastro ou chave embutidos.

Os três executáveis publicados da 0.32.0 foram baixados dos endereços públicos e correspondem aos hashes de `dist/SHA256SUMS.txt`.

## 0.33.0 — Prazo de Resposta do Componente VSS

O componente podia ficar bloqueado mesmo depois de o processo auxiliar VSS terminar. A espera pelo processo tinha um limite de três minutos, mas a leitura posterior de stdout/stderr não tinha prazo: um descendente que herdasse os pipes podia mantê-los abertos indefinidamente. Na [reprodução Windows 43895780373](https://github.com/rochamurilo/backupdesk/actions/runs/43895780373), a função continuou esperando por 9.411 ms apesar do prazo de processo reduzido para dois segundos no teste. Esse defeito é compatível com falha de resposta seguida de falhas de conexão; sem os logs do SERVIDORPB, não confirma sozinho a causa específica do equipamento.

A confirmação do worker passa por um arquivo temporário privado, limitado a 64 KiB, dentro da pasta protegida do registro VSS. O broker escolhe o nome aleatório; o protocolo do usuário não aceita caminhos, comandos ou scripts. O worker cria a confirmação sem sobrescrever arquivos e confirma a gravação antes de terminar. O broker exige formato, sucesso, resultado e código de saída válidos e remove o arquivo após o uso. O modo direto usado na manutenção continua retornando JSON pelo console.

O processo auxiliar continua limitado a três minutos, com até cinco segundos para concluir o cancelamento. Se o Windows ainda não tiver encerrado esse processo, outra operação VSS fica bloqueada até ele terminar, mantendo o registro de snapshots para limpeza posterior. O cliente aguarda até 195 segundos pela operação e o processo de comunicação tem limite de 240 segundos; a consulta de disponibilidade usa um prazo menor. Falta de confirmação continua sendo erro: não aprova o backup nem muda para leitura dos arquivos vivos.

O log protegido registra início, conclusão ou falha das operações e sua duração, sem registrar consultas de disponibilidade bem-sucedidas. A identificação do componente deixa de ser regravada a cada consulta. As falhas no cliente incluem a operação e, quando disponível, o estado da tarefa Windows. Nenhuma mudança foi feita para apagar snapshots de outros programas, reiniciar o serviço VSS do Windows ou substituir chaves de criptografia.

Validação local: 148 testes Node e a verificação Chromium passaram. Na [execução Windows 43897567366](https://github.com/rochamurilo/backupdesk/actions/runs/43897567366), passaram o worker encerrado com descendente vivo, prazo de operação, resultado ausente, recuperação após falha, bloqueio de outra operação enquanto a anterior estiver ativa e proteção do caminho da confirmação. Também passaram VSS como usuário comum, leitura de arquivo bloqueado, backup/restauração, proteção da tarefa e dos scripts, atualização de processos e SMB autenticado.

Validação dos pacotes: os quatro jobs da [execução Windows 43899500804](https://github.com/rochamurilo/backupdesk/actions/runs/43899500804) passaram. Um cliente conectado sem enviar solicitação continuou aberto depois do prazo de leitura, e outro cliente conseguiu consultar o componente; o teste confirmou a recuperação dessa conexão abandonada. Os atualizadores Client e Master preservaram as chaves byte a byte e restauraram backups anteriores. Os executáveis foram extraídos: os arquivos de produção, as dependências, os cinco scripts de cada componente VSS e os módulos de pré-verificação correspondem às fontes testadas. Os clientes embutidos correspondem aos pacotes gerados e os atualizadores não contêm cadastro ou chave de computador.

Os três downloads públicos da 0.33.0 foram baixados e conferidos com os hashes de `dist/SHA256SUMS.txt`.

## 0.34.0 — Progresso da Conferência e Liberação Antecipada do VSS

A primeira verificação integral e a conferência a cada cinco dias continuam usando `restic check --read-data`, com a mesma validação e sem reaproveitar cache para dispensar a leitura. A conferência relê os dados do repositório e pode demorar em rede, inclusive sem limite configurado; dois computadores no mesmo servidor compartilham a capacidade disponível. O tempo de leitura depende do volume físico armazenado, da rede, dos discos e da carga das máquinas. Quinze minutos, isoladamente, não comprovam um travamento.

A tela passa a mostrar bytes efetivamente lidos do repositório, velocidade, blocos analisados e estimativa após haver amostras suficientes. Durante o preparo ou a conclusão, mostra essas etapas; uma leitura medida como zero aparece como zero. O nome do último arquivo copiado deixa de aparecer como se fosse o arquivo em verificação. O contador de blocos vem do progresso do Restic 0.19.1 validado; os bytes são medidos no transporte local autenticado. Os limites configurados continuam aplicados às leituras, e a saída textual da conferência não é acumulada indefinidamente em memória.

Depois de copiar e validar todas as origens e remover as junctions temporárias, o motor Restic libera seus snapshots VSS antes de conferir o repositório. A conferência depende apenas dos dados já armazenados. A liberação é idempotente: o encerramento da operação não repete a limpeza. Falha ao liberar VSS ou falha de integridade continuam impedindo a aprovação, e o catálogo definitivo só é publicado após a conferência exigida. O motor anterior mantém sua limpeza ao finalizar.

Isso reduz o tempo durante o qual o snapshot temporário precisa permanecer ativo. O volume integral a conferir, a prioridade dos processos, os limites de CPU/conexões, as chaves e as rotinas permanecem preservados. Espere as conferências em andamento terminarem antes de atualizar: interromper a primeira conferência deixa a verificação integral pendente para a execução seguinte.

Validação local: 152 testes Node e a checagem Chromium passaram. Foram verificados velocidade/ETA da conferência, interpretação do contador de blocos, progresso na API com isolamento por computador, remoção do arquivo antigo da tela, preparo, conclusão, restauração e recusa de corrupção. A [validação preliminar Windows 43912481317](https://github.com/rochamurilo/backupdesk/actions/runs/43912481317) confirmou contadores reais e limpeza VSS antes da conferência, sem outra limpeza posterior; leitura de arquivo bloqueado, restauração, permissões e SMB também passaram.

Validação dos pacotes: os quatro jobs da [execução Windows 43913888992](https://github.com/rochamurilo/backupdesk/actions/runs/43913888992) passaram, incluindo instalação real, atualização Client/Master com preservação das chaves e restauração, VSS e SMB autenticado. Os executáveis foram extraídos e comparados com as fontes testadas, o Node e o Restic fixados; os clientes embutidos correspondem aos pacotes gerados e os atualizadores não contêm cadastro ou chave de computador.

Os três downloads públicos da 0.34.0 foram baixados após a publicação e conferidos com os hashes de `dist/SHA256SUMS.txt`.

## 0.35.0 — Recuperação de Bloqueio Abandonado do Restic

O código 11 do Restic significa que o repositório já está bloqueado. Uma execução interrompida, inclusive durante a conferência integral, pode deixar um bloqueio exclusivo que impede o backup seguinte. A mensagem anterior agrupava esse caso com acesso, chave e integridade, sem identificar a causa. A nova mensagem distingue bloqueio, repositório ausente (10) e chave incorreta (12). Quando o Restic informa o processo que mantém o bloqueio, a tela mostra computador e PID, sem expor senha ou credencial do transporte.

Somente após o código 11 em backup, conferência ou consulta de snapshots/arquivos, o BackupDesk executa o `restic unlock` normal e tenta novamente a mesma operação uma única vez. O próprio Restic autentica os bloqueios e decide se estão abandonados: processo local encerrado ou ausência de renovação por mais de 30 minutos, segundo a [política do Restic 0.19.1](https://github.com/restic/restic/blob/v0.19.1/internal/restic/lock.go). Um bloqueio recente de processo ativo permanece protegido; nesse caso a operação continua falhando e identifica o bloqueio. Falhas ao consultar ou remover o bloqueio também continuam sendo erros. Não há remoção forçada, desativação de bloqueio, exclusão de dados, repetição indefinida ou troca de chave. Chave incorreta, corrupção, outros erros e cancelamento não acionam essa recuperação.

Instale o atualizador correspondente ao Client ou Master já instalado, no mesmo usuário e pasta. Quando não houver outra rotina em andamento, use **Fazer Backup Agora** para tentar novamente. Não é necessário apagar a pasta do repositório nem cadastrar outra chave. A primeira conferência integral e a conferência a cada cinco dias continuam obrigatórias; remover um bloqueio abandonado não aprova uma cópia sem essas validações.

Validação local: 155 testes Node e a checagem Chromium passaram. Os novos testes usam bloqueios criptografados criados por um Restic real: interrompem uma conferência com bloqueio exclusivo, retomam backup e conferência, conferem os contadores de leitura e restauram o snapshot anterior. Também mantêm um processo realmente ativo para comprovar que seu bloqueio não é removido; chave incorreta e cancelamento continuam sendo erros distintos.

Os quatro instaladores foram extraídos: os 47 arquivos de produção de cada pacote, o Node, o Restic e os módulos de pré-verificação correspondem às fontes e dependências testadas. Os scripts VSS e os clientes embutidos também foram conferidos. Os atualizadores Client/Master não contêm cadastro ou chave de computador, e os hashes dos três executáveis públicos correspondem a `dist/SHA256SUMS.txt`.

Validação final Windows: os quatro jobs da [execução 43918856837](https://github.com/rochamurilo/backupdesk/actions/runs/43918856837) passaram. Foram confirmadas a recuperação de bloqueio abandonado em backup e conferência integral, a preservação de bloqueio de processo ativo, as mensagens para processo/chave incorreta, VSS, SMB autenticado e a instalação/atualização real de Client e Master, preservando as chaves e restaurando os backups anteriores.

Os três downloads públicos da 0.35.0 foram baixados após a publicação e conferidos com os hashes de `dist/SHA256SUMS.txt`.

## 0.36.0 — Origem em Compartilhamento de Rede

A rotina tem o seletor **Origem dos Arquivos**: **Disco Local (Snapshot VSS)**, padrão das rotinas existentes, ou **Compartilhamento de Rede (Arquivos Fechados)**. A segunda opção permite executar a cópia no Master/Client Windows que acessa os arquivos, sem instalar outro Client no servidor de origem. Usa os motores nativo ou Restic, a criptografia e as chaves já cadastradas, o destino em Preferências e o mesmo agendamento.

No modo de rede, as origens são resolvidas para caminhos UNC. Ao salvar no painel do próprio computador Windows, uma letra mapeada como `H:` é convertida para `\\servidor\compartilhamento\pasta` quando o Windows fornece esse caminho; a rotina passa a guardar o UNC. A conta/sessão do Windows que executa o BackupDesk precisa ter acesso à origem. Origem indisponível, caminho local nesse modo e destino dentro da origem continuam impedindo a cópia. Origens locais e de rede devem ficar em rotinas separadas. Clientes antigos recebem a orientação de atualização, sem executar esse modo com uma política diferente.

O VSS local continua obrigatório para a opção Disco Local. Uma origem de rede não fornece um snapshot simultâneo do servidor: mantenha os arquivos e os programas que os utilizam fechados, especialmente PST/OST e bancos de dados. A rotina usa as verificações de arquivos, metadados, criptografia e integridade de cada motor e reprova alterações detectadas durante a cópia. Registra a consistência `network-verified-file-copy` e o aviso de ausência de snapshot. A primeira conferência integral e a conferência a cada cinco dias do Restic continuam obrigatórias. Isso não equivale a backup coordenado de uma aplicação aberta.

Validação local: 157 testes Node e a checagem Chromium passaram, incluindo persistência do novo modo, preservação após mudar preferências e reiniciar, bloqueio de clientes antigos e manutenção do VSS nas rotinas locais. O seletor e a orientação de arquivos fechados foram conferidos no navegador.

A [validação preliminar Windows 43926900476](https://github.com/rochamurilo/backupdesk/actions/runs/43926900476) passou nos três jobs de fontes. O teste SMB usou autenticação real e uma unidade mapeada, conferiu a resolução para UNC e a pré-verificação sem componente VSS instalado, copiou e restaurou conteúdo criptografado pelos dois motores e recusou origem local nesse modo, destino dentro da origem e alteração do arquivo durante a rotina. A proteção das rotinas locais, o componente VSS e a recuperação de bloqueio do Restic também passaram.

Os quatro instaladores foram extraídos e comparados com as fontes finais: 47 arquivos de produção por pacote, Node e Restic fixados, scripts VSS, módulos de pré-verificação e clientes embutidos correspondem aos arquivos validados. Os atualizadores Client/Master não contêm cadastro ou chave de computador. Os hashes locais dos três executáveis de distribuição foram conferidos com `dist/SHA256SUMS.txt`.

Validação final Windows: os quatro jobs da [execução 43928800517](https://github.com/rochamurilo/backupdesk/actions/runs/43928800517) passaram, incluindo os testes de origem SMB real/drive mapeado, cópia e restauração nos dois motores, alteração da origem, VSS local, bloqueio Restic e instalação/atualização real de Client e Master. Os atualizadores preservaram as chaves e restauraram os backups anteriores.

Os três downloads públicos da 0.36.0 foram baixados após a publicação e conferidos com os hashes de `dist/SHA256SUMS.txt`.

## 0.37.0 — Confirmação da Inicialização do Componente VSS

O instalador aguardava apenas 15 segundos pela presença de `ready.json`; quando o componente demorava a iniciar, retornava “foi registrado, mas não iniciou” e acrescentava registros de backups anteriores. A reprodução Windows 43954230685 confirmou essa falha após cerca de 17 segundos ao simular uma inicialização mais lenta.

A instalação passa a aguardar até 90 segundos pela confirmação da inicialização atual. Cada registro da tarefa recebe um identificador de inicialização próprio, separado das chaves de criptografia; a confirmação deve corresponder a esse identificador, ao PID e ao horário de criação de um processo PowerShell ainda ativo. Um arquivo antigo ou um PID reutilizado não confirma a nova instalação. A publicação do estado é atômica na pasta protegida do componente.

Falhas durante a inicialização passam a registrar a fase e a mensagem desta tentativa. Se a tarefa encerrar com erro ou não ficar pronta dentro do prazo, o instalador informa o estado e o resultado do Agendador de Tarefas, sem usar mensagens antigas de backup como causa do problema. Os registros de diagnóstico são escritos na inicialização e em falhas; não foi adicionado um registro periódico de atividade.

A tarefa continua executando como SYSTEM, com acesso limitado ao usuário da instalação. O protocolo de operações, a proteção dos scripts, os prazos das operações VSS e a limpeza apenas dos snapshots pertencentes à instalação permanecem preservados. Os atualizadores Client/Master mantêm as chaves, as rotinas e os backups existentes.

Validação local: 157 testes Node e a checagem Chromium passaram. O teste de interface aguarda a atualização do histórico após a conclusão do backup antes de conferir seus detalhes de integridade.

A [validação preliminar Windows 43957127971](https://github.com/rochamurilo/backupdesk/actions/runs/43957127971) passou nos três jobs de fontes. Os testes reais do Agendador comprovaram inicialização com atraso de 20 segundos, rejeição de confirmação antiga e de PID inválido, diagnóstico atual de falha ao carregar o protocolo e reparo posterior. Também passaram a substituição atômica do estado no Windows PowerShell, reinício pelo usuário comum, proteção do componente, VSS com arquivo bloqueado, restauração e origem SMB nos dois motores.

Os quatro instaladores foram extraídos e comparados com as fontes validadas: 47 arquivos de produção por pacote, Node/Restic fixados, módulos de pré-verificação, scripts dos componentes VSS e clientes embutidos correspondem aos arquivos finais. Os atualizadores Client/Master não contêm cadastro ou chave de computador. Os hashes locais dos três executáveis de distribuição correspondem a `dist/SHA256SUMS.txt`.

Validação final Windows: os quatro jobs da [execução 43959217373](https://github.com/rochamurilo/backupdesk/actions/runs/43959217373) passaram. Foram confirmados o início lento, a confirmação atual de processo ativo, a rejeição de registro antigo/PID inválido, falha de inicialização seguida de reparo, VSS, SMB e instalação/atualização real de Client e Master. As chaves foram preservadas e os backups anteriores foram restaurados.

Os três downloads públicos da 0.37.0 foram baixados após a publicação e conferidos com os hashes de `dist/SHA256SUMS.txt`.

## Comparação acelerada por USN — versão 0.38.0

Em origens locais NTFS com VSS e criptografia, os motores nativo e Restic podem
reaproveitar SHA-256 calculados em uma execução anterior. O componente protegido
consulta o identificador e os limites do diário no snapshot que acabou de criar.
O agente comum consulta os metadados USN por arquivo, em um único processo auxiliar.
O protocolo SYSTEM confirma o diário somente a partir de um identificador de
snapshot pertencente à instalação; não aceita caminhos, scripts ou comandos do usuário.

O reaproveitamento exige a mesma identidade de volume, diário e arquivo, o mesmo
USN, tamanho e timestamps, continuidade do diário e correspondência entre o arquivo
no snapshot e o arquivo local. O diário do volume original é confirmado novamente
após a consulta, para invalidar reinícios ou descontinuidade durante a leitura.
A abertura temporária do arquivo local recusa escrita
e exclusão; se houver escritor aberto, divergência ou erro, o conteúdo do snapshot
é lido normalmente para calcular SHA-256. O cache é autenticado e criptografado pela
chave existente do computador, separado por conjunto de origens/destino. É promovido
somente após a conclusão e a limpeza VSS; falha ao gravá-lo não invalida o backup.

Primeira execução, cache ausente/corrompido, diário ausente/recriado/truncado,
permissões insuficientes, NTFS não suportado, origem SMB e plataformas sem VSS
continuam com leitura completa. Não cria nem altera o diário USN de produção.
A enumeração das pastas, verificação da base do motor nativo, leitura/cópia exigida
pelo Restic, verificações de integridade e hashes de restauração continuam existindo.
A otimização reduz a leitura preliminar dos arquivos inalterados; não elimina todas
as leituras do backup nem dispensa validação de PST/OST no Outlook.
A idade do hash não força uma releitura quando a prova USN permanece válida.
Relógio atrasado ou prova inválida exigem nova leitura. O diário
indica alterações pelo sistema de arquivos e não substitui uma auditoria periódica
do conteúdo, inclusive para detectar problemas que não gerem registros USN.

Testes: `node --test test/usn-cache.test.mjs`. A integração Windows como usuário
comum está em `windows/usn-check.mjs`, chamada pelo workflow Windows VSS. Ela exige
reaproveitamento real nos dois motores e restauração do conteúdo alterado; não basta
que a alternativa de leitura completa funcione.
