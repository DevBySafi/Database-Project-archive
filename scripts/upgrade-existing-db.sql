CREATE SCHEMA IF NOT EXISTS audit;
CREATE SCHEMA IF NOT EXISTS analytics;

ALTER TABLE public.categories
  ADD COLUMN IF NOT EXISTS parent_category_id INTEGER REFERENCES public.categories(category_id) ON DELETE SET NULL;

ALTER TABLE public.categories
  DROP CONSTRAINT IF EXISTS categories_parent_not_self;

ALTER TABLE public.categories
  ADD CONSTRAINT categories_parent_not_self CHECK (
    parent_category_id IS NULL OR parent_category_id <> category_id
  );

CREATE TABLE IF NOT EXISTS audit.order_events (
  event_id BIGSERIAL PRIMARY KEY,
  order_id INTEGER NOT NULL REFERENCES public.orders(order_id) ON DELETE CASCADE,
  event_type TEXT NOT NULL,
  detail TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO public.categories (category_name, description, parent_category_id)
SELECT 'Audio Devices', 'Headphones, speakers, and personal audio gear', c.category_id
FROM public.categories c
WHERE c.category_name = 'Electronics & Gadgets'
  AND NOT EXISTS (
    SELECT 1 FROM public.categories existing WHERE existing.category_name = 'Audio Devices'
  );

INSERT INTO public.categories (category_name, description, parent_category_id)
SELECT 'Smart Wearables', 'Watches and fitness bands', c.category_id
FROM public.categories c
WHERE c.category_name = 'Electronics & Gadgets'
  AND NOT EXISTS (
    SELECT 1 FROM public.categories existing WHERE existing.category_name = 'Smart Wearables'
  );

INSERT INTO public.categories (category_name, description, parent_category_id)
SELECT 'Clearance', 'Seasonal leftovers waiting for products', NULL
WHERE NOT EXISTS (
  SELECT 1 FROM public.categories existing WHERE existing.category_name = 'Clearance'
);

UPDATE public.products p
SET category_id = child.category_id
FROM public.categories child
WHERE p.sku = 'ELEC-HP-001'
  AND child.category_name = 'Audio Devices';

UPDATE public.products p
SET category_id = child.category_id
FROM public.categories child
WHERE p.sku = 'ELEC-WT-002'
  AND child.category_name = 'Smart Wearables';

CREATE OR REPLACE VIEW analytics.product_listing AS
SELECT
  p.product_id,
  p.name AS product_name,
  p.sku,
  p.price,
  p.stock_quantity,
  p.low_stock_threshold,
  c.category_id,
  c.category_name,
  COALESCE(parent.category_name, c.category_name) AS department_name
FROM public.products p
INNER JOIN public.categories c
  ON c.category_id = p.category_id
LEFT JOIN public.categories parent
  ON parent.category_id = c.parent_category_id;

CREATE OR REPLACE VIEW analytics.category_coverage AS
SELECT
  c.category_id,
  c.category_name,
  COUNT(p.product_id) AS product_count,
  COALESCE(SUM(p.stock_quantity), 0) AS units_in_stock
FROM public.categories c
LEFT JOIN public.products p
  ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name;

CREATE OR REPLACE VIEW analytics.category_parent_map AS
SELECT
  child.category_id,
  child.category_name AS child_category,
  parent.category_id AS parent_category_id,
  COALESCE(parent.category_name, 'Top level') AS parent_category
FROM public.categories child
LEFT JOIN public.categories parent
  ON child.parent_category_id = parent.category_id;

CREATE OR REPLACE VIEW analytics.category_sales AS
SELECT
  c.category_id,
  c.category_name,
  COALESCE(SUM(oi.quantity), 0) AS units_sold,
  COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS revenue
FROM public.categories c
INNER JOIN public.products p
  ON p.category_id = c.category_id
INNER JOIN public.order_items oi
  ON oi.product_id = p.product_id
INNER JOIN public.orders o
  ON o.order_id = oi.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY c.category_id, c.category_name
HAVING COALESCE(SUM(oi.quantity), 0) >= 1;

CREATE OR REPLACE VIEW analytics.customer_order_match AS
SELECT
  COALESCE(u.user_id, o.user_id) AS user_id,
  COALESCE(u.name, o.customer_name, 'Guest checkout') AS customer_name,
  COALESCE(u.email, o.customer_email) AS customer_email,
  COALESCE(u.role::text, 'Customer') AS account_role,
  o.order_id,
  o.order_status::text AS order_status,
  COALESCE(o.total_amount, 0) AS total_amount
FROM public.users u
FULL OUTER JOIN public.orders o
  ON o.user_id = u.user_id;

CREATE OR REPLACE VIEW analytics.unordered_products AS
SELECT
  p.product_id,
  p.name AS product_name,
  p.sku,
  p.stock_quantity
FROM public.products p
WHERE NOT EXISTS (
  SELECT 1
  FROM public.order_items oi
  WHERE oi.product_id = p.product_id
);

CREATE OR REPLACE VIEW analytics.category_revenue AS
WITH sold AS (
  SELECT
    p.category_id,
    SUM(oi.quantity * oi.unit_price) AS revenue,
    SUM(oi.quantity) AS units_sold
  FROM public.order_items oi
  INNER JOIN public.products p
    ON p.product_id = oi.product_id
  INNER JOIN public.orders o
    ON o.order_id = oi.order_id
  WHERE o.order_status <> 'Cancelled'
  GROUP BY p.category_id
)
SELECT
  c.category_id,
  c.category_name,
  COALESCE(sold.units_sold, 0) AS units_sold,
  COALESCE(sold.revenue, 0) AS revenue
FROM public.categories c
LEFT JOIN sold
  ON sold.category_id = c.category_id;

CREATE OR REPLACE VIEW analytics.category_hierarchy AS
WITH RECURSIVE tree AS (
  SELECT
    c.category_id,
    c.category_name,
    c.parent_category_id,
    c.category_name::text AS path,
    0 AS depth
  FROM public.categories c
  WHERE c.parent_category_id IS NULL

  UNION ALL

  SELECT
    child.category_id,
    child.category_name,
    child.parent_category_id,
    tree.path || ' > ' || child.category_name,
    tree.depth + 1
  FROM public.categories child
  INNER JOIN tree
    ON child.parent_category_id = tree.category_id
)
SELECT
  category_id,
  category_name,
  parent_category_id,
  path,
  depth
FROM tree;

CREATE OR REPLACE VIEW analytics.inventory_snapshot AS
SELECT
  p.product_id,
  p.name AS product_name,
  c.category_name,
  p.stock_quantity,
  p.low_stock_threshold,
  CASE
    WHEN p.stock_quantity = 0 THEN 'Out of Stock'
    WHEN p.stock_quantity <= p.low_stock_threshold THEN 'Low Stock'
    ELSE 'In Stock'
  END AS stock_status
FROM public.products p
INNER JOIN public.categories c
  ON c.category_id = p.category_id;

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

GRANT USAGE ON SCHEMA analytics TO anon, authenticated, service_role;
GRANT SELECT ON ALL TABLES IN SCHEMA analytics TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.stock_status_label(INTEGER, INTEGER) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.low_stock_items() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.place_order(TEXT, TEXT, TEXT, JSONB, UUID) TO anon, authenticated, service_role;
