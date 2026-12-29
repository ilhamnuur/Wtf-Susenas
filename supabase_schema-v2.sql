-- =========================================================================
-- SKEMA DATABASE SUPABASE (POSTGRESQL) - VALIDASI SILANG SUSENAS 2027 (v2)
-- Mendukung Pembagian Wilayah Tugas per SLS/NKS (10 RT/SLS) & Ringkasan Depan KOR/KP
-- =========================================================================

-- 1. Tabel Pengguna Non-Admin (Petugas & Tim Sosial)
CREATE TABLE IF NOT EXISTS public.tim_pengguna (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  nama_lengkap TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('petugas', 'tim_sosial')),
  wilayah_tugas TEXT,
  nks_sls_tugas TEXT[] NOT NULL DEFAULT '{}'::text[],
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Jika tabel sudah ada dari v1, tambahkan kolom nks_sls_tugas:
ALTER TABLE public.tim_pengguna ADD COLUMN IF NOT EXISTS nks_sls_tugas TEXT[] NOT NULL DEFAULT '{}'::text[];

-- 2. Tabel Sampel Susenas (Identitas Blok I + Ringkasan Depan KOR & KP)
CREATE TABLE IF NOT EXISTS public.sampel_susenas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kode_nks_sls TEXT NOT NULL DEFAULT '',
  kode_sampel TEXT NOT NULL,
  no_urut_bangunan TEXT,
  no_sampel_rt TEXT,
  nama_krt TEXT NOT NULL,
  klasifikasi_desa TEXT NOT NULL DEFAULT 'Perdesaan',
  kode_wilayah TEXT,
  petugas_id UUID REFERENCES public.tim_pengguna(id) ON DELETE SET NULL,
  reviewer_id UUID REFERENCES public.tim_pengguna(id) ON DELETE SET NULL,
  status_validasi TEXT NOT NULL DEFAULT 'draft' CHECK (status_validasi IN ('draft', 'perlu_dicek', 'revisi', 'lengkap', 'disetujui')),
  -- Ringkasan Halaman Depan Paling Bawah KOR (Blok III)
  jml_art_total INTEGER NOT NULL DEFAULT 0,
  jml_art_balita INTEGER NOT NULL DEFAULT 0,
  jml_art_5plus INTEGER NOT NULL DEFAULT 0,
  jml_art_10plus INTEGER NOT NULL DEFAULT 0,
  -- Ringkasan Halaman Depan Paling Bawah KP (Blok III)
  jumlah_komoditas_iv1 INTEGER NOT NULL DEFAULT 0,
  jumlah_komoditas_iv2 INTEGER NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Jika tabel sudah ada dari v1, tambahkan kolom-kolom baru:
ALTER TABLE public.sampel_susenas ADD COLUMN IF NOT EXISTS kode_nks_sls TEXT NOT NULL DEFAULT '';
ALTER TABLE public.sampel_susenas ADD COLUMN IF NOT EXISTS jml_art_total INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.sampel_susenas ADD COLUMN IF NOT EXISTS jml_art_balita INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.sampel_susenas ADD COLUMN IF NOT EXISTS jml_art_5plus INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.sampel_susenas ADD COLUMN IF NOT EXISTS jml_art_10plus INTEGER NOT NULL DEFAULT 0;

-- 3. Tabel Pemicu Screening KOR (VSEN27.K)
CREATE TABLE IF NOT EXISTS public.screening_kor (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sampel_id UUID NOT NULL REFERENCES public.sampel_susenas(id) ON DELETE CASCADE,
  pemicu_kode TEXT NOT NULL,
  label_pemicu TEXT NOT NULL,
  nilai_terdeteksi BOOLEAN NOT NULL DEFAULT true,
  wajib_kp_json JSONB NOT NULL DEFAULT '[]'::jsonb
);

-- 4. Tabel Checklist Wajib KP (Blok IV.1 & IV.2)
CREATE TABLE IF NOT EXISTS public.checklist_kp (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sampel_id UUID NOT NULL REFERENCES public.sampel_susenas(id) ON DELETE CASCADE,
  blok TEXT NOT NULL,
  kode_item TEXT NOT NULL,
  nama_item TEXT NOT NULL,
  is_wajib BOOLEAN NOT NULL DEFAULT true,
  is_terisi BOOLEAN NOT NULL DEFAULT false,
  catatan_petugas TEXT
);

-- 5. Tabel Rekap Blok IV.3 (Makanan & Non-Makanan)
CREATE TABLE IF NOT EXISTS public.rekap_blok_iv3 (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sampel_id UUID NOT NULL REFERENCES public.sampel_susenas(id) ON DELETE CASCADE,
  makanan_mingguan_total NUMERIC NOT NULL DEFAULT 0,
  makanan_bulanan_rata NUMERIC NOT NULL DEFAULT 0,
  nonmakanan_bulanan NUMERIC NOT NULL DEFAULT 0,
  nonmakanan_tahunan NUMERIC NOT NULL DEFAULT 0,
  nonmakanan_bulanan_rata NUMERIC NOT NULL DEFAULT 0,
  total_pengeluaran_bulanan NUMERIC NOT NULL DEFAULT 0
);

-- 6. Tabel Catatan Review Tim Sosial / Admin
CREATE TABLE IF NOT EXISTS public.catatan_review (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sampel_id UUID NOT NULL REFERENCES public.sampel_susenas(id) ON DELETE CASCADE,
  penulis_role TEXT NOT NULL,
  penulis_nama TEXT NOT NULL,
  catatan TEXT NOT NULL,
  status_tindak_lanjut TEXT NOT NULL DEFAULT 'open',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- =========================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES - HYBRID AUTH (anon + authenticated)
-- =========================================================================
ALTER TABLE public.tim_pengguna ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sampel_susenas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.screening_kor ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.checklist_kp ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rekap_blok_iv3 ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.catatan_review ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "hybrid_all_tim_pengguna" ON public.tim_pengguna;
DROP POLICY IF EXISTS "hybrid_all_sampel_susenas" ON public.sampel_susenas;
DROP POLICY IF EXISTS "hybrid_all_screening_kor" ON public.screening_kor;
DROP POLICY IF EXISTS "hybrid_all_checklist_kp" ON public.checklist_kp;
DROP POLICY IF EXISTS "hybrid_all_rekap_blok_iv3" ON public.rekap_blok_iv3;
DROP POLICY IF EXISTS "hybrid_all_catatan_review" ON public.catatan_review;

CREATE POLICY "hybrid_all_tim_pengguna" ON public.tim_pengguna FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
CREATE POLICY "hybrid_all_sampel_susenas" ON public.sampel_susenas FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
CREATE POLICY "hybrid_all_screening_kor" ON public.screening_kor FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
CREATE POLICY "hybrid_all_checklist_kp" ON public.checklist_kp FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
CREATE POLICY "hybrid_all_rekap_blok_iv3" ON public.rekap_blok_iv3 FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
CREATE POLICY "hybrid_all_catatan_review" ON public.catatan_review FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
