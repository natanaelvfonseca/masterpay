# Master Pay

Sistema web mockado para apresentar a antecipação de recebíveis das turmas itinerantes da Escola Master.

## Rodar localmente

```bash
npm install
npm run dev
```

## Build para Vercel

```bash
npm run build
```

## Banco de dados

O app atual é mockado e não depende do banco para a apresentação. Mesmo assim, o SQL base está em `database/init.sql` para preparar o banco `master-pay` quando houver uma credencial PostgreSQL com permissão `CREATEDB`.

```bash
psql "postgresql://USUARIO:SENHA@HOST:PORT/postgres" -f database/init.sql
```
