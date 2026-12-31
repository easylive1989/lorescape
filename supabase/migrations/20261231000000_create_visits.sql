-- 旅遊紀錄：使用者記下的地點、心得，以及照片的備份。
-- 照片清單放在 jsonb：一定跟著整筆紀錄一起讀寫，不需要單獨查詢。
create table if not exists public.visits (
  id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  trip_id text,
  place_id text,
  place_name text not null default '',
  place_address text not null default '',
  latitude double precision,
  longitude double precision,
  visited_at timestamptz not null,
  updated_at timestamptz not null default now(),
  note text not null default '',
  photos jsonb not null default '[]'::jsonb,
  photos_reviewed boolean not null default false,
  primary key (user_id, id)
);

alter table public.visits enable row level security;

drop policy if exists "Users can read their own visits" on public.visits;
create policy "Users can read their own visits"
  on public.visits for select to authenticated
  using ((select auth.uid()) = user_id);
drop policy if exists "Users can insert their own visits" on public.visits;
create policy "Users can insert their own visits"
  on public.visits for insert to authenticated
  with check ((select auth.uid()) = user_id);
drop policy if exists "Users can update their own visits" on public.visits;
create policy "Users can update their own visits"
  on public.visits for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
drop policy if exists "Users can delete their own visits" on public.visits;
create policy "Users can delete their own visits"
  on public.visits for delete to authenticated
  using ((select auth.uid()) = user_id);

-- RLS 之外還要 table 層級的 grant，見 20260820110000 的說明。
grant select, insert, update, delete on table public.visits to authenticated;
grant all on table public.visits to service_role;

-- 照片備份：私有 bucket，App 上傳前已經壓縮過，5 MB 只是防呆上限。
insert into storage.buckets
  (id, name, public, file_size_limit, allowed_mime_types)
values
  ('visit-photos', 'visit-photos', false, 5242880, array['image/jpeg'])
on conflict (id) do nothing;

-- 路徑是 `<user_id>/<photo_id>.jpg`，第一層資料夾就是擁有者。
drop policy if exists "Users can read their own visit photos" on storage.objects;
create policy "Users can read their own visit photos"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'visit-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "Users can upload their own visit photos" on storage.objects;
create policy "Users can upload their own visit photos"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'visit-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "Users can replace their own visit photos" on storage.objects;
create policy "Users can replace their own visit photos"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'visit-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'visit-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "Users can delete their own visit photos" on storage.objects;
create policy "Users can delete their own visit photos"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'visit-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
