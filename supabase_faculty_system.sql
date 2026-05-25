create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  uploaded_by uuid not null references auth.users(id) on delete cascade,
  branch text not null,
  year text not null,
  subject text not null,
  due_date timestamptz,
  file_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.timetables (
  id uuid primary key default gen_random_uuid(),
  branch text not null,
  year text not null,
  title text not null,
  description text,
  file_url text,
  updated_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (branch, year)
);

create table if not exists public.notices (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  posted_by uuid not null references auth.users(id) on delete cascade,
  audience text not null default 'all'
    check (audience in ('all', 'branch', 'year', 'branch_year')),
  branch text,
  year text,
  created_at timestamptz not null default now()
);

create index if not exists assignments_branch_year_idx
  on public.assignments (branch, year);

create index if not exists timetables_branch_year_idx
  on public.timetables (branch, year);

create index if not exists notices_audience_branch_year_idx
  on public.notices (audience, branch, year);
