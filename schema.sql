-- =====================================================================
-- Skema Database & Row Level Security (RLS)
-- Studi Kasus: SDG 12 (Konsumsi & Produksi Bertanggung Jawab)
-- Aplikasi   : EcoBank SDG12 - 031 (Catatan Daur Ulang & Bank Sampah Pribadi)
-- NIM        : 152023031 (Digit akhir: 1)
-- =====================================================================

begin;

-- 1. Membuat tabel setoran_sampah
create table public.setoran_sampah (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid()
    references auth.users(id) on delete cascade,
  jenis_sampah text not null
    check (char_length(btrim(jenis_sampah)) between 1 and 80),
  berat_kg numeric(8, 2) not null
    check (berat_kg > 0 and berat_kg <= 10000),
  catatan text not null default ''
    check (char_length(btrim(catatan)) <= 1000),
  tanggal date not null default current_date,
  created_at timestamptz not null default now()
);

-- 2. Membuat indeks pada kolom user_id untuk efisiensi query & evaluasi RLS
create index setoran_sampah_user_id_idx on public.setoran_sampah (user_id);

-- 3. Mengaktifkan Row Level Security (RLS)
alter table public.setoran_sampah enable row level security;

-- 4. Mencabut seluruh hak akses bawaan, lalu memberikan GRANT spesifik kolom
revoke all on public.setoran_sampah from public, anon, authenticated;

grant select, delete on public.setoran_sampah to authenticated;
grant insert (jenis_sampah, berat_kg, catatan, tanggal),
  update (jenis_sampah, berat_kg, catatan, tanggal)
  on public.setoran_sampah to authenticated;

-- 5. Membuat 4 policy RLS terpisah (SELECT, INSERT, UPDATE, DELETE)
create policy setoran_sampah_baca on public.setoran_sampah
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy setoran_sampah_tambah on public.setoran_sampah
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy setoran_sampah_ubah on public.setoran_sampah
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy setoran_sampah_hapus on public.setoran_sampah
  for delete to authenticated
  using ((select auth.uid()) = user_id);

commit;
