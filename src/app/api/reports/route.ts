import { NextResponse } from 'next/server';
import { executeQuery } from '@/lib/db';

export async function GET() {
  try {
    const [listing, sales, coverage, parents, matches, lowStock] = await Promise.all([
      executeQuery(`
        SELECT
          product_id,
          product_name,
          sku,
          price,
          stock_quantity,
          category_name,
          department_name,
          public.stock_status_label(stock_quantity, low_stock_threshold) AS stock_status
        FROM analytics.product_listing
        ORDER BY product_id;
      `),
      executeQuery(`
        SELECT category_id, category_name, units_sold, revenue
        FROM analytics.category_sales
        ORDER BY revenue DESC, category_name ASC;
      `),
      executeQuery(`
        SELECT category_id, category_name, product_count, units_in_stock
        FROM analytics.category_coverage
        ORDER BY category_name ASC;
      `),
      executeQuery(`
        SELECT category_id, child_category, parent_category_id, parent_category
        FROM analytics.category_parent_map
        ORDER BY parent_category ASC, child_category ASC;
      `),
      executeQuery(`
        SELECT user_id, customer_name, customer_email, account_role, order_id, order_status, total_amount
        FROM analytics.customer_order_match
        ORDER BY customer_name ASC, order_id ASC NULLS LAST;
      `),
      executeQuery(`
        SELECT product_id, product_name, category_name, stock_quantity, low_stock_threshold, stock_status
        FROM public.low_stock_items();
      `),
    ]);

    return NextResponse.json({
      success: true,
      data: {
        listing: listing.rows,
        sales: sales.rows,
        coverage: coverage.rows,
        parents: parents.rows,
        matches: matches.rows,
        lowStock: lowStock.rows,
      },
    });
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : 'Database error';
    return NextResponse.json({ success: false, error: message }, { status: 500 });
  }
}
