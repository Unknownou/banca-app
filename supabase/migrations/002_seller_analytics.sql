-- BANCA seller analytics: aggregate only the authenticated seller's own orders.
-- Amounts remain in integer MZN cents in storage and are converted only by the client.
CREATE OR REPLACE FUNCTION public.get_seller_analytics(p_days integer DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_seller_id uuid := auth.uid();
  v_since timestamptz;
  v_result jsonb;
BEGIN
  IF v_seller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_seller_id AND is_seller = true
  ) THEN
    RAISE EXCEPTION 'Seller access required' USING ERRCODE = '42501';
  END IF;

  IF p_days NOT IN (7, 30, 90, 365) THEN
    RAISE EXCEPTION 'Unsupported reporting period';
  END IF;

  v_since := now() - make_interval(days => p_days);

  WITH seller_orders AS (
    SELECT o.id, o.status, o.created_at, o.total_cents,
           o.delivery_fee_cents, o.grand_total_cents
    FROM public.orders o
    WHERE o.seller_id = v_seller_id
      AND o.created_at >= v_since
  ),
  item_totals AS (
    SELECT oi.order_id,
           sum(oi.total_cents)::bigint AS items_cents,
           sum(oi.quantity)::bigint AS units
    FROM public.order_items oi
    JOIN public.products p ON p.id = oi.product_id
    JOIN seller_orders so ON so.id = oi.order_id
    WHERE p.seller_id = v_seller_id
    GROUP BY oi.order_id
  ),
  daily AS (
    SELECT date_trunc('day', so.created_at)::date AS day,
           sum(CASE WHEN so.status IN ('delivered', 'completed')
                    THEN coalesce(it.items_cents, 0) ELSE 0 END)::bigint AS sales_cents,
           count(*)::integer AS order_count
    FROM seller_orders so
    LEFT JOIN item_totals it ON it.order_id = so.id
    GROUP BY 1
    ORDER BY 1
  ),
  statuses AS (
    SELECT so.status, count(*)::integer AS count
    FROM seller_orders so
    GROUP BY so.status
  ),
  top_products AS (
    SELECT p.id, p.name,
           sum(oi.quantity)::bigint AS units,
           sum(oi.total_cents)::bigint AS revenue_cents
    FROM public.order_items oi
    JOIN public.orders o ON o.id = oi.order_id
    JOIN public.products p ON p.id = oi.product_id
    WHERE p.seller_id = v_seller_id
      AND o.seller_id = v_seller_id
      AND o.created_at >= v_since
      AND o.status <> 'cancelled'
    GROUP BY p.id, p.name
    ORDER BY revenue_cents DESC
    LIMIT 10
  )
  SELECT jsonb_build_object(
    'period_days', p_days,
    'currency', 'MZN',
    'orders_total', (SELECT count(*) FROM seller_orders),
    'orders_cancelled', (SELECT count(*) FROM seller_orders WHERE status = 'cancelled'),
    'orders_delivered', (SELECT count(*) FROM seller_orders WHERE status IN ('delivered', 'completed')),
    'orders_pending', (SELECT count(*) FROM seller_orders WHERE status = 'pending'),
    'sales_cents', coalesce((
      SELECT sum(coalesce(it.items_cents, 0))
      FROM seller_orders so
      LEFT JOIN item_totals it ON it.order_id = so.id
      WHERE so.status IN ('delivered', 'completed')
    ), 0),
    'units_sold', coalesce((SELECT sum(units) FROM item_totals), 0),
    'daily_sales', coalesce((SELECT jsonb_agg(jsonb_build_object(
      'day', day, 'sales_cents', sales_cents, 'orders', order_count
    ) ORDER BY day) FROM daily), '[]'::jsonb),
    'status_breakdown', coalesce((SELECT jsonb_object_agg(status, count) FROM statuses), '{}'::jsonb),
    'top_products', coalesce((SELECT jsonb_agg(jsonb_build_object(
      'product_id', id, 'name', name, 'units', units, 'revenue_cents', revenue_cents
    ) ORDER BY revenue_cents DESC) FROM top_products), '[]'::jsonb)
  ) INTO v_result;

  RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.get_seller_analytics(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_seller_analytics(integer) TO authenticated;
