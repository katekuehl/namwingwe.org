-- Access rules and limits, checked as the roles the website uses.
-- Users: 1 = admin, 2 = signed-in visitor.
INSERT INTO auth.users (id, email) VALUES
  ('00000000-0000-0000-0000-000000000001', 'admin@example.com'),
  ('00000000-0000-0000-0000-000000000002', 'visitor@example.com');
INSERT INTO public.user_roles (user_id, role) VALUES ('00000000-0000-0000-0000-000000000001', 'admin');

-- Signed out
SET ROLE anon;
SELECT tests.is(tests.rows_changed($$INSERT INTO contact_submissions (name, email, message) VALUES ('Amina', 'amina@example.com', 'Hello from Kampala')$$), 1::bigint, 'visitors can send the contact form');
SELECT tests.refused($$INSERT INTO contact_submissions (name, email, message) VALUES ('', 'amina@example.com', 'Hi')$$, '42501', 'an empty name is refused');
SELECT tests.is((SELECT count(*) FROM contact_submissions), 0::bigint, 'visitors can''t read contact messages');
SELECT tests.is(tests.rows_changed($$INSERT INTO contact_submissions (name, email, message) VALUES ('Amina', 'AMINA@example.com', 'Second message')$$), 1::bigint, 'a second message from the same address is fine');
SELECT tests.is(tests.rows_changed($$INSERT INTO contact_submissions (name, email, message, created_at) VALUES ('Amina', 'amina@example.com', 'Third, backdated', now() - interval '1 day')$$), 1::bigint, 'a third message is fine');
SELECT tests.refused($$INSERT INTO contact_submissions (name, email, message, created_at) VALUES ('Amina', 'amina@example.com', 'Fourth, backdated', now() - interval '1 day')$$, 'P0001', 'a fourth message within the hour is refused, even backdated');
SELECT tests.is(tests.rows_changed($$INSERT INTO newsletter_subscribers (email) VALUES ('reader@example.com')$$), 1::bigint, 'visitors can join the newsletter');
SELECT tests.refused($$INSERT INTO newsletter_subscribers (email) VALUES ('reader@example.com')$$, '23505', 'an address can join only once');

-- Many different senders in a burst
RESET ROLE;
INSERT INTO contact_submissions (name, email, message)
  SELECT 'Sender', 'sender' || n || '@example.com', 'Burst message' FROM generate_series(1, 27) n;
INSERT INTO newsletter_subscribers (email)
  SELECT 'burst' || n || '@example.com' FROM generate_series(1, 29) n;
SET ROLE anon;
SELECT tests.refused($$INSERT INTO contact_submissions (name, email, message) VALUES ('New', 'new@example.com', 'One more')$$, 'P0001', 'more than 30 messages in 10 minutes are refused');
SELECT tests.refused($$INSERT INTO newsletter_subscribers (email) VALUES ('late@example.com')$$, 'P0001', 'more than 30 sign-ups in 10 minutes are refused');
SELECT tests.refused($$SELECT private.limit_contact_submissions()$$, '42501', 'the limit check can''t be called directly');

-- Signed in, not an admin
RESET ROLE;
SET ROLE authenticated;
SELECT tests.sign_in(2, 'visitor@example.com');
SELECT tests.is((SELECT count(*) FROM contact_submissions), 0::bigint, 'signed-in visitors can''t read contact messages');
SELECT tests.is((SELECT count(*) FROM newsletter_subscribers), 0::bigint, 'signed-in visitors can''t read the newsletter list');
SELECT tests.refused($$INSERT INTO user_roles (user_id, role) VALUES (auth.uid(), 'admin')$$, '42501', 'people can''t make themselves admin');

-- Admin
SELECT tests.sign_in(1, 'admin@example.com');
SELECT tests.is((SELECT count(*) FROM contact_submissions), 30::bigint, 'admins can read contact messages');
SELECT tests.is((SELECT count(*) FROM newsletter_subscribers), 30::bigint, 'admins can read the newsletter list');
