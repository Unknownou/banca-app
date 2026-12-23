-- Profile photos: public read, private write scoped to the authenticated owner.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('profile-photos', 'profile-photos', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "profile photos readable" on storage.objects;
create policy "profile photos readable"
on storage.objects for select
using (bucket_id = 'profile-photos');

drop policy if exists "users upload own profile photos" on storage.objects;
create policy "users upload own profile photos"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'profile-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "users update own profile photos" on storage.objects;
create policy "users update own profile photos"
on storage.objects for update to authenticated
using (
  bucket_id = 'profile-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'profile-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "users delete own profile photos" on storage.objects;
create policy "users delete own profile photos"
on storage.objects for delete to authenticated
using (
  bucket_id = 'profile-photos'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Signup phone is the permanent account/wallet identity. Reject every attempt
-- to change it, including direct API calls outside the mobile UI.
create or replace function public.prevent_profile_phone_change()
returns trigger
language plpgsql
as $$
begin
  if new.phone is distinct from old.phone then
    raise exception 'O número de cadastro é permanente e não pode ser alterado.';
  end if;
  return new;
end;
$$;

drop trigger if exists profile_phone_immutable on public.profile;
create trigger profile_phone_immutable
before update of phone on public.profile
for each row execute function public.prevent_profile_phone_change();
