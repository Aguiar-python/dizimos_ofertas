-- Prepara o banco do Controle de Entradas (dízimos e ofertas).
-- Rode UMA vez no Supabase do app Finanças da igreja: SQL Editor > New query > Run.
-- Usa a tabela "perfis", que já existe nesse projeto, para saber quem pode o quê:
--   tesoureiro e secretaria lançam; todos que têm perfil consultam.
-- Se algo der errado, nada é gravado (tudo roda em uma única transação).
begin;

create table public.entradas (
  id                bigint generated always as identity primary key,
  created_at        timestamptz not null default now(),
  created_by        uuid not null default auth.uid() references auth.users(id),
  autor_email       text,
  responsavel_1     text,
  responsavel_2     text,
  referente         text,
  data_culto        date,
  dizimos           numeric(12,2) not null default 0,
  ofertas_avulsas   numeric(12,2) not null default 0,
  ofertas_celulas   numeric(12,2) not null default 0,
  primicias         numeric(12,2) not null default 0,
  outros_itens      numeric(12,2) not null default 0,
  especie           numeric(12,2) not null default 0,
  deposito_pix      numeric(12,2) not null default 0,
  cartao            numeric(12,2) not null default 0,
  moeda             numeric(12,2) not null default 0,
  outros_fechamento numeric(12,2) not null default 0,
  observacoes       text,
  total_itens       numeric(12,2) not null default 0,
  total_fechamento  numeric(12,2) not null default 0,
  pdf_path          text
);

alter table public.entradas enable row level security;
revoke all on public.entradas from anon, authenticated;
grant select, insert on public.entradas to authenticated;

create policy "entradas: quem tem perfil consulta" on public.entradas
  for select to authenticated
  using (exists (select 1 from public.perfis p where p.id = auth.uid()));

create policy "entradas: tesoureiro e secretaria lancam" on public.entradas
  for insert to authenticated
  with check (
    created_by = auth.uid()
    and exists (select 1 from public.perfis p
                where p.id = auth.uid() and p.papel::text in ('tesoureiro', 'secretaria'))
  );

-- Pasta privada onde ficam os PDFs assinados
insert into storage.buckets (id, name, public) values ('pdfs', 'pdfs', false);

create policy "pdfs: quem tem perfil consulta" on storage.objects
  for select to authenticated
  using (bucket_id = 'pdfs'
         and exists (select 1 from public.perfis p where p.id = auth.uid()));

create policy "pdfs: tesoureiro e secretaria enviam" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'pdfs'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.perfis p
                where p.id = auth.uid() and p.papel::text in ('tesoureiro', 'secretaria'))
  );

commit;
