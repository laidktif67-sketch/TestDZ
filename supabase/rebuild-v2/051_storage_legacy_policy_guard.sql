-- Fail closed when legacy Storage policies coexist with the V2 policy set.
-- PostgreSQL combines permissive policies with OR; additive V2 policies do not
-- neutralize broader legacy policies. This guard deliberately does not delete
-- unknown policies. Retire them only through a separately reviewed transition.
DO $guard$
DECLARE
  v_legacy_policies text;
BEGIN
  SELECT string_agg(policyname, ', ' ORDER BY policyname)
  INTO v_legacy_policies
  FROM pg_policies
  WHERE schemaname='storage'
    AND tablename='objects'
    AND policyname !~ '_v2$';

  IF v_legacy_policies IS NOT NULL THEN
    RAISE EXCEPTION
      'V2 Storage cutover blocked: legacy storage.objects policies must be reviewed and retired explicitly: %',
      v_legacy_policies
      USING ERRCODE='55000';
  END IF;
END;
$guard$;
