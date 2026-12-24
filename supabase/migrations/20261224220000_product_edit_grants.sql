-- The app sends these columns when a seller saves a product; without the
-- column grant the whole save is refused.
grant insert (weight_kg), update (weight_kg) on public.product to authenticated;
grant update (updated_at) on public.product to authenticated;
