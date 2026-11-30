-- ===== Tables (from the BAS ERD) =====
create table publishers (
  id serial primary key,
  name text not null
);

create table stockists (
  id serial primary key,
  name text not null,
  phone text,
  address text
);

create table books (
  isbn text primary key,
  title text not null,
  author text not null,
  price numeric(10,2) not null check (price >= 0),
  copies_in_stock int not null default 0 check (copies_in_stock >= 0),
  rack_no text,
  avg_procurement_days int not null default 7 check (avg_procurement_days > 0),
  publisher_id int references publishers(id)
);

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text,
  role text not null default 'clerk' check (role in ('clerk','employee','manager'))
);

create table sales (
  id serial primary key,
  sale_date timestamptz not null default now(),
  total_amount numeric(10,2) not null default 0,
  employee_id uuid references profiles(id)
);

create table sale_items (
  sale_id int references sales(id) on delete cascade,
  isbn text references books(isbn),
  quantity int not null check (quantity > 0),
  unit_price numeric(10,2) not null,
  primary key (sale_id, isbn)
);

create table supplies (
  id serial primary key,
  supply_date timestamptz not null default now(),
  stockist_id int references stockists(id),
  received_by uuid references profiles(id)
);

create table supply_items (
  supply_id int references supplies(id) on delete cascade,
  isbn text references books(isbn),
  quantity int not null check (quantity > 0),
  primary key (supply_id, isbn)
);

create table book_requests (
  id serial primary key,
  title text not null,
  author text,
  publisher_details text,
  request_count int not null default 1
);

-- ===== Auto-create a profile for each new auth user =====
create function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, name)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', new.email));
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ===== Role helper (security definer avoids RLS recursion on profiles) =====
create function public.app_role()
returns text language sql stable security definer set search_path = public as $$
  select role from profiles where id = auth.uid()
$$;

-- ===== Row Level Security =====
alter table publishers    enable row level security;
alter table stockists     enable row level security;
alter table books         enable row level security;
alter table profiles      enable row level security;
alter table sales         enable row level security;
alter table sale_items    enable row level security;
alter table supplies      enable row level security;
alter table supply_items  enable row level security;
alter table book_requests enable row level security;

-- Customers (no login) can search books
create policy "anyone reads books"      on books      for select using (true);
create policy "anyone reads publishers" on publishers for select using (true);

-- Staff write rules
create policy "staff add books" on books for insert
  with check (app_role() in ('employee','manager'));
create policy "manager edits books" on books for update
  using (app_role() = 'manager');
create policy "manager manages publishers" on publishers for all
  using (app_role() = 'manager') with check (app_role() = 'manager');
create policy "manager manages stockists" on stockists for all
  using (app_role() = 'manager') with check (app_role() = 'manager');
create policy "staff read stockists" on stockists for select
  using (app_role() in ('employee','manager'));

-- Profiles
create policy "read own profile or manager reads all" on profiles for select
  using (id = auth.uid() or app_role() = 'manager');
create policy "manager updates profiles" on profiles for update
  using (app_role() = 'manager');

-- Reports and records: managers read; writes go through functions
create policy "manager reads sales"        on sales        for select using (app_role() = 'manager');
create policy "manager reads sale_items"   on sale_items   for select using (app_role() = 'manager');
create policy "staff read supplies"        on supplies     for select using (app_role() in ('employee','manager'));
create policy "staff read supply_items"    on supply_items for select using (app_role() in ('employee','manager'));
create policy "manager reads requests"     on book_requests for select using (app_role() = 'manager');