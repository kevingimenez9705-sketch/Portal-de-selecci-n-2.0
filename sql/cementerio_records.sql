-- ── Récord compartido del cementerio (juego de Tortuguitas) ──
-- Cada corrida guarda personaje + segundos aguantados. Sin datos personales:
-- solo el nombre del personaje elegido. La tabla no se lee ni escribe directo
-- (RLS sin políticas): solo por estas dos funciones.
create table if not exists public.cementerio_records (
  id bigserial primary key,
  personaje text not null check (length(personaje) between 1 and 40),
  tiempo numeric(4,1) not null check (tiempo between 0 and 60),
  creado timestamptz not null default now()
);
alter table public.cementerio_records enable row level security;

create or replace function public.cementerio_guardar(p_personaje text, p_tiempo numeric)
returns jsonb language plpgsql security definer set search_path = public as $$
begin
  if p_personaje is null or length(trim(p_personaje)) not between 1 and 40
     or p_tiempo is null or p_tiempo < 0 or p_tiempo > 60 then
    return jsonb_build_object('ok', false);
  end if;
  insert into cementerio_records (personaje, tiempo) values (trim(p_personaje), round(p_tiempo, 1));
  return jsonb_build_object('ok', true);
end $$;

-- Mejor tiempo de cada personaje (top n).
create or replace function public.cementerio_ranking(n int default 5)
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('personaje', personaje, 'tiempo', mejor, 'partidas', partidas) order by mejor desc, primero), '[]'::jsonb)
  from (select personaje, max(tiempo) mejor, count(*) partidas, min(creado) primero
        from cementerio_records group by personaje order by max(tiempo) desc, min(creado) limit least(greatest(coalesce(n, 5), 1), 20)) x;
$$;

revoke all on function public.cementerio_guardar(text, numeric) from public;
revoke all on function public.cementerio_ranking(int) from public;
grant execute on function public.cementerio_guardar(text, numeric) to anon, authenticated;
grant execute on function public.cementerio_ranking(int) to anon, authenticated;
