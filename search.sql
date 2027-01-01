-- Migration applied after schema.sql.
create extension if not exists pg_trgm with schema extensions;
create or replace function public.ks_search(p_query text)
returns table(id text,title text,artist text,copy text,search text)
language sql stable security invoker set search_path='' as $$
 select c.id,c.title,c.artist,c.copy,c.search
 from public.ks_catalog c
 where c.generation=(select s.generation from public.ks_settings s where s.id=1)
 and char_length(p_query) between 2 and 100
 and (not exists(select 1 from regexp_split_to_table(p_query,' +') as t(word) where strpos(c.search,t.word)=0)
 or (char_length(p_query)>=3 and extensions.word_similarity(p_query,c.search)>case when char_length(p_query)>=4 then 0.38 else 0.48 end))
 order by (not exists(select 1 from regexp_split_to_table(p_query,' +') as t(word) where strpos(c.search,t.word)=0)) desc,
 extensions.word_similarity(p_query,c.search) desc,c.title
 limit 12
$$;
revoke execute on function public.ks_search(text) from public;
grant execute on function public.ks_search(text) to anon,authenticated;
