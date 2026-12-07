-- El número SEL-xxx sale de una secuencia, pero se puede editar a mano: si alguien carga
-- un número que la secuencia todavía no alcanzó, el próximo insert choca con el unique (23505).
-- El default ahora saltea los números ya usados.
create or replace function public.seleccion_numero_libre_()
returns text language plpgsql volatile security definer set search_path = public as $$
declare n bigint; v text;
begin
    loop
        n := nextval('public.seleccion_busquedas_numero_seq');
        -- lpad(x, 3) corta a 3 dígitos: pasado el 999 generaba SEL-100, SEL-101… repetidos
        v := 'SEL-' || lpad(n::text, greatest(3, length(n::text)), '0');
        exit when not exists (select 1 from public.seleccion_busquedas where numero = v);
    end loop;
    return v;
end $$;

alter table public.seleccion_busquedas alter column numero set default public.seleccion_numero_libre_();

-- Deja la secuencia por encima del mayor número existente
select setval('public.seleccion_busquedas_numero_seq',
    greatest((select last_value from public.seleccion_busquedas_numero_seq),
             coalesce((select max(substring(numero from '^SEL-(\d+)$')::int) from public.seleccion_busquedas), 0)));
