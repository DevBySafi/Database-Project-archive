'use client';

type ReportPayload = {
  listing: Array<Record<string, string | number | null>>;
  sales: Array<Record<string, string | number | null>>;
  coverage: Array<Record<string, string | number | null>>;
  parents: Array<Record<string, string | number | null>>;
  matches: Array<Record<string, string | number | null>>;
  lowStock: Array<Record<string, string | number | null>>;
};

function Table({
  title,
  note,
  columns,
  rows,
}: {
  title: string;
  note: string;
  columns: Array<{ key: string; label: string }>;
  rows: Array<Record<string, string | number | null>>;
}) {
  return (
    <section className="rounded-xl border border-zinc-800 overflow-hidden">
      <div className="px-5 py-4 border-b border-zinc-800">
        <h2 className="text-sm font-semibold text-white">{title}</h2>
        <p className="mt-1 text-xs text-zinc-500">{note}</p>
      </div>
      <div className="overflow-x-auto">
        <table className="w-full text-sm">
          <thead className="bg-zinc-900/80 text-zinc-500 text-left">
            <tr>
              {columns.map((column) => (
                <th key={column.key} className="px-5 py-3 font-medium">
                  {column.label}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 ? (
              <tr>
                <td className="px-5 py-4 text-zinc-500" colSpan={columns.length}>
                  No rows returned.
                </td>
              </tr>
            ) : (
              rows.map((row, index) => (
                <tr key={index} className="border-t border-zinc-800 text-zinc-300">
                  {columns.map((column) => (
                    <td key={column.key} className="px-5 py-3">
                      {row[column.key] == null || row[column.key] === ''
                        ? '—'
                        : String(row[column.key])}
                    </td>
                  ))}
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </section>
  );
}

export default function ReportsView({ data }: { data: ReportPayload }) {
  return (
    <div className="space-y-6">
      <Table
        title="Product listing"
        note="INNER JOIN products to categories, LEFT JOIN parent categories, COALESCE for department."
        columns={[
          { key: 'product_name', label: 'Product' },
          { key: 'sku', label: 'SKU' },
          { key: 'category_name', label: 'Category' },
          { key: 'department_name', label: 'Department' },
          { key: 'stock_quantity', label: 'Stock' },
          { key: 'stock_status', label: 'Status' },
        ]}
        rows={data.listing}
      />
      <Table
        title="Category sales"
        note="INNER JOIN sales rows, GROUP BY category, HAVING units sold >= 1, COALESCE for totals."
        columns={[
          { key: 'category_name', label: 'Category' },
          { key: 'units_sold', label: 'Units sold' },
          { key: 'revenue', label: 'Revenue' },
        ]}
        rows={data.sales}
      />
      <Table
        title="Category coverage"
        note="LEFT JOIN categories to products, including categories with no products."
        columns={[
          { key: 'category_name', label: 'Category' },
          { key: 'product_count', label: 'Products' },
          { key: 'units_in_stock', label: 'Units' },
        ]}
        rows={data.coverage}
      />
      <Table
        title="Category parents"
        note="SELF JOIN from each category to its parent category."
        columns={[
          { key: 'child_category', label: 'Category' },
          { key: 'parent_category', label: 'Parent' },
        ]}
        rows={data.parents}
      />
      <Table
        title="Customer and order match"
        note="FULL OUTER JOIN users to orders, COALESCE for missing names and totals."
        columns={[
          { key: 'customer_name', label: 'Customer' },
          { key: 'account_role', label: 'Role' },
          { key: 'order_id', label: 'Order' },
          { key: 'order_status', label: 'Status' },
          { key: 'total_amount', label: 'Total' },
        ]}
        rows={data.matches}
      />
      <Table
        title="Low stock function"
        note="Table-valued function public.low_stock_items(), which calls the scalar stock_status_label function."
        columns={[
          { key: 'product_name', label: 'Product' },
          { key: 'category_name', label: 'Category' },
          { key: 'stock_quantity', label: 'Stock' },
          { key: 'stock_status', label: 'Status' },
        ]}
        rows={data.lowStock}
      />
    </div>
  );
}
