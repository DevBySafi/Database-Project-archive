CREATE OR REPLACE FUNCTION public.stock_status_label(
  p_stock INTEGER,
  p_threshold INTEGER
)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
  IF p_stock IS NULL OR p_stock <= 0 THEN
    RETURN 'Out of Stock';
  END IF;

  IF p_stock <= COALESCE(p_threshold, 0) THEN
    RETURN 'Low Stock';
  END IF;

  RETURN 'In Stock';
END;
$$;

CREATE OR REPLACE FUNCTION public.low_stock_items()
RETURNS TABLE (
  product_id INTEGER,
  product_name TEXT,
  category_name TEXT,
  stock_quantity INTEGER,
  low_stock_threshold INTEGER,
  stock_status TEXT
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
  RETURN QUERY
  SELECT
    p.product_id,
    p.name::text,
    c.category_name::text,
    p.stock_quantity,
    p.low_stock_threshold,
    public.stock_status_label(p.stock_quantity, p.low_stock_threshold)
  FROM public.products p
  INNER JOIN public.categories c
    ON c.category_id = p.category_id
  WHERE p.stock_quantity <= p.low_stock_threshold
  ORDER BY p.stock_quantity ASC, p.product_id ASC;
END;
$$;

CREATE OR REPLACE FUNCTION public.place_order(
  p_customer_name TEXT,
  p_customer_email TEXT,
  p_shipping_address TEXT,
  p_items JSONB,
  p_auth_user_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, audit
AS $$
DECLARE
  v_item JSONB;
  v_product_id INTEGER;
  v_quantity INTEGER;
  v_product RECORD;
  v_total NUMERIC(10, 2) := 0;
  v_order_id INTEGER;
  v_user_id INTEGER;
BEGIN
  IF p_customer_name IS NULL OR btrim(p_customer_name) = '' THEN
    RAISE EXCEPTION 'Customer name is required';
  END IF;

  IF p_customer_email IS NULL OR btrim(p_customer_email) = '' THEN
    RAISE EXCEPTION 'Customer email is required';
  END IF;

  IF p_shipping_address IS NULL OR btrim(p_shipping_address) = '' THEN
    RAISE EXCEPTION 'Shipping address is required';
  END IF;

  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
    RAISE EXCEPTION 'Cart must contain at least one item';
  END IF;

  SELECT u.user_id
    INTO v_user_id
  FROM public.users u
  WHERE lower(u.email) = lower(btrim(p_customer_email))
  LIMIT 1;

  FOR v_item IN
    SELECT value
    FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id := (v_item ->> 'product_id')::INTEGER;
    v_quantity := (v_item ->> 'quantity')::INTEGER;

    IF v_product_id IS NULL OR v_quantity IS NULL OR v_quantity <= 0 THEN
      RAISE EXCEPTION 'Invalid item in cart';
    END IF;

    SELECT p.product_id, p.name, p.price, p.stock_quantity
      INTO v_product
    FROM public.products p
    WHERE p.product_id = v_product_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Product #% does not exist in inventory', v_product_id;
    END IF;

    IF v_product.stock_quantity < v_quantity THEN
      RAISE EXCEPTION
        'Overselling Prevention Enforced: % has only % available in stock, but % was requested',
        v_product.name,
        v_product.stock_quantity,
        v_quantity;
    END IF;

    v_total := v_total + (v_product.price * v_quantity);
  END LOOP;

  INSERT INTO public.orders (
    user_id,
    auth_user_id,
    total_amount,
    order_status,
    customer_name,
    customer_email,
    shipping_address,
    order_date
  )
  VALUES (
    v_user_id,
    p_auth_user_id,
    round(v_total, 2),
    'Pending',
    btrim(p_customer_name),
    btrim(p_customer_email),
    btrim(p_shipping_address),
    CURRENT_TIMESTAMP
  )
  RETURNING order_id INTO v_order_id;

  FOR v_item IN
    SELECT value
    FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id := (v_item ->> 'product_id')::INTEGER;
    v_quantity := (v_item ->> 'quantity')::INTEGER;

    SELECT p.product_id, p.name, p.price, p.stock_quantity
      INTO v_product
    FROM public.products p
    WHERE p.product_id = v_product_id
    FOR UPDATE;

    INSERT INTO public.order_items (order_id, product_id, quantity, unit_price)
    VALUES (v_order_id, v_product.product_id, v_quantity, v_product.price);

    UPDATE public.products
    SET stock_quantity = stock_quantity - v_quantity,
        updated_at = CURRENT_TIMESTAMP
    WHERE product_id = v_product.product_id;

    INSERT INTO public.inventory_transactions (
      product_id,
      transaction_type,
      quantity,
      notes,
      transaction_date
    )
    VALUES (
      v_product.product_id,
      'SALE',
      v_quantity,
      'Order #' || v_order_id || ' fulfilled for ' || btrim(p_customer_name),
      CURRENT_TIMESTAMP
    );
  END LOOP;

  INSERT INTO audit.order_events (order_id, event_type, detail)
  VALUES (
    v_order_id,
    'ORDER_PLACED',
    'Checkout completed for ' || btrim(p_customer_email)
  );

  RETURN jsonb_build_object(
    'order_id', v_order_id,
    'total_amount', round(v_total, 2),
    'order_status', 'Pending'
  );
END;
$$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    GRANT USAGE ON SCHEMA analytics TO anon, authenticated, service_role;
    GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO anon, authenticated, service_role;
    GRANT EXECUTE ON FUNCTION public.stock_status_label(INTEGER, INTEGER) TO anon, authenticated, service_role;
    GRANT EXECUTE ON FUNCTION public.low_stock_items() TO anon, authenticated, service_role;
    GRANT EXECUTE ON FUNCTION public.place_order(TEXT, TEXT, TEXT, JSONB, UUID) TO anon, authenticated, service_role;
  END IF;
END;
$$;
