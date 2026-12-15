# KINGRAF Soluções: documentação técnica

Documento de passagem do app para a equipe de TI da Kingraf. Descreve o que o
sistema faz, como ele é montado, onde cada coisa roda e como manter.

- **Produção:** https://www.kingrafsolucoes.site
- **Código:** GitHub `danielkingraf-ux/kingraf-solu-e`, branch `main`
- **Responsável até a passagem:** Daniel Gonçalves de Oliveira (danoliads@gmail.com)

---

## 1. Visão geral

App web interno da gráfica, usado no escritório e no chão de fábrica (PC das
máquinas, celulares e leitores de código de barras). Tem 4 módulos, escolhidos
na tela inicial depois do login:

| Módulo | Para que serve | Pasta |
|---|---|---|
| **Controle de Revisão** (Qualidade) | Registrar revisões de qualidade por OP: quantidade revisada/aprovada (em unidades ou caixas), desvios, setores, operadores, revisores, tempos. Dashboard e relatórios. | `src/pages/Quality/` |
| **Controle de Caixas** (Produção) | Registro de caixas produzidas, estoque, tamanhos de caixa, usuários. | `src/pages/Production/` |
| **Emissão de Etiquetas** | Etiqueta de caixa (8 por folha A4), etiqueta de palete (1 por folha A4, com QR e código de barras) e etiqueta de informação livre (8 por folha). Gera lote e laudo por OP. | `src/pages/Labels/` |
| **Rastreio de Palete** | Acompanha cada palete pelos setores (impressão → corte e vinco → destaque → colagem → expedição), com ficha, bipagem, fechamento da OP, painel por OP e liberação por supervisor. | `src/pages/Rastreio/` |

Não há servidor próprio: o app é um site estático (React) que fala direto com o
**Supabase** (Postgres + autenticação). As regras de negócio que não podem ser
burladas estão **no banco** (funções, gatilhos e RLS), não só na tela.

```
Navegador / celular (PWA)
        │  HTTPS
        ├── Cloudflare ...... serve o site estático (dist/), Worker com assets
        └── Supabase ...... login, banco Postgres, funções RPC
```

---

## 2. Tecnologias

| Camada | Ferramenta |
|---|---|
| Interface | React 19 + TypeScript 5.9, empacotado com Vite 7 |
| PWA (instalável, funciona como app no celular) | vite-plugin-pwa (Workbox) |
| Banco, login, regras | Supabase (Postgres, Auth, RLS, funções `SECURITY DEFINER`) |
| Hospedagem | Cloudflare Workers, só arquivos estáticos (`npm run deploy`) |
| Leitura de código pela câmera | `@zxing/browser` |
| Geração de códigos | `qrcode` (QR) e `jsbarcode` (CODE128) |
| Gráficos | `recharts` |
| Ícones | `lucide-react` |
| Fotos do iPhone (HEIC) | `heic2any` |

Não há roteador de URL: a navegação entre telas é um estado dentro de
`src/App.tsx` (`selectedModule`). Os únicos parâmetros de URL usados são
`?bipar=CODIGO` e `?estacao=SIGLA`, que abrem direto a Bipagem.

---

## 3. Rodar no computador (desenvolvimento)

Pré-requisitos: Node.js 20 ou mais novo e Git.

```bash
git clone https://github.com/danielkingraf-ux/kingraf-solu-e.git
cd kingraf-solu-e
npm install
```

Criar o arquivo `.env` na raiz (ele **não** vai para o Git):

```
VITE_SUPABASE_URL=https://<ref-do-projeto>.supabase.co
VITE_SUPABASE_ANON_KEY=<chave anon/publishable do projeto>
```

Os dois valores ficam no painel do Supabase em *Project Settings → API*. A
chave `anon` é pública por natureza (vai para o navegador); a segurança vem do
RLS e das funções do banco. **Nunca** coloque a chave `service_role` no app.

| Comando | O que faz |
|---|---|
| `npm run dev` | Sobe em http://localhost:8080 |
| `npm run build` | Confere os tipos (`tsc -b`) e gera `dist/` |
| `npm run preview` | Serve o `dist/` gerado, para testar o build |
| `npm run lint` | ESLint |

Atenção: o ambiente local usa **o mesmo banco da produção** (não existe banco
de homologação). Teste com cuidado, de preferência com OPs de teste, e apague
depois (ver `scripts/`).

---

## 4. Publicação (deploy)

- Hospedado na **Cloudflare**, Worker `kingraf` só com arquivos estáticos
  (https://kingraf.danoliads.workers.dev). Configuração em `wrangler.jsonc`.
  Push no GitHub **não** publica: publique com `npm run deploy` (precisa do
  `wrangler login` feito na máquina).
- O build usa o `.env` da máquina que publica: `VITE_SUPABASE_URL` e
  `VITE_SUPABASE_ANON_KEY` entram no código na hora do build.
- Rotas desconhecidas caem em `index.html` (`not_found_handling` no `wrangler.jsonc`).
  `public/_headers` serve `sw.js`, `index.html` e `manifest.webmanifest` sem cache.

### Versão e atualização automática

- O rodapé do menu mostra a data/hora do build (`__VERSAO_APP__`, definido em
  `vite.config.ts`). É a forma rápida de saber se um PC ou celular está com a
  versão nova.
- `src/atualizacao.ts` procura versão nova quando o app volta para a frente,
  quando a janela ganha foco e a cada 10 minutos, e recarrega sozinho. Não
  recarrega enquanto há um campo com foco (alguém digitando).
- Se um aparelho estiver preso numa versão antiga: fechar e abrir o app. No
  iPhone, em último caso, apagar o ícone da tela inicial e adicionar de novo.

### Rollback

No Cloudflare, *Workers & Pages → kingraf → Deployments* → versão anterior → *Rollback*, ou `npx wrangler rollback`.
Ou `git revert` do commit e push. Lembre que migrations de banco **não voltam
sozinhas** com o rollback do site.

---

## 5. Banco de dados (Supabase)

### Contas e acesso

- O projeto Supabase está na conta do Daniel. Na passagem, convidar a TI como
  membro da organização (*Organization → Team*) ou transferir o projeto.
- Idem para a Cloudflare (Worker `kingraf`) e o GitHub (repositório).

### Migrations

- Ficam em `supabase/migrations/`, com a data no nome, e **são aplicadas à mão
  no SQL Editor do Supabase**, na ordem do nome do arquivo. Não há Supabase
  CLI configurado.
- Todas as migrations da pasta já estão aplicadas em produção (a última é
  `20260927_etiqueta_escolha_bipagem.sql`).
- Regra de trabalho: nova mudança de banco = novo arquivo de migration,
  idempotente (`IF NOT EXISTS`, `CREATE OR REPLACE`), aplicado **antes** do push
  do front que depende dele.
- `supabase_schema_producao.sql` é o esquema inicial das tabelas de produção
  (histórico; as migrations são a fonte de verdade).

### Prefixos das tabelas

| Prefixo | Módulo |
|---|---|
| `qual_*` | Qualidade (revisões, desvios, setores, máquinas, operadores, revisores) |
| `prod_*` e `producao_caixas` | Produção e etiquetas (caixas, estoque, tamanhos, usuários, lotes, laudos, etiquetas) |
| `rast_*` | Rastreio de palete |

### Tabelas principais

**Qualidade**
- `qual_revisoes`: uma revisão. `quantidade_*` sempre em **unidades** (os
  relatórios somam isso). Se a contagem foi em caixas, também guarda
  `unidade_contagem`, `quantidade_por_caixa`, `caixas_revisadas`, `caixas_aprovadas`.
- `qual_revisao_desvios`, `qual_revisao_setores`, `qual_revisao_operadores`,
  `qual_revisao_revisores`, `qual_revisao_tempos`: detalhes da revisão.
- Cadastros: `qual_tipos_desvios`, `qual_setores`, `qual_maquinas`,
  `qual_operadores`, `qual_revisores`.

**Produção e etiquetas**
- `producao_caixas`, `prod_estoque`, `prod_tamanhos`, `prod_usuarios` (inclui o
  campo `perfil` do usuário).
- `prod_op_lote`, `prod_op_laudo`, `prod_contadores`: numeração sequencial de
  lote e laudo por OP (funções `prod_lote_da_op`, `prod_novo_laudo`,
  `prod_proximo_numero`).
- `prod_etiquetas_caixa`: etiquetas de caixa emitidas.
- `prod_etiquetas_historico`: todas as etiquetas de palete e de informação.
  Dados específicos ficam em `info_extra` (JSON): `paleteNumero`,
  `escolhaNumero`, `codigoPalete`, `caixaInicio`/`caixaFim`, `operador`
  (aparece como "Emissor") etc.
- `prod_op_palete_plano`: plano de embalagem por OP (quantidade, caixas por
  palete, unidades por caixa), para o 2º palete abrir preenchido.
- `prod_etiqueta_recebimentos`: bipagem da etiqueta de palete na expedição.

**Rastreio**
- `rast_ops`, `rast_op_roteiro`, `rast_op_produtos`: OP importada do XML do
  Metrics, roteiro de setores e produtos/modelos.
- `rast_paletes`, `rast_palete_eventos`, `rast_alocacoes`, `rast_etiquetas`:
  paletes, movimentos (bipagens), de quais paletes cada um veio, fichas.
- `rast_setores` (siglas IMP, MET, HOT, VRN, REL, CV, DST, COL, TER, EXP; com
  horas de cura e palavras-chave para reconhecer o setor no XML),
  `rast_maquinas`, `rast_unidades`.
- `rast_operadores`: matrícula, nome e **papel** (`operador`, `lider`,
  `supervisor`).
- `rast_clientes`: nome do cliente por ID (o XML só traz o código).
- `rast_liberacoes`: liberações de supervisor (emissão acima do previsto).
- `rast_op_encerramentos`: OPs encerradas.

### Funções (RPC) chamadas pelo app

| Função | Uso |
|---|---|
| `rast_importar_op` | Importa OP do XML (só administrador) |
| `rast_criar_paletes`, `rast_bipar_palete`, `rast_cancelar_palete`, `rast_reimprimir_etiqueta`, `rast_retorno_terceiros` | Ciclo do palete no rastreio |
| `rast_bipar_etiqueta_palete` | Bipagem da etiqueta de palete (`OP-PAL-001`) na expedição |
| `rast_rastro` | Histórico/origem de um palete |
| `rast_fechamento_op` | Números de fechamento por setor |
| `rast_painel_ops` | Dados do Painel por OP |
| `rast_liberar` | Grava liberação de supervisor |
| `rast_encerrar_op`, `rast_reabrir_op` | Encerrar/reabrir OP |
| `rast_eh_admin` | A conta logada é administradora? |
| `prod_lote_da_op`, `prod_novo_laudo`, `prod_dados_da_op` | Lote, laudo e dados da OP nas etiquetas |

### Travas no banco (gatilhos)

- `trg_prod_trava_etiqueta_palete`, `trg_prod_trava_etiqueta_caixa`,
  `trg_rast_trava_palete_novo`: recusam emissão **mais de 10% acima** do
  previsto da OP se não houver liberação recente de supervisor em
  `rast_liberacoes`.
- `trg_prod_palete_plano_normaliza`: normaliza o número da OP no plano.

### Segurança

- Login por e-mail e senha (Supabase Auth). Contas são criadas no painel do
  Supabase (*Authentication → Users*).
- **Perfil** da conta (função `rast_perfil`): vem de `user_metadata.profile`
  ou `perfil` do usuário, ou do `perfil` em `prod_usuarios`. Sem nada, é
  `Operador`.
- **Administrador** = perfil `Administrador` ou `Supervisor`. Só ele vê
  Painel por OP, Importar OP e Operadores e setores, e só ele grava nos
  cadastros do rastreio (RLS).
- O PC de cada máquina entra com uma **conta de operação**; a pessoa se
  identifica pela **matrícula** (`rast_operadores`), digitada ou bipada.
- Supervisores com matrícula para liberar: Daniel (2830), Paulo (134679),
  Susi (794613).

---

## 6. Regras de negócio importantes

1. **Número da OP é texto.** OP de reimpressão, como `20363_01`, é uma OP
   separada, com XML próprio. O app aceita dígitos e `_` (`limparNumeroOp`).
2. **Importação de OP:** o PCP importa o XML `PLNxxxxx.xml` do Metrics em
   *Rastreio → Importar OP*. O número da OP vem de `Code`/`ExtRef` (não do
   `IdWO`, que é id interno do Metrics). Parser em
   `src/pages/Rastreio/parserMetrics.ts`.
3. **Tolerância de 10%:** emitir até 10% acima do previsto passa. Acima disso,
   pede matrícula de supervisor (etiqueta de palete, etiqueta de caixa e novo
   palete no rastreio). Encerrar OP com **qualquer** quantidade a menos também
   pede. Lógica da tela em `src/pages/Rastreio/liberacao.tsx`.
4. **Piloto colagem → expedição:** imprimir a etiqueta de palete na colagem
   conta como palete enviado à expedição. Numeração `x/y` automática por OP:
   `y` = paletes previstos pela divisão em caixas. Exemplo: 15.000 unidades a
   1.600 por caixa = 9 caixas cheias + 1 caixa com 600.
5. **Palete de escolha:** etiqueta com destino "escolha" leva a faixa "ESCOLHA ·
   NÃO EXPEDIR", tem numeração própria e fica fora da contagem da expedição.
6. **Bipagem da expedição:** a etiqueta de palete traz QR e código de barras
   `OP-PAL-001`. Na tela *Bipagem* com a estação em Expedição, o código é
   reconhecido pelo final `-PAL-nnn` e grava em `prod_etiqueta_recebimentos`.
7. **Rastreio completo** (quando expandido para todos os setores): cura fixa
   de 12 h só na impressão; corte e vinco consome os paletes da impressão e
   gera paletes próprios; terceiros (laminação, verniz UV) devolvem o mesmo
   palete; só líder e supervisor cancelam palete.
8. **Revisão** pode ser contada em caixas ou unidades; o painel usa o aprovado
   no encerramento.

Manuais para o usuário final estão no próprio app (*Rastreio → Manual* e
*Manual do piloto*) e em `public/manual-rastreio-de-palete.pdf`.

---

## 7. Mapa do código

```
src/
  main.tsx              entrada; importa atualizacao.ts
  App.tsx               login, escolha de módulo, navegação entre telas
  atualizacao.ts        atualização automática do PWA
  supabaseClient.ts     cliente Supabase (lê o .env)
  components/           Layout (menu lateral), Modal, Toast
  pages/
    Auth/Login.tsx
    Selection/          tela de escolha do módulo
    Quality/            Dashboard, NewRevision, RevisionHistory, QualityReports, Registrations
    Production/         BoxRegistry, ProductionList, ProductionDashboard, Stock, Sizes, Users
    Labels/
      LabelPrinter.tsx  etiqueta de palete e de informação
      BoxLabel.tsx      etiqueta de caixa
      planoPalete.ts    divisão em caixas, numeração, plano por OP
      opRastreio.ts     lê dados da OP importada
      codigoPalete.ts   QR e código de barras da etiqueta
      lotesLaudos.ts    lote e laudo
    Rastreio/
      Bipagem.tsx, LeitorCamera.tsx   leitura por leitor USB ou câmera
      NovoPalete, ListaPaletes, Fechamento, ImportarOP
      Painel.tsx        painel por OP (admin)
      Operadores.tsx    operadores, setores e Clientes.tsx
      liberacao.tsx     liberação por supervisor
      api.ts            chamadas ao banco do rastreio
      parserMetrics.ts  leitura do XML do Metrics
      ficha.ts          ficha impressa do palete
supabase/migrations/    mudanças de banco (aplicar à mão, em ordem)
scripts/                SQL de manutenção pontual (ver abaixo)
public/                 ícones do PWA, logo, manual em PDF
```

### Impressão

- Etiquetas usam páginas nomeadas no CSS (`@page etiqueta`, `@page manual`).
  Como o build junta todo o CSS num arquivo só, **nunca** use `@page` sem nome:
  ele vale para o app inteiro e já quebrou a impressão em 2 folhas.
- A etiqueta de palete tem 200 × 266 mm para caber tanto em A4 quanto em Carta
  (drivers Windows costumam ignorar o tamanho pedido pelo navegador).
- Na impressora, usar escala 100% e margens "nenhuma"/padrão do navegador.

---

## 8. Scripts de manutenção (`scripts/`)

Rodados à mão no SQL Editor. **Leia o cabeçalho de cada um antes**; vários
apagam dados. Confira sempre o `SELECT` antes do `DELETE`.

| Script | Para quê |
|---|---|
| `rastreio_apagar_op.sql` | Apagar OP importada errado (recusa se já tem palete) |
| `apagar_op.sql` | Apagar lotes, laudos e etiquetas de uma OP |
| `apagar_a_partir_de.sql` | Apagar a partir de um lote/laudo e voltar os contadores |
| `corrigir_op_com_ano.sql` | Corrigir OP digitada com o ano ("20144 / 2026") |
| `limpar_etiquetas_duplicadas.sql` | Limpar etiquetas duplicadas antigas |
| `restaurar_op_20292.sql` | Correção pontual já feita (histórico) |
| `rastreio_admin.sql` | Definir quem administra o rastreio |
| `rastreio_setores_expedicao.sql` | Ajuste de palavras-chave da expedição |
| `rastreio_zerar.sql` | **Zera todo o rastreio** (mantém cadastros). Só virada de teste |
| `zerar_lotes_laudos.sql` | **Zera todo lote, laudo e etiqueta.** Só recomeço do zero |

---

## 9. Tarefas comuns

| Tarefa | Como |
|---|---|
| Criar usuário | Supabase → Authentication → Add user; definir o perfil em `prod_usuarios` ou no metadata |
| Cadastrar operador / supervisor | App → Rastreio → Operadores e setores (conta admin) |
| Dar nome a cliente | App → Rastreio → Operadores e setores → Clientes |
| Importar OP | App → Rastreio → Importar OP, arquivo `PLNxxxxx.xml` |
| OP importada errada | `scripts/rastreio_apagar_op.sql` e importar de novo |
| Etiqueta de palete errada | Reimprimir com os dados certos; se precisar apagar, excluir o registro em `prod_etiquetas_historico` da OP |
| Aparelho com versão velha | Conferir a versão no rodapé do menu; fechar e abrir o app |
| Mudar regra do banco | Nova migration em `supabase/migrations/`, aplicar no SQL Editor, depois push do front |

---

## 10. Checklist da passagem

- [ ] TI com acesso de dono ao **GitHub** (repositório)
- [ ] TI com acesso ao Worker **Cloudflare** `kingraf`
- [ ] TI como membro/dono da organização **Supabase**
- [ ] Senhas das contas de operação dos PCs repassadas por canal seguro (não por este documento)
- [ ] `.env` montado pela TI a partir do painel do Supabase
- [ ] Backup: conferir o plano do Supabase (backups diários) ou agendar `pg_dump`
- [ ] Pendências abertas: nomear os clientes 316, 402, 410 e 414; expandir o piloto para os demais setores
