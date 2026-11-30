-- ============================================================================
-- MIGRACIÓN TRAZOFIT: Sincronización de Perfiles y Registros de Peso Corporal
-- Fecha: 2026-11-30
-- Descripción:
--   Garantiza la existencia, columnas completas, restricciones, índices,
--   Row Level Security (RLS) y permisos en tf_profiles y tf_body_weights.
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

-- Asegurar columnas si la tabla ya existía previamente
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS email text;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS display_name text NOT NULL DEFAULT 'Atleta';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS username text NOT NULL DEFAULT 'atleta';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS bio text NOT NULL DEFAULT '';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS photo_url text NOT NULL DEFAULT '';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS sex text NOT NULL DEFAULT 'other';
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS age int NOT NULL DEFAULT 28;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS height_cm numeric NOT NULL DEFAULT 175;
ALTER TABLE public.tf_profiles ADD COLUMN IF NOT EXISTS weight_kg numeric NOT NULL DEFAULT 70;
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

-- 2. TABLA TF_BODY_WEIGHTS (Registros de peso corporal por fecha YYYY-MM-DD)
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

-- Asegurar columnas si la tabla ya existía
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

-- Índices de consulta rápida
CREATE INDEX IF NOT EXISTS idx_tf_profiles_updated_at ON public.tf_profiles(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_tf_body_weights_user_date ON public.tf_body_weights(user_id, date DESC);

-- 3. ROW LEVEL SECURITY (RLS)
ALTER TABLE public.tf_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_body_weights ENABLE ROW LEVEL SECURITY;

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

-- 4. PERMISOS DE TABLA PARA USUARIOS AUTENTICADOS
GRANT ALL ON TABLE public.tf_profiles TO authenticated;
GRANT ALL ON TABLE public.tf_profiles TO service_role;
GRANT ALL ON TABLE public.tf_body_weights TO authenticated;
GRANT ALL ON TABLE public.tf_body_weights TO service_role;
