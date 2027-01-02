-- Slow down spam on the two forms anyone can submit without signing in.
-- The limits are checked in the database, so they hold even for requests
-- that skip the website and call the API directly.
--
--   Contact form: at most 3 messages per email address per hour,
--                 and at most 30 messages from everyone per 10 minutes.
--   Newsletter:   at most 30 sign-ups from everyone per 10 minutes
--                 (each address can already sign up only once).

CREATE SCHEMA IF NOT EXISTS private;

CREATE INDEX IF NOT EXISTS contact_submissions_created_at_idx
  ON public.contact_submissions (created_at);
CREATE INDEX IF NOT EXISTS contact_submissions_email_created_at_idx
  ON public.contact_submissions (lower(email), created_at);
CREATE INDEX IF NOT EXISTS newsletter_subscribers_created_at_idx
  ON public.newsletter_subscribers (created_at);

-- SECURITY DEFINER so it can count rows that visitors themselves can't read.
CREATE OR REPLACE FUNCTION private.limit_contact_submissions()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF (SELECT count(*) FROM public.contact_submissions
      WHERE lower(email) = lower(NEW.email)
        AND created_at > now() - interval '1 hour') >= 3 THEN
    RAISE EXCEPTION 'rate_limited: too many messages from this address'
      USING ERRCODE = 'P0001', HINT = 'Try again in an hour.';
  END IF;

  IF (SELECT count(*) FROM public.contact_submissions
      WHERE created_at > now() - interval '10 minutes') >= 30 THEN
    RAISE EXCEPTION 'rate_limited: too many messages right now'
      USING ERRCODE = 'P0001', HINT = 'Try again in a few minutes.';
  END IF;

  NEW.created_at := now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION private.limit_newsletter_subscribers()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF (SELECT count(*) FROM public.newsletter_subscribers
      WHERE created_at > now() - interval '10 minutes') >= 30 THEN
    RAISE EXCEPTION 'rate_limited: too many sign-ups right now'
      USING ERRCODE = 'P0001', HINT = 'Try again in a few minutes.';
  END IF;

  NEW.created_at := now();
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.limit_contact_submissions() FROM PUBLIC;
REVOKE ALL ON FUNCTION private.limit_newsletter_subscribers() FROM PUBLIC;

DROP TRIGGER IF EXISTS limit_contact_submissions ON public.contact_submissions;
CREATE TRIGGER limit_contact_submissions
  BEFORE INSERT ON public.contact_submissions
  FOR EACH ROW EXECUTE FUNCTION private.limit_contact_submissions();

DROP TRIGGER IF EXISTS limit_newsletter_subscribers ON public.newsletter_subscribers;
CREATE TRIGGER limit_newsletter_subscribers
  BEFORE INSERT ON public.newsletter_subscribers
  FOR EACH ROW EXECUTE FUNCTION private.limit_newsletter_subscribers();
