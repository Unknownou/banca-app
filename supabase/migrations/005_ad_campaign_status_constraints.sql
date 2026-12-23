-- Align advertising workflow status constraints with the values used by
-- the seller app and the administration portal.
--
-- ad_requests:
-- pending -> reviewing -> awaiting_payment -> paid -> published
--                       -> rejected / cancelled
--
-- ad_campaigns:
-- draft -> scheduled / active -> paused / ended / cancelled
--
-- Keep the CHECK constraints (rather than removing validation) but replace
-- older/incomplete status lists that cause PostgreSQL error 23514.

DO $$
DECLARE
  constraint_row RECORD;
BEGIN
  IF to_regclass('public.ad_requests') IS NULL THEN
    RAISE EXCEPTION 'Required table public.ad_requests does not exist. Apply the advertising schema migration first.';
  END IF;

  IF to_regclass('public.ad_campaigns') IS NULL THEN
    RAISE EXCEPTION 'Required table public.ad_campaigns does not exist. Apply the advertising schema migration first.';
  END IF;

  -- Replace only CHECK constraints that validate the status column.
  FOR constraint_row IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.ad_requests'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%status%'
  LOOP
    EXECUTE format(
      'ALTER TABLE public.ad_requests DROP CONSTRAINT %I',
      constraint_row.conname
    );
  END LOOP;

  FOR constraint_row IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.ad_campaigns'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) ILIKE '%status%'
  LOOP
    EXECUTE format(
      'ALTER TABLE public.ad_campaigns DROP CONSTRAINT %I',
      constraint_row.conname
    );
  END LOOP;
END
$$;

ALTER TABLE public.ad_requests
  ADD CONSTRAINT ad_requests_status_check
  CHECK (status IN (
    'pending',
    'reviewing',
    'quoted',
    'awaiting_payment',
    'paid',
    'published',
    'rejected',
    'cancelled'
  ));

ALTER TABLE public.ad_campaigns
  ADD CONSTRAINT ad_campaigns_status_check
  CHECK (status IN (
    'draft',
    'scheduled',
    'active',
    'paused',
    'ended',
    'cancelled'
  ));

COMMENT ON CONSTRAINT ad_requests_status_check ON public.ad_requests IS
  'Valid states for seller advertising requests and admin review workflow.';

COMMENT ON CONSTRAINT ad_campaigns_status_check ON public.ad_campaigns IS
  'Valid states for advertising campaigns; publication remains payment-gated.';
