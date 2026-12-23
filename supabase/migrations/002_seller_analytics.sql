-- Seller analytics for the live BANCA schema (profile/purchase/product).
-- SECURITY INVOKER preserves the existing row-level security policies.
CREATE OR REPLACE FUNCTION public.get_seller_analytics(p_days integer DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  v_seller_id uuid := (SELECT auth.uid());
  v_since timestamptz;
  v_result jsonb;
BEGIN
  IF v_seller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profile
    WHERE id = v_seller_id AND role = 'seller'
  ) OR NOT EXISTS (
    SELECT 1 FROM public.seller_profile
    WHERE profile_id = v_seller_id
  ) THEN
    RAISE EXCEPTION 'Seller access required' USING ERRCODE = '42501';
  END IF;

  IF p_days NOT IN (7, 30, 90, 365) THEN
    RAISE EXCEPTION 'Unsupported reporting period' USING ERRCODE = '22023';
  END IF;

  v_since := now() - make_interval(days => p_days);

  WITH seller_purchases AS (
    SELECT p.id, p.status, p.created_at, p.paid_at, p.items_subtotal,
           p.delivery_fee, p.total, p.commission, p.seller_net
    FROM public.purchase p
    WHERE p.seller_id = v_seller_id
      AND p.created_at >= v_since
  ),
  daily AS (
    SELECT date_trunc('day', coalesce(sp.paid_at, sp.created_at))::date AS day,
           sum(sp.items_subtotal) FILTER (
             WHERE sp.status IN ('paid', 'shipped', 'delivered')
           ) AS gross_sales,
           sum(sp.seller_net) FILTER (
             WHERE sp.status IN ('paid', 'shipped', 'delivered')
           ) AS seller_net,
           count(*) FILTER (
             WHERE sp.status IN ('paid', 'shipped', 'delivered')
           )::integer AS paid_orders
    FROM seller_purchases sp
    GROUP BY 1
    ORDER BY 1
  ),
  status_counts AS (
    SELECT status::text AS status, count(*)::integer AS count
    FROM seller_purchases
    GROUP BY status
  ),
  product_totals AS (
    SELECT pi.product_id,
           coalesce(pr.name, pi.name) AS name,
           sum(pi.quantity)::bigint AS units,
           sum(pi.unit_price * pi.quantity) AS gross_revenue
    FROM public.purchase_item pi
    JOIN seller_purchases sp ON sp.id = pi.purchase_id
    LEFT JOIN public.product pr ON pr.id = pi.product_id
    WHERE sp.status IN ('paid', 'shipped', 'delivered')
    GROUP BY pi.product_id, coalesce(pr.name, pi.name)
    ORDER BY gross_revenue DESC
    LIMIT 10
  ),
  inventory AS (
    SELECT count(*)::integer AS total_products,
           count(*) FILTER (WHERE active)::integer AS active_products,
           count(*) FILTER (WHERE active AND stock <= 5)::integer AS low_stock_products,
           coalesce(sum(stock) FILTER (WHERE active), 0)::bigint AS stock_units
    FROM public.product
    WHERE seller_id = v_seller_id
  )
  SELECT jsonb_build_object(
    'period_days', p_days,
    'currency', 'MZN',
    'orders_total', (SELECT count(*) FROM seller_purchases),
    'orders_cancelled', (SELECT count(*) FROM seller_purchases WHERE status = 'cancelled'),
    'orders_paid', (SELECT count(*) FROM seller_purchases WHERE status IN ('paid', 'shipped', 'delivered')),
    'orders_pending', (SELECT count(*) FROM seller_purchases WHERE status = 'pending_payment'),
    'orders_shipped', (SELECT count(*) FROM seller_purchases WHERE status = 'shipped'),
    'orders_delivered', (SELECT count(*) FROM seller_purchases WHERE status = 'delivered'),
    'gross_sales', coalesce((SELECT sum(items_subtotal) FROM seller_purchases WHERE status IN ('paid', 'shipped', 'delivered')), 0),
    'seller_net', coalesce((SELECT sum(seller_net) FROM seller_purchases WHERE status IN ('paid', 'shipped', 'delivered')), 0),
    'platform_commission', coalesce((SELECT sum(commission) FROM seller_purchases WHERE status IN ('paid', 'shipped', 'delivered')), 0),
    'delivery_fees', coalesce((SELECT sum(delivery_fee) FROM seller_purchases WHERE status IN ('paid', 'shipped', 'delivered')), 0),
    'average_order_value', coalesce((SELECT avg(items_subtotal) FROM seller_purchases WHERE status IN ('paid', 'shipped', 'delivered')), 0),
    'units_sold', coalesce((SELECT sum(units) FROM product_totals), 0),
    'daily_sales', coalesce((SELECT jsonb_agg(jsonb_build_object(
      'day', day, 'gross_sales', gross_sales, 'seller_net', seller_net, 'paid_orders', paid_orders
    ) ORDER BY day) FROM daily), '[]'::jsonb),
    'status_breakdown', coalesce((SELECT jsonb_object_agg(status, count) FROM status_counts), '{}'::jsonb),
    'top_products', coalesce((SELECT jsonb_agg(jsonb_build_object(
      'product_id', product_id, 'name', name, 'units', units, 'gross_revenue', gross_revenue
    ) ORDER BY gross_revenue DESC) FROM product_totals), '[]'::jsonb),
    'inventory', (SELECT to_jsonb(inventory) FROM inventory)
  ) INTO v_result;

  RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.get_seller_analytics(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_seller_analytics(integer) TO authenticated;
