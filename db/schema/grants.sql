do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'inspector') then
        create user inspector with password 'NetoSQL2025';
    end if;
end
$$;

grant usage on schema exts to inspector;
grant execute on all functions in schema exts to inspector;

grant all privileges on schema kholodkov_food to inspector;
grant all privileges on all tables in schema kholodkov_food to inspector;
grant all privileges on all sequences in schema kholodkov_food to inspector;
grant all privileges on all functions in schema kholodkov_food to inspector;
grant all privileges on all procedures in schema kholodkov_food to inspector;

alter default privileges in schema kholodkov_food
    grant all privileges on tables to inspector;
alter default privileges in schema kholodkov_food
    grant all privileges on functions to inspector;
alter default privileges in schema kholodkov_food
    grant all privileges on sequences to inspector;

alter role inspector set search_path = kholodkov_food, exts;
