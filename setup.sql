-- 猫になって歩く：Supabase 初期設定
-- Supabase の「SQL Editor」にまるごと貼り付けて「Run」を押してください。

-- 記録の表
create table if not exists public.spots (
  id          text primary key,
  device      text,
  cat         text,
  ts          bigint,
  lat         double precision,
  lng         double precision,
  acc         integer,
  question    text,
  text        text,
  photo_path  text,
  audio_path  text,
  route       integer,
  parent_id   text,                    -- 重ねた先のスポットのid（空ならスポット本体）
  kind        text,                    -- walk / talk / revisit
  phase       integer,                 -- 記録したフェーズ
  picked      boolean default false,   -- おすすめの★
  title       text,                    -- スポットのタイトル
  created_at  timestamptz default now()
);

grant select, insert, update, delete on public.spots to anon;
alter table public.spots enable row level security;

-- ワークショップ中は、URLを知っている人なら誰でも読み書きできる設定
drop policy if exists "spots read"   on public.spots;
drop policy if exists "spots insert" on public.spots;
drop policy if exists "spots update" on public.spots;
drop policy if exists "spots delete" on public.spots;
create policy "spots read"   on public.spots for select to anon using (true);
create policy "spots insert" on public.spots for insert to anon with check (true);
create policy "spots update" on public.spots for update to anon using (true) with check (true);
create policy "spots delete" on public.spots for delete to anon using (true);

-- 写真と音声の置き場（公開バケット）
insert into storage.buckets (id, name, public)
values ('neko', 'neko', true)
on conflict (id) do update set public = true;

drop policy if exists "neko upload" on storage.objects;
drop policy if exists "neko update" on storage.objects;
drop policy if exists "neko read"   on storage.objects;
create policy "neko upload" on storage.objects for insert to anon with check (bucket_id = 'neko');
create policy "neko update" on storage.objects for update to anon using (bucket_id = 'neko');
create policy "neko read"   on storage.objects for select to anon using (bucket_id = 'neko');

-- 今のフェーズを全員に伝えるための表
create table if not exists public.settings (
  key        text primary key,
  value      text,
  updated_at timestamptz default now()
);
grant select, insert, update on public.settings to anon;
alter table public.settings enable row level security;
drop policy if exists "settings read"   on public.settings;
drop policy if exists "settings insert" on public.settings;
drop policy if exists "settings update" on public.settings;
create policy "settings read"   on public.settings for select to anon using (true);
create policy "settings insert" on public.settings for insert to anon with check (true);
create policy "settings update" on public.settings for update to anon using (true) with check (true);
insert into public.settings (key, value) values ('phase', '1') on conflict (key) do nothing;


-- ===== ワークショップが終わったら =====
-- 下の6行を実行すると、閲覧だけできて書き込みはできなくなります。
-- drop policy "spots insert" on public.spots;
-- drop policy "spots update" on public.spots;
-- drop policy "spots delete" on public.spots;
-- drop policy "neko upload"  on storage.objects;
-- drop policy "settings insert" on public.settings;
-- drop policy "settings update" on public.settings;
