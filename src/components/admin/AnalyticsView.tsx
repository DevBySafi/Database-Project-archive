'use client';

type AnalyticsPayload = {
  snapshot: Array<Record<string, string | number | null>>;
  revenue: Array<Record<string, string | number | null>>;
  unordered: Array<Record<string, string | number | null>>;
  hierarchy: Array<Record<string, string | number | null>>;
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

export default function AnalyticsView({ data }: { data: AnalyticsPayload }) {
  return (
    <div className="space-y-6">
      <Table
        title="Inventory snapshot view"
        note="View analytics.inventory_snapshot, shown directly on this dashboard."
        columns={[
          { key: 'product_name', label: 'Product' },
          { key: 'category_name', label: 'Category' },
          { key: 'stock_quantity', label: 'Stock' },
          { key: 'stock_status', label: 'Status' },
        ]}
        rows={data.snapshot}
      />
      <Table
        title="Category revenue view"
        note="View analytics.category_revenue, built from a regular CTE."
        columns={[
          { key: 'category_name', label: 'Category' },
          { key: 'units_sold', label: 'Units sold' },
          { key: 'revenue', label: 'Revenue' },
        ]}
        rows={data.revenue}
      />
      <Table
        title="Products never ordered"
        note="Correlated subquery using NOT EXISTS against order_items."
        columns={[
          { key: 'product_name', label: 'Product' },
          { key: 'sku', label: 'SKU' },
          { key: 'stock_quantity', label: 'Stock' },
        ]}
        rows={data.unordered}
      />
      <Table
        title="Category hierarchy"
        note="Recursive CTE in view analytics.category_hierarchy."
        columns={[
          { key: 'path', label: 'Path' },
          { key: 'depth', label: 'Depth' },
        ]}
        rows={data.hierarchy}
      />
    </div>
  );
}
