# Tommy Laucher para Linux

Versão para Linux do launcher. Segue a mesma lógica da versão Windows: scripts em texto, **sem binário**; não há executável para gerar nem distribuir.

> Projeto independente. Este repositório **não contém** o programa nem arquivos do jogo.
> **Estado:** primeira versão, testada só na lógica (testes automáticos) e na abertura da janela. Ainda não foi testada rodando o jogo em uma máquina Linux.

## Requisitos
- Python 3.8 ou mais novo com Tkinter (`python3-tk` no Debian/Ubuntu, `python3-tkinter` no Fedora, `tk` no Arch). Nada mais para instalar.
- O programa (pacote FULL, com o executável em `bin/`) e o jogo instalado, em pastas acessíveis pelo Linux.
- Um executor para o executável do programa, que é do Windows:
  - **Proton** (recomendado, por exemplo Proton-GE em `~/.steam/steam/compatibilitytools.d/`), ou
  - **Wine** (precisa de vkd3d-proton no prefixo para D3D12).
- Drivers Vulkan da sua GPU (Mesa/RADV para AMD, driver proprietário para NVIDIA).

## Como usar
1. `./JOGAR.sh` (ou `./JOGAR.sh --port /caminho/do/port`). Opcional: `./install-menu.sh` cria a entrada no menu de aplicativos.
2. Aba **Instalações**: informe a pasta do PORT (onde está a pasta `bin/`) e a pasta do JOGO (onde o jogo está instalado).
3. Aba **Executor**: escolha o Proton ou o Wine detectado e o prefixo. Na primeira execução com Proton, o prefixo é criado sozinho.
4. Aba **Início**: escolha Series S ou X e clique em **JOGAR**.

## O que tem
- **Início:** hardware (GPU, VRAM, CPU, RAM, controle), faixa recomendada, resumo de erros e avisos, escolha Series S/X e **JOGAR** (com backup do save antes).
- **Gráficos:** `options.ini` (fps, `stream_budget`, versão do FSR frame generation), com validação e backup `.bak`, e "Aplicar configuração recomendada" pela VRAM.
- **Desempenho:** último fps médio, problemas citados no log (device lost, falta de memória) e o final do log, atualizado enquanto joga.
- **Diagnóstico:** verificações por grupo (Jogo, Executor, Hardware, Opções, Sessão), filtro "Só problemas", cópia do relatório e medição do cache de shaders.
- **Instalações:** várias combinações port + jogo. O `builds.json` tem o mesmo formato da versão Windows.
- **Executor:** Proton/Wine/prefixo, `gamemoderun` opcional e `user.env` (variáveis extras) lido do PORT como no Windows.

## O que não tem (ainda)
Menu F10 (`settings.ini`) editado pelo launcher, nota 0 a 10 e histórico de sessões, atualização pelas releases, tela de carregamento de shaders, perfil NVIDIA (`nv-profile`) e temas. O `nv-profile` e a exclusão do Defender são coisas de Windows e não se aplicam.

## Como o jogo é aberto
O launcher repete o que o iniciador do Windows faz: define as variáveis de ambiente do programa (com caminhos `Z:\...`, como o Wine/Proton enxergam o disco do Linux), lê o `user.env` e roda o executável do programa com o jogo e as opções pelo Proton (`proton run`) ou Wine. O log fica em `logs/play.log` dentro do PORT.

## Dados e arquivos
`launcher.json`, `builds.json` e `backups/` ficam em `~/.config/tommy-laucher/` (fora do repositório). Rodar os testes: `python3 -m unittest test_core`.
