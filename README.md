# Recibo Inteligente

Aplicativo de emissão de recibos com geração de PDF via navegador headless. Interface em abas, numeração automática anual, e cópia com marca d’água.

## Requisitos

- Windows 7+
- Microsoft Edge ou Google Chrome instalados (para gerar PDF em modo headless)
- (Opcional, para editar o código) AutoIt v3

## Instalação / Execução

- Execute `recibo.au3` no AutoIt ou use o executável gerado se disponível.
- A primeira execução cria a pasta `configurações/` e os arquivos de configuração.

## Abas

- RECIBOS
  - Número: preenchido automaticamente no formato `AAAA-####`. Padrão somente leitura.
  - Valor (R$): valor do recibo; aceita `,` ou `.`.
  - Cliente, Descrição, Forma de pagamento, Cidade/UF.
  - Data: seletor único de data.
  - Empresa, CPF/CNPJ, CEP, Endereço: preenchidos a partir das Configurações e bloqueados na tela principal.
  - Adicionar marca d’água com nome da empresa: aplica o nome como watermark no PDF.
  - Gerar Recibo: cria um HTML temporário e exporta para PDF na pasta configurada.

- CONFIGURAÇÕES
  - Empresa, CPF/CNPJ (com “Buscar CNPJ”), CEP (com “Buscar CEP”), Cidade/UF, Endereço.
  - Logo: imagem usada no PDF (altura 36px).
  - Pasta Recibos: destino dos PDFs.
  - Marca d’água padrão: ativa watermark por padrão.
  - Permitir alterar número manualmente: libera edição do campo Número na aba RECIBOS.
  - Salvar: persiste em `configurações/config.data` e reflete na UI imediatamente.

- EMITIDOS
  - Lista os PDFs da pasta configurada (Nome, Data, Tamanho).
  - Atualizar: recarrega a lista. Abrir: abre o PDF selecionado.

- SOBRE
  - Renderiza um HTML responsivo com logo, título, subtítulo e itens.
  - O conteúdo é controlado por variáveis globais no código:
    - `gAboutImageUrl` (ex.: `https://i.imgur.com/LItUiq4.png` — remover `[/img]`).
    - `gAboutTitle`, `gAboutSubtitle`, `gAboutBullet1`, `gAboutBullet3`,
      `gAboutVersion`, `gAboutCopyright`.
  - Botão “Verificar atualizações”: consulta o GitHub Releases e avisa se há nova versão.

## Geração de PDF

- O sistema localiza Edge/Chrome automaticamente e executa em modo headless:
  - `--headless=new --print-to-pdf --print-to-pdf-no-header`
- Nome do arquivo: `recibo_<NUMERO>_<CLIENTE>_<YYYY-MM-DD>.pdf` (com sanitização).

## Numeração Automática

- Uso anual `AAAA-####`:
  - Persiste em `configurações/config.data` (`app.last_year` e `app.last_seq`).
  - Ao virar o ano, reinicia em `AAAA-0001`.
  - Também tenta inferir a sequência a partir dos PDFs existentes, se necessário.

## Atualização de Versão

- Variável `gGithubRepo` (formato `owner/repo`) define o repositório de releases.
- A versão atual é lida de `gAboutVersion` (padrão `vX.Y.Z`).
- O botão em SOBRE consulta `https://api.github.com/repos/<repo>/releases/latest`.

## Pastas e Arquivos

- `configurações/config.data` e `configurações/app.ini`: preferências persistentes.
- `recibos gerados/`: PDFs emitidos (pasta pode ser alterada nas Configurações).
- `.gitignore` ignora PDFs gerados, arquivos de configuração e `logo.png`.

## Observações

- Nunca comite arquivos com dados sensíveis (chaves, senhas, etc.).
- O app usa serviços públicos (CNPJ e ViaCEP) quando acionados; requer internet.

---

RL STUDIO — © 2025–2026. Todos os direitos reservados.
