-- Pictures to trace that a child made with "Buat Sendiri"; the id is created on the client so a retried insert is safe.
create table public.custom_templates (
    id uuid primary key,
    user_id uuid not null references public.profiles(id) on delete cascade,
    title text not null check (char_length(title) between 1 and 40),
    paths jsonb not null check (jsonb_typeof(paths) = 'array' and pg_column_size(paths) < 65536),
    eyes jsonb not null default '[]' check (jsonb_typeof(eyes) = 'array'),
    created_at timestamptz not null,
    updated_at timestamptz not null default now(),
    deleted_at timestamptz
);

-- The picker lists a user's live templates, newest first.
create index custom_templates_user_created_at_idx
    on public.custom_templates (user_id, created_at desc)
    where deleted_at is null;

create trigger custom_templates_set_updated_at
    before update on public.custom_templates
    for each row execute function public.set_updated_at();

alter table public.custom_templates enable row level security;

-- A user has full access to their own templates only, the same rule as paintings.
create policy "custom_templates_select_own" on public.custom_templates
    for select to authenticated
    using (user_id = (select auth.uid()));

create policy "custom_templates_insert_own" on public.custom_templates
    for insert to authenticated
    with check (user_id = (select auth.uid()));

create policy "custom_templates_update_own" on public.custom_templates
    for update to authenticated
    using (user_id = (select auth.uid()))
    with check (user_id = (select auth.uid()));

create policy "custom_templates_delete_own" on public.custom_templates
    for delete to authenticated
    using (user_id = (select auth.uid()));

-- One row per drawing request, so make-template can limit how many an account asks for each day.
-- Only the service role (the function) touches it: row level security is on and there are no policies.
create table public.template_generations (
    id bigint generated always as identity primary key,
    user_id uuid not null references public.profiles(id) on delete cascade,
    created_at timestamptz not null default now()
);

create index template_generations_user_created_at_idx
    on public.template_generations (user_id, created_at desc);

alter table public.template_generations enable row level security;

-- A user who only made templates (no painting yet) is not abandoned.
create or replace function public.abandoned_anonymous_users(cutoff timestamptz, max_rows int default 100)
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
    select u.id
    from auth.users u
    where u.is_anonymous
      and u.created_at < cutoff
      and not exists (select 1 from public.paintings p where p.user_id = u.id)
      and not exists (select 1 from public.custom_templates t where t.user_id = u.id)
    order by u.created_at
    limit max_rows;
$$;

revoke execute on function public.abandoned_anonymous_users(timestamptz, int) from public, anon, authenticated;
grant execute on function public.abandoned_anonymous_users(timestamptz, int) to service_role;
