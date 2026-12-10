# Tommy Laucher

Launcher gráfico para Windows (builds AMD e NVIDIA). Há também uma [versão para Linux](#versão-para-linux) (experimental, não testada). Ele fica ao lado da pasta do programa, detecta o hardware, sugere e grava as configurações, avalia o desempenho a partir do log e pode atualizar o programa pelas releases oficiais.

> Projeto independente. Este repositório **não contém** o programa nem arquivos do jogo.

## Capturas de tela

<p align="center">
  <img src="docs/screenshots/inicio.png" alt="Início: status do PC, perfis de qualidade e última sessão (tema escuro)" width="760">
</p>

| | |
|---|---|
| ![Gráficos: ajustes básicos, estado detectado e configuração efetiva](docs/screenshots/graficos.png) | ![Gráficos: opções do menu F10 com busca, filtros e impacto estimado em fps](docs/screenshots/graficos-f10.png) |
| **Gráficos · Básico:** modo, fps, stream budget, estado detectado e a configuração que será gravada. | **Gráficos · Jogo (F10):** busca, filtros, destaque das opções alteradas e impacto estimado em fps. |
| ![Desempenho: nota, metas, sugestões e histórico de sessões](docs/screenshots/desempenho.png) | ![Início no tema claro](docs/screenshots/inicio-claro.png) |
| **Desempenho:** nota de 0 a 10, metas de fps, sugestões que podem ser aplicadas e histórico com gráfico. | **Tema claro:** o mesmo layout, com paleta própria. |

## Requisitos
- Windows 10/11 com Windows PowerShell 5.1 (já vem no sistema).
- O programa já instalado (pacote FULL extraído) e a pasta do jogo configurada.

## Como usar
1. Coloque esta pasta ao lado da pasta do programa. Se ele estiver em outro lugar, informe o caminho dele ao launcher.
2. Abra o `Tommy Laucher.exe` (veja "Executável" abaixo), o `Tommy Laucher.lnk` (atalho com o ícone; recrie-o se mover a pasta) ou o `JOGAR.cmd`.
3. Na primeira vez, informe a pasta do jogo instalado.

`JOGAR-console.cmd` abre uma versão em texto que só verifica o ambiente e abre o jogo.

## O que ele faz
O launcher tem cinco abas na lateral e, ao lado do **JOGAR**, a escolha do port e o botão **Salvar alterações**.

**Início**
- Identifica GPU (NVIDIA/AMD), VRAM, RAM, CPU, driver e controle, e resume se o PC está pronto para jogar. Os chips de status e o botão "Resolver avisos" levam direto ao Diagnóstico.
- Quatro perfis de qualidade (Qualidade, Equilibrado, Desempenho, Máximo desempenho), com sugestão baseada na última sessão e marcação do perfil ativo.
- Cartão da última sessão: nota de 0 a 10 e se a média e o 1% low atingiram as metas.

**Gráficos**
- **Básico:** modo de console, fps, `stream_budget`, ícones dos botões e ajustes específicos da GPU (versão do FSR frame generation na AMD; perfil `nv-profile` e perfil de shaders na NVIDIA). Mostra o estado detectado (placa, driver, FSR/DLSS no pacote, controle) e a configuração efetiva que será gravada.
- **Jogo (F10)** e **Avançado:** as opções do menu F10 e as demais do `settings.ini`, com descrições em português. Têm busca com contador, filtros (Todos, Alterados, Não testados), destaque das opções diferentes do recomendado, "Restaurar tudo ao recomendado" e uma estimativa do impacto de cada opção no fps (feita pelo nome da opção, não medida).
- O `options.ini` e o `settings.ini` são gravados com backup antes.

**Desempenho**
- Lê o log (ao vivo e depois da sessão) e calcula uma nota de 0 a 10 por média e 1% low contra metas ajustáveis, com a memória de vídeo, os shaders e as falhas entrando na nota.
- Mostra se cada meta foi atingida e dá sugestões com o que melhora e o que custa; cada uma pode ser aplicada, ou todas as de fps e estabilidade de uma vez.
- Mantém o histórico das sessões, com um gráfico de fps contra a meta.

**Diagnóstico**
- Verificações agrupadas por categoria (Jogo, Hardware, Controle, Sessão e Dicas), com erros e avisos primeiro: arquivos do jogo, hash do executável, FSR/DLSS, `stream_budget`, save, cache, último log e controle (XInput).
- Itens com problema têm um botão de ação (por exemplo instalar o SDL3, atualizar ou trocar a pasta), além do filtro "Só problemas", de "Reverificar" e de "Copiar relatório".

**Instalações**
- Cadastre vários pares **port + build** (port = pasta do programa, com o link dos releases do GitHub; build = pasta do jogo instalado; mais um log opcional) em `builds.json` e escolha qual executar ao lado do JOGAR. A atualização, o log e o histórico passam a ser os daquele port. O tipo da build (AMD/NVIDIA, versão, canal) é detectado pelo `BUILD.txt` e por `bin\fsr`/`bin\dlss`.
- Link dos releases e log ficam em "Avançado", recolhido por padrão.
- "Fontes da análise" mostra de quais arquivos, links e dados do Windows saem as verificações e a nota.

**Outros recursos**
- **Carregamento:** tela com etapas e barra para a compilação de pipelines/shaders (a partir de 12 GB de RAM), com perfil de compilação por quantidade de RAM.
- **Atualização:** consulta as releases, baixa o pacote UPDATE, confere o SHA-256, faz backup dos arquivos substituídos e aplica.
- **Tema:** visual próprio em turquesa com estampa de palmeiras, nos modos claro e escuro e com três paletas (arte do ícone e da estampa originais).

## Executável
O `Tommy Laucher.exe` é só um iniciador pequeno: ele abre o `launcher-gui.ps1` que fica **ao lado dele**, sem janela de console, e avisa se o launcher fechar com erro ao abrir. O programa continua sendo o script, em texto, e pode ser editado normalmente.
- Para gerar o `.exe`, dê duplo clique em `toolsuild-exe.cmd`. Ele usa o compilador C# que já vem no Windows (.NET Framework 4), sem instalar nada.
- Mantenha o `.exe` na mesma pasta do `launcher-gui.ps1` e da pasta `assets\`.
- O `.exe` não é versionado no repositório; para distribuir, anexe-o a uma Release do GitHub.
- O arquivo **não tem assinatura digital** (Authenticode), então o Windows SmartScreen pode avisar na primeira execução. Os dados de autoria (produto, empresa e copyright) estão gravados nas propriedades do arquivo.
- O `.exe` é só do Windows. Para Linux, veja a seção abaixo.

## Versão para Linux

Versão **experimental e não testada em máquina Linux**: a lógica tem testes automáticos e a janela abre, mas a execução real do jogo ainda não foi verificada. É um launcher em Python/Tkinter, sem binário, que abre o programa pelo Proton ou pelo Wine, edita o `options.ini`, faz diagnóstico e lê o log. Não tem ainda o menu F10, a nota de desempenho, a atualização automática nem os temas.

- Download: pacote `tommy-laucher-linux-*.tar.gz` na [release v1.1.0](https://github.com/Tommy-Vice/tommy-laucher/releases/tag/v1.1.0) (pré-lançamento), ou a pasta [`linux/`](linux/) deste repositório.
- Requisitos, uso e limitações: [`linux/README.md`](linux/README.md).

## Segurança e dados
- Saves, cache, `data\`, `options.ini` e `game-dir.txt` não são sobrescritos na atualização.
- Backups ficam em `backups\` (não versionado). Sessões analisadas ficam em `sessions\` (uma subpasta por build extra; não versionado). `builds.json` guarda caminhos locais e também não é versionado.
- A atualização só roda com o jogo fechado e só aplica o arquivo se o SHA-256 informado pelo GitHub conferir.

## Estado do projeto
Em desenvolvimento. Parte NVIDIA (`nv-profile`, variáveis de shader) foi implementada sem teste em hardware NVIDIA. Os valores dos perfis de compilação por RAM são estimativas.

## Licença e autoria
Copyright (c) 2026 **TOMMY-LAUCHER DEV**. Distribuído sob a [licença MIT](LICENSE): você pode usar, copiar, alterar e redistribuir, mantendo o aviso de copyright e a licença. O software é fornecido "como está", sem garantias.
