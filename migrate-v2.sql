-- 猫になって歩く：記録の「重ね」・★・タイトルのための追加設定（v2）
-- すでに setup.sql を実行したプロジェクトで、1回だけ実行してください。
-- Supabase の「SQL Editor」に貼り付けて「Run」。何度実行しても壊れません。

-- 記録に「重ね」の情報を足す
alter table public.spots add column if not exists parent_id text;     -- 重ねた先のスポットのid（空ならスポット本体）
alter table public.spots add column if not exists kind      text;     -- walk（歩いた記録）/ talk（スタッフが入力したひとこと）/ revisit（その場所で重ねた記録）
alter table public.spots add column if not exists picked    boolean default false;  -- おすすめの★
alter table public.spots add column if not exists title     text;     -- スポットのタイトル
