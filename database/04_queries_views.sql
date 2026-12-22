CREATE VIEW analytics.product_listing AS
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

CREATE VIEW analytics.category_coverage AS
SELECT
  c.category_id,
  c.category_name,
  COUNT(p.product_id) AS product_count,
  COALESCE(SUM(p.stock_quantity), 0) AS units_in_stock
FROM public.categories c
LEFT JOIN public.products p
  ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name;

CREATE VIEW analytics.category_parent_map AS
SELECT
  child.category_id,
  child.category_name AS child_category,
  parent.category_id AS parent_category_id,
  COALESCE(parent.category_name, 'Top level') AS parent_category
FROM public.categories child
LEFT JOIN public.categories parent
  ON child.parent_category_id = parent.category_id;

CREATE VIEW analytics.category_sales AS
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

CREATE VIEW analytics.customer_order_match AS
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

CREATE VIEW analytics.unordered_products AS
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

CREATE VIEW analytics.category_revenue AS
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

CREATE VIEW analytics.category_hierarchy AS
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

CREATE VIEW analytics.inventory_snapshot AS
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
