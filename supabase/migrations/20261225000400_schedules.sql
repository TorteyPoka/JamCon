-- The parts that need Supabase itself: file storage and timed jobs.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('studio-photos', 'studio-photos', true, 10485760, array['image/jpeg', 'image/png', 'image/webp']);

-- Everybody keeps their files in a folder named after their own id.
create policy "list own files" on storage.objects for select to authenticated
  using (bucket_id in ('avatars', 'studio-photos')
         and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "add own files" on storage.objects for insert to authenticated
  with check (bucket_id in ('avatars', 'studio-photos')
              and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "remove own files" on storage.objects for delete to authenticated
  using (bucket_id in ('avatars', 'studio-photos')
         and (storage.foldername(name))[1] = (select auth.uid())::text);

-- An open app hears about its new notifications right away.
alter publication supabase_realtime add table public.notifications;

create extension if not exists pg_cron;
create extension if not exists pg_net with schema extensions;

-- Proves to the "jobs" function that a call comes from this database.
select vault.create_secret(
  replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''), 'job_secret');

create function public.is_job_secret(input text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from vault.decrypted_secrets
                 where name = 'job_secret' and decrypted_secret = input)
$$;
revoke all on function public.is_job_secret(text) from public, anon, authenticated;
grant execute on function public.is_job_secret(text) to service_role;

select cron.schedule('expire holds', '* * * * *', 'select public.expire_holds()');
select cron.schedule('send reminders', '* * * * *', 'select public.send_reminders()');
-- Does nothing until the address is known. Set it once with:
--   select vault.create_secret('https://<project>.supabase.co', 'project_url');
select cron.schedule('run jobs', '* * * * *', $$
  select net.http_post(
    url := u.decrypted_secret || '/functions/v1/jobs',
    headers := jsonb_build_object('x-job-secret', s.decrypted_secret),
    timeout_milliseconds := 30000)
  from vault.decrypted_secrets u, vault.decrypted_secrets s
  where u.name = 'project_url' and s.name = 'job_secret'
$$);
