create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '',
  email text not null default '',
  role text not null default 'student'
    check (role in ('student', 'faculty', 'principal', 'admin')),
  branch text not null default '',
  year text not null default '',
  subjects text[] not null default '{}',
  permissions jsonb not null default '{}'::jsonb,
  pin text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "Profiles are readable by the signed-in user" on public.profiles;
create policy "Profiles are readable by the signed-in user"
  on public.profiles
  for select
  using (auth.uid() = id);

drop policy if exists "Users can create their own profile" on public.profiles;
create policy "Users can create their own profile"
  on public.profiles
  for insert
  with check (auth.uid() = id);

drop policy if exists "Users can update their own profile" on public.profiles;
create policy "Users can update their own profile"
  on public.profiles
  for update
  using (auth.uid() = id)
  with check (auth.uid() = id);
