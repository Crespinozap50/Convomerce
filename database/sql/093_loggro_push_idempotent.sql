-- Envío a Loggro sin duplicados (ver docs/decisions.md, D-208). Antes de llamar
-- a Loggro, el envío "reclama" el pedido pasándolo a 'pushing' y guarda la hora.
-- Si el proceso se cae entre "Loggro creó el pedido" y "guardamos los ids", el
-- reintento encuentra 'pushing' y NO vuelve a enviarlo: lo marca 'failed' con
-- LOGGRO_PUSH_UNCERTAIN para que el personal revise la mesa Bot antes de
-- reintentar a mano. Así un pedido nunca llega dos veces a la cocina.
set role commerce_owner;

-- El check original (085) se creó en línea, sin nombre explícito: se busca
-- por su definición para no depender del nombre que le puso Postgres.
do $$
declare c record;
begin
  for c in
    select conname from pg_constraint
     where conrelid = 'app.commercial_requests'::regclass and contype = 'c'
       and pg_get_constraintdef(oid) like '%pos_sync_status%'
  loop
    execute format('alter table app.commercial_requests drop constraint %I', c.conname);
  end loop;
end $$;
alter table app.commercial_requests
  add constraint commercial_requests_pos_sync_status_check
    check (pos_sync_status in ('not_applicable','pending','pushing','synced','failed'));
alter table app.commercial_requests
  add column if not exists pos_push_started_at timestamptz;

reset role;
