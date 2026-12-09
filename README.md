# Tommy Laucher

Launcher gráfico para o **LarpCity** — o nome e o visual são uma paródia carinhosa do Tommy Vercetti, de GTA Vice City (arte do ícone e da estampa são originais, inspiradas nas cores da camisa havaiana turquesa dele; sem uso de material da Rockstar) (build AMD e NVIDIA) no Windows. Ele fica ao lado da pasta do Larp, detecta o hardware, sugere e grava as configurações, avalia o desempenho a partir do log do Larp e pode atualizar o Larp pelas releases oficiais.

> Projeto independente, sem vínculo com o LarpCity. As versões oficiais do Larp ficam em <https://github.com/larpcity/larp/releases>. Este repositório **não contém** o Larp nem arquivos do jogo.

## Requisitos
- Windows 10/11 com Windows PowerShell 5.1 (já vem no sistema).
- O Larp já instalado (pacote FULL extraído) e a pasta do jogo configurada.

## Como usar
1. Coloque esta pasta ao lado da pasta do Larp (por exemplo `LAUCHER_LARP` e `LARP-AMD` na mesma pasta). Se o Larp estiver em outro lugar, crie o arquivo `larp-dir.txt` com o caminho dele.
2. Abra o `Tommy Laucher.lnk` (atalho com o ícone; recrie-o se mover a pasta) ou o `JOGAR.cmd`.
3. Na primeira vez, informe a pasta do jogo (a que contém `game_scarlett_master.exe`).

`JOGAR-console.cmd` abre uma versão em texto que só verifica o ambiente e abre o jogo.

## O que ele faz
- **Hardware e recomendação:** identifica GPU (NVIDIA/AMD), VRAM, RAM e CPU e sugere modo, fps, `stream_budget` e opções do menu F10.
- **Ajustes manuais:** edita o `options.ini` e as opções do menu F10 no `settings.ini` do jogo, com backup antes de gravar.
- **Otimizar:** presets de desempenho (Qualidade, Equilibrado, Desempenho, Máximo desempenho).
- **Desempenho:** lê o log do Larp (ao vivo e depois da sessão), calcula uma nota de 0 a 10 por média e 1% low contra metas ajustáveis e mostra sugestões; mantém um histórico das sessões.
- **Carregamento:** tela com etapas e barra para a compilação de pipelines/shaders (a partir de 12 GB de RAM), com perfil de compilação por quantidade de RAM.
- **Atualização:** consulta as releases do Larp, baixa o pacote UPDATE, confere o SHA-256, faz backup dos arquivos substituídos e aplica.
- **Verificações:** arquivos do jogo, hash do `larp.exe`, FSR/DLSS, save, cache, último log e controle (XInput).
- **Builds e fontes:** cadastre vários pares **port + build** (port = pasta do Larp, com o link dos releases do GitHub; build = pasta do jogo instalado, o INSTALL; mais um log opcional) em `builds.json`, escolha qual executar ao lado do JOGAR (a atualização, o log e o histórico passam a ser os daquele port) e veja, em "Fontes da análise", de quais arquivos, links e dados do Windows saem as verificações e a nota. O tipo da build (AMD/NVIDIA, versão, canal) é detectado pelo `BUILD.txt` e por `bin\fsr`/`bin\dlss`.
- **Tema:** visual Tommy (cores e estampa de palmeiras da camisa havaiana turquesa do Tommy Vercetti), nos modos claro e escuro.

## Segurança e dados
- Saves, cache, `data\`, `options.ini` e `game-dir.txt` do Larp não são sobrescritos na atualização.
- Backups ficam em `backups\` (não versionado). Sessões analisadas ficam em `sessions\` (uma subpasta por build extra; não versionado). `builds.json` guarda caminhos locais e também não é versionado.
- A atualização só roda com o jogo fechado e só aplica o arquivo se o SHA-256 informado pelo GitHub conferir.

## Estado do projeto
Em desenvolvimento. Parte NVIDIA (`nv-profile`, variáveis de shader) foi implementada sem teste em hardware NVIDIA. Os valores dos perfis de compilação por RAM são estimativas.