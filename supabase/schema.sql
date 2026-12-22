-- Apply in the Supabase SQL editor. Never place a service-role key in the app.
create table if not exists public.detection_records (
  id uuid primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  resin_code smallint null check (resin_code between 1 and 7),
  resin_label text null,
  resin_name text null,
  raw_ocr_text text null,
  yolo_confidence real null,
  ocr_confidence real null,
  final_confidence real null,
  review_status text not null check (review_status in ('confirmed', 'needsReview', 'notDetected')),
  is_manually_corrected boolean not null default false,
  original_model_result text null,
  image_cloud_path text null,
  source text not null check (source in ('camera', 'gallery')),
  captured_at timestamptz not null,
  model_version text null,
  sync_status text not null default 'synced' check (sync_status in ('pending', 'synced', 'failed')),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz null
);

create index if not exists detection_records_owner_updated_idx
  on public.detection_records(owner_id, updated_at desc);

alter table public.detection_records enable row level security;

create policy "owners can read detection records"
  on public.detection_records for select to authenticated
  using (auth.uid() = owner_id);
create policy "owners can insert detection records"
  on public.detection_records for insert to authenticated
  with check (auth.uid() = owner_id);
create policy "owners can update detection records"
  on public.detection_records for update to authenticated
  using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
create policy "owners can delete detection records"
  on public.detection_records for delete to authenticated
  using (auth.uid() = owner_id);

create table if not exists public.detection_deletions (
  record_id uuid primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  deleted_at timestamptz not null
);

alter table public.detection_deletions enable row level security;

create policy "owners can read their deletion tombstones"
  on public.detection_deletions for select to authenticated
  using (auth.uid() = owner_id);
create policy "owners can create their deletion tombstones"
  on public.detection_deletions for insert to authenticated
  with check (auth.uid() = owner_id);
create policy "owners can update their deletion tombstones"
  on public.detection_deletions for update to authenticated
  using (auth.uid() = owner_id) with check (auth.uid() = owner_id);

insert into storage.buckets (id, name, public)
values ('detection-images', 'detection-images', false)
on conflict (id) do nothing;

create policy "owners can read their detection photos"
  on storage.objects for select to authenticated
  using (bucket_id = 'detection-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owners can upload their detection photos"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'detection-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owners can update their detection photos"
  on storage.objects for update to authenticated
  using (bucket_id = 'detection-images' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'detection-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owners can delete their detection photos"
  on storage.objects for delete to authenticated
  using (bucket_id = 'detection-images' and (storage.foldername(name))[1] = auth.uid()::text);
