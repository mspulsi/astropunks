-- Demo / testing aid: give a player a Cosmetic they do not own yet.
-- Cosmetic earning rules are out of scope (spec), so ownership is granted by
-- hand. Edit the email and Cosmetic name, then Run it in the SQL Editor.
-- Catalog names: Ember trail, Frost trail, Neon outline (starters),
--                Shadow outline, Gold avatar ring, Leaf ring.

insert into public.owned_cosmetics (profile_id, cosmetic_id)
select u.id, c.id
from auth.users u
join public.cosmetics c on c.name = 'Gold avatar ring'
where u.email = 'player@example.com'
on conflict do nothing;
