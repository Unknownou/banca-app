-- Platform payout destination settings.
-- The phone number is configuration metadata; payment execution must still
-- be performed and validated by a trusted server-side payment integration.

CREATE TABLE IF NOT EXISTS public.platform_settings (
  id SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  commission_recipient_phone TEXT,
  commission_recipient_operator TEXT
    CHECK (
      commission_recipient_operator IS NULL
      OR commission_recipient_operator IN ('mpesa', 'emola', 'mkesh')
    ),
  updated_by UUID REFERENCES public.profile(id) ON DELETE SET NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT commission_recipient_phone_format CHECK (
    commission_recipient_phone IS NULL
    OR commission_recipient_phone ~ '^\+258[89][0-9]{8}$'
  )
);

ALTER TABLE public.platform_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS platform_settings_admin_select ON public.platform_settings;
CREATE POLICY platform_settings_admin_select
  ON public.platform_settings
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.is_admin = true
    )
  );

DROP POLICY IF EXISTS platform_settings_admin_insert ON public.platform_settings;
CREATE POLICY platform_settings_admin_insert
  ON public.platform_settings
  FOR INSERT TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profile p
      WHERE p.id = auth.uid() AND p.is_admin = true
    )
    AND updated_by = auth.uid()
  );

DROP POLICY IF EXISTS platform_settings_admin_update ON public.platform_settings;
CREATE POLICY platform_settings_admin_update
  ON public.platform_settings
  FOR UPDATE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profile p
      WHERE p.id = auth.uid() AND p.is_admin = true
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profile p
      WHERE p.id = auth.uid() AND p.is_admin = true
    )
    AND updated_by = auth.uid()
  );

GRANT SELECT, INSERT, UPDATE ON public.platform_settings TO authenticated;

CREATE OR REPLACE FUNCTION public.set_platform_settings_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS platform_settings_updated_at ON public.platform_settings;
CREATE TRIGGER platform_settings_updated_at
  BEFORE UPDATE ON public.platform_settings
  FOR EACH ROW EXECUTE FUNCTION public.set_platform_settings_updated_at();
