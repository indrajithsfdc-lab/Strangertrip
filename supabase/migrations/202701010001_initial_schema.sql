create extension if not exists pgcrypto;

do $$ begin create type public.kyc_status as enum ('unverified','pending','verified','rejected'); exception when duplicate_object then null; end $$;
do $$ begin create type public.trip_status as enum ('draft','published','cancelled','completed'); exception when duplicate_object then null; end $$;
do $$ begin create type public.member_status as enum ('pending','approved','rejected','cancelled'); exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default 'Traveler',
 avatar_url text,
 bio text,
 phone text,
 kyc_status public.kyc_status not null default 'unverified',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.kyc_verifications (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 provider text not null,
 provider_reference text not null unique,
 status public.kyc_status not null default 'pending',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.trips (
 id uuid primary key default gen_random_uuid(),
 host_id uuid not null references public.profiles(id),
 title text not null,
 destination text not null,
 description text,
 start_date date not null,
 end_date date not null,
 total_seats integer not null check(total_seats > 0),
 available_seats integer not null check(available_seats between 0 and total_seats),
 budget_per_person numeric(12,2) not null check(budget_per_person > 0),
 vibe_tags text[] not null default '{}',
 gender_preference text not null default 'any' check(gender_preference in ('any','women','men')),
 latitude double precision,
 longitude double precision,
 status public.trip_status not null default 'draft',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 check(end_date >= start_date)
);
create table if not exists public.trip_members (
 id uuid primary key default gen_random_uuid(),
 trip_id uuid not null references public.trips(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 status public.member_status not null default 'pending',
 intro_message text,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(trip_id,user_id)
);
create table if not exists public.itinerary_items (
 id uuid primary key default gen_random_uuid(),
 trip_id uuid not null references public.trips(id) on delete cascade,
 day_number integer not null check(day_number > 0),
 title text not null,
 details text,
 starts_at timestamptz,
 created_at timestamptz not null default now()
);
create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(),
 trip_id uuid not null references public.trips(id) on delete cascade,
 sender_id uuid not null references public.profiles(id),
 content text not null check(length(trim(content)) between 1 and 4000),
 created_at timestamptz not null default now()
);
create table if not exists public.reviews (
 id uuid primary key default gen_random_uuid(),
 trip_id uuid not null references public.trips(id) on delete cascade,
 reviewer_id uuid not null references public.profiles(id),
 reviewee_id uuid not null references public.profiles(id),
 rating smallint not null check(rating between 1 and 5),
 content text,
 created_at timestamptz not null default now(),
 unique(trip_id,reviewer_id,reviewee_id)
);
create table if not exists public.expenses (
 id uuid primary key default gen_random_uuid(),
 trip_id uuid not null references public.trips(id) on delete cascade,
 paid_by uuid not null references public.profiles(id),
 description text not null,
 amount numeric(12,2) not null check(amount > 0),
 currency char(3) not null default 'INR',
 created_at timestamptz not null default now()
);
create index if not exists trips_discovery_idx on public.trips(status,start_date,destination);
create index if not exists trip_members_trip_status_idx on public.trip_members(trip_id,status);
create index if not exists messages_trip_created_idx on public.messages(trip_id,created_at);
create index if not exists itinerary_trip_day_idx on public.itinerary_items(trip_id,day_number);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,display_name,avatar_url,phone)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',new.raw_user_meta_data->>'name','Traveler'),
 new.raw_user_meta_data->>'avatar_url',new.phone) on conflict(id) do nothing;
 return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Prevent authenticated clients from changing their own KYC state.
create or replace function public.prevent_self_kyc_change()
returns trigger language plpgsql set search_path=public as $$
begin
 if auth.uid() is not null and new.kyc_status is distinct from old.kyc_status then
   raise exception 'KYC status can only be changed by a trusted server';
 end if;
 new.updated_at=now();
 return new;
end; $$;
drop trigger if exists profiles_protect_kyc on public.profiles;
create trigger profiles_protect_kyc before update on public.profiles for each row execute procedure public.prevent_self_kyc_change();

alter table public.profiles enable row level security;
alter table public.kyc_verifications enable row level security;
alter table public.trips enable row level security;
alter table public.trip_members enable row level security;
alter table public.itinerary_items enable row level security;
alter table public.messages enable row level security;
alter table public.reviews enable row level security;
alter table public.expenses enable row level security;

create policy "authenticated users can view profiles" on public.profiles for select to authenticated using(true);
create policy "users create own profile" on public.profiles for insert to authenticated with check(id=auth.uid());
create policy "users update own profile" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy "users read own KYC records" on public.kyc_verifications for select to authenticated using(user_id=auth.uid());

create policy "published trips and own hosted trips are visible" on public.trips for select to authenticated using(status='published' or host_id=auth.uid());
create policy "verified users create trips" on public.trips for insert to authenticated with check(host_id=auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.kyc_status='verified'));
create policy "hosts update own trips" on public.trips for update to authenticated using(host_id=auth.uid()) with check(host_id=auth.uid());
create policy "hosts delete own draft trips" on public.trips for delete to authenticated using(host_id=auth.uid() and status='draft');

create policy "members and hosts read membership" on public.trip_members for select to authenticated using(user_id=auth.uid() or exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid()));
create policy "users request to join" on public.trip_members for insert to authenticated with check(user_id=auth.uid() and status='pending');
create policy "users cancel own pending request" on public.trip_members for update to authenticated using(user_id=auth.uid() and status='pending') with check(user_id=auth.uid() and status='cancelled');

create policy "published trip itinerary visible" on public.itinerary_items for select to authenticated using(exists(select 1 from public.trips t where t.id=trip_id and t.status='published') or exists(select 1 from public.trip_members m where m.trip_id=itinerary_items.trip_id and m.user_id=auth.uid() and m.status='approved'));
create policy "hosts manage itinerary" on public.itinerary_items for all to authenticated using(exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid())) with check(exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid()));

create policy "approved members and host read messages" on public.messages for select to authenticated using(exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid()) or exists(select 1 from public.trip_members m where m.trip_id=messages.trip_id and m.user_id=auth.uid() and m.status='approved'));
create policy "approved members and host send messages" on public.messages for insert to authenticated with check(sender_id=auth.uid() and (exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid()) or exists(select 1 from public.trip_members m where m.trip_id=messages.trip_id and m.user_id=auth.uid() and m.status='approved')));

create policy "participants read reviews" on public.reviews for select to authenticated using(reviewer_id=auth.uid() or reviewee_id=auth.uid());
create policy "approved members write reviews" on public.reviews for insert to authenticated with check(reviewer_id=auth.uid() and exists(select 1 from public.trip_members m where m.trip_id=reviews.trip_id and m.user_id=auth.uid() and m.status='approved'));
create policy "approved members read expenses" on public.expenses for select to authenticated using(exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid()) or exists(select 1 from public.trip_members m where m.trip_id=expenses.trip_id and m.user_id=auth.uid() and m.status='approved'));
create policy "approved members add expenses" on public.expenses for insert to authenticated with check(paid_by=auth.uid() and (exists(select 1 from public.trips t where t.id=trip_id and t.host_id=auth.uid()) or exists(select 1 from public.trip_members m where m.trip_id=expenses.trip_id and m.user_id=auth.uid() and m.status='approved')));

create or replace function public.approve_trip_request(p_request_id uuid)
returns void language plpgsql security definer set search_path=public as $$
declare v_trip_id uuid; v_host_id uuid; v_status public.member_status; v_available integer;
begin
 select trip_id,status into v_trip_id,v_status from public.trip_members where id=p_request_id for update;
 if not found then raise exception 'Join request not found'; end if;
 select host_id,available_seats into v_host_id,v_available from public.trips where id=v_trip_id for update;
 if v_host_id<>auth.uid() then raise exception 'Only the host can approve requests'; end if;
 if v_status<>'pending' then raise exception 'Request is not pending'; end if;
 if v_available<1 then raise exception 'No seats available'; end if;
 update public.trips set available_seats=available_seats-1,updated_at=now() where id=v_trip_id;
 update public.trip_members set status='approved',updated_at=now() where id=p_request_id;
end; $$;
revoke all on function public.approve_trip_request(uuid) from public;
grant execute on function public.approve_trip_request(uuid) to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('avatars','avatars',true,5242880,array['image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('trip-covers','trip-covers',true,5242880,array['image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
create policy "users upload own avatar" on storage.objects for insert to authenticated with check(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "users update own avatar" on storage.objects for update to authenticated using(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text) with check(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "hosts upload trip cover" on storage.objects for insert to authenticated with check(bucket_id='trip-covers' and (storage.foldername(name))[1]=auth.uid()::text);
