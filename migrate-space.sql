-- 記録の置き場所を分けるための列を追加する（/app/ はこれまでの記録、/neko1206/ は当日の記録）
-- 何度実行しても大丈夫
alter table spots add column if not exists space text;
create index if not exists spots_space_idx on spots (space);
