-- Executive Surfing · passo 1: esquema, registo e regras de acesso (RLS)

-- ========== TABELAS ==========
create table public.students (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null check (char_length(name) >= 2),
  phone text not null unique check (phone ~ '^9[0-9]{8}$'),
  email text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.classes (
  id uuid primary key default gen_random_uuid(),
  spot text not null check (spot in ('Matosinhos','Azurara','Maceda','Espinho')),
  starts_at timestamptz not null,
  capacity int not null default 8 check (capacity between 1 and 8),
  price_cents int not null default 2000 check (price_cents >= 0),
  cancelled boolean not null default false,
  created_at timestamptz not null default now()
);
create index on public.classes (starts_at);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','paid','cancelled','expired')),
  expires_at timestamptz,                 -- reserva por pagar expira 2h depois
  cancelled_at timestamptz,
  created_at timestamptz not null default now()
);
-- um aluno só pode ter uma reserva ativa por aula
create unique index bookings_ativa_uq on public.bookings (class_id, student_id)
  where status in ('pending','paid');
create index on public.bookings (student_id);

create table public.payments (            -- movimentos confirmados pelo coach
  id uuid primary key default gen_random_uuid(),
  booking_id uuid references public.bookings(id) on delete set null,
  student_id uuid not null references public.students(id) on delete cascade,
  kind text not null check (kind in ('aula','pack','reembolso','divida')),
  amount_cents int not null,              -- negativo = devolvido ao aluno
  note text,
  confirmed_at timestamptz not null default now()
);
create index on public.payments (student_id);

create table public.dues (                -- valores em dívida (ex.: 12,50 €)
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  booking_id uuid references public.bookings(id) on delete set null,
  amount_cents int not null check (amount_cents > 0),
  reason text not null,
  settled boolean not null default false,
  created_at timestamptz not null default now()
);
create index on public.dues (student_id);

create table public.progress (
  student_id uuid not null references public.students(id) on delete cascade,
  skill text not null,
  level int not null default 0 check (level between 0 and 5),
  updated_at timestamptz not null default now(),
  primary key (student_id, skill)
);

create table public.goals (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  class_id uuid references public.classes(id) on delete set null,
  goal text not null,
  created_at timestamptz not null default now()
);

create table public.notes (               -- nota do coach para o aluno
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

create table public.settings (
  key text primary key,
  value text not null
);
insert into public.settings (key, value) values
  ('coach_email', 'COACH_EMAIL_AQUI'),     -- << troca pelo email do coach
  ('mbway_number', '912 345 678'),         -- << troca pelo número MB Way
  ('price_cents', '2000'),
  ('pack_price_cents', '11000'),
  ('pack_size', '5');

-- ========== COACH ==========
create or replace function public.is_coach() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.settings
    where key = 'coach_email'
      and lower(value) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- ========== REGISTO: cria o aluno quando o email é confirmado ==========
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.raw_user_meta_data ->> 'name' is not null
     and new.raw_user_meta_data ->> 'phone' is not null then
    insert into public.students (id, name, phone, email)
    values (new.id,
            trim(new.raw_user_meta_data ->> 'name'),
            regexp_replace(new.raw_user_meta_data ->> 'phone', '\s', '', 'g'),
            new.email);
  end if;
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ========== VISTAS/FUNÇÕES: o aluno vê vagas e nomes, nada mais ==========
create view public.class_availability as
  select c.id, c.capacity,
         count(b.*) filter (where b.status in ('pending','paid'))::int as taken
  from public.classes c left join public.bookings b on b.class_id = c.id
  group by c.id;
grant select on public.class_availability to authenticated;

create or replace function public.class_roster(p_class uuid)
returns table (name text) language sql stable security definer set search_path = public as $$
  select s.name from public.bookings b
  join public.students s on s.id = b.student_id
  where b.class_id = p_class and b.status in ('pending','paid')
    and auth.uid() is not null
  order by b.created_at;
$$;
revoke all on function public.class_roster(uuid) from public, anon;
grant execute on function public.class_roster(uuid) to authenticated;

-- ========== RLS ==========
alter table public.students enable row level security;
alter table public.classes  enable row level security;
alter table public.bookings enable row level security;
alter table public.payments enable row level security;
alter table public.dues     enable row level security;
alter table public.progress enable row level security;
alter table public.goals    enable row level security;
alter table public.notes    enable row level security;
alter table public.settings enable row level security;

-- students: o aluno vê/edita o seu registo (sem poder mudar 'active'); coach vê e altera tudo
create policy students_ver on public.students for select using (id = auth.uid() or public.is_coach());
create policy students_coach on public.students for all using (public.is_coach()) with check (public.is_coach());
revoke update on public.students from authenticated;
grant update (name) on public.students to authenticated;
create policy students_nome on public.students for update using (id = auth.uid()) with check (id = auth.uid());

-- classes: todos os autenticados leem; só o coach escreve
create policy classes_ver on public.classes for select to authenticated using (true);
create policy classes_coach on public.classes for all using (public.is_coach()) with check (public.is_coach());

-- bookings: aluno vê as suas (criar/cancelar será por funções no passo 2); coach tudo
create policy bookings_ver on public.bookings for select using (student_id = auth.uid() or public.is_coach());
create policy bookings_coach on public.bookings for all using (public.is_coach()) with check (public.is_coach());

-- payments e dues: aluno só lê os seus; só o coach altera
create policy payments_ver on public.payments for select using (student_id = auth.uid() or public.is_coach());
create policy payments_coach on public.payments for all using (public.is_coach()) with check (public.is_coach());
create policy dues_ver on public.dues for select using (student_id = auth.uid() or public.is_coach());
create policy dues_coach on public.dues for all using (public.is_coach()) with check (public.is_coach());

-- progress, goals, notes
create policy progress_ver on public.progress for select using (student_id = auth.uid() or public.is_coach());
create policy progress_coach on public.progress for all using (public.is_coach()) with check (public.is_coach());
create policy goals_ver on public.goals for select using (student_id = auth.uid() or public.is_coach());
create policy goals_aluno on public.goals for insert with check (student_id = auth.uid());
create policy goals_coach on public.goals for all using (public.is_coach()) with check (public.is_coach());
create policy notes_ver on public.notes for select using (student_id = auth.uid() or public.is_coach());
create policy notes_coach on public.notes for all using (public.is_coach()) with check (public.is_coach());

-- settings: todos leem (menos o email do coach); só o coach altera
create policy settings_ver on public.settings for select to authenticated
  using (key <> 'coach_email' or public.is_coach());
create policy settings_coach on public.settings for all using (public.is_coach()) with check (public.is_coach());
