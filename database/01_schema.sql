CREATE SCHEMA audit;
CREATE SCHEMA analytics;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TYPE public.user_role AS ENUM (
  'Admin',
  'Store Owner',
  'Inventory Manager',
  'Customer'
);

CREATE TYPE public.order_status AS ENUM (
  'Pending',
  'Processing',
  'Shipped',
  'Delivered',
  'Cancelled'
);

CREATE TYPE public.inventory_txn_type AS ENUM (
  'IN',
  'OUT',
  'SALE',
  'RETURN',
  'ADJUSTMENT',
  'DAMAGE'
);

CREATE TYPE public.profile_role AS ENUM (
  'customer',
  'admin'
);
