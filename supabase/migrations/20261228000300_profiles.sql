-- KampüsMentör: profil.
--
-- Profil fotoğraflarının kovası ve dosya politikaları, fotoğraf yolunun biçimi
-- ve bölüm değişikliğinin denetimi. Profilin satır politikası ve sütun izinleri
-- 20261227000300_access.sql dosyasındadır.


-- ---------------------------------------------------------------------------
-- Profil fotoğrafları
-- ---------------------------------------------------------------------------

insert into storage.buckets (
  id, name, public, file_size_limit, allowed_mime_types
) values (
  'avatars', 'avatars', false, 2097152, array['image/jpeg', 'image/png']
);

-- check_request() dosya isteklerinde çalışmaz; askı burada ayrıca denetlenir.
create policy avatars_select_active on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and (select private.is_active()));

create policy avatars_insert_own_folder on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (select private.is_active())
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy avatars_delete_own_folder on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'avatars'
    and (select private.is_active())
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Kullanıcı alanı kendisi yazar; başkasının dosyasını gösteremez.
alter table public.profiles
  add constraint profiles_avatar_url_own_file check (
    avatar_url ~ (
      '^' || id::text
      || '/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|png)$'
    )
  );


-- ---------------------------------------------------------------------------
-- Bölüm
-- ---------------------------------------------------------------------------

create function private.check_profile_department()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.departments
    where id = new.department_id and university_id = new.university_id
  ) then
    raise exception 'invalid_input';
  end if;

  return new;
end;
$$;

comment on function private.check_profile_department() is
  'Yeni bölüm kullanıcının üniversitesinden değilse değişikliği reddeder.';

revoke execute on function private.check_profile_department()
  from public, anon, authenticated, service_role;

create trigger profiles_check_department
  before update of department_id on public.profiles
  for each row
  when (new.department_id is distinct from old.department_id)
  execute function private.check_profile_department();
