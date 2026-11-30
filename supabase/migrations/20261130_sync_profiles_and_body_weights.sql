-- ============================================================================
-- MIGRACIÓN TRAZOFIT: Sincronización de Perfiles y Registros de Peso Corporal
-- Fecha: 2026-11-30
-- Descripción:
--   Garantiza la existencia, columnas completas, restricciones, índices,
--   Row Level Security (RLS) y permisos en tf_profiles, tf_body_weights,
--   y compatibilidad con profiles y body_weight_entries / weight_logs.
-- ============================================================================

-- 1. TABLA TF_PROFILES (Perfiles de usuario y objetivos)
CREATE TABLE IF NOT EXISTS public.tf_profiles (
  user_id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text,
  display_name text NOT NULL DEFAULT 'Atleta',
  username text NOT NULL DEFAULT 'atleta',
  bio text NOT NULL DEFAULT '',
  photo_url text NOT NULL DEFAULT '',
  sex text NOT NULL DEFAULT 'other',
  age int NOT NULL DEFAULT 28,
  height_cm numeric NOT NULL DEFAULT 175,
  weight_kg numeric NOT NULL DEFAULT 70,
  target_weight_kg numeric,
  goal text NOT NULL DEFAULT 'recomposition',
  level text NOT NULL DEFAULT 'intermediate',
  activity_level text NOT NULL DEFAULT 'moderate',
  training_days_per_week int NOT NULL DEFAULT 4,
  training_time text NOT NULL DEFAULT '18:30',
  calories_goal int NOT NULL DEFAULT 2400,
  protein_goal_g int NOT NULL DEFAULT 150,
  fat_goal_g int NOT NULL DEFAULT 70,
  carbs_goal_g int NOT NULL DEFAULT 290,
  water_goal_ml int NOT NULL DEFAULT 2600,
  onboarding_completed boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- Asegurar columnas si tf_profiles ya existía
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS email text;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS display_name text NOT NULL DEFAULT 'Atleta';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS username text NOT NULL DEFAULT 'atleta';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS bio text NOT NULL DEFAULT '';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS photo_url text NOT NULL DEFAULT '';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS sex text NOT NULL DEFAULT 'other';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS age int NOT NULL DEFAULT 28;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS height_cm numeric NOT NULL DEFAULT 175;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS weight_kg numeric NOT NULL DEFAULT 70;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS target_weight_kg numeric;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS goal text NOT NULL DEFAULT 'recomposition';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS level text NOT NULL DEFAULT 'intermediate';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS activity_level text NOT NULL DEFAULT 'moderate';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS training_days_per_week int NOT NULL DEFAULT 4;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS training_time text NOT NULL DEFAULT '18:30';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS calories_goal int NOT NULL DEFAULT 2400;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS protein_goal_g int NOT NULL DEFAULT 150;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS fat_goal_g int NOT NULL DEFAULT 70;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS carbs_goal_g int NOT NULL DEFAULT 290;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS water_goal_ml int NOT NULL DEFAULT 2600;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS onboarding_completed boolean NOT NULL DEFAULT true;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS deleted_at timestamptz DEFAULT NULL;

-- 2. TABLA COMPATIBILIDAD PROFILES (para instancias que usan profiles)
CREATE TABLE IF NOT EXISTS public.profiles (
  user_id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text,
  display_name text NOT NULL DEFAULT 'Atleta',
  username text NOT NULL DEFAULT 'atleta',
  bio text NOT NULL DEFAULT '',
  photo_url text NOT NULL DEFAULT '',
  sex text NOT NULL DEFAULT 'other',
  age int NOT NULL DEFAULT 28,
  height_cm numeric NOT NULL DEFAULT 175,
  weight_kg numeric NOT NULL DEFAULT 70,
  target_weight_kg numeric,
  goal text NOT NULL DEFAULT 'recomposition',
  level text NOT NULL DEFAULT 'intermediate',
  activity_level text NOT NULL DEFAULT 'moderate',
  training_days_per_week int NOT NULL DEFAULT 4,
  training_time text NOT NULL DEFAULT '18:30',
  calories_goal int NOT NULL DEFAULT 2400,
  protein_goal_g int NOT NULL DEFAULT 150,
  fat_goal_g int NOT NULL DEFAULT 70,
  carbs_goal_g int NOT NULL DEFAULT 290,
  water_goal_ml int NOT NULL DEFAULT 2600,
  onboarding_completed boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS email text;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS display_name text NOT NULL DEFAULT 'Atleta';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS username text NOT NULL DEFAULT 'atleta';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS bio text NOT NULL DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS photo_url text NOT NULL DEFAULT '';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS sex text NOT NULL DEFAULT 'other';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS age int NOT NULL DEFAULT 28;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS height_cm numeric NOT NULL DEFAULT 175;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS weight_kg numeric NOT NULL DEFAULT 70;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS target_weight_kg numeric;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS goal text NOT NULL DEFAULT 'recomposition';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS level text NOT NULL DEFAULT 'intermediate';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS activity_level text NOT NULL DEFAULT 'moderate';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS training_days_per_week int NOT NULL DEFAULT 4;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS training_time text NOT NULL DEFAULT '18:30';
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS calories_goal int NOT NULL DEFAULT 2400;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS protein_goal_g int NOT NULL DEFAULT 150;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS fat_goal_g int NOT NULL DEFAULT 70;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS carbs_goal_g int NOT NULL DEFAULT 290;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS water_goal_ml int NOT NULL DEFAULT 2600;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS onboarding_completed boolean NOT NULL DEFAULT true;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS deleted_at timestamptz DEFAULT NULL;

-- 3. TABLA TF_BODY_WEIGHTS (Registros de peso corporal por fecha YYYY-MM-DD)
CREATE TABLE IF NOT EXISTS public.tf_body_weights (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  date text NOT NULL,
  weight_kg numeric NOT NULL,
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS date text NOT NULL DEFAULT to_char(now(), 'YYYY-MM-DD');
ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS weight_kg numeric NOT NULL DEFAULT 70;
ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS notes text NOT NULL DEFAULT '';
ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.tf_body_weights ADD COLUMN IF NOT EXISTS deleted_at timestamptz DEFAULT NULL;

-- Restricción UNIQUE para evitar duplicados en la misma fecha por usuario
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'unique_tf_user_weight_date'
  ) THEN
    ALTER TABLE public.tf_body_weights ADD CONSTRAINT unique_tf_user_weight_date UNIQUE (user_id, date);
  END IF;
END $$;

-- 4. TABLA COMPATIBILIDAD BODY_WEIGHT_ENTRIES
CREATE TABLE IF NOT EXISTS public.body_weight_entries (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  date text NOT NULL,
  weight_kg numeric NOT NULL,
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS date text NOT NULL DEFAULT to_char(now(), 'YYYY-MM-DD');
ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS weight_kg numeric NOT NULL DEFAULT 70;
ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS notes text NOT NULL DEFAULT '';
ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.body_weight_entries ADD COLUMN IF NOT EXISTS deleted_at timestamptz DEFAULT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'unique_body_weight_entries_user_date'
  ) THEN
    ALTER TABLE public.body_weight_entries ADD CONSTRAINT unique_body_weight_entries_user_date UNIQUE (user_id, date);
  END IF;
END $$;

-- Índices de consulta rápida
CREATE INDEX IF NOT EXISTS idx_tf_profiles_updated_at ON public.tf_profiles(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_profiles_updated_at ON public.profiles(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_tf_body_weights_user_date ON public.tf_body_weights(user_id, date DESC);
CREATE INDEX IF NOT EXISTS idx_body_weight_entries_user_date ON public.body_weight_entries(user_id, date DESC);

-- 5. ROW LEVEL SECURITY (RLS)
ALTER TABLE public.tf_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_body_weights ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.body_weight_entries ENABLE ROW LEVEL SECURITY;

-- Políticas para TF_PROFILES
DROP POLICY IF EXISTS "tf_profiles_select_own" ON public.tf_profiles;
CREATE POLICY "tf_profiles_select_own" ON public.tf_profiles
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_profiles_insert_own" ON public.tf_profiles;
CREATE POLICY "tf_profiles_insert_own" ON public.tf_profiles
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_profiles_update_own" ON public.tf_profiles;
CREATE POLICY "tf_profiles_update_own" ON public.tf_profiles
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_profiles_delete_own" ON public.tf_profiles;
CREATE POLICY "tf_profiles_delete_own" ON public.tf_profiles
  FOR DELETE USING (auth.uid() = user_id);

-- Políticas para PROFILES
DROP POLICY IF EXISTS "profiles_select_own" ON public.profiles;
CREATE POLICY "profiles_select_own" ON public.profiles
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "profiles_insert_own" ON public.profiles;
CREATE POLICY "profiles_insert_own" ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own" ON public.profiles
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "profiles_delete_own" ON public.profiles;
CREATE POLICY "profiles_delete_own" ON public.profiles
  FOR DELETE USING (auth.uid() = user_id);

-- Políticas para TF_BODY_WEIGHTS
DROP POLICY IF EXISTS "tf_body_weights_select_own" ON public.tf_body_weights;
CREATE POLICY "tf_body_weights_select_own" ON public.tf_body_weights
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_body_weights_insert_own" ON public.tf_body_weights;
CREATE POLICY "tf_body_weights_insert_own" ON public.tf_body_weights
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_body_weights_update_own" ON public.tf_body_weights;
CREATE POLICY "tf_body_weights_update_own" ON public.tf_body_weights
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_body_weights_delete_own" ON public.tf_body_weights;
CREATE POLICY "tf_body_weights_delete_own" ON public.tf_body_weights
  FOR DELETE USING (auth.uid() = user_id);

-- Políticas para BODY_WEIGHT_ENTRIES
DROP POLICY IF EXISTS "body_weight_entries_select_own" ON public.body_weight_entries;
CREATE POLICY "body_weight_entries_select_own" ON public.body_weight_entries
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "body_weight_entries_insert_own" ON public.body_weight_entries;
CREATE POLICY "body_weight_entries_insert_own" ON public.body_weight_entries
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "body_weight_entries_update_own" ON public.body_weight_entries;
CREATE POLICY "body_weight_entries_update_own" ON public.body_weight_entries
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "body_weight_entries_delete_own" ON public.body_weight_entries;
CREATE POLICY "body_weight_entries_delete_own" ON public.body_weight_entries
  FOR DELETE USING (auth.uid() = user_id);

-- 6. PERMISOS DE TABLA PARA USUARIOS AUTENTICADOS
GRANT ALL ON TABLE public.tf_profiles TO authenticated, service_role;
GRANT ALL ON TABLE public.profiles TO authenticated, service_role;
GRANT ALL ON TABLE public.tf_body_weights TO authenticated, service_role;
GRANT ALL ON TABLE public.body_weight_entries TO authenticated, service_role;
