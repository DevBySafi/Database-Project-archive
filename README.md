# E-Commerce Inventory and Stock Management System (StockFlow)

**Live Production URL:** [https://ecommerce-inventory-stock-azure.vercel.app](https://ecommerce-inventory-stock-azure.vercel.app)  
**GitHub Repository:** [https://github.com/DevBySafi/Database-Project](https://github.com/DevBySafi/Database-Project)  
**Online Supabase Project:** [https://yxccubrxuzsbmcuemlvw.supabase.co](https://yxccubrxuzsbmcuemlvw.supabase.co)  

---

## Project Overview

Many small and medium-sized businesses manage products, inventory, and sales manually using spreadsheets or physical registers, leading to stock mismanagement, overselling, and lost revenue. 

**StockFlow** is a centralized E-Commerce Inventory & Stock Management System with real-time stock synchronization, atomic transaction management, and explicit PostgreSQL database queries.

---

## 3 Core Project Specifications & Features

### Specification 1: Product Management
* **Add New Products:** Insert new product with name, description, price, stock quantity, low-stock threshold, category, and SKU.
* **Update Product Details:** Modify prices, descriptions, thresholds, and categories.
* **Referential Integrity Enforcement:** Checks foreign key constraints (`order_items`). Products linked to historical customer orders cannot be accidentally hard-deleted, protecting relational audit trails.
* **Category Management:** Manage product categories with 1:M relationships.

### Specification 2: Inventory & Stock Management
* **Real-time Stock Level Tracking:** Automatic status computation (`In Stock`, `Low Stock`, `Out of Stock`) based on `low_stock_threshold`.
* **Stock Adjustments & Restocking:** Dedicated modal supporting transaction types:
  * `IN`: Incoming supplier shipments / restocks
  * `OUT`: Outgoing manual write-downs
  * `RETURN`: Customer return restocks
  * `DAMAGE`: Damaged goods write-offs
  * `ADJUSTMENT`: Physical audit reconciliation
* **Complete Audit Trail:** Complete transaction logging in `inventory_transactions` with timestamps, units changed, and notes.

### Specification 3: Order Management & Overselling Prevention
* **Customer Storefront:** Live catalog with category filters, search, and real-time stock meters.
* **Shopping Cart & Checkout:** Slideover cart drawer enforcing available stock limits.
* **Atomic Checkout (`BEGIN ... COMMIT / ROLLBACK`):**
  * Verifies `stock_quantity >= requested_quantity` for all items.
  * If stock is insufficient, rolls back and rejects the order with an overselling prevention message.
  * Inserts order into `orders`, records line items in `order_items`, deducts stock from `products`, and inserts `SALE` records into `inventory_transactions`.
* **Admin Order Lifecycle Management:** Filter and update statuses (`Pending`, `Processing`, `Shipped`, `Delivered`, `Cancelled`).
* **Automated Stock Rollback on Cancellation:** Changing status to `Cancelled` automatically executes an atomic database rollback: restores product stock and logs `RETURN` transactions.

---

## Step 2: Relational Data Model (PostgreSQL)

### Database Tables (6 Tables)
1. **`users`:** `user_id` (PK), `name`, `email` (UNIQUE), `password`, `role` (CHECK constraint), `created_at`
2. **`categories`:** `category_id` (PK), `category_name` (UNIQUE), `description`, `created_at`
3. **`products`:** `product_id` (PK), `name`, `description`, `price`, `stock_quantity`, `category_id` (FK), `sku` (UNIQUE), `low_stock_threshold`, `image_url`, `created_at`, `updated_at`
4. **`orders`:** `order_id` (PK), `user_id` (FK), `total_amount`, `order_status` (CHECK constraint), `order_date`, `customer_name`, `customer_email`, `shipping_address`, `updated_at`
5. **`order_items`:** `item_id` (PK), `order_id` (FK), `product_id` (FK), `quantity`, `unit_price`
6. **`inventory_transactions`:** `transaction_id` (PK), `product_id` (FK), `transaction_type` (CHECK constraint), `quantity`, `notes`, `transaction_date`

### Relational Cardinalities
* One User can place many Orders (`1:M`)
* One Category can contain many Products (`1:M`)
* One Order can contain many Order Items (`1:M`)
* One Product can appear in many Order Items (`1:M`)
* One Product can have many Inventory Transactions (`1:M`)

---

## Supabase Setup Instructions

1. Log in to your [Supabase Dashboard](https://supabase.com/dashboard) and select project `yxccubrxuzsbmcuemlvw`.
2. Open the **SQL Editor** tab in the sidebar.
3. Run the files in `database/` in order, from `01_schema.sql` through `06_seed.sql`. See `DB_README.md`.
4. On the existing live project, run `scripts/upgrade-existing-db.sql` once instead of recreating the tables.
5. To connect via PostgreSQL URI, navigate to **Project Settings** → **Database** → **Connection String** → **URI** and set it in your environment:
   ```env
   DATABASE_URL=postgresql://postgres.yxccubrxuzsbmcuemlvw:[YOUR-PASSWORD]@aws-0-ap-southeast-1.pooler.supabase.com:6543/postgres?pgbouncer=true
   NEXT_PUBLIC_SUPABASE_URL=https://yxccubrxuzsbmcuemlvw.supabase.co
   NEXT_PUBLIC_SUPABASE_ANON_KEY=your-supabase-anon-key
   ```

---

## Local Development

```bash
# Clone the repository
git clone https://github.com/DevBySafi/Database-Project.git
cd Database-Project

# Install dependencies
npm install

# Run the local development server
npm run dev

# Open http://localhost:3000 in your browser
```

---

## Tech Stack
* **Frontend:** Next.js 15 (App Router), React 19, Tailwind CSS, Lucide Icons
* **Backend:** Next.js Serverless Route Handlers
* **Database:** PostgreSQL (Supabase Cloud & Embedded WebAssembly PGlite)
* **Deployment:** Vercel Production
