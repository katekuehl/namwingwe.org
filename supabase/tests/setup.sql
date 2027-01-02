-- Stands in for the parts of Supabase that the migrations rely on, so they run on plain Postgres.
DO $$ BEGIN
  CREATE ROLE anon;
  CREATE ROLE authenticated;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
CREATE SCHEMA auth;
CREATE TABLE auth.users (id uuid PRIMARY KEY, email text);
CREATE FUNCTION auth.jwt() RETURNS jsonb LANGUAGE sql STABLE AS
  $$ SELECT coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
  $$ SELECT (auth.jwt() ->> 'sub')::uuid $$;
GRANT USAGE ON SCHEMA auth, public TO anon, authenticated;
CREATE PUBLICATION supabase_realtime;

-- Supabase grants these by default; row level security does the restricting.
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon, authenticated;

CREATE SCHEMA tests;
GRANT USAGE ON SCHEMA tests TO anon, authenticated;

CREATE FUNCTION tests.sign_in(user_number int, email text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claims', jsonb_build_object(
    'sub', '00000000-0000-0000-0000-' || lpad(user_number::text, 12, '0'), 'email', email
  )::text, false)
$$;

CREATE FUNCTION tests.is(actual anyelement, expected anyelement, description text) RETURNS text
LANGUAGE plpgsql AS $$
BEGIN
  IF actual IS DISTINCT FROM expected THEN
    RAISE EXCEPTION 'FAILED: % (expected %, got %)', description, expected, actual;
  END IF;
  RETURN 'ok: ' || description;
END $$;

CREATE FUNCTION tests.refused(statement text, expected_state text, description text) RETURNS text
LANGUAGE plpgsql AS $$
DECLARE state text;
BEGIN
  BEGIN
    EXECUTE statement;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS state = RETURNED_SQLSTATE;
    IF state = expected_state THEN RETURN 'ok: ' || description; END IF;
    RAISE EXCEPTION 'FAILED: % (expected error %, got %: %)', description, expected_state, state, SQLERRM;
  END;
  RAISE EXCEPTION 'FAILED: % (it was allowed)', description;
END $$;

-- Rows a statement changed, as the current user
CREATE FUNCTION tests.rows_changed(statement text) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE changed bigint;
BEGIN
  EXECUTE statement;
  GET DIAGNOSTICS changed = ROW_COUNT;
  RETURN changed;
END $$;
