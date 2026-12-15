# KINGRAF Soluções

Plataforma interna da Kingraf: controle de revisão (qualidade), controle de
caixas (produção), emissão de etiquetas e rastreio de palete.

- Produção: https://kingraf.danoliads.workers.dev
- React + TypeScript + Vite, banco Supabase, hospedagem Cloudflare (`npm run deploy` publica)

```bash
npm install
npm run dev
```

Precisa de um `.env` com `VITE_SUPABASE_URL` e `VITE_SUPABASE_ANON_KEY`.

Documentação completa: [docs/DOCUMENTACAO.md](docs/DOCUMENTACAO.md)
