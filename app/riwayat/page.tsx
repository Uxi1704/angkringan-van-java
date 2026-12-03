'use client'

import { useCallback, useEffect, useMemo, useState } from 'react'
import { useRouter } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { formatWib, stallBrand } from '@/lib/shop'
import { Struk, type StrukData } from '@/app/components/Struk'

type Item = { menu_name: string; quantity: number; price: number; subtotal: number }
type Order = {
  id: string
  total: number
  status: string
  created_at: string
  ordered_at: string | null
  customer_name: string | null
  note: string | null
  kasir_name: string | null
  location_id: string
  locations: { name: string } | null
  order_items: Item[]
}

function asItems(value: unknown): Item[] {
  if (!Array.isArray(value)) return []
  return (value as any[]).map((row) => ({
    menu_name: String(row.menu_name || ''),
    quantity: Number(row.quantity || 0),
    price: Number(row.price || 0),
    subtotal: Number(row.subtotal || 0),
  }))
}

function jakartaToday(): string {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Jakarta',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(new Date())
}

function dayRange(dateKey: string): { start: string; end: string } {
  const start = new Date(`${dateKey}T00:00:00+07:00`)
  const end = new Date(start.getTime() + 24 * 60 * 60 * 1000)
  return { start: start.toISOString(), end: end.toISOString() }
}

export default function RiwayatPage() {
  const supabase = createClient()
  const router = useRouter()
  const [role, setRole] = useState('')
  const [orders, setOrders] = useState<Order[]>([])
  const [date, setDate] = useState(jakartaToday)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [editing, setEditing] = useState<Order | null>(null)
  const [editName, setEditName] = useState('')
  const [editNote, setEditNote] = useState('')
  const [saving, setSaving] = useState(false)
  const [receipt, setReceipt] = useState<StrukData | null>(null)

  const load = useCallback(async (selected: string) => {
    setLoading(true)
    setError('')
    const { data: { user } } = await supabase.auth.getUser()
    if (!user) {
      router.push('/login')
      return
    }
    const { data: profile } = await supabase.from('profiles').select('role, location_id').eq('id', user.id).single()
    if (!profile) {
      router.push('/login')
      return
    }
    setRole(profile.role || '')
    if (profile.role === 'kasir' && !profile.location_id) {
      setError('Akun kasir belum ditetapkan ke lapak. Hubungi Owner.')
      setOrders([])
      setLoading(false)
      return
    }

    const { start, end } = dayRange(selected)

    // Load recent orders and filter by date on the client.
    // This is safer for schema differences and avoids complex OR filters.
    const withItems = 'id, total, status, created_at, ordered_at, customer_name, note, kasir_name, location_id, locations(name), order_items(menu_name, quantity, price, subtotal)'
    let orderQuery = supabase
      .from('orders')
      .select(withItems)
      .neq('status', 'cancelled')
    if (profile.role === 'kasir') orderQuery = orderQuery.eq('location_id', profile.location_id)
    let result: { data: any[] | null; error: any } = await orderQuery
      .order('created_at', { ascending: false })
      .limit(300)

    if (result.error && /kasir_name|note/i.test(result.error.message)) {
      const slimmer = 'id, total, status, created_at, ordered_at, customer_name, location_id, locations(name), order_items(menu_name, quantity, price, subtotal)'
      let fallbackQuery = supabase.from('orders').select(slimmer).neq('status', 'cancelled')
      if (profile.role === 'kasir') fallbackQuery = fallbackQuery.eq('location_id', profile.location_id)
      result = await fallbackQuery.order('created_at', { ascending: false }).limit(300)
    }

    if (result.error && /order_items|relationship/i.test(result.error.message)) {
      const plain = 'id, total, status, created_at, ordered_at, customer_name, location_id, locations(name)'
      let plainQuery = supabase.from('orders').select(plain).neq('status', 'cancelled')
      if (profile.role === 'kasir') plainQuery = plainQuery.eq('location_id', profile.location_id)
      result = await plainQuery.order('created_at', { ascending: false }).limit(300)
    }

    if (result.error) {
      setError(result.error.message)
      setOrders([])
      setLoading(false)
      return
    }

    const rows = ((result.data || []) as any[]).map((row) => ({
      ...row,
      note: row.note ?? null,
      kasir_name: row.kasir_name ?? null,
      locations: Array.isArray(row.locations) ? row.locations[0] || null : row.locations,
      order_items: asItems(row.order_items),
    })) as Order[]

    const filtered = rows.filter((order) => {
      const when = order.ordered_at || order.created_at
      const key = new Intl.DateTimeFormat('en-CA', {
        timeZone: 'Asia/Jakarta',
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
      }).format(new Date(when))
      return key === selected
    })

    setOrders(filtered)
    setLoading(false)
  }, [router, supabase])

  useEffect(() => {
    load(date)
  }, [date, load])

  const total = useMemo(() => orders.reduce((sum, o) => sum + o.total, 0), [orders])

  function startEdit(order: Order) {
    setEditing(order)
    setEditName(order.customer_name || '')
    setEditNote(order.note || '')
  }

  async function saveEdit() {
    if (!editing) return
    setSaving(true)
    setError('')
    const { error: updateError } = await supabase
      .from('orders')
      .update({
        customer_name: editName.trim() || null,
        note: editNote.trim() || null,
      })
      .eq('id', editing.id)
    setSaving(false)
    if (updateError) {
      setError(updateError.message)
      return
    }
    setEditing(null)
    await load(date)
  }

  async function cancelOrder(order: Order) {
    if (!confirm(`Batalkan pesanan ${order.customer_name || 'ini'}?`)) return
    setError('')
    const { error: updateError } = await supabase
      .from('orders')
      .update({ status: 'cancelled' })
      .eq('id', order.id)
    if (updateError) {
      setError(updateError.message)
      return
    }
    await load(date)
  }

  function openReceipt(order: Order) {
    const when = order.ordered_at || order.created_at
    const brand = stallBrand(order.locations?.name || '')
    setReceipt({
      customer: order.customer_name || 'Tanpa nama',
      stall: brand.place,
      brand: brand.brand,
      cashier: order.kasir_name || 'Kasir',
      whenLabel: formatWib(when),
      note: order.note,
      total: order.total,
      lines: order.order_items.map((item) => ({
        name: item.menu_name,
        qty: item.quantity,
        price: item.price,
        subtotal: item.subtotal,
      })),
    })
  }

  if (receipt) {
    return (
      <div className="mx-auto min-h-screen max-w-lg bg-paper px-4 py-5">
        <Struk data={receipt} />
        <div className="no-print mx-auto mt-4 flex max-w-xs gap-2">
          <button type="button" onClick={() => window.print()} className="h-12 flex-1 rounded-lg bg-primary font-medium text-white">Cetak</button>
          <button type="button" onClick={() => setReceipt(null)} className="h-12 flex-1 rounded-lg border bg-white font-medium">Kembali</button>
        </div>
      </div>
    )
  }

  const dateLabel = new Intl.DateTimeFormat('id-ID', {
    timeZone: 'Asia/Jakarta',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(new Date(`${date}T12:00:00+07:00`))

  return (
    <div className="mx-auto max-w-lg px-4 py-5">
      <div className="mb-4 flex items-center justify-between">
        <div>
          <p className="text-xs font-medium text-primary">{role === 'owner' ? 'Pemilik' : 'Kasir'}</p>
          <h1 className="text-2xl font-bold">Riwayat pesanan</h1>
        </div>
        <button
          type="button"
          onClick={() => router.push(role === 'owner' ? '/owner/dashboard' : '/kasir/dashboard')}
          className="text-sm text-primary"
        >
          ← Kembali
        </button>
      </div>

      <div className="mb-4 flex items-end gap-3">
        <label className="flex-1 text-sm">
          <span className="mb-1 block text-stone-600">Pilih tanggal</span>
          <input
            type="date"
            value={date}
            max={jakartaToday()}
            onChange={(e) => setDate(e.target.value || jakartaToday())}
            className="h-11 w-full"
          />
        </label>
        <div className="text-right text-sm">
          <p className="text-xs text-stone-500">{orders.length} transaksi</p>
          <p className="font-semibold text-primary">Rp {total.toLocaleString('id-ID')}</p>
        </div>
      </div>

      <p className="mb-3 text-sm text-stone-600">{dateLabel}</p>

      {editing ? (
        <div className="mb-4 rounded-2xl border border-ink/5 bg-white/95 p-4">
          <h2 className="mb-3 font-semibold">Revisi pesanan</h2>
          <label className="mb-3 block text-sm">
            Nama pelanggan
            <input
              value={editName}
              onChange={(e) => setEditName(e.target.value)}
              className="mt-1 h-11 w-full"
            />
          </label>
          <label className="mb-3 block text-sm">
            Catatan
            <textarea
              value={editNote}
              onChange={(e) => setEditNote(e.target.value)}
              rows={2}
              className="mt-1 w-full"
            />
          </label>
          <div className="flex gap-2">
            <button
              type="button"
              disabled={saving}
              onClick={saveEdit}
              className="rounded-lg bg-primary px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
            >
              {saving ? 'Menyimpan...' : 'Simpan'}
            </button>
            <button
              type="button"
              onClick={() => setEditing(null)}
              className="rounded-lg border px-4 py-2 text-sm"
            >
              Batal
            </button>
          </div>
        </div>
      ) : null}

      {error ? <p className="mb-3 rounded-lg bg-white/90 px-3 py-2 text-sm text-sogan">{error}</p> : null}

      {loading ? (
        <p className="rounded-xl bg-white/90 p-4 text-sm text-stone-500">Memuat...</p>
      ) : orders.length === 0 ? (
        <p className="rounded-xl bg-white/90 p-4 text-sm text-stone-500">Tidak ada transaksi di tanggal ini.</p>
      ) : (
        <ul className="space-y-2">
          {orders.map((order) => {
            const when = order.ordered_at || order.created_at
            const brand = stallBrand(order.locations?.name || '')
            return (
              <li key={order.id} className="rounded-xl border border-ink/5 bg-white/95 px-3 py-2.5 text-sm">
                <div className="flex items-start justify-between gap-3">
                  <div className="min-w-0">
                    <p className="truncate font-semibold">{order.customer_name || 'Tanpa nama'}</p>
                    <p className="text-xs text-stone-500">
                      {brand.short} · {formatWib(when)}
                    </p>
                    {order.kasir_name ? <p className="text-xs text-stone-600">Kasir: {order.kasir_name}</p> : null}
                  </div>
                  <div className="flex shrink-0 gap-1">
                    {role === 'owner' ? (
                      <>
                        <button
                          type="button"
                          onClick={() => startEdit(order)}
                          className="rounded-lg border px-2.5 py-1.5 text-xs font-medium text-primary"
                        >
                          Edit
                        </button>
                        <button
                          type="button"
                          onClick={() => cancelOrder(order)}
                          className="rounded-lg border px-2.5 py-1.5 text-xs font-medium text-sogan"
                        >
                          Batal
                        </button>
                      </>
                    ) : null}
                    <button
                      type="button"
                      onClick={() => openReceipt(order)}
                      className="rounded-lg border px-2.5 py-1.5 text-xs font-medium"
                    >
                      Struk
                    </button>
                  </div>
                </div>
                <ul className="mt-2 space-y-0.5 text-xs">
                  {order.order_items.map((item, index) => (
                    <li key={index} className="flex justify-between gap-3">
                      <span className="truncate">{item.quantity} {item.menu_name}</span>
                      <span className="shrink-0">{item.subtotal.toLocaleString('id-ID')}</span>
                    </li>
                  ))}
                  {order.order_items.length === 0 ? <li className="text-stone-500">Rincian belum tersimpan.</li> : null}
                </ul>
                {order.note ? <p className="mt-1.5 text-xs text-stone-600">Catatan: {order.note}</p> : null}
                <p className="mt-1.5 text-right font-semibold">Rp {order.total.toLocaleString('id-ID')}</p>
              </li>
            )
          })}
        </ul>
      )}
    </div>
  )
}
