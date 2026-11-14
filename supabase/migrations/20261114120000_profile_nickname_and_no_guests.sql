-- A family may give the child a short nickname; it is optional and typed in the app, never taken from Apple.
alter table public.profiles
    add column nickname text check (nickname is null or char_length(nickname) between 1 and 20);

-- Anonymous sign-ins are gone (a guest stays on the iPad), so the abandoned-guest cleanup has nothing to find.
drop function public.abandoned_anonymous_users(timestamptz, int);
