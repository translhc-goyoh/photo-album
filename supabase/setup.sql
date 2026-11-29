-- ─────────────────────────────────────────────────────────────
--  가족 사진첩 Supabase 설정
--  Supabase 대시보드 → SQL Editor 에 전부 붙여 넣고 Run 하세요.
--  여러 번 실행해도 안전합니다.
-- ─────────────────────────────────────────────────────────────

-- 1) 가족 명단 ------------------------------------------------
create table if not exists public.family_members (
  email        text primary key check (email = lower(email)),
  display_name text not null check (char_length(display_name) between 1 and 20),
  created_at   timestamptz not null default now()
);

alter table public.family_members enable row level security;

-- 지금 로그인한 사람이 가족 명단에 있는지
create or replace function public.is_family()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.family_members m
    where m.email = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- 지금 로그인한 사람의 가족 이름 (명단에 없으면 null)
create or replace function public.my_family_name()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select m.display_name
  from public.family_members m
  where m.email = lower(coalesce(auth.jwt() ->> 'email', ''));
$$;

revoke all on function public.is_family() from public, anon;
revoke all on function public.my_family_name() from public, anon;
grant execute on function public.is_family() to authenticated;
grant execute on function public.my_family_name() to authenticated;

drop policy if exists "가족은 명단을 볼 수 있음" on public.family_members;
create policy "가족은 명단을 볼 수 있음"
  on public.family_members for select
  to authenticated
  using (public.is_family());

-- 2) 사진 목록 ------------------------------------------------
create table if not exists public.photos (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null default auth.uid() references auth.users (id) on delete cascade,
  uploader_name text not null default '',
  title         text not null check (char_length(title) between 1 and 60),
  album         text not null check (char_length(album) between 1 and 20),
  taken_on      text not null check (taken_on ~ '^[0-9]{4}\.[0-9]{2}$'),
  image_path    text not null unique,
  thumb_path    text not null unique,
  width         integer check (width > 0),
  height        integer check (height > 0),
  created_at    timestamptz not null default now()
);

create index if not exists photos_created_at_idx on public.photos (created_at desc);

alter table public.photos enable row level security;

-- 올린 사람·이름·시각은 서버가 채운다 (다른 사람인 척 못 하게)
create or replace function public.photos_fill_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.owner_id := auth.uid();
  new.uploader_name := coalesce(public.my_family_name(), '');
  new.created_at := now();
  return new;
end;
$$;

drop trigger if exists photos_fill_owner on public.photos;
create trigger photos_fill_owner
  before insert on public.photos
  for each row execute function public.photos_fill_owner();

drop policy if exists "가족은 사진을 볼 수 있음" on public.photos;
create policy "가족은 사진을 볼 수 있음"
  on public.photos for select
  to authenticated
  using (public.is_family());

drop policy if exists "가족은 자기 폴더에 사진을 올릴 수 있음" on public.photos;
create policy "가족은 자기 폴더에 사진을 올릴 수 있음"
  on public.photos for insert
  to authenticated
  with check (
    public.is_family()
    and owner_id = auth.uid()
    and image_path like auth.uid()::text || '/%'
    and thumb_path like auth.uid()::text || '/%'
  );

drop policy if exists "자기가 올린 사진만 지울 수 있음" on public.photos;
create policy "자기가 올린 사진만 지울 수 있음"
  on public.photos for delete
  to authenticated
  using (public.is_family() and owner_id = auth.uid());

-- 수정(update) 정책은 일부러 만들지 않습니다.

-- API 권한: 표를 자동으로 공개하지 않는 프로젝트에서도 동작하도록 직접 준다.
-- (실제로 무엇을 보고·올리고·지울 수 있는지는 위의 RLS 정책이 정합니다)
grant usage on schema public to authenticated;
grant select on public.family_members to authenticated;
grant select, insert, delete on public.photos to authenticated;
revoke all on public.family_members, public.photos from anon;

-- 3) 사진 파일 저장소 -----------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', false, 10485760, array['image/jpeg', 'image/webp', 'image/png'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "사진첩: 가족은 사진 파일을 볼 수 있음" on storage.objects;
create policy "사진첩: 가족은 사진 파일을 볼 수 있음"
  on storage.objects for select
  to authenticated
  using (bucket_id = 'photos' and public.is_family());

drop policy if exists "사진첩: 가족은 자기 폴더에만 올릴 수 있음" on storage.objects;
create policy "사진첩: 가족은 자기 폴더에만 올릴 수 있음"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'photos'
    and public.is_family()
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "사진첩: 자기 폴더의 파일만 지울 수 있음" on storage.objects;
create policy "사진첩: 자기 폴더의 파일만 지울 수 있음"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- 4) 가족 추가 ------------------------------------------------
--  Authentication → Users 에서 계정을 만든 뒤, 아래처럼 명단에 넣으세요.
--  이메일은 소문자로 적어 주세요.
--
--  insert into public.family_members (email, display_name) values
--    ('me@example.com',  '나'),
--    ('mom@example.com', '엄마');
