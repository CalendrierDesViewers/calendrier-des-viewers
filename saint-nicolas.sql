create table if not exists public.sapin_decorations (
 user_id uuid not null references auth.users(id), slot integer not null check(slot between 1 and 3),
 position integer not null unique check(position between 1 and 60),
 created_at timestamptz not null default now(), primary key(user_id,slot)
);
alter table public.sapin_decorations enable row level security;
revoke all on public.sapin_decorations from anon, authenticated;
create or replace function public.sapin_etat() returns jsonb language sql stable security definer set search_path=public as $$
 select jsonb_build_object('positions',coalesce(jsonb_agg(position),'[]'::jsonb),'total',count(*),'mes_decorations',count(*) filter(where user_id=auth.uid()),'recompense',count(*)>=15 and count(*) filter(where user_id=auth.uid())>0) from public.sapin_decorations;
$$;
create or replace function public.sapin_decorer(p_position integer) returns jsonb language plpgsql security definer set search_path=public as $$
declare n integer;
begin
 if auth.uid() is null then raise exception 'Connexion requise'; end if;
 if (now() at time zone 'Europe/Paris')::date <> date '2026-12-06' then raise exception 'Evenement ferme'; end if;
 if not exists(select 1 from public.guilde_joueurs where user_id=auth.uid()) then raise exception 'Profil requis'; end if;
 perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text,0));
 select count(*) into n from public.sapin_decorations where user_id=auth.uid();
 if n>=3 then raise exception 'Trois decorations maximum'; end if;
 insert into public.sapin_decorations(user_id,slot,position) values(auth.uid(),n+1,p_position);
 return public.sapin_etat();
end; $$;
revoke all on function public.sapin_etat() from public;
revoke all on function public.sapin_decorer(integer) from public;
grant execute on function public.sapin_etat() to authenticated;
grant execute on function public.sapin_decorer(integer) to authenticated;
