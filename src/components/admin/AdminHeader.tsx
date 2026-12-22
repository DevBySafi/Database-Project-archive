'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { ArrowLeft } from 'lucide-react';

const titles: Record<string, string> = {
  '/admin': 'Overview',
  '/admin/products': 'Products',
  '/admin/inventory': 'Inventory & Stock',
  '/admin/orders': 'Orders',
  '/admin/reports': 'Reports',
  '/admin/analytics': 'Analytics',
};

export default function AdminHeader() {
  const pathname = usePathname();
  const title = titles[pathname] ?? 'Admin';

  return (
    <header className="sticky top-0 z-20 flex h-14 items-center justify-between border-b border-zinc-800 bg-zinc-950/90 px-6 backdrop-blur">
      <div>
        <p className="text-xs text-zinc-500">Dashboard</p>
        <h1 className="text-sm font-semibold text-white">{title}</h1>
      </div>
      <Link
        href="/"
        className="inline-flex items-center gap-2 rounded-lg border border-zinc-700 px-3 py-1.5 text-xs font-medium text-zinc-200 hover:bg-zinc-900"
      >
        <ArrowLeft className="w-3.5 h-3.5" />
        Back to Storefront
      </Link>
    </header>
  );
}