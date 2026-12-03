'use client'

import { useEffect, useMemo, useState } from 'react'
import Link from 'next/link'
import { useRouter } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { dayKeyJakarta, dayLabel, formatWib, rupiah, sortLocations, stallBrand } from '@/lib/shop'

type Location = { id: string; name: string }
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
}

const ranges = [
  { id: 'today', label: 'Hari ini' },
  { id: '7d', label: '7 hari' },
  { id: '30d', label: '30 hari' },
  { id: 'all', label: 'Semua' },
] as const

function inRange(order: Order, range: (typeof ranges)[number]['id'], nowKey: string) {
  if (order.status === 'cancelled') return false
  const when = order.ordered_at || order.created_at
  const key = dayKeyJakarta(when)
  if (range === 'today') return key === nowKey
  if (range === '7d') return Date.now() - new Date(when).getTime() <= 7 * 86400000
  if (range === '30d') return Date.now() - new Date(when).getTime() <= 30 * 86400000
  return true
}

export default function OwnerDashboard() {
  const supabase = createClient()
  const router = useRouter()
  const [orders, setOrders] = useState<Order[]>([])
  const [locations, setLocations] = useState<Location[]>([])
  const [range, setRange] = useState<(typeof ranges)[number]['id']>('30d')
  const [stall, setStall] = useState<'all' | string>('all')
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [exportPeriod, setExportPeriod] = useState<'daily' | 'weekly' | 'monthly' | 'yearly'>('daily')
  const [exportDate, setExportDate] = useState(dayKeyJakarta(new Date().toISOString()))
  const [exporting, setExporting] = useState(false)

  useEffect(() => { load() }, [])

  async function load() {
    const { data: { user } } = await supabase.auth.getUser()
    if (!user) {
      router.push('/login')
      return
    }
    const { data: profile } = await supabase.from('profiles').select('role').eq('id', user.id).single()
    if (profile?.role !== 'owner') {
      router.push('/kasir/dashboard')
      return
    }
    const since = new Date(Date.now() - 40 * 86400000).toISOString()
    const locQuery = supabase.from('locations').select('id, name').order('name')
    const orderQuery = supabase
      .from('orders')
      .select('id, total, status, created_at, ordered_at, customer_name, note, kasir_name, location_id, locations(name)')
      .gte('created_at', since)
      .order('created_at', { ascending: false })
    const [locRes, orderRes] = await Promise.all([locQuery, orderQuery])
    let rows = orderRes.data as any[] | null
    let queryError = orderRes.error
    if (queryError && /kasir_name|note/i.test(queryError.message)) {
      const fallback = await supabase
        .from('orders')
        .select('id, total, status, created_at, ordered_at, customer_name, note, location_id, locations(name)')
        .gte('created_at', since)
        .order('created_at', { ascending: false })
      rows = fallback.data as any[] | null
      queryError = fallback.error
      if (queryError && /note/i.test(queryError.message)) {
        const plain = await supabase
          .from('orders')
          .select('id, total, status, created_at, ordered_at, customer_name, location_id, locations(name)')
          .gte('created_at', since)
          .order('created_at', { ascending: false })
        rows = plain.data as any[] | null
        queryError = plain.error
      }
    }
    if (queryError) setError(queryError.message)
    const normalized = ((rows || []) as any[]).map((row) => ({
      ...row,
      note: row.note ?? null,
      kasir_name: row.kasir_name ?? null,
      locations: Array.isArray(row.locations) ? row.locations[0] || null : row.locations,
    }))
    setLocations(sortLocations(locRes.data || []))
    setOrders(normalized as Order[])
    setLoading(false)
  }

  async function downloadCsv() {
    setError('')
    setExporting(true)
    const selected = new Date(`${exportDate}T12:00:00+07:00`)
    let startKey = exportDate
    if (exportPeriod === 'weekly') {
      const day = selected.getUTCDay()
      const mondayOffset = (day + 6) % 7
      selected.setUTCDate(selected.getUTCDate() - mondayOffset)
      startKey = selected.toISOString().slice(0, 10)
    } else if (exportPeriod === 'monthly') {
      startKey = `${exportDate.slice(0, 7)}-01`
    } else if (exportPeriod === 'yearly') {
      startKey = `${exportDate.slice(0, 4)}-01-01`
    }
    const start = new Date(`${startKey}T00:00:00+07:00`)
    let end = new Date(start)
    if (exportPeriod === 'daily') end.setUTCDate(end.getUTCDate() + 1)
    if (exportPeriod === 'weekly') end.setUTCDate(end.getUTCDate() + 7)
    if (exportPeriod === 'monthly') {
      const [year, month] = exportDate.slice(0, 7).split('-').map(Number)
      const nextYear = month === 12 ? year + 1 : year
      const nextMonth = month === 12 ? 1 : month + 1
      end = new Date(`${nextYear}-${String(nextMonth).padStart(2, '0')}-01T00:00:00+07:00`)
    }
    if (exportPeriod === 'yearly') {
      const nextYear = Number(exportDate.slice(0, 4)) + 1
      end = new Date(`${nextYear}-01-01T00:00:00+07:00`)
    }
    const startIso = start.toISOString()
    const endIso = end.toISOString()
    const orFilter = `and(ordered_at.gte.${startIso},ordered_at.lt.${endIso}),and(ordered_at.is.null,created_at.gte.${startIso},created_at.lt.${endIso})`
    let query = supabase.from('orders')
      .select('id,total,status,created_at,ordered_at,customer_name,note,kasir_name,location_id,locations(name),order_items(menu_name,quantity,price,subtotal)')
      .or(orFilter)
      .order('created_at', { ascending: true })
    if (stall !== 'all') query = query.eq('location_id', stall)
    const { data, error: queryError } = await query
    if (queryError) {
      setError(`Gagal mengunduh laporan: ${queryError.message}`)
      setExporting(false)
      return
    }
    const quote = (value: unknown) => `"${String(value ?? '').replace(/"/g, '""')}"`
    const header = ['ID Pesanan','Tanggal WIB','Lapak','Pelanggan','Kasir','Status','Menu','Jumlah','Harga','Subtotal Item','Total Pesanan','Catatan']
    const rows: string[][] = []
    for (const raw of (data || []) as any[]) {
      const order = { ...raw, locations: Array.isArray(raw.locations) ? raw.locations[0] : raw.locations }
      const when = order.ordered_at || order.created_at
      const brand = stallBrand(order.locations?.name || '').brand
      const items = Array.isArray(order.order_items) && order.order_items.length ? order.order_items : [null]
      for (const item of items) rows.push([
        order.id, formatWib(when), brand, order.customer_name || '', order.kasir_name || '',
        order.status || '', item?.menu_name || '', item?.quantity ?? '', item?.price ?? '',
        item?.subtotal ?? '', order.total, order.note || '',
      ].map(quote))
    }
    const csv = '\uFEFF' + [header.map(quote).join(','), ...rows.map((row) => row.join(','))].join('\r\n')
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' })
    const url = URL.createObjectURL(blob)
    const anchor = document.createElement('a')
    anchor.href = url
    anchor.download = `laporan-angkringan-${exportPeriod}-${startKey}-${stall === 'all' ? 'semua-lapak' : 'lapak'} .csv`.replace(' .csv','.csv')
    document.body.appendChild(anchor)
    anchor.click()
    anchor.remove()
    URL.revokeObjectURL(url)
    setExporting(false)
  }

  const nowKey = dayKeyJakarta(new Date().toISOString())
  const ranged = useMemo(
    () => orders.filter((order) => inRange(order, range, nowKey)),
    [orders, range, nowKey],
  )
  const filtered = useMemo(
    () => (stall === 'all' ? ranged : ranged.filter((order) => order.location_id === stall)),
    [ranged, stall],
  )

  const omzet = filtered.reduce((sum, order) => sum + order.total, 0)
  const rataRata = filtered.length ? Math.round(omzet / filtered.length) : 0
  const byDay = new Map<string, { nota: number; omzet: number }>()
  for (const order of filtered) {
    const key = dayKeyJakarta(order.ordered_at || order.created_at)
    const row = byDay.get(key) || { nota: 0, omzet: 0 }
    row.nota += 1
    row.omzet += order.total
    byDay.set(key, row)
  }
  const days = Array.from(byDay.entries()).sort((a, b) => b[0].localeCompare(a[0]))
  const maxDailyOmzet = Math.max(1, ...days.map(([, row]) => row.omzet))

  if (loading) return <div className="p-6">Memuat...</div>

  return (
    <div className="mx-auto max-w-xl px-4 py-5 pb-10">
      <div className="mb-5 flex items-center gap-3 rounded-3xl border border-white/70 bg-white/85 p-4 shadow-sm backdrop-blur">
        <div className="flex -space-x-3">
          <img src="/logo-vanjava65.jpg" alt="VANJAVA65" className="h-12 w-12 rounded-full object-cover ring-2 ring-paper shadow-sm" />
          <img src="/logo-arjuna85.jpg" alt="ARJUNA85" className="h-14 w-14 rounded-full object-cover ring-2 ring-paper" />
        </div>
        <div>
          <p className="text-[11px] font-bold uppercase tracking-[0.18em] text-sogan">OWNER DASHBOARD</p>
          <h1 className="text-2xl leading-tight">Pantauan angkringan</h1>
          <p className="mt-0.5 text-xs text-stone-500">Ringkasan operasional VANJAVA65 & ARJUNA85</p>
        </div>
      </div>
      <div className="mb-5 grid grid-cols-2 gap-2.5 text-sm">
        <Link href="/owner/menu" className="flex min-h-[74px] items-center gap-3 rounded-2xl bg-primary p-4 font-semibold text-white shadow-[0_12px_28px_rgba(30,61,92,0.18)]">Menu lapak</Link>
        <Link href="/kasir/stok" className="flex min-h-[74px] items-center gap-3 rounded-2xl border border-ink/5 bg-white p-4 font-semibold shadow-sm">Stok</Link>
        <Link href="/kasir/dashboard" className="rounded-2xl bg-white p-4 font-semibold shadow-sm">Kasir</Link>
        <Link href="/owner/tim" className="rounded-2xl bg-white p-4 font-semibold shadow-sm">Akun kasir</Link>
      </div>
      <div className="mb-2 flex gap-2 overflow-x-auto pb-1">
        {ranges.map((item) => (
          <button key={item.id} type="button" onClick={() => setRange(item.id)} className={'h-10 shrink-0 rounded-full px-4 text-sm ' + (range === item.id ? 'bg-primary text-white' : 'bg-white')}>
            {item.label}
          </button>
        ))}
      </div>
      <div className="mb-5 flex gap-2 overflow-x-auto pb-1">
        <button type="button" onClick={() => setStall('all')} className={'h-10 shrink-0 rounded-full px-4 text-sm ' + (stall === 'all' ? 'bg-ink text-white' : 'bg-white')}>Semua</button>
        {locations.map((location) => (
          <button key={location.id} type="button" onClick={() => setStall(location.id)} className={'h-10 shrink-0 rounded-full px-4 text-sm ' + (stall === location.id ? 'bg-ink text-white' : 'bg-white')}>
            {stallBrand(location.name).short}
          </button>
        ))}
      </div>
      {error ? <p className="mb-3 text-sm text-sogan">{error}</p> : null}
      <section className="mb-5 grid grid-cols-2 gap-3">
        <div className="col-span-2 overflow-hidden rounded-3xl bg-gradient-to-br from-primary via-[#244d70] to-[#162f48] p-5 text-white shadow-[0_18px_38px_rgba(30,61,92,0.2)]">
          <div className="flex items-start justify-between gap-3">
            <div>
              <p className="text-xs font-semibold uppercase tracking-[0.16em] text-white/65">Total omzet · {ranges.find((item) => item.id === range)?.label}</p>
              <p className="mt-2 text-3xl font-bold tracking-tight">{rupiah(omzet)}</p>
              <p className="mt-2 text-xs text-white/70">{stall === 'all' ? 'Gabungan dua lapak' : stallBrand(locations.find((item) => item.id === stall)?.name || '').brand}</p>
            </div>
            <span className="rounded-2xl border border-white/15 bg-white/10 px-3 py-2 text-2xl">↗</span>
          </div>
        </div>
        <div className="rounded-2xl border border-ink/5 bg-white p-4 shadow-sm">
          <p className="text-xs font-medium text-stone-500">Transaksi</p>
          <p className="mt-1 text-2xl font-bold text-ink">{filtered.length}</p>
          <p className="mt-1 text-[11px] text-stone-400">Nota selesai</p>
        </div>
        <div className="rounded-2xl border border-ink/5 bg-white p-4 shadow-sm">
          <p className="text-xs font-medium text-stone-500">Rata-rata nota</p>
          <p className="mt-1 text-xl font-bold text-ink">{rupiah(rataRata)}</p>
          <p className="mt-1 text-[11px] text-stone-400">Per transaksi</p>
        </div>
      </section>
      <section className="mb-5 grid gap-2.5">
        {locations.map((location) => {
          const brand = stallBrand(location.name)
          const rows = ranged.filter((order) => order.location_id === location.id)
          const sum = rows.reduce((total, order) => total + order.total, 0)
          const active = stall === location.id
          return (
            <button key={location.id} type="button" onClick={() => setStall(location.id)} className={'flex items-center gap-3 rounded-2xl border border-ink/5 bg-white p-3.5 text-left shadow-sm transition ' + (active ? 'ring-2 ring-primary shadow-md' : '')}>
              <img src={brand.logo} alt={brand.short} className="h-14 w-14 rounded-full object-cover" />
              <span className="min-w-0 flex-1">
                <span className="block font-semibold">{brand.brand}</span>
                <span className="block text-xs text-stone-500">{brand.place}</span>
              </span>
              <span className="text-right">
                <span className="block font-semibold">{rupiah(sum)}</span>
                <span className="block text-xs text-stone-500">{rows.length} nota</span>
              </span>
            </button>
          )
        })}
      </section>
      <Link href="/riwayat" className="mb-5 flex h-12 items-center justify-center rounded-2xl border border-primary/10 bg-white text-sm font-semibold text-primary shadow-sm transition active:scale-[0.99]">
        Riwayat pesanan
      </Link>
      <section className="mb-4 rounded-2xl border border-primary/10 bg-white p-4 shadow-sm">
        <div className="mb-3 flex items-center justify-between gap-2">
          <div>
            <p className="text-[11px] font-semibold uppercase tracking-[0.16em] text-stone-400">Unduh data</p>
            <h2 className="text-lg font-semibold">Laporan CSV</h2>
          </div>
          <span className="rounded-full bg-primary/5 px-3 py-1 text-xs font-semibold text-primary">{stall === 'all' ? 'Semua lapak' : stallBrand(locations.find((item) => item.id === stall)?.name || '').short}</span>
        </div>
        <div className="mb-3 grid grid-cols-4 gap-1 rounded-xl bg-paper p-1">
          {([{id:'daily',label:'Harian'},{id:'weekly',label:'Mingguan'},{id:'monthly',label:'Bulanan'},{id:'yearly',label:'Tahunan'}] as const).map((item) => (
            <button key={item.id} type="button" onClick={() => setExportPeriod(item.id)} className={'rounded-lg py-2 text-[11px] font-semibold ' + (exportPeriod === item.id ? 'bg-primary text-white shadow-sm' : 'text-stone-600')}>
              {item.label}
            </button>
          ))}
        </div>
        <label className="mb-3 block text-sm">
          {exportPeriod === 'yearly' ? 'Pilih tanggal dalam tahun laporan' : exportPeriod === 'monthly' ? 'Pilih tanggal dalam bulan laporan' : exportPeriod === 'weekly' ? 'Pilih tanggal dalam minggu laporan' : 'Tanggal laporan'}
          <input type="date" value={exportDate} onChange={(e) => setExportDate(e.target.value || dayKeyJakarta(new Date().toISOString()))} className="mt-1 h-11 w-full" />
        </label>
        <button type="button" onClick={downloadCsv} disabled={exporting} className="flex h-12 w-full items-center justify-center gap-2 rounded-xl bg-primary font-semibold text-white shadow-sm disabled:opacity-50">
          {exporting ? 'Menyiapkan CSV...' : 'Unduh laporan CSV'}
        </button>
        <p className="mt-2 text-[11px] leading-relaxed text-stone-500">Mengikuti filter lapak di atas. Periode mingguan dimulai Senin dan menggunakan zona waktu WIB.</p>
      </section>
      <section className="mb-5 rounded-3xl border border-ink/5 bg-white p-4 shadow-sm">
        <h2 className="text-lg font-semibold">Laporan {range === '30d' ? '30 hari' : 'periode ini'}</h2>
        {days.length === 0 ? <p className="mt-2 text-sm text-stone-500">Belum ada penjualan.</p> : (
          <ul className="mt-3 space-y-2 text-sm">
            {days.map(([key, row]) => (
              <li key={key} className="rounded-xl bg-paper/70 px-3 py-2.5">
                <div className="mb-2 flex items-center justify-between gap-3 text-sm">
                  <span className="font-medium">{dayLabel(key)}</span>
                  <span className="text-xs text-stone-500">{row.nota} nota</span>
                  <span className="font-semibold">{rupiah(row.omzet)}</span>
                </div>
                <div className="h-1.5 overflow-hidden rounded-full bg-stone-200/70">
                  <div className="h-full rounded-full bg-gradient-to-r from-primary to-[#c4a574]" style={{ width: `${Math.max(4, row.omzet / maxDailyOmzet * 100)}%` }} />
                </div>
              </li>
            ))}
          </ul>
        )}
      </section>
      <section className="rounded-3xl border border-ink/5 bg-white p-4 shadow-sm">
        <h2 className="mb-2 text-lg font-semibold">Nota</h2>
        {filtered.length === 0 ? <p className="text-sm text-stone-500">Belum ada penjualan.</p> : (
          <ul className="space-y-3 text-sm">
            {filtered.slice(0, 40).map((order) => (
              <li key={order.id} className="flex justify-between gap-3">
                <span className="min-w-0">
                  <span className="font-medium">{order.customer_name || 'Tanpa nama'}</span>
                  <span className="block text-xs text-stone-500">{stallBrand(order.locations?.name || '').short} · {formatWib(order.ordered_at || order.created_at)}</span>
                  {order.kasir_name ? <span className="block text-xs text-stone-600">Kasir: {order.kasir_name}</span> : null}
                  {order.note ? <span className="mt-1 block text-xs text-stone-600">Catatan: {order.note}</span> : null}
                </span>
                <span className="shrink-0">{rupiah(order.total)}</span>
              </li>
            ))}
          </ul>
        )}
      </section>
    </div>
  )
}
