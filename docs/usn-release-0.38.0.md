# BackupDesk 0.38.0 — USN e recuperação VSS integrados

Esta versão reúne o cache USN dos motores nativo/Restic, as correções de comunicação e inicialização VSS da 0.37.1 e a leitura em fluxo dos catálogos Restic grandes.

## O que acelera

A primeira execução lê o conteúdo e cria um cache cifrado e autenticado. Nas seguintes, um hash só é reutilizado quando a identidade NTFS do volume/arquivo, USN, tamanho e timestamps coincidem, o diário permanece contínuo e o arquivo do snapshot corresponde ao arquivo local aberto temporariamente sem permitir escrita/exclusão. A continuidade do diário é confirmada de novo após consultar os arquivos.

O hash não expira apenas pela passagem de cinco dias. Mudança de conteúdo mesmo com tamanho/data preservados, escritor aberto, cache ausente ou danificado, diário reiniciado/truncado, volume diferente e falha de consulta voltam ao SHA-256. O cache só é promovido depois de concluir o backup e a limpeza VSS. A produção não cria nem altera o diário NTFS.

A interface apresenta `Consultando alterações NTFS (USN)` com o progresso em arquivos. Os manifestos cifrados registram `comparison.method`, arquivos/bytes reutilizados e arquivos lidos por hash.

## Verificação do repositório Restic

A primeira auditoria de um repositório sem estado válido continua integral. Depois, a primeira rotina de cada dia UTC verifica uma das 30 partições determinísticas de packs (`check --read-data-subset=N/30`). A próxima auditoria avança uma partição; dias sem execução não pulam partes. As demais rotinas do mesmo repositório no dia não repetem a auditoria. O ciclo exige 30 dias com execuções bem-sucedidas; não equivale a uma auditoria integral diária. Os novos packs entram na partição correspondente.

O estado fica cifrado por repositório, registra a última auditoria integral separadamente e só avança depois do sucesso. Estado inválido, repositório diferente ou relógio incompatível exigem auditoria integral. Corrupção continua reprovando a auditoria; restaurações continuam conferindo o SHA-256 de todo arquivo restaurado. Uma corrupção fora da partição atual pode ser detectada somente em uma auditoria posterior ou ao ler/restaurar o objeto.

## Limites e instalação

USN exige origem local NTFS, VSS e diário disponível. Uma pasta UNC/SMB acessada remotamente não fornece o diário do servidor. Para aproveitar USN, execute o agente no servidor que possui a origem local; o destino pode continuar em rede. A enumeração de diretórios continua existindo. O motor nativo ainda verifica sua base completa, e o Restic mantém as leituras necessárias ao seu próprio backup. Portanto, isto reduz a comparação preliminar de conteúdo, sem prometer eliminar todas as leituras ou tempo constante.

Atualize Master e Clients para 0.38.0 com seus pacotes correspondentes, na conta e pasta originais. Os atualizadores preservam chaves, rotinas, preferências e o acesso aos backups anteriores. A instalação do componente protegido exige a elevação habitual. O código não reinicia serviços globais nem remove snapshots de outras ferramentas.

## Evidência de validação

O componente integrado passou nos três jobs Windows da [execução 46696256571](https://github.com/rochamurilo/backupdesk/actions/runs/46696256571), em Windows Server 2022 e Windows 2025. O teste nativo roda sob usuário comum, exige reuso de 2/2 hashes na segunda execução, força rehash após alteração com tamanho e timestamp em nanossegundos preservados e restaura o conteúdo novo nos motores nativo e Restic. Inclui escritor aberto, hardlinks, renomeação e exclusão. Os fluxos Chromium também passaram.

Os quatro pacotes 0.38.0 foram extraídos e comparados às fontes: 62 arquivos conferidos por pacote e sete scripts do componente protegido idênticos aos arquivos de produção. O manifesto SHA-256 acompanha os executáveis na branch de distribuição.

O teste de escala `node --max-old-space-size=4096 checks/usn-large-cache.mjs` usa 258.000 caminhos longos. Reproduziu o descarte do cache pelo antigo limite de 128 MiB; com o teto de 512 MiB, gravou e recarregou um cache cifrado de 161.188.380 bytes, reutilizando hashes do início e do fim do catálogo. Esse é um teste do cache, não um benchmark de backup de 1 TB. Os testes de invalidação USN foram repetidos após esse ajuste e passaram.
