-- Clients write with upsert (INSERT ... ON CONFLICT DO UPDATE, via
-- PostgREST), which also checks the select and update policies against the
-- row being inserted. The task_groups and labels policies looked that row up
-- again by id through a stable function, which cannot see a row the same
-- statement is inserting, so every new list and label was refused. These
-- policies now test the row's own columns, and only look in other tables.

-- True if the caller is a member (not the owner) of the list.
create or replace function public.is_list_member(p_list_id text)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.list_members m
    where m.list_id = p_list_id and m.user_id = auth.uid()
  );
$$;

-- True if the label is on a task the caller can reach.
create or replace function public.label_on_my_task(p_label_id text)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.task_labels tl
    where tl.label_id = p_label_id and public.can_access_task(tl.task_id)
  );
$$;

revoke execute on function public.is_list_member(text),
  public.label_on_my_task(text) from public, anon;
grant execute on function public.is_list_member(text),
  public.label_on_my_task(text) to authenticated;

drop policy if exists task_groups_select on public.task_groups;
drop policy if exists task_groups_update on public.task_groups;
create policy task_groups_select on public.task_groups for select
  to authenticated
  using (owner_id = auth.uid() or public.is_list_member(id));
create policy task_groups_update on public.task_groups for update
  to authenticated
  using (owner_id = auth.uid() or public.is_list_member(id))
  with check (owner_id = auth.uid() or public.is_list_member(id));

drop policy if exists labels_select on public.labels;
drop policy if exists labels_update on public.labels;
create policy labels_select on public.labels for select
  to authenticated
  using (owner_id = auth.uid() or public.label_on_my_task(id));
create policy labels_update on public.labels for update
  to authenticated
  using (owner_id = auth.uid() or public.label_on_my_task(id))
  with check (owner_id = auth.uid() or public.label_on_my_task(id));
