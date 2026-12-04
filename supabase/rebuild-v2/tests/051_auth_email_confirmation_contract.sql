-- Auth email confirmation synchronization contract for rebuild_v2.
-- Run after all numbered candidate scripts against a disposable local Supabase stack.
-- Synthetic Auth rows and V2 profile changes are rolled back.

BEGIN;

INSERT INTO auth.users
  (id,aud,role,email,encrypted_password,email_confirmed_at,
   raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
VALUES
  ('51000000-0000-4000-8000-000000000001',
   'authenticated','authenticated','v2-auth-sync@example.invalid','',
   NULL,
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"name":"V2 Auth Sync"}'::jsonb,
   now(),now());

DO $test$
DECLARE
  v_verified boolean;
  v_count integer;
BEGIN
  SELECT is_verified INTO v_verified
  FROM rebuild_v2.profiles
  WHERE id='51000000-0000-4000-8000-000000000001';

  IF v_verified IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'FAIL: unconfirmed signup must create an unverified V2 profile';
  END IF;

  SELECT count(*) INTO v_count
  FROM rebuild_v2.user_roles
  WHERE user_id='51000000-0000-4000-8000-000000000001' AND role='tester';
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'FAIL: Auth signup did not bootstrap the tester role';
  END IF;

  SELECT count(*) INTO v_count
  FROM rebuild_v2.wallets
  WHERE user_id='51000000-0000-4000-8000-000000000001';
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'FAIL: Auth signup did not bootstrap the wallet';
  END IF;
END;
$test$;

UPDATE auth.users
SET email_confirmed_at=now(), updated_at=now()
WHERE id='51000000-0000-4000-8000-000000000001';

DO $test$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM rebuild_v2.profiles
    WHERE id='51000000-0000-4000-8000-000000000001'
      AND is_verified=true
  ) THEN
    RAISE EXCEPTION 'FAIL: email confirmation did not set V2 profiles.is_verified';
  END IF;
END;
$test$;

UPDATE auth.users
SET email_confirmed_at=NULL, updated_at=now()
WHERE id='51000000-0000-4000-8000-000000000001';

DO $test$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM rebuild_v2.profiles
    WHERE id='51000000-0000-4000-8000-000000000001'
      AND is_verified=false
  ) THEN
    RAISE EXCEPTION 'FAIL: clearing Auth confirmation did not clear V2 verification';
  END IF;
END;
$test$;

ROLLBACK;

SELECT 'rebuild_v2_auth_email_confirmation_contract: PASS' AS result;
