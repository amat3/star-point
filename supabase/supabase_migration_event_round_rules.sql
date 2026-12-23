-- Rules of ONE round of an event's draw, set by an admin for a draw that needs something specific:
--  - 'partners': player_a and player_b are partners in that round.
--  - 'rivals': player_a and player_b play on the same court, on opposite sides, in that round.
-- Any other round is free for them. Unlike event_draw_rules (fixed pairs, women's court), the automatic draw follows
-- these rules, and so does the generator. Admins only (players never see them). Rows are added with SQL for now.
--
-- Safe to apply before or after the code that reads it: until it exists the draw simply finds no rules.

create table if not exists public.event_round_rules (
  id uuid not null default gen_random_uuid() primary key,
  event_id uuid not null references public.events(id) on delete cascade,
  round smallint not null check (round >= 1),
  relation text not null check (relation in ('partners', 'rivals')),
  player_a uuid not null references public.profiles(id) on delete cascade,
  player_b uuid not null references public.profiles(id) on delete cascade,
  created_by uuid not null references public.profiles(id),
  created_at timestamp with time zone not null default now(),
  constraint event_round_rules_players check (player_a <> player_b)
);

-- The same rule only once per event and round, whatever the order of the two players
create unique index if not exists event_round_rules_unique on public.event_round_rules
  (event_id, round, relation, least(player_a, player_b), greatest(player_a, player_b));

alter table public.event_round_rules enable row level security;

create policy "Admin full access on event_round_rules" on public.event_round_rules as permissive for all to authenticated
  using (exists (select 1 from public.profiles where profiles.id = (select auth.uid()) and profiles.role = 'admin'))
  with check (exists (select 1 from public.profiles where profiles.id = (select auth.uid()) and profiles.role = 'admin'));
