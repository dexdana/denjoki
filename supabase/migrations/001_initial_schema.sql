-- JokiHub initial schema. Jalankan di Supabase SQL Editor.
create extension if not exists pgcrypto;
create type public.app_role as enum ('user','joker','merchant','assistant','admin');
create type public.order_status as enum ('awaiting_joker','in_progress','joker_completed','completed','cancelled','disputed');
create type public.transaction_status as enum ('pending','merchant_confirmed','user_confirmed','completed','rejected','disputed');
create type public.transaction_kind as enum ('deposit','withdrawal','order_payment','order_payout','referral_commission','fee','refund');

create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 username text unique,
 role public.app_role not null default 'user',
 avatar_url text,
 phone text,
 is_suspended boolean not null default false,
 email_verified boolean not null default false,
 created_at timestamptz not null default now()
);
create table public.wallets (
 user_id uuid primary key references public.profiles(id) on delete cascade,
 available_balance numeric(18,2) not null default 0 check(available_balance>=0),
 held_balance numeric(18,2) not null default 0 check(held_balance>=0),
 updated_at timestamptz not null default now()
);
create table public.games(id uuid primary key default gen_random_uuid(),name text unique not null,slug text unique not null,icon_url text,is_active boolean not null default true);
create table public.services(
 id uuid primary key default gen_random_uuid(),joker_id uuid not null references public.profiles(id),
 game_id uuid not null references public.games(id),title text not null,description text not null default '',
 category text not null,price numeric(18,2) not null check(price>0),estimated_minutes integer,
 is_active boolean not null default true,created_at timestamptz not null default now()
);
create table public.orders(
 id uuid primary key default gen_random_uuid(),buyer_id uuid not null references public.profiles(id),
 joker_id uuid not null references public.profiles(id),service_id uuid not null references public.services(id),
 status public.order_status not null default 'awaiting_joker',
 total_amount numeric(18,2) not null check(total_amount>0),platform_fee numeric(18,2) not null default 0,
 referral_fee numeric(18,2) not null default 0,requirements jsonb not null default '{}',
 idempotency_key text unique not null,created_at timestamptz not null default now(),updated_at timestamptz not null default now()
);
create table public.escrow_transactions(
 id uuid primary key default gen_random_uuid(),order_id uuid not null unique references public.orders(id),
 buyer_id uuid not null references public.profiles(id),joker_id uuid not null references public.profiles(id),
 amount numeric(18,2) not null check(amount>0),status text not null default 'held' check(status in ('held','released','refunded','disputed')),
 created_at timestamptz not null default now(),released_at timestamptz
);
create table public.merchants(
 user_id uuid primary key references public.profiles(id),display_name text not null,description text default '',
 is_active boolean not null default false,kyc_status text not null default 'unverified',
 created_at timestamptz not null default now()
);
create table public.merchant_ads(
 id uuid primary key default gen_random_uuid(),merchant_id uuid not null references public.merchants(user_id),
 title text not null,service_type text not null check(service_type in ('deposit','withdrawal','both')),
 min_amount numeric(18,2) default 10000,max_amount numeric(18,2),is_active boolean not null default true,created_at timestamptz not null default now()
);
create table public.merchant_transactions(
 id uuid primary key default gen_random_uuid(),merchant_id uuid not null references public.merchants(user_id),
 customer_id uuid not null references public.profiles(id),kind public.transaction_kind not null check(kind in ('deposit','withdrawal')),
 status public.transaction_status not null default 'pending',amount numeric(18,2) not null check(amount>0),
 account_number text,contact_phone text,payment_proof_url text,idempotency_key text unique not null,
 merchant_confirmed_at timestamptz,customer_confirmed_at timestamptz,created_at timestamptz not null default now()
);
create table public.disputes(id uuid primary key default gen_random_uuid(),order_id uuid not null references public.orders(id),opened_by uuid not null references public.profiles(id),reason text not null,evidence_urls text[] default '{}',status text not null default 'open',resolution text,resolved_by uuid references public.profiles(id),created_at timestamptz not null default now());
create table public.conversations(id uuid primary key default gen_random_uuid(),order_id uuid unique references public.orders(id),created_at timestamptz not null default now());
create table public.messages(id uuid primary key default gen_random_uuid(),conversation_id uuid not null references public.conversations(id),sender_id uuid not null references public.profiles(id),body text not null,created_at timestamptz not null default now());
create table public.notifications(id uuid primary key default gen_random_uuid(),user_id uuid not null references public.profiles(id),title text not null,body text not null,read_at timestamptz,created_at timestamptz not null default now());
create table public.reviews(id uuid primary key default gen_random_uuid(),order_id uuid unique not null references public.orders(id),reviewer_id uuid not null references public.profiles(id),joker_id uuid not null references public.profiles(id),rating int not null check(rating between 1 and 5),comment text default '',created_at timestamptz not null default now());
create table public.referrals(id uuid primary key default gen_random_uuid(),referrer_id uuid not null references public.profiles(id),referred_id uuid unique not null references public.profiles(id),referral_code text unique not null,created_at timestamptz not null default now());
create table public.referral_commissions(id uuid primary key default gen_random_uuid(),referral_id uuid not null references public.referrals(id),source_order_id uuid not null references public.orders(id),base_amount numeric(18,2) not null,rate numeric(5,4) not null default 0.05,commission_amount numeric(18,2) not null,status text not null default 'pending',created_at timestamptz not null default now(),unique(source_order_id));
create table public.kyc_verifications(id uuid primary key default gen_random_uuid(),user_id uuid not null references public.profiles(id),provider text not null default 'sumsub',provider_applicant_id text,status text not null default 'pending',reviewed_at timestamptz,created_at timestamptz not null default now());
create table public.support_tickets(id uuid primary key default gen_random_uuid(),user_id uuid not null references public.profiles(id),subject text not null,description text not null,status text not null default 'open',assigned_to uuid references public.profiles(id),created_at timestamptz not null default now());
create table public.banners(id uuid primary key default gen_random_uuid(),title text not null,image_url text,link_url text,is_active boolean not null default true,sort_order int not null default 0);
create table public.activity_logs(id uuid primary key default gen_random_uuid(),actor_id uuid references public.profiles(id),action text not null,entity_type text,entity_id uuid,metadata jsonb default '{}',created_at timestamptz not null default now());
create table public.platform_settings(key text primary key,value jsonb not null,updated_at timestamptz not null default now());
insert into public.platform_settings(key,value) values ('platform_fee_percent','5'::jsonb),('referral_commission_percent','5'::jsonb) on conflict do nothing;
insert into public.games(name,slug) values ('Mobile Legends','mobile-legends'),('Free Fire','free-fire'),('PUBG Mobile','pubg-mobile'),('Genshin Impact','genshin-impact') on conflict do nothing;

-- Profile and wallet are created automatically on Supabase Auth signup.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,full_name,username) values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),nullif(new.raw_user_meta_data->>'username',''));
 insert into public.wallets(user_id) values(new.id);
 return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Role helper; clients cannot assign their own role.
create or replace function public.current_app_role() returns public.app_role language sql stable security definer set search_path=public as $$
 select role from public.profiles where id=auth.uid()
$$;
create or replace function public.is_staff() returns boolean language sql stable security definer set search_path=public as $$
 select coalesce(public.current_app_role() in ('admin','assistant'),false)
$$;

alter table public.profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.games enable row level security;
alter table public.services enable row level security;
alter table public.orders enable row level security;
alter table public.escrow_transactions enable row level security;
alter table public.merchants enable row level security;
alter table public.merchant_ads enable row level security;
alter table public.merchant_transactions enable row level security;
alter table public.disputes enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;
alter table public.reviews enable row level security;
alter table public.referrals enable row level security;
alter table public.referral_commissions enable row level security;
alter table public.kyc_verifications enable row level security;
alter table public.support_tickets enable row level security;
alter table public.banners enable row level security;
alter table public.activity_logs enable row level security;
alter table public.platform_settings enable row level security;

create policy "profiles public read" on public.profiles for select using (true);
create policy "profile self update" on public.profiles for update using (auth.uid()=id) with check (auth.uid()=id);
create policy "wallet own read" on public.wallets for select using (auth.uid()=user_id or public.is_staff());
create policy "games public read" on public.games for select using (is_active or public.is_staff());
create policy "services public read" on public.services for select using (is_active or auth.uid()=joker_id or public.is_staff());
create policy "joker manages own services" on public.services for all using (auth.uid()=joker_id or public.is_staff()) with check (auth.uid()=joker_id or public.is_staff());
create policy "orders participant read" on public.orders for select using (auth.uid()=buyer_id or auth.uid()=joker_id or public.is_staff());
create policy "orders buyer create" on public.orders for insert with check (auth.uid()=buyer_id);
create policy "escrow participant read" on public.escrow_transactions for select using (auth.uid()=buyer_id or auth.uid()=joker_id or public.is_staff());
create policy "merchant public active read" on public.merchants for select using (is_active or auth.uid()=user_id or public.is_staff());
create policy "merchant own update" on public.merchants for update using (auth.uid()=user_id or public.is_staff()) with check (auth.uid()=user_id or public.is_staff());
create policy "merchant ads public read" on public.merchant_ads for select using (is_active or public.is_staff() or exists(select 1 from public.merchants m where m.user_id=merchant_id and m.user_id=auth.uid()));
create policy "merchant transaction participants read" on public.merchant_transactions for select using (auth.uid()=merchant_id or auth.uid()=customer_id or public.is_staff());
create policy "customer creates merchant request" on public.merchant_transactions for insert with check (auth.uid()=customer_id);
create policy "dispute participant read" on public.disputes for select using (public.is_staff() or auth.uid()=opened_by or exists(select 1 from public.orders o where o.id=order_id and (o.buyer_id=auth.uid() or o.joker_id=auth.uid())));
create policy "participant opens dispute" on public.disputes for insert with check (auth.uid()=opened_by);
create policy "conversation participant read" on public.conversations for select using (public.is_staff() or exists(select 1 from public.orders o where o.id=order_id and (o.buyer_id=auth.uid() or o.joker_id=auth.uid())));
create policy "message participant read" on public.messages for select using (exists(select 1 from public.conversations c join public.orders o on o.id=c.order_id where c.id=conversation_id and (o.buyer_id=auth.uid() or o.joker_id=auth.uid() or public.is_staff())));
create policy "message participant send" on public.messages for insert with check (auth.uid()=sender_id and exists(select 1 from public.conversations c join public.orders o on o.id=c.order_id where c.id=conversation_id and (o.buyer_id=auth.uid() or o.joker_id=auth.uid())));
create policy "notification own read" on public.notifications for select using (auth.uid()=user_id);
create policy "review public read" on public.reviews for select using (true);
create policy "referral own read" on public.referrals for select using (auth.uid()=referrer_id or auth.uid()=referred_id or public.is_staff());
create policy "commission owner read" on public.referral_commissions for select using (public.is_staff() or exists(select 1 from public.referrals r where r.id=referral_id and r.referrer_id=auth.uid()));
create policy "kyc own read" on public.kyc_verifications for select using (auth.uid()=user_id or public.is_staff());
create policy "tickets own read" on public.support_tickets for select using (auth.uid()=user_id or public.is_staff());
create policy "ticket own create" on public.support_tickets for insert with check (auth.uid()=user_id);
create policy "banners public read" on public.banners for select using (is_active or public.is_staff());
create policy "activity staff read" on public.activity_logs for select using (public.is_staff() or auth.uid()=actor_id);
create policy "settings public read" on public.platform_settings for select using (true);

-- IMPORTANT: no client-side policies permit wallet/escrow balance writes.
-- Implement money movement in SECURITY DEFINER RPCs after server-side validation,
-- with row locks (SELECT ... FOR UPDATE), state checks, and idempotency keys.
-- Keep the Supabase service_role secret exclusively in trusted server/Edge Functions.
