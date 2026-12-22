'use client';

import { useEffect, useState, type ComponentProps } from 'react';
import AnalyticsView from '@/components/admin/AnalyticsView';

export default function AdminAnalyticsPage() {
  const [data, setData] = useState<ComponentProps<typeof AnalyticsView>['data'] | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    fetch('/api/analytics')
      .then((res) => res.json())
      .then((payload) => {
        if (!payload.success) {
          setError(payload.error || 'Could not load analytics.');
          return;
        }
        setData(payload.data);
      })
      .catch(() => setError('Could not load analytics.'));
  }, []);

  if (error) return <p className="text-sm text-red-400">{error}</p>;
  if (!data) return <p className="text-sm text-zinc-500">Loading analytics…</p>;
  return <AnalyticsView data={data} />;
}
