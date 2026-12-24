-- Hermanos administradores y resto de columnas de sincronización.
-- Aplicable sobre 0004 o desde cero.

alter table public.operators
  add column if not exists is_admin boolean not null default false;

alter table public.attendance_records
  add column if not exists children integer check (children is null or children >= 0),
  add column if not exists teens integer check (teens is null or teens >= 0),
  add column if not exists brothers integer check (brothers is null or brothers >= 0),
  add column if not exists sisters integer check (sisters is null or sisters >= 0),
  add column if not exists visitors integer check (visitors is null or visitors >= 0),
  add column if not exists facebook integer check (facebook is null or facebook >= 0),
  add column if not exists youtube integer check (youtube is null or youtube >= 0),
  add column if not exists support_by uuid references public.operators(id);

create or replace function public.apply_sync_operation(
  p_op_id uuid,
  p_device_id uuid,
  p_entity text,
  p_entity_id uuid,
  p_operation text,
  p_payload jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_existing public.sync_operations%rowtype;
  v_remote jsonb;
  v_status text := 'applied';
  v_base_revision int;
  v_server_revision int;
  v_now timestamptz := now();
begin
  select * into v_existing from public.sync_operations where id = p_op_id;
  if found then
    return jsonb_build_object('status', 'duplicate', 'server_time', v_now);
  end if;

  if p_operation <> 'upsert' then
    return jsonb_build_object(
      'status', 'error',
      'message', 'Operación no soportada',
      'server_time', v_now
    );
  end if;

  begin
    if p_entity in ('operators', 'services') then
      select to_jsonb(t) into v_remote from public.services t where t.id = p_entity_id;
      if p_entity = 'operators' then
        select to_jsonb(t) into v_remote from public.operators t where t.id = p_entity_id;
      end if;
      if v_remote is not null then
        v_server_revision := (v_remote->>'revision')::int;
        v_base_revision := coalesce((p_payload->>'revision')::int, 1) - 1;
        if v_server_revision > v_base_revision
           and v_remote - 'updated_at' - 'revision' <> p_payload - 'updated_at' - 'revision' then
          return jsonb_build_object(
            'status', 'conflict',
            'remote', v_remote,
            'message', 'El registro fue modificado en otro dispositivo.',
            'server_time', v_now
          );
        end if;
      end if;
      if p_entity = 'services' then
        insert into public.services (
          id, name, recurrence, weekdays, start_date, end_date, service_time,
          leader, active, created_at, updated_at, revision
        ) values (
          p_entity_id,
          p_payload->>'name',
          p_payload->>'recurrence',
          coalesce((p_payload->>'weekdays')::int, 0),
          (p_payload->>'start_date')::date,
          nullif(p_payload->>'end_date', '')::date,
          p_payload->>'service_time',
          nullif(p_payload->>'leader', ''),
          coalesce((p_payload->>'active')::int, 1) = 1,
          coalesce((p_payload->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->>'revision')::int, 1)
        )
        on conflict (id) do update set
          name = excluded.name,
          recurrence = excluded.recurrence,
          weekdays = excluded.weekdays,
          start_date = excluded.start_date,
          end_date = excluded.end_date,
          service_time = excluded.service_time,
          leader = excluded.leader,
          active = excluded.active,
          updated_at = excluded.updated_at,
          revision = excluded.revision;
      else
        insert into public.operators (
          id, name, active, is_admin, created_at, updated_at, revision
        ) values (
          p_entity_id,
          p_payload->>'name',
          coalesce((p_payload->>'active')::int, 1) = 1,
          coalesce((p_payload->>'is_admin')::int, 0) = 1,
          coalesce((p_payload->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->>'revision')::int, 1)
        )
        on conflict (id) do update set
          name = excluded.name,
          active = excluded.active,
          is_admin = excluded.is_admin,
          updated_at = excluded.updated_at,
          revision = excluded.revision;
      end if;

    elsif p_entity = 'attendance_records' then
      if p_payload ? 'service' then
        insert into public.services (
          id, name, recurrence, weekdays, start_date, end_date, service_time,
          leader, active, created_at, updated_at, revision
        ) values (
          (p_payload->'service'->>'id')::uuid,
          p_payload->'service'->>'name',
          p_payload->'service'->>'recurrence',
          coalesce((p_payload->'service'->>'weekdays')::int, 0),
          (p_payload->'service'->>'start_date')::date,
          nullif(p_payload->'service'->>'end_date', '')::date,
          p_payload->'service'->>'service_time',
          nullif(p_payload->'service'->>'leader', ''),
          coalesce((p_payload->'service'->>'active')::int, 1) = 1,
          coalesce((p_payload->'service'->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->'service'->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->'service'->>'revision')::int, 1)
        )
        on conflict (id) do nothing;
      end if;
      if p_payload ? 'operator' then
        insert into public.operators (
          id, name, active, is_admin, created_at, updated_at, revision
        ) values (
          (p_payload->'operator'->>'id')::uuid,
          p_payload->'operator'->>'name',
          coalesce((p_payload->'operator'->>'active')::int, 1) = 1,
          coalesce((p_payload->'operator'->>'is_admin')::int, 0) = 1,
          coalesce((p_payload->'operator'->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->'operator'->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->'operator'->>'revision')::int, 1)
        )
        on conflict (id) do nothing;
      end if;
      if p_payload ? 'support_operator' then
        insert into public.operators (
          id, name, active, is_admin, created_at, updated_at, revision
        ) values (
          (p_payload->'support_operator'->>'id')::uuid,
          p_payload->'support_operator'->>'name',
          coalesce((p_payload->'support_operator'->>'active')::int, 1) = 1,
          coalesce((p_payload->'support_operator'->>'is_admin')::int, 0) = 1,
          coalesce((p_payload->'support_operator'->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->'support_operator'->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->'support_operator'->>'revision')::int, 1)
        )
        on conflict (id) do nothing;
      end if;
      if p_payload ? 'occurrence' then
        insert into public.occurrences (
          id, service_id, scheduled_date, scheduled_time, created_at
        ) values (
          (p_payload->'occurrence'->>'id')::uuid,
          (p_payload->'occurrence'->>'service_id')::uuid,
          (p_payload->'occurrence'->>'scheduled_date')::date,
          p_payload->'occurrence'->>'scheduled_time',
          coalesce((p_payload->'occurrence'->>'created_at')::timestamptz, v_now)
        )
        on conflict (id) do nothing;
      end if;

      select to_jsonb(t) into v_remote
      from public.attendance_records t
      where t.id = (p_payload->'record'->>'id')::uuid;
      if v_remote is not null then
        v_server_revision := (v_remote->>'revision')::int;
        v_base_revision := coalesce((p_payload->'record'->>'revision')::int, 1) - 1;
        if v_server_revision > v_base_revision then
          return jsonb_build_object(
            'status', 'conflict',
            'remote', v_remote,
            'message', 'La asistencia fue modificada en otro dispositivo.',
            'server_time', v_now
          );
        end if;
      end if;

      insert into public.attendance_records (
        id, occurrence_id, total, children, teens, brothers, sisters,
        visitors, facebook, youtube, recorded_by, support_by, recorded_at,
        client_updated_at, server_updated_at, revision
      ) values (
        (p_payload->'record'->>'id')::uuid,
        (p_payload->'record'->>'occurrence_id')::uuid,
        (p_payload->'record'->>'total')::int,
        nullif(p_payload->'record'->>'children', '')::int,
        nullif(p_payload->'record'->>'teens', '')::int,
        nullif(p_payload->'record'->>'brothers', '')::int,
        nullif(p_payload->'record'->>'sisters', '')::int,
        nullif(p_payload->'record'->>'visitors', '')::int,
        nullif(p_payload->'record'->>'facebook', '')::int,
        nullif(p_payload->'record'->>'youtube', '')::int,
        nullif(p_payload->'record'->>'recorded_by', '')::uuid,
        nullif(p_payload->'record'->>'support_by', '')::uuid,
        coalesce((p_payload->'record'->>'recorded_at')::timestamptz, v_now),
        coalesce((p_payload->'record'->>'client_updated_at')::timestamptz, v_now),
        v_now,
        coalesce((p_payload->'record'->>'revision')::int, 1)
      )
      on conflict (occurrence_id) do update set
        total = excluded.total,
        children = excluded.children,
        teens = excluded.teens,
        brothers = excluded.brothers,
        sisters = excluded.sisters,
        visitors = excluded.visitors,
        facebook = excluded.facebook,
        youtube = excluded.youtube,
        recorded_by = excluded.recorded_by,
        support_by = excluded.support_by,
        recorded_at = excluded.recorded_at,
        client_updated_at = excluded.client_updated_at,
        server_updated_at = v_now,
        revision = excluded.revision;

      if p_payload ? 'revisions' then
        insert into public.attendance_revisions (
          id, record_id, previous_total, new_total, changed_by, changed_at
        )
        select
          (r->>'id')::uuid,
          (r->>'record_id')::uuid,
          (r->>'previous_total')::int,
          (r->>'new_total')::int,
          nullif(r->>'changed_by', '')::uuid,
          coalesce((r->>'changed_at')::timestamptz, v_now)
        from jsonb_array_elements(p_payload->'revisions') as r
        on conflict (id) do nothing;
      end if;

    elsif p_entity = 'audit_events' then
      insert into public.audit_events (
        id, actor, entity, entity_id, action, before_data, after_data, created_at
      ) values (
        p_entity_id,
        p_payload->>'actor',
        p_payload->>'entity',
        nullif(p_payload->>'entity_id', '')::uuid,
        p_payload->>'action',
        nullif(p_payload->>'before_json', '')::jsonb,
        nullif(p_payload->>'after_json', '')::jsonb,
        coalesce((p_payload->>'created_at')::timestamptz, v_now)
      )
      on conflict (id) do nothing;
    else
      return jsonb_build_object(
        'status', 'error',
        'message', 'Entidad desconocida',
        'server_time', v_now
      );
    end if;

    insert into public.sync_operations (id, device_id, entity, entity_id)
    values (p_op_id, p_device_id, p_entity, p_entity_id);
  exception when others then
    return jsonb_build_object(
      'status', 'error',
      'message', sqlerrm,
      'server_time', v_now
    );
  end;

  return jsonb_build_object('status', v_status, 'server_time', v_now);
end;
$$;

revoke all on function public.apply_sync_operation(uuid, uuid, text, uuid, text, jsonb) from public;
