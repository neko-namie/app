-- 猫になって歩く：フェーズ2・3対応のための追加設定（v2）
-- すでに setup.sql を実行したプロジェクトで、1回だけ実行してください。
-- Supabase の「SQL Editor」に貼り付けて「Run」。何度実行しても壊れません。

-- 記録に「重ね」の情報を足す
alter table public.spots add column if not exists parent_id text;     -- 重ねた先のスポットのid（空ならスポット本体）
alter table public.spots add column if not exists kind      text;     -- walk（歩いた記録）/ talk（フェーズ2のひとこと）/ revisit（フェーズ3の重ね）
alter table public.spots add column if not exists phase     integer;  -- 記録したフェーズ
alter table public.spots add column if not exists picked    boolean default false;  -- おすすめの★
alter table public.spots add column if not exists title     text;     -- スポットのタイトル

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
