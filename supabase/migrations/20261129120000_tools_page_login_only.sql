-- The approved-account part of the tools page is not in tools.html; it is stored here
-- and returned only to a signed-in account that EVE has approved (Admin, or approved Poles & Wires,
-- LVDesign Web or Create Quote access). Open sign-up alone is not enough.
create table if not exists public.site_private_content (
  key text primary key,
  html text not null,
  updated_at timestamptz not null default now()
);
alter table public.site_private_content enable row level security;  -- no policies: read only through site_tools_page()
revoke all on public.site_private_content from anon, authenticated;

create or replace function public.site_tools_page() returns text language plpgsql stable security definer set search_path = public as $$
declare h text;
begin
  if auth.uid() is null then raise exception 'Sign in to view this page.' using errcode = '28000'; end if;
  if not (pnw_private.has_access() or qfd_private.has_access()) then
    raise exception 'This account has not been approved for EVE tools.' using errcode = '42501';
  end if;
  select c.html into h from public.site_private_content c where c.key = 'tools';
  return h;
end $$;
revoke all on function public.site_tools_page() from public, anon;
grant execute on function public.site_tools_page() to authenticated;

-- The website editor kept a public copy of the tools page text; remove it.
delete from public.website_page_content where page_path = '/tools.html';

-- The tool list itself (key 'tools') is inserted directly in the database, not committed,
-- because this repository is public.
