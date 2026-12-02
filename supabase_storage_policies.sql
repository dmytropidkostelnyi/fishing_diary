-- Supabase → SQL Editor → New query → Run.
-- 1. Публічний bucket для фото застосунку: лише зображення до 5 МБ.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fishing-diary', 'fishing-diary', true, 5242880,
        array['image/jpeg', 'image/png', 'image/webp', 'image/gif'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2. Політики доступу (Storage Policies) до таблиці storage.objects.
-- Автентифікація застосунку виконується через Firebase, тому запити до Supabase
-- йдуть з anon-ключем (для навчальних цілей методичка дозволяє такий варіант).

-- Читання: будь-хто може отримати файл із bucket'а.
create policy "fishing-diary: public read"
on storage.objects for select
to anon, authenticated
using (bucket_id = 'fishing-diary');

-- Завантаження: лише в теку users/... (корінь bucket'а закритий).
create policy "fishing-diary: upload to users folder"
on storage.objects for insert
to anon, authenticated
with check (
  bucket_id = 'fishing-diary'
  and (storage.foldername(name))[1] = 'users'
  and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp', 'gif')
);

-- Видалення: лише файли з теки users/...
create policy "fishing-diary: delete from users folder"
on storage.objects for delete
to anon, authenticated
using (
  bucket_id = 'fishing-diary'
  and (storage.foldername(name))[1] = 'users'
);
