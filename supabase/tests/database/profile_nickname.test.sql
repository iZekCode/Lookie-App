begin;
select plan(7);

insert into auth.users (id) values
    ('00000000-0000-0000-0000-0000000000c1'),
    ('00000000-0000-0000-0000-0000000000c2');
insert into public.profiles (id, consented_at, consent_version) values
    ('00000000-0000-0000-0000-0000000000c1', now(), 1),
    ('00000000-0000-0000-0000-0000000000c2', now(), 1);

select is((select nickname from public.profiles where id = '00000000-0000-0000-0000-0000000000c1'), null,
    'a profile starts without a nickname');
select throws_ok(
    $$update public.profiles set nickname = '' where id = '00000000-0000-0000-0000-0000000000c1'$$,
    '23514', null, 'an empty nickname is refused');
select throws_ok(
    $$update public.profiles set nickname = repeat('a', 21) where id = '00000000-0000-0000-0000-0000000000c1'$$,
    '23514', null, 'a nickname over 20 characters is refused');
select lives_ok(
    $$update public.profiles set nickname = repeat('a', 20) where id = '00000000-0000-0000-0000-0000000000c1'$$,
    'a nickname of 20 characters is fine');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1","role":"authenticated"}', true);

select lives_ok(
    $$update public.profiles set nickname = 'Bintang' where id = '00000000-0000-0000-0000-0000000000c1'$$,
    'a user can set their own nickname');
select is_empty(
    $$update public.profiles set nickname = 'Mau' where id = '00000000-0000-0000-0000-0000000000c2' returning id$$,
    'a user cannot change the nickname of another user');
select is((select nickname from public.profiles), 'Bintang', 'the user reads their own nickname');

select * from finish();
rollback;
