create extension if not exists pgcrypto with schema extensions;

create table public.settings (
  id smallint primary key default 1 check (id = 1),
  humidity_limit real not null default 55 check (humidity_limit between 20 and 95),
  attention_margin real not null default 4 check (attention_margin between 0 and 20),
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);
insert into public.settings default values;

create table public.readings (
  ts timestamptz primary key,
  humidity real not null check (humidity > 0 and humidity <= 100),
  temperature real not null check (temperature between -40 and 85),
  dew_point real generated always as ((
    243.04 * (ln(humidity / 100.0) + 17.625 * temperature / (243.04 + temperature))
    / (17.625 - (ln(humidity / 100.0) + 17.625 * temperature / (243.04 + temperature)))
  )::real) stored,
  received_at timestamptz not null default now()
);

create table public.alerts (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  reading_ts timestamptz not null references public.readings(ts),
  humidity real not null,
  humidity_limit real not null,
  status text not null default 'aberto' check (status in ('aberto', 'registrado')),
  action text check (action in ('Liguei desumidificador', 'Fechei portas e janelas', 'Apenas verifiquei o local', 'Nenhuma ação necessária')),
  notes text check (char_length(notes) <= 500),
  useful boolean,
  acted_by uuid references auth.users(id),
  acted_at timestamptz
);
create index alerts_created_at_idx on public.alerts (created_at desc);

create table public.push_tokens (
  token text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  updated_at timestamptz not null default now()
);

create table public.device_keys (
  name text primary key,
  key_hash text not null
);

alter table public.settings enable row level security;
alter table public.readings enable row level security;
alter table public.alerts enable row level security;
alter table public.push_tokens enable row level security;
alter table public.device_keys enable row level security;

create policy "logados leem o limite" on public.settings for select to authenticated using (true);
create policy "logados leem leituras" on public.readings for select to authenticated using (true);
create policy "logados leem alertas" on public.alerts for select to authenticated using (true);
create policy "dono gerencia seu token" on public.push_tokens for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create function public.ingest_reading(p_key text, p_ts bigint, p_t real, p_ur real)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.device_keys
                 where key_hash = encode(extensions.digest(p_key, 'sha256'), 'hex')) then
    raise exception 'chave do dispositivo invalida' using errcode = '28000';
  end if;
  if p_ts < extract(epoch from now() - interval '30 days')
     or p_ts > extract(epoch from now() + interval '5 minutes') then
    raise exception 'horario da leitura fora do intervalo' using errcode = '22023';
  end if;
  insert into public.readings (ts, humidity, temperature)
  values (to_timestamp(p_ts), p_ur, p_t)
  on conflict (ts) do nothing;
end $$;
revoke all on function public.ingest_reading(text, bigint, real, real) from public, authenticated;
grant execute on function public.ingest_reading(text, bigint, real, real) to anon;

create function public.on_reading() returns trigger
language plpgsql security definer set search_path = '' as $$
declare lim real;
begin
  select humidity_limit into lim from public.settings where id = 1;
  if new.humidity >= lim
     and new.ts > now() - interval '10 minutes'
     and not exists (select 1 from public.alerts where created_at > now() - interval '60 minutes') then
    insert into public.alerts (reading_ts, humidity, humidity_limit) values (new.ts, new.humidity, lim);
  end if;
  return new;
end $$;
create trigger readings_alert after insert on public.readings
  for each row execute function public.on_reading();
revoke execute on function public.on_reading() from public, anon, authenticated;

create function public.register_action(p_alert bigint, p_action text, p_notes text, p_useful boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'nao autenticado' using errcode = '28000'; end if;
  update public.alerts
     set status = 'registrado', action = p_action, notes = nullif(trim(p_notes), ''),
         useful = p_useful, acted_by = auth.uid(), acted_at = now()
   where id = p_alert and status = 'aberto';
  if not found then raise exception 'alerta nao encontrado ou ja registrado' using errcode = 'P0002'; end if;
end $$;
revoke all on function public.register_action(bigint, text, text, boolean) from public, anon;
grant execute on function public.register_action(bigint, text, text, boolean) to authenticated;

create function public.set_humidity_limit(p_limit real)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'nao autenticado' using errcode = '28000'; end if;
  update public.settings set humidity_limit = p_limit, updated_at = now(), updated_by = auth.uid() where id = 1;
end $$;
revoke all on function public.set_humidity_limit(real) from public, anon;
grant execute on function public.set_humidity_limit(real) to authenticated;

create extension if not exists pg_net with schema extensions;

select vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'push_hook_secret', 'Confere chamadas do gatilho para a função send-alert');

create function public.push_config() returns jsonb
language sql security definer set search_path = '' as $$
  select jsonb_build_object(
    'hook', (select decrypted_secret from vault.decrypted_secrets where name = 'push_hook_secret'),
    'sa',   (select decrypted_secret from vault.decrypted_secrets where name = 'fcm_service_account'));
$$;
revoke all on function public.push_config() from public, anon, authenticated;
grant execute on function public.push_config() to service_role;

create function public.on_alert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform net.http_post(
    url := 'https://fbprfoyjutlaqttdruiq.supabase.co/functions/v1/send-alert',
    body := jsonb_build_object('id', new.id, 'humidity', new.humidity, 'humidity_limit', new.humidity_limit),
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-hook-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'push_hook_secret')));
  return new;
end $$;
revoke execute on function public.on_alert() from public, anon, authenticated;
create trigger alerts_push after insert on public.alerts for each row execute function public.on_alert();

create table public.members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now()
);
alter table public.members enable row level security;
create policy "membro ve o proprio cadastro" on public.members for select to authenticated using (user_id = (select auth.uid()));

create function public.is_member() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.members where user_id = auth.uid());
$$;
revoke all on function public.is_member() from public, anon;
grant execute on function public.is_member() to authenticated;

drop policy "logados leem o limite" on public.settings;
drop policy "logados leem leituras" on public.readings;
drop policy "logados leem alertas" on public.alerts;
drop policy "dono gerencia seu token" on public.push_tokens;
create policy "membros leem o limite" on public.settings for select to authenticated using ((select public.is_member()));
create policy "membros leem leituras" on public.readings for select to authenticated using ((select public.is_member()));
create policy "membros leem alertas" on public.alerts for select to authenticated using ((select public.is_member()));
create policy "membro gerencia seu token" on public.push_tokens for all to authenticated
  using (user_id = (select auth.uid()) and (select public.is_member()))
  with check (user_id = (select auth.uid()) and (select public.is_member()));

create or replace function public.register_action(p_alert bigint, p_action text, p_notes text, p_useful boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_member() then raise exception 'sem acesso' using errcode = '28000'; end if;
  update public.alerts
     set status = 'registrado', action = p_action, notes = nullif(trim(p_notes), ''),
         useful = p_useful, acted_by = auth.uid(), acted_at = now()
   where id = p_alert and status = 'aberto';
  if not found then raise exception 'alerta nao encontrado ou ja registrado' using errcode = 'P0002'; end if;
end $$;

create or replace function public.set_humidity_limit(p_limit real)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_member() then raise exception 'sem acesso' using errcode = '28000'; end if;
  update public.settings set humidity_limit = p_limit, updated_at = now(), updated_by = auth.uid() where id = 1;
end $$;

create function public.readings_bucketed(p_from timestamptz, p_to timestamptz, p_step_minutes int)
returns table (ts timestamptz, humidity real, temperature real, dew_point real)
language sql stable security invoker set search_path = '' as $$
  select date_bin(make_interval(mins => greatest(p_step_minutes, 1)), r.ts, p_from) as ts,
         avg(r.humidity)::real, avg(r.temperature)::real, avg(r.dew_point)::real
    from public.readings r
   where r.ts between p_from and p_to
   group by 1 order by 1;
$$;
revoke all on function public.readings_bucketed(timestamptz, timestamptz, int) from public, anon;
grant execute on function public.readings_bucketed(timestamptz, timestamptz, int) to authenticated;
