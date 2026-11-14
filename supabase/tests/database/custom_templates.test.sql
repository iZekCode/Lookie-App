begin;
select plan(10);

-- Two users with a profile and one template each.
insert into auth.users (id, is_anonymous) values
    ('00000000-0000-0000-0000-0000000000c1', true),
    ('00000000-0000-0000-0000-0000000000c2', true);
insert into public.profiles (id, consented_at, consent_version) values
    ('00000000-0000-0000-0000-0000000000c1', now(), 1),
    ('00000000-0000-0000-0000-0000000000c2', now(), 1);
insert into public.custom_templates (id, user_id, title, paths, created_at) values
    ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000c1', 'Kucing', '["M 0 0 L 10 10"]', now()),
    ('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000c2', 'Roket', '["M 0 0 L 10 10"]', now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1","role":"authenticated"}', true);

select is((select count(*) from public.custom_templates), 1::bigint, 'A sees only their own template');
select lives_ok(
    $$insert into public.custom_templates (id, user_id, title, paths, created_at)
      values ('30000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000c1', 'Bola', '["M 0 0 L 9 9"]', now())$$,
    'A can insert a template for themselves');
select throws_ok(
    $$insert into public.custom_templates (id, user_id, title, paths, created_at)
      values ('30000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000c2', 'Bola', '["M 0 0 L 9 9"]', now())$$,
    '42501', null, 'A cannot insert a template for B');
select is_empty(
    $$update public.custom_templates set title = 'x' where id = '30000000-0000-0000-0000-000000000002' returning id$$,
    'A cannot update the template of B');
select isnt_empty(
    $$update public.custom_templates set deleted_at = now() where id = '30000000-0000-0000-0000-000000000001' returning id$$,
    'A can tombstone their own template');
select throws_ok(
    $$insert into public.custom_templates (id, user_id, title, paths, created_at)
      values ('30000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000c1', '', '["M 0 0 L 9 9"]', now())$$,
    '23514', null, 'an empty title is refused');
select throws_ok(
    $$insert into public.custom_templates (id, user_id, title, paths, created_at)
      values ('30000000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000c1', 'X', '"M 0 0"', now())$$,
    '23514', null, 'paths must be a list');
select is((select count(*) from public.template_generations), 0::bigint, 'A cannot read the request log');
select throws_ok(
    $$insert into public.template_generations (user_id) values ('00000000-0000-0000-0000-0000000000c1')$$,
    '42501', null, 'A cannot write the request log');

reset role;
delete from auth.users where id = '00000000-0000-0000-0000-0000000000c2';
select is((select count(*) from public.custom_templates where user_id = '00000000-0000-0000-0000-0000000000c2'), 0::bigint,
    'deleting a user removes their templates');

select * from finish();
rollback;
