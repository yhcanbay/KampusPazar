-- KampüsMentör: kayıt trigger'ı.
--
-- Kayıt formundaki kuralları istemciden bağımsız olarak zorlar ve hesabın
-- profilini, rolünü, cüzdanını aynı işlemde oluşturur. Kurallardan biri
-- tutmazsa hesap hiç oluşmaz.


create function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_full_name text := btrim(new.raw_user_meta_data ->> 'full_name', ' ');
  v_university_id uuid;
  v_department_id uuid;
  v_class_year integer;
begin
  -- Kayıt bilgisini istemci gönderir; türü de yanlış olabilir.
  begin
    v_university_id := new.raw_user_meta_data ->> 'university_id';
    v_department_id := new.raw_user_meta_data ->> 'department_id';
    v_class_year := new.raw_user_meta_data ->> 'class_year';
  exception
    when invalid_text_representation or numeric_value_out_of_range then
      raise exception 'invalid_input';
  end;

  -- Boş bir değer karşılaştırmayı da boş yapar; o da kurala uymamaktır.
  if (
    char_length(v_full_name) between 2 and 60
    and v_class_year between 1 and 6
    and exists (
      select 1
      from public.departments as department
      join public.universities as university
        on university.id = department.university_id
      where department.id = v_department_id
        and university.id = v_university_id
        and university.is_active
        and lower(university.email_domain) = lower(split_part(new.email, '@', -1))
    )
  ) is not true then
    raise exception 'invalid_input';
  end if;

  insert into public.profiles (
    id, university_id, department_id, full_name, class_year
  )
  values (
    new.id, v_university_id, v_department_id, v_full_name, v_class_year
  );

  insert into public.user_roles (user_id, role_id)
  select new.id, role.id
  from public.roles as role
  where role.code = 'student';

  insert into public.wallets (user_id) values (new.id);

  return new;
end;
$$;

comment on function private.handle_new_user() is
  'Kayıt kurallarını denetler; profili, öğrenci rolünü ve cüzdanı oluşturur.';

revoke execute on function private.handle_new_user()
  from public, anon, authenticated, service_role;

create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function private.handle_new_user();
