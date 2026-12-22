# Database Guide

Run these files in the Supabase SQL Editor, in order, on a fresh database:

1. `database/01_schema.sql`
2. `database/02_tables.sql`
3. `database/03_rules.sql`
4. `database/04_queries_views.sql`
5. `database/05_logic.sql`
6. `database/06_seed.sql`

Save each file as a separate query in the SQL Editor.

The current live project already has tables. Do not rerun `01` through `06` there. Apply `scripts/upgrade-existing-db.sql` once instead.

## Requirement map

| Requirement | SQL file | Database object | App page or action |
| --- | --- | --- | --- |
| Schemas, extensions, enums | `database/01_schema.sql` | `audit`, `analytics`, `user_role`, `order_status`, `inventory_txn_type`, `profile_role` | Used by tables and RPC |
| Tables, keys, defaults | `database/02_tables.sql` | `users`, `categories`, `products`, `orders`, `order_items`, `inventory_transactions`, `profiles`, `audit.order_events` | Store and admin pages |
| Named unique and check constraints | `database/03_rules.sql` | `products_price_positive`, `orders_total_non_negative`, and the other named constraints | Enforced on insert and update |
| INNER JOIN, LEFT JOIN, COALESCE | `database/04_queries_views.sql` | `analytics.product_listing` | Admin Reports |
| LEFT JOIN with empty categories | `database/04_queries_views.sql` | `analytics.category_coverage` | Admin Reports |
| SELF JOIN | `database/04_queries_views.sql` | `analytics.category_parent_map` | Admin Reports |
| GROUP BY, HAVING, COALESCE | `database/04_queries_views.sql` | `analytics.category_sales` | Admin Reports |
| FULL OUTER JOIN | `database/04_queries_views.sql` | `analytics.customer_order_match` | Admin Reports |
| Correlated `NOT EXISTS` | `database/04_queries_views.sql` | `analytics.unordered_products` | Admin Analytics |
| Regular CTE | `database/04_queries_views.sql` | `analytics.category_revenue` | Admin Analytics |
| Recursive CTE | `database/04_queries_views.sql` | `analytics.category_hierarchy` | Admin Analytics |
| Views on the dashboard | `database/04_queries_views.sql` | `analytics.inventory_snapshot`, `analytics.category_revenue` | Admin Analytics |
| Scalar function | `database/05_logic.sql` | `public.stock_status_label` | Admin Reports status column |
| Table-valued function | `database/05_logic.sql` | `public.low_stock_items()` | Admin Reports |
| Multi-step order action | `database/05_logic.sql` | `public.place_order` | Checkout button calls `supabase.rpc('place_order')` |
| Sample data | `database/06_seed.sql` | Seed rows only | Local and fresh-database testing |
