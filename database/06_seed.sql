INSERT INTO public.users (user_id, name, email, password, role) VALUES
  (1, 'Muhammad Safiullah', 'safiullah@umt.edu.pk', 'password123', 'Admin'),
  (2, 'Ali Raza', 'manager@umt.edu.pk', 'password123', 'Inventory Manager'),
  (3, 'Store Admin', 'owner@umt.edu.pk', 'password123', 'Store Owner'),
  (4, 'Talha Ahmed', 'talha@gmail.com', 'password123', 'Customer'),
  (5, 'Ayesha Khan', 'ayesha.k@gmail.com', 'password123', 'Customer'),
  (6, 'Bilal Hussain', 'bilal.h@gmail.com', 'password123', 'Customer');

INSERT INTO public.categories (category_id, category_name, description, parent_category_id) VALUES
  (1, 'Electronics & Gadgets', 'Audio devices, smart wear, peripherals, and modern digital hardware', NULL),
  (2, 'Apparel & Fashion', 'Designer jackets, minimalist everyday wear, and quality clothing', NULL),
  (3, 'Footwear & Shoes', 'Performance athletic runners, formal loafers, and casual sneakers', NULL),
  (4, 'Home & Kitchen', 'Modern appliances, premium cookware, and lifestyle home accessories', NULL),
  (5, 'Sports & Outdoors', 'Hydration gear, protective cycling equipment, and adventure accessories', NULL),
  (6, 'Audio Devices', 'Headphones, speakers, and personal audio gear', 1),
  (7, 'Smart Wearables', 'Watches and fitness bands', 1),
  (8, 'Clearance', 'Seasonal leftovers waiting for products', NULL);

INSERT INTO public.products (product_id, name, description, price, stock_quantity, category_id, sku, low_stock_threshold, image_url) VALUES
  (1, 'Aura Pro Wireless ANC Headphones', 'Premium high-fidelity active noise-cancelling headphones with 40-hour battery life and memory foam earcups.', 199.99, 18, 6, 'ELEC-HP-001', 5, 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=800&q=80'),
  (2, 'Chronos Ultra Smartwatch', 'Rugged titanium fitness smartwatch with heart rate tracking, GPS mapping, and waterproof casing.', 149.50, 3, 7, 'ELEC-WT-002', 5, 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800&q=80'),
  (3, 'Vortex RGB Mechanical Keyboard', 'Custom tactile mechanical gaming keyboard with hot-swappable switches and aircraft-grade aluminum frame.', 89.99, 0, 1, 'ELEC-KB-003', 4, 'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=800&q=80'),
  (4, 'Heritage Vintage Leather Bomber', 'Handcrafted genuine top-grain cowhide leather jacket with quilted thermal lining and antique brass zippers.', 139.00, 12, 2, 'APPL-JK-101', 3, 'https://images.unsplash.com/photo-1551028719-00167b16eac5?w=800&q=80'),
  (5, 'Organic Fleece Minimalist Hoodie', 'Ultra-soft 100% organic cotton heavy-knit pullover hoodie in muted charcoal grey.', 59.99, 2, 2, 'APPL-HD-102', 6, 'https://images.unsplash.com/photo-1578587018452-892b6f79c198?w=800&q=80'),
  (6, 'Velocity Air Cushion Running Shoes', 'High-rebound responsive foam athletic shoes engineered for marathon durability and breathability.', 119.99, 24, 3, 'FOOT-RS-201', 8, 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800&q=80'),
  (7, 'Savile Row Suede Oxford Loafers', 'Classic Italian Goodyear-welted suede leather dress shoes with cushioned leather insoles.', 129.50, 1, 3, 'FOOT-LF-202', 4, 'https://images.unsplash.com/photo-1533867617858-e7b97e060509?w=800&q=80'),
  (8, 'Barista Touch Dual Boiler Espresso', 'Commercial-grade 15-bar Italian pump espresso machine with integrated conical burr grinder.', 299.00, 8, 4, 'HOME-EM-301', 2, 'https://images.unsplash.com/photo-1517668808822-9ebb02f2a0e6?w=800&q=80'),
  (9, 'Artisan Cast Iron Dutch Oven 5Qt', 'Heavy-duty enameled cast iron round pot with self-basting lid for slow roasting and baking.', 79.50, 15, 4, 'HOME-DO-302', 4, 'https://images.unsplash.com/photo-1584990347449-3a3399672051?w=800&q=80'),
  (10, 'Aerodynamic Carbon Road Bike Helmet', 'In-mold lightweight EPS safety helmet with multi-channel cooling ventilation and dial fit system.', 85.00, 10, 5, 'SPRT-HM-401', 3, 'https://images.unsplash.com/photo-1557803175-2d6ec14389e8?w=800&q=80'),
  (11, 'HydroShield Insulated Flask 32oz', 'Double-wall vacuum-insulated food-grade stainless steel bottle keeping drinks icy for 24 hours.', 24.99, 45, 5, 'SPRT-FL-402', 10, 'https://images.unsplash.com/photo-1602143407151-7111542de6e8?w=800&q=80');

INSERT INTO public.inventory_transactions (product_id, transaction_type, quantity, notes, transaction_date) VALUES
  (1, 'IN', 25, 'Initial shipment received from audio manufacturer', NOW() - INTERVAL '14 days'),
  (1, 'SALE', 7, 'Customer orders deducted via checkout', NOW() - INTERVAL '5 days'),
  (2, 'IN', 15, 'Initial batch of smartwatch inventory', NOW() - INTERVAL '12 days'),
  (2, 'SALE', 12, 'High-demand flash sale batch', NOW() - INTERVAL '3 days'),
  (3, 'IN', 10, 'Supplier delivery of gaming keyboards', NOW() - INTERVAL '20 days'),
  (3, 'SALE', 10, 'All units sold out', NOW() - INTERVAL '2 days'),
  (4, 'IN', 15, 'Winter stock arrival', NOW() - INTERVAL '10 days'),
  (4, 'SALE', 3, 'In-store and online orders', NOW() - INTERVAL '4 days'),
  (5, 'IN', 20, 'Seasonal delivery', NOW() - INTERVAL '15 days'),
  (5, 'SALE', 18, 'Weekend sales volume', NOW() - INTERVAL '1 day'),
  (6, 'IN', 30, 'Footwear distributor drop', NOW() - INTERVAL '8 days'),
  (6, 'SALE', 6, 'Retail store fulfillment', NOW() - INTERVAL '3 days'),
  (7, 'IN', 10, 'Imported Italian collection', NOW() - INTERVAL '18 days'),
  (7, 'SALE', 8, 'Corporate gifting orders', NOW() - INTERVAL '6 days'),
  (7, 'DAMAGE', 1, 'Water damaged unit removed during QC inspection', NOW() - INTERVAL '2 days'),
  (8, 'IN', 10, 'Direct container restock', NOW() - INTERVAL '7 days'),
  (8, 'SALE', 2, 'Holiday orders', NOW() - INTERVAL '2 days'),
  (9, 'IN', 20, 'Cookware batch', NOW() - INTERVAL '9 days'),
  (9, 'SALE', 5, 'Kitchen upgrade orders', NOW() - INTERVAL '4 days'),
  (10, 'IN', 12, 'Cycling season initial stock', NOW() - INTERVAL '11 days'),
  (10, 'SALE', 2, 'Weekend club riders', NOW() - INTERVAL '5 days'),
  (11, 'IN', 50, 'Bulk pallet arrival', NOW() - INTERVAL '16 days'),
  (11, 'SALE', 5, 'Gym starter packs', NOW() - INTERVAL '7 days');

INSERT INTO public.orders (order_id, user_id, total_amount, order_status, order_date, customer_name, customer_email, shipping_address) VALUES
  (1, 4, 349.49, 'Delivered', NOW() - INTERVAL '5 days', 'Talha Ahmed', 'talha@gmail.com', 'House 42, Street 8, DHA Phase 5, Lahore'),
  (2, 5, 179.98, 'Shipped', NOW() - INTERVAL '2 days', 'Ayesha Khan', 'ayesha.k@gmail.com', 'Flat 304, Gulberg Heights, Lahore'),
  (3, 6, 299.00, 'Processing', NOW() - INTERVAL '1 day', 'Bilal Hussain', 'bilal.h@gmail.com', 'House 12-B, Model Town, Lahore'),
  (4, 4, 119.99, 'Pending', NOW() - INTERVAL '3 hours', 'Talha Ahmed', 'talha@gmail.com', 'House 42, Street 8, DHA Phase 5, Lahore');

INSERT INTO public.order_items (order_id, product_id, quantity, unit_price) VALUES
  (1, 1, 1, 199.99),
  (1, 2, 1, 149.50),
  (2, 4, 1, 139.00),
  (2, 11, 1, 24.99),
  (2, 11, 1, 15.99),
  (3, 8, 1, 299.00),
  (4, 6, 1, 119.99);

SELECT setval('public.users_user_id_seq', (SELECT MAX(user_id) FROM public.users));
SELECT setval('public.categories_category_id_seq', (SELECT MAX(category_id) FROM public.categories));
SELECT setval('public.products_product_id_seq', (SELECT MAX(product_id) FROM public.products));
SELECT setval('public.orders_order_id_seq', (SELECT MAX(order_id) FROM public.orders));
SELECT setval('public.order_items_item_id_seq', (SELECT MAX(item_id) FROM public.order_items));
