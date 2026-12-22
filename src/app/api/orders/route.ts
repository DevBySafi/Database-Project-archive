import { NextRequest, NextResponse } from 'next/server';
import { executeQuery, executeTransaction } from '@/lib/db';
import { createClient } from '@/lib/supabase/server';

interface OrderRow {
  order_id: number;
  user_id: number | null;
  total_amount: string | number;
  order_status: string;
  order_date: string;
  customer_name: string;
  customer_email: string;
  shipping_address: string;
  total_items: string | number;
  total_units: string | number;
}

// Specification 3: Order Management - List all orders (Admin view)
export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const status = searchParams.get('status') || null;
    const search = searchParams.get('search') || null;
    const mine = searchParams.get('mine') === 'true';

    let authUserId: string | null = null;
    let customerEmail: string | null = null;

    if (mine) {
      const supabase = await createClient();
      const {
        data: { user },
      } = await supabase.auth.getUser();
      if (!user) {
        return NextResponse.json({ success: false, error: 'Unauthorized' }, { status: 401 });
      }
      authUserId = user.id;
      customerEmail = user.email ?? null;
    }

    const sql = `
      SELECT 
        o.order_id,
        o.user_id,
        o.auth_user_id,
        o.total_amount,
        o.order_status,
        o.order_date,
        o.customer_name,
        o.customer_email,
        o.shipping_address,
        o.status_note,
        o.courier_name,
        o.tracking_id,
        COUNT(oi.item_id) AS total_items,
        COALESCE(SUM(oi.quantity), 0) AS total_units
      FROM orders o
      LEFT JOIN order_items oi ON o.order_id = oi.order_id
      WHERE 
        ($1::text IS NULL OR o.order_status = $1)
        AND ($2::text IS NULL OR o.customer_name ILIKE '%' || $2 || '%' OR o.customer_email ILIKE '%' || $2 || '%' OR CAST(o.order_id AS TEXT) = $2)
        AND (
          $3::text IS NULL
          OR o.auth_user_id::text = $3
          OR ($4::text IS NOT NULL AND o.customer_email ILIKE $4)
        )
      GROUP BY o.order_id
      ORDER BY o.order_date DESC;
    `;

    const result = await executeQuery<OrderRow>(sql, [
      status,
      search,
      mine ? authUserId : null,
      mine && customerEmail ? customerEmail : null,
    ]);

    return NextResponse.json({
      success: true,
      data: result.rows,
      count: result.rowCount,
      durationMs: result.durationMs,
      executedQuery: sql,
    });
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : 'Database error';
    return NextResponse.json({ success: false, error: message }, { status: 500 });
  }
}

interface CartItemInput {
  product_id: number;
  quantity: number;
}

// Specification 3: Order Management - Place Order with ACID Transaction & Overselling Prevention
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const {
      customer_name,
      customer_email,
      shipping_address,
      user_id = null,
      auth_user_id = null,
      items,
    }: {
      customer_name: string;
      customer_email: string;
      shipping_address: string;
      user_id?: number | null;
      auth_user_id?: string | null;
      items: CartItemInput[];
    } = body;

    const supabase = await createClient();
    const {
      data: { user },
    } = await supabase.auth.getUser();
    const resolvedAuthUserId = auth_user_id ?? user?.id ?? null;

    if (!customer_name || customer_name.trim() === '') {
      return NextResponse.json({ success: false, error: 'Customer name is required' }, { status: 400 });
    }
    if (!customer_email || customer_email.trim() === '') {
      return NextResponse.json({ success: false, error: 'Customer email is required' }, { status: 400 });
    }
    if (!shipping_address || shipping_address.trim() === '') {
      return NextResponse.json({ success: false, error: 'Shipping address is required' }, { status: 400 });
    }
    if (!items || !Array.isArray(items) || items.length === 0) {
      return NextResponse.json({ success: false, error: 'Cart must contain at least one item' }, { status: 400 });
    }

    try {
      const rpcResult = await executeQuery<{ result: { order_id: number; total_amount: number; order_status: string } }>(
        `SELECT public.place_order($1, $2, $3, $4::jsonb, $5::uuid) AS result;`,
        [
          customer_name.trim(),
          customer_email.trim(),
          shipping_address.trim(),
          JSON.stringify(items),
          resolvedAuthUserId,
        ]
      );
      const placed = rpcResult.rows[0]?.result;
      if (placed?.order_id) {
        return NextResponse.json({
          success: true,
          message: `Order #${placed.order_id} placed successfully! Stock deducted & audit logged.`,
          data: { order: placed },
        }, { status: 201 });
      }
    } catch (rpcError: unknown) {
      const rpcMessage = rpcError instanceof Error ? rpcError.message : String(rpcError);
      const missingFunction =
        rpcMessage.includes('place_order') &&
        (rpcMessage.includes('does not exist') || rpcMessage.includes('Could not find'));
      if (!missingFunction) {
        return NextResponse.json({ success: false, error: rpcMessage }, { status: 400 });
      }
    }

    // ACID Transaction executing order creation, stock verification & inventory deduction
    const createdOrder = await executeTransaction(async (db) => {
      let calculatedTotal = 0;
      const verifiedItems: Array<{
        product_id: number;
        name: string;
        price: number;
        stock_quantity: number;
        orderQuantity: number;
      }> = [];

      // Step 1: Prevent selling unavailable products (Check stock level for every requested item)
      for (const item of items) {
        const pId = parseInt(String(item.product_id), 10);
        const reqQty = parseInt(String(item.quantity), 10);

        if (isNaN(pId) || isNaN(reqQty) || reqQty <= 0) {
          throw new Error(`Invalid item in cart: Product ID ${item.product_id}, Quantity ${item.quantity}`);
        }

        const prodRes = await db.query<{
          product_id: number;
          name: string;
          price: string | number;
          stock_quantity: number;
        }>('SELECT product_id, name, price, stock_quantity FROM products WHERE product_id = $1;', [pId]);

        if (prodRes.rows.length === 0) {
          throw new Error(`Product #${pId} does not exist in inventory`);
        }

        const product = prodRes.rows[0];
        const unitPrice = parseFloat(String(product.price));

        if (product.stock_quantity < reqQty) {
          throw new Error(
            `Overselling Prevention Enforced: '${product.name}' has only ${product.stock_quantity} available in stock, but ${reqQty} was requested in your order.`
          );
        }

        calculatedTotal += unitPrice * reqQty;
        verifiedItems.push({
          product_id: product.product_id,
          name: product.name,
          price: unitPrice,
          stock_quantity: product.stock_quantity,
          orderQuantity: reqQty,
        });
      }

      // Step 2: Insert into orders table
      const orderInsertSql = `
        INSERT INTO orders (user_id, auth_user_id, total_amount, order_status, customer_name, customer_email, shipping_address, order_date)
        VALUES ($1, $2, $3, 'Pending', $4, $5, $6, CURRENT_TIMESTAMP)
        RETURNING order_id, user_id, auth_user_id, total_amount, order_status, order_date, customer_name, customer_email, shipping_address;
      `;
      const orderRes = await db.query<{
        order_id: number;
        user_id: number | null;
        total_amount: string | number;
        order_status: string;
        order_date: string;
        customer_name: string;
        customer_email: string;
        shipping_address: string;
      }>(orderInsertSql, [
        user_id ? parseInt(String(user_id), 10) : null,
        resolvedAuthUserId,
        Math.round(calculatedTotal * 100) / 100,
        customer_name.trim(),
        customer_email.trim(),
        shipping_address.trim(),
      ]);

      const newOrder = orderRes.rows[0];
      const orderId = newOrder.order_id;

      // Step 3: Insert order items, deduct inventory, and log outgoing inventory transactions
      const insertedItems = [];
      for (const item of verifiedItems) {
        // 3a: Insert Order_Items
        const itemInsertRes = await db.query(
          `INSERT INTO order_items (order_id, product_id, quantity, unit_price)
           VALUES ($1, $2, $3, $4)
           RETURNING item_id, order_id, product_id, quantity, unit_price;`,
          [orderId, item.product_id, item.orderQuantity, item.price]
        );
        insertedItems.push(itemInsertRes.rows[0]);

        // 3b: Deduct Stock Quantity from Products
        await db.query(
          `UPDATE products
           SET stock_quantity = stock_quantity - $1, updated_at = CURRENT_TIMESTAMP
           WHERE product_id = $2;`,
          [item.orderQuantity, item.product_id]
        );

        // 3c: Insert Inventory Transaction ('SALE')
        await db.query(
          `INSERT INTO inventory_transactions (product_id, transaction_type, quantity, notes, transaction_date)
           VALUES ($1, 'SALE', $2, $3, CURRENT_TIMESTAMP);`,
          [
            item.product_id,
            item.orderQuantity,
            `Order #${orderId} fulfilled for ${customer_name.trim()}`,
          ]
        );
      }

      return {
        order: newOrder,
        items: insertedItems,
        totalItems: insertedItems.length,
      };
    });

    return NextResponse.json({
      success: true,
      message: `Order #${createdOrder.order.order_id} placed successfully! Stock deducted & audit logged.`,
      data: createdOrder,
    }, { status: 201 });
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : 'Database transaction error';
    return NextResponse.json({ success: false, error: message }, { status: 400 });
  }
}
