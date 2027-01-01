-- Eseguire SOLO nel nuovo progetto Karaoke Station.
begin;
create table if not exists public.ks_admin(user_id uuid primary key references auth.users(id) on delete cascade);
create table if not exists public.ks_settings(id int primary key check(id=1), event text not null default 'Karaoke di Carlo.Mes', accepting boolean not null default false, paused boolean not null default false, message text not null default 'Scansiona il QR e scegli la tua canzone', accent text not null default '#5de4d6', generation text, total int not null default 0, unique_count int not null default 0, folders int not null default 0, heartbeat timestamptz, applause_until timestamptz, last_singers text not null default '', evening text not null default gen_random_uuid()::text);
insert into public.ks_settings(id) values(1) on conflict do nothing;
create table if not exists public.ks_catalog(generation text not null,id text not null,title text not null,artist text not null,copy text not null,search text not null,primary key(generation,id));
create table if not exists public.ks_queue(id uuid primary key default gen_random_uuid(),song_id text not null,singers text not null check(char_length(singers) between 1 and 150),title text not null,artist text not null,copy text not null,status text not null default 'waiting' check(status in ('waiting','playing','done','removed')),position bigint not null,evening text not null,created_at timestamptz not null default now());
create index if not exists ks_queue_evening on public.ks_queue(evening,status,position);
create unique index if not exists ks_one_playing on public.ks_queue(evening) where status='playing';
alter table public.ks_admin enable row level security;
alter table public.ks_settings enable row level security;
alter table public.ks_catalog enable row level security;
alter table public.ks_queue enable row level security;
revoke all on public.ks_admin,public.ks_settings,public.ks_catalog,public.ks_queue from anon,authenticated;
grant select on public.ks_admin to anon,authenticated;
grant select on public.ks_settings,public.ks_catalog,public.ks_queue to anon,authenticated;
grant insert(id,song_id,singers) on public.ks_queue to anon,authenticated;
grant update on public.ks_settings,public.ks_queue to authenticated;
grant insert,delete on public.ks_catalog to authenticated;
create policy ks_own_admin on public.ks_admin for select to authenticated using(user_id=(select auth.uid()));
create policy ks_settings_read on public.ks_settings for select to anon,authenticated using(true);
create policy ks_settings_admin on public.ks_settings for update to authenticated using(exists(select 1 from public.ks_admin where user_id=(select auth.uid()))) with check(exists(select 1 from public.ks_admin where user_id=(select auth.uid())));
create policy ks_catalog_read on public.ks_catalog for select to anon,authenticated using(generation=(select generation from public.ks_settings where id=1) or exists(select 1 from public.ks_admin where user_id=(select auth.uid())));
create policy ks_catalog_insert on public.ks_catalog for insert to authenticated with check(exists(select 1 from public.ks_admin where user_id=(select auth.uid())));
create policy ks_catalog_delete on public.ks_catalog for delete to authenticated using(exists(select 1 from public.ks_admin where user_id=(select auth.uid())));
create policy ks_queue_read on public.ks_queue for select to anon,authenticated using(evening=(select evening from public.ks_settings where id=1) or exists(select 1 from public.ks_admin where user_id=(select auth.uid())));
create policy ks_queue_insert on public.ks_queue for insert to anon,authenticated with check(status='waiting' and evening=(select evening from public.ks_settings where id=1));
create policy ks_queue_admin on public.ks_queue for update to authenticated using(exists(select 1 from public.ks_admin where user_id=(select auth.uid()))) with check(exists(select 1 from public.ks_admin where user_id=(select auth.uid())));
create or replace function public.ks_validate_request() returns trigger language plpgsql security invoker set search_path='' as $$
declare s public.ks_settings%rowtype; c public.ks_catalog%rowtype; is_admin boolean;
begin
 perform pg_advisory_xact_lock(810071);
 select * into s from public.ks_settings where id=1;
 is_admin := auth.uid() is not null and exists(select 1 from public.ks_admin where user_id=auth.uid());
 if not is_admin and (not s.accepting or s.heartbeat is null or s.heartbeat < now()-interval '3 minutes') then raise exception 'Richieste chiuse o archivio non collegato'; end if;
 select * into c from public.ks_catalog where generation=s.generation and id=new.song_id;
 if not found then raise exception 'Brano non disponibile'; end if;
 new.singers:=trim(new.singers);
 if char_length(new.singers) not between 1 and 150 then raise exception 'Nome non valido'; end if;
 if not is_admin and exists(select 1 from public.ks_queue where evening=s.evening and lower(singers)=lower(new.singers) and (created_at>now()-interval '20 seconds' or (song_id=new.song_id and status in ('waiting','playing')))) then raise exception 'Richiesta duplicata o troppo ravvicinata'; end if;
 if (select count(*) from public.ks_queue where evening=s.evening and status in ('waiting','playing'))>=250 then raise exception 'Coda piena'; end if;
 new.title:=c.title;new.artist:=c.artist;new.copy:=c.copy;new.status:='waiting';new.evening:=s.evening;new.created_at:=now();
 new.position:=greatest((extract(epoch from clock_timestamp())*1000)::bigint,coalesce((select max(position)+1 from public.ks_queue where evening=s.evening),0));
 return new;
end $$;
create trigger ks_validate before insert on public.ks_queue for each row execute function public.ks_validate_request();
revoke execute on function public.ks_validate_request() from public,anon,authenticated;
create or replace function public.ks_action(p_action text,p_id uuid,p_other uuid default null) returns void language plpgsql security invoker set search_path='' as $$
declare s public.ks_settings%rowtype; a public.ks_queue%rowtype; b public.ks_queue%rowtype;
begin
 if not exists(select 1 from public.ks_admin where user_id=auth.uid()) then raise exception 'Non autorizzato'; end if;
 perform pg_advisory_xact_lock(810071);
 select * into s from public.ks_settings where id=1 for update;
 select * into a from public.ks_queue where id=p_id and evening=s.evening;
 select * into b from public.ks_queue where id=p_other and evening=s.evening;
 case p_action
 when 'start' then
 if a.status is distinct from 'waiting' or exists(select 1 from public.ks_queue where evening=s.evening and status='playing') then raise exception 'Esibizione non avviabile'; end if;
 update public.ks_queue set status='playing' where id=a.id; update public.ks_settings set applause_until=null,paused=false where id=1;
 when 'finish' then
 if a.status is distinct from 'playing' then raise exception 'Nessuna esibizione in corso'; end if;
 update public.ks_queue set status='done' where id=a.id; update public.ks_settings set last_singers=a.singers,applause_until=now()+interval '5 seconds' where id=1;
 when 'undo_finish' then
 if a.status is distinct from 'done' or exists(select 1 from public.ks_queue where evening=s.evening and status='playing') then raise exception 'Impossibile annullare'; end if;
 update public.ks_queue set status='playing' where id=a.id; update public.ks_settings set applause_until=null where id=1;
 when 'skip' then
 update public.ks_queue set position=(select max(position)+1 from public.ks_queue where evening=s.evening) where id=a.id and status='waiting';
 when 'remove' then update public.ks_queue set status='removed' where id=a.id and status='waiting';
 when 'swap' then
 if a.status is distinct from 'waiting' or b.status is distinct from 'waiting' then raise exception 'Richieste non disponibili'; end if;
 update public.ks_queue set position=case when id=a.id then b.position else a.position end where id in(a.id,b.id);
 when 'new' then update public.ks_settings set evening=gen_random_uuid()::text,applause_until=null,paused=false,accepting=false where id=1;
 else raise exception 'Azione sconosciuta';
 end case;
end $$;
revoke execute on function public.ks_action(text,uuid,uuid) from public,anon;
grant execute on function public.ks_action(text,uuid,uuid) to authenticated;
commit;
