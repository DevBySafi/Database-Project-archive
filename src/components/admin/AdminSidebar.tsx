'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import {
  LayoutDashboard,
  Package,
  Layers,
  ClipboardList,
  BarChart3,
  LineChart,
} from 'lucide-react';

const links = [
  { href: '/admin', label: 'Overview', icon: LayoutDashboard, exact: true },
  { href: '/admin/products', label: 'Products', icon: Package },
  { href: '/admin/inventory', label: 'Inventory & Stock', icon: Layers },
  { href: '/admin/orders', label: 'Orders', icon: ClipboardList },
  { href: '/admin/reports', label: 'Reports', icon: BarChart3 },
  { href: '/admin/analytics', label: 'Analytics', icon: LineChart },
];

export default function AdminSidebar() {
  const pathname = usePathname();

  return (
    <aside className="fixed left-0 top-0 z-30 flex h-full w-64 flex-col border-r border-zinc-800 bg-zinc-950">
      <div className="px-5 py-5 border-b border-zinc-800">
        <p className="text-xs font-semibold uppercase tracking-wider text-zinc-500">StockFlow</p>
        <p className="text-lg font-bold text-white mt-1">Admin</p>
      </div>
      <nav className="flex-1 p-3 space-y-1">
        {links.map((link) => {
          const Icon = link.icon;
          const active = link.exact ? pathname === link.href : pathname.startsWith(link.href);
          return (
            <Link
              key={link.href}
              href={link.href}
              className={`flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium transition ${
                active
                  ? 'bg-white text-zinc-900'
                  : 'text-zinc-400 hover:bg-zinc-900 hover:text-zinc-100'
              }`}
            >
              <Icon className="w-4 h-4" />
              {link.label}
            </Link>
          );
        })}
      </nav>
    </aside>
  );
}