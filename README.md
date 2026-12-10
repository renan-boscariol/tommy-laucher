# Tommy Laucher

Launcher gráfico para Windows (builds AMD e NVIDIA). Ele fica ao lado da pasta do programa, detecta o hardware, sugere e grava as configurações, avalia o desempenho a partir do log e pode atualizar o programa pelas releases oficiais.

> Projeto independente. Este repositório **não contém** o programa nem arquivos do jogo.

## Requisitos
- Windows 10/11 com Windows PowerShell 5.1 (já vem no sistema).
- O programa já instalado (pacote FULL extraído) e a pasta do jogo configurada.

## Como usar
1. Coloque esta pasta ao lado da pasta do programa. Se ele estiver em outro lugar, informe o caminho dele ao launcher.
2. Abra o `Tommy Laucher.lnk` (atalho com o ícone; recrie-o se mover a pasta) ou o `JOGAR.cmd`.
3. Na primeira vez, informe a pasta do jogo instalado.

`JOGAR-console.cmd` abre uma versão em texto que só verifica o ambiente e abre o jogo.

## O que ele faz
- **Hardware e recomendação:** identifica GPU (NVIDIA/AMD), VRAM, RAM e CPU e sugere modo, fps, `stream_budget` e opções do menu F10.
- **Ajustes manuais:** edita o `options.ini` e as opções do menu F10 no `settings.ini`, com backup antes de gravar.
- **Otimizar:** presets de desempenho (Qualidade, Equilibrado, Desempenho, Máximo desempenho).
- **Desempenho:** lê o log (ao vivo e depois da sessão), calcula uma nota de 0 a 10 por média e 1% low contra metas ajustáveis e mostra sugestões; mantém um histórico das sessões.
- **Carregamento:** tela com etapas e barra para a compilação de pipelines/shaders (a partir de 12 GB de RAM), com perfil de compilação por quantidade de RAM.
- **Atualização:** consulta as releases, baixa o pacote UPDATE, confere o SHA-256, faz backup dos arquivos substituídos e aplica.
- **Verificações:** arquivos do jogo, hash do executável, FSR/DLSS, save, cache, último log e controle (XInput).
- **Builds e fontes:** cadastre vários pares **port + build** (port = pasta do programa, com o link dos releases do GitHub; build = pasta do jogo instalado; mais um log opcional) em `builds.json`, escolha qual executar ao lado do JOGAR (a atualização, o log e o histórico passam a ser os daquele port) e veja, em "Fontes da análise", de quais arquivos, links e dados do Windows saem as verificações e a nota. O tipo da build (AMD/NVIDIA, versão, canal) é detectado pelo `BUILD.txt` e por `bin\fsr`/`bin\dlss`.
- **Tema:** visual próprio em turquesa com estampa de palmeiras, nos modos claro e escuro (arte do ícone e da estampa originais).

## Segurança e dados
- Saves, cache, `data\`, `options.ini` e `game-dir.txt` não são sobrescritos na atualização.
- Backups ficam em `backups\` (não versionado). Sessões analisadas ficam em `sessions\` (uma subpasta por build extra; não versionado). `builds.json` guarda caminhos locais e também não é versionado.
- A atualização só roda com o jogo fechado e só aplica o arquivo se o SHA-256 informado pelo GitHub conferir.

## Estado do projeto
Em desenvolvimento. Parte NVIDIA (`nv-profile`, variáveis de shader) foi implementada sem teste em hardware NVIDIA. Os valores dos perfis de compilação por RAM são estimativas.
