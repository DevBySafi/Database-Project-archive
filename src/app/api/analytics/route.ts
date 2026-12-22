import { NextResponse } from 'next/server';
import { executeQuery } from '@/lib/db';

export async function GET() {
  try {
    const [snapshot, revenue, unordered, hierarchy] = await Promise.all([
      executeQuery(`
        SELECT product_id, product_name, category_name, stock_quantity, low_stock_threshold, stock_status
        FROM analytics.inventory_snapshot
        ORDER BY product_id;
      `),
      executeQuery(`
        SELECT category_id, category_name, units_sold, revenue
        FROM analytics.category_revenue
        ORDER BY revenue DESC, category_name ASC;
      `),
      executeQuery(`
        SELECT product_id, product_name, sku, stock_quantity
        FROM analytics.unordered_products
        ORDER BY product_name ASC;
      `),
      executeQuery(`
        SELECT category_id, category_name, parent_category_id, path, depth
        FROM analytics.category_hierarchy
        ORDER BY path ASC;
      `),
    ]);

    return NextResponse.json({
      success: true,
      data: {
        snapshot: snapshot.rows,
        revenue: revenue.rows,
        unordered: unordered.rows,
        hierarchy: hierarchy.rows,
      },
    });
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : 'Database error';
    return NextResponse.json({ success: false, error: message }, { status: 500 });
  }
}
