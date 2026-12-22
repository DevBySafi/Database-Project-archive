'use client';

import React, { FormEvent, useEffect, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useCart } from '@/context/CartContext';
import { createClient } from '@/lib/supabase/client';

export default function CheckoutPage() {
  const router = useRouter();
  const { cart, clearCart } = useCart();
  const [customerName, setCustomerName] = useState('');
  const [customerEmail, setCustomerEmail] = useState('');
  const [shippingAddress, setShippingAddress] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const subtotal = cart.reduce(
    (sum, item) => sum + parseFloat(String(item.product.price)) * item.quantity,
    0
  );

  useEffect(() => {
    const supabase = createClient();
    supabase.auth.getUser().then(({ data: { user } }) => {
      if (user?.email) setCustomerEmail(user.email);
      supabase
        .from('profiles')
        .select('full_name')
        .eq('id', user?.id ?? '')
        .maybeSingle()
        .then(({ data }) => {
          if (data?.full_name) setCustomerName(data.full_name);
        });
    });
  }, []);

  const onSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (cart.length === 0) {
      setError('Your cart is empty.');
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const items = cart.map((item) => ({
        product_id: item.product.product_id,
        quantity: item.quantity,
      }));
      const supabase = createClient();
      const {
        data: { user },
      } = await supabase.auth.getUser();
      const { data: rpcData, error: rpcError } = await supabase.rpc('place_order', {
        p_customer_name: customerName,
        p_customer_email: customerEmail,
        p_shipping_address: shippingAddress,
        p_items: items,
        p_auth_user_id: user?.id ?? null,
      });

      if (!rpcError && rpcData) {
        clearCart();
        router.push('/orders');
        return;
      }

      const missingFunction =
        rpcError?.code === 'PGRST202' ||
        rpcError?.message?.includes('Could not find the function');
      if (rpcError && !missingFunction) {
        setError(rpcError.message || 'Could not place order.');
        return;
      }

      const res = await fetch('/api/orders', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          customer_name: customerName,
          customer_email: customerEmail,
          shipping_address: shippingAddress,
          items,
        }),
      });
      const data = await res.json();
      if (!data.success) {
        setError(data.error || 'Could not place order.');
        return;
      }
      clearCart();
      router.push('/orders');
    } catch {
      setError('Something went wrong. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  if (cart.length === 0) {
    return (
      <div className="max-w-lg mx-auto text-center py-16">
        <p className="text-lg font-semibold">Your cart is empty</p>
        <Link href="/" className="inline-block mt-4 text-sm font-medium text-slate-900 underline">
          Continue shopping
        </Link>
      </div>
    );
  }

  return (
    <div className="max-w-3xl mx-auto grid gap-8 lg:grid-cols-5">
      <form onSubmit={onSubmit} className="lg:col-span-3 space-y-4">
        <h1 className="text-2xl font-bold text-slate-900">Checkout</h1>
        <input
          required
          value={customerName}
          onChange={(e) => setCustomerName(e.target.value)}
          placeholder="Full name"
          className="w-full rounded-lg border border-slate-200 px-3 py-2.5 text-sm"
        />
        <input
          required
          type="email"
          value={customerEmail}
          onChange={(e) => setCustomerEmail(e.target.value)}
          placeholder="Email"
          className="w-full rounded-lg border border-slate-200 px-3 py-2.5 text-sm"
        />
        <textarea
          required
          value={shippingAddress}
          onChange={(e) => setShippingAddress(e.target.value)}
          placeholder="Shipping address"
          rows={3}
          className="w-full rounded-lg border border-slate-200 px-3 py-2.5 text-sm"
        />
        {error && <p className="text-sm text-red-600">{error}</p>}
        <button
          type="submit"
          disabled={loading}
          className="w-full rounded-lg bg-slate-900 py-3 text-sm font-semibold text-white hover:bg-slate-800 disabled:opacity-60"
        >
          {loading ? 'Placing order…' : `Place Order — $${subtotal.toFixed(2)}`}
        </button>
      </form>
      <aside className="lg:col-span-2 rounded-xl border border-slate-200 p-5 h-fit">
        <h2 className="font-semibold text-slate-900">Order summary</h2>
        <ul className="mt-4 space-y-2 text-sm text-slate-600">
          {cart.map((item) => (
            <li key={item.product.product_id} className="flex justify-between gap-2">
              <span className="truncate">
                {item.product.name} × {item.quantity}
              </span>
              <span className="font-medium text-slate-900">
                ${(parseFloat(String(item.product.price)) * item.quantity).toFixed(2)}
              </span>
            </li>
          ))}
        </ul>
        <div className="mt-4 pt-4 border-t border-slate-200 flex justify-between font-bold">
          <span>Total</span>
          <span>${subtotal.toFixed(2)}</span>
        </div>
      </aside>
    </div>
  );
}