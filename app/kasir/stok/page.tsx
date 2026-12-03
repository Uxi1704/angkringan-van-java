'use client'

import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { menuKind, menuUnit, sortLocations, stallBrand } from '@/lib/shop'
import { StallSwitch } from '@/app/components/StallSwitch'

type Location = { id: string; name: string }
type Menu = { id: string; name: string; unit?: string | null; category?: string | null; location_id?: string | null }
type Stock = { id: string; menu_id: string; location_id: string; quantity: number }

export default function StokPage() {
  const supabase = createClient()
  const router = useRouter()
  const [locations, setLocations] = useState<Location[]>([])
  const [locationId, setLocationId] = useState('')
  const [menus, setMenus] = useState<Menu[]>([])
  const [stocks, setStocks] = useState<Stock[]>([])
  const [drafts, setDrafts] = useState<Record<string, string>>({})
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [notice, setNotice] = useState('')
  const [saving, setSaving] = useState('')
  const [kind, setKind] = useState<'makanan' | 'minuman'>('makanan')
  const [splitReady, setSplitReady] = useState(true)
  const [profileRole, setProfileRole] = useState('')

  useEffect(() => { load() }, [])

  async function load() {
    const { data: { user } } = await supabase.auth.getUser()
    if (!user) {
      router.push('/login')
      return
    }
    const { data: profile } = await supabase.from('profiles').select('role, location_id').eq('id', user.id).single()
    if (!profile) { router.push('/login'); return }
    setProfileRole(profile.role || '')
    const [{ data: locs }, menuResult, { data: stockData, error: stockError }] = await Promise.all([
      profile.role === 'kasir'
        ? supabase.from('locations').select('id, name').eq('id', profile.location_id || '').order('name')
        : supabase.from('locations').select('id, name').order('name'),
      supabase.from('menus').select('id, name, unit, category, location_id').eq('is_active', true).order('name'),
      supabase.from('stocks').select('id, menu_id, location_id, quantity'),
    ])
    let menuData = menuResult.data as Menu[] | null
    let menuError = menuResult.error
    if (menuError && /location_id/i.test(menuError.message)) {
      setSplitReady(false)
      const plain = await supabase.from('menus').select('id, name, unit, category').eq('is_active', true).order('name')
      menuData = plain.data
      menuError = plain.error
    } else {
      setSplitReady(true)
    }
    if (menuError && /unit/i.test(menuError.message)) {
      const plain = await supabase.from('menus').select('id, name').eq('is_active', true).order('name')
      menuData = plain.data
    }
    const nextLocs = sortLocations(locs || [])
    setLocations(nextLocs)
    setLocationId((previous) => profile.role === 'kasir' ? (profile.location_id || '') : (previous || nextLocs[0]?.id || ''))
    setMenus(menuData || [])
    setStocks(stockData || [])
    if (profile.role === 'kasir' && !profile.location_id) setError('Akun kasir belum ditetapkan ke lapak. Hubungi Owner.')
    if (stockError) setError('Tabel stok belum ada. Jalankan supabase/002_operational.sql di SQL Editor Supabase.')
    setLoading(false)
  }

  async function saveQty(menuId: string, currentQty: number) {
    if (!locationId) return
    const raw = (drafts[menuId] ?? String(currentQty)).trim()
    if (!/^\d+$/.test(raw)) {
      setError('Isi jumlah stok dengan angka.')
      return
    }
    const next = Number(raw)
    if (next > 100000) {
      setError('Stok maksimal 100.000.')
      return
    }
    setError('')
    setNotice('')
    setSaving(menuId)
    const existing = stocks.find((row) => row.menu_id === menuId && row.location_id === locationId)
    const result = existing
      ? await supabase.from('stocks').update({ quantity: next, updated_at: new Date().toISOString() }).eq('id', existing.id)
      : await supabase.from('stocks').insert({ menu_id: menuId, location_id: locationId, quantity: next })
    setSaving('')
    if (result.error) {
      setError(result.error.message)
      return
    }
    setDrafts((current) => {
      const copy = { ...current }
      delete copy[menuId]
      return copy
    })
    setNotice('Stok tersimpan.')
    await load()
  }

  if (loading) return <div className="p-6">Memuat...</div>

  return (
    <div className="mx-auto max-w-xl px-4 py-5 pb-10">
      <div className="mb-5 flex items-center justify-between rounded-3xl border border-white/70 bg-white/90 p-4 shadow-sm">
        <div>
          <p className="text-[11px] font-bold uppercase tracking-[0.16em] text-sogan">Inventory control</p>
          <h1 className="text-2xl font-bold tracking-tight">{stallBrand(locations.find((item) => item.id === locationId)?.name).short}</h1>
        </div>
        <button onClick={() => router.push('/kasir/dashboard')} className="text-sm text-primary">← Kasir</button>
      </div>
      {profileRole === 'owner' ? (
        <StallSwitch locations={locations} value={locationId} onChange={(id) => { setLocationId(id); setDrafts({}) }} />
      ) : (
        <div className="mb-3 rounded-2xl border border-primary/10 bg-white px-4 py-3 shadow-sm">
          <p className="text-[11px] font-semibold uppercase tracking-[0.16em] text-stone-400">Lapak tugas kamu</p>
          <p className="mt-1 font-semibold text-primary">{stallBrand(locations.find((item) => item.id === locationId)?.name).brand}</p>
        </div>
      )}
      <p className="mb-4 rounded-2xl bg-white/70 px-4 py-3 text-sm leading-relaxed text-stone-600">Masukkan jumlah stok siap jual yang tersedia di lapak ini. Perubahan akan tercatat otomatis.</p>
      {!splitReady ? <p className="mb-3 text-sm text-sogan">Menu masih tercampur. Jalankan supabase/006_menu_per_lapak.sql sekali.</p> : null}
      <div className="mb-4 flex rounded-2xl border border-ink/5 bg-white/80 p-1 shadow-sm">
        <button
          type="button"
          onClick={() => setKind('makanan')}
          className={'flex-1 rounded-lg py-2.5 text-sm font-semibold transition ' + (kind === 'makanan' ? 'bg-primary text-white shadow' : 'text-stone-600')}
        >
          Makanan
        </button>
        <button
          type="button"
          onClick={() => setKind('minuman')}
          className={'flex-1 rounded-lg py-2.5 text-sm font-semibold transition ' + (kind === 'minuman' ? 'bg-primary text-white shadow' : 'text-stone-600')}
        >
          Minuman
        </button>
      </div>
      {notice ? <p className="mb-3 rounded-lg bg-white/90 px-3 py-2 text-sm text-primary">{notice}</p> : null}
      {error ? <p className="mb-3 rounded-lg bg-white/90 px-3 py-2 text-sm text-sogan">{error}</p> : null}
      <ul className="space-y-2">
        {menus.filter((menu) => menuKind(menu.category) === kind && (!splitReady || menu.location_id === null || menu.location_id === locationId)).map((menu) => {
          const qty = stocks.find((row) => row.menu_id === menu.id && row.location_id === locationId)?.quantity ?? 0
          const unit = menuUnit(menu.unit)
          const low = qty > 0 && qty <= 5
          return (
            <li key={menu.id} className="rounded-2xl border border-ink/5 bg-white px-3.5 py-3 shadow-sm">
              <div className="flex items-baseline justify-between gap-2">
                <p className="truncate font-semibold leading-tight">{menu.name}</p>
                <span className={'text-xs ' + (qty <= 0 ? 'text-sogan' : low ? 'text-sogan' : 'text-stone-500')}>
                  {qty <= 0 ? 'Habis' : `Sisa ${qty}`}
                </span>
              </div>
              <div className="mt-2 flex items-center gap-2">
                <input
                  inputMode="numeric"
                  value={drafts[menu.id] ?? String(qty)}
                  onChange={(e) => setDrafts((current) => ({ ...current, [menu.id]: e.target.value.replace(/\D/g, '').slice(0, 6) }))}
                  onKeyDown={(e) => { if (e.key === 'Enter') saveQty(menu.id, qty) }}
                  className={'h-11 min-w-0 flex-1 rounded-lg border px-3 text-lg font-semibold ' + (qty <= 5 ? 'text-sogan' : '')}
                />
                <span className="w-14 shrink-0 text-sm text-stone-600">{unit}</span>
                <button
                  type="button"
                  disabled={saving === menu.id}
                  onClick={() => saveQty(menu.id, qty)}
                  className="h-11 shrink-0 rounded-lg bg-primary px-3 text-sm font-medium text-white disabled:opacity-50"
                >
                  {saving === menu.id ? '...' : 'Simpan'}
                </button>
              </div>
            </li>
          )
        })}
      </ul>
    </div>
  )
}
