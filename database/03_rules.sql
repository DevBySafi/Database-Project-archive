ALTER TABLE public.users
  ADD CONSTRAINT users_email_key UNIQUE (email),
  ADD CONSTRAINT users_name_present CHECK (btrim(name) <> ''),
  ADD CONSTRAINT users_email_present CHECK (btrim(email) <> '');

ALTER TABLE public.categories
  ADD CONSTRAINT categories_category_name_key UNIQUE (category_name),
  ADD CONSTRAINT categories_name_present CHECK (btrim(category_name) <> ''),
  ADD CONSTRAINT categories_parent_not_self CHECK (
    parent_category_id IS NULL OR parent_category_id <> category_id
  );

ALTER TABLE public.products
  ADD CONSTRAINT products_sku_key UNIQUE (sku),
  ADD CONSTRAINT products_name_present CHECK (btrim(name) <> ''),
  ADD CONSTRAINT products_price_positive CHECK (price > 0),
  ADD CONSTRAINT products_stock_non_negative CHECK (stock_quantity >= 0),
  ADD CONSTRAINT products_threshold_non_negative CHECK (low_stock_threshold >= 0);

ALTER TABLE public.orders
  ADD CONSTRAINT orders_total_non_negative CHECK (total_amount >= 0),
  ADD CONSTRAINT orders_customer_name_present CHECK (btrim(customer_name) <> ''),
  ADD CONSTRAINT orders_customer_email_present CHECK (btrim(customer_email) <> ''),
  ADD CONSTRAINT orders_shipping_address_present CHECK (btrim(shipping_address) <> '');

ALTER TABLE public.order_items
  ADD CONSTRAINT order_items_quantity_positive CHECK (quantity > 0),
  ADD CONSTRAINT order_items_unit_price_non_negative CHECK (unit_price >= 0);

ALTER TABLE public.inventory_transactions
  ADD CONSTRAINT inventory_transactions_quantity_nonzero CHECK (quantity <> 0);

ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_email_present CHECK (btrim(email) <> '');

ALTER TABLE audit.order_events
  ADD CONSTRAINT audit_order_events_type_present CHECK (btrim(event_type) <> '');
