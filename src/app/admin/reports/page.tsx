'use client';

import { useEffect, useState, type ComponentProps } from 'react';
import ReportsView from '@/components/admin/ReportsView';

export default function AdminReportsPage() {
  const [data, setData] = useState<ComponentProps<typeof ReportsView>['data'] | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetch('/api/reports')
      .then((res) => res.json())
      .then((payload) => {
        if (!payload.success) {
          setError(payload.error || 'Could not load reports.');
          return;
        }
        setData(payload.data);
      })
      .catch(() => setError('Could not load reports.'));
  }, []);

  if (error) return <p className="text-sm text-red-400">{error}</p>;
  if (!data) return <p className="text-sm text-zinc-500">Loading reports…</p>;
  return <ReportsView data={data} />;
}
