-- ============================================================================
-- TRAZOFIT - SUPABASE BACKEND SCHEMA & STRICT CYBERSECURITY (RLS)
-- Idempotent schema: Safe to run multiple times in Supabase SQL Editor.
-- ============================================================================

-- 1. EXTENSIONS & HELPER FUNCTIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Trigger function for automatic updated_at timestamp
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- 2. TABLAS PRINCIPALES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 2.1 PROFILES (Objetivos nutricionales, datos físicos y perfil)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  user_id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text,
  display_name text NOT NULL DEFAULT 'Atleta',
  username text NOT NULL DEFAULT 'atleta',
  bio text NOT NULL DEFAULT '',
  photo_url text NOT NULL DEFAULT '',
  sex text NOT NULL DEFAULT 'other' CHECK (sex IN ('male', 'female', 'other')),
  age int NOT NULL DEFAULT 28 CHECK (age >= 10 AND age <= 120),
  height_cm numeric NOT NULL DEFAULT 175 CHECK (height_cm >= 50 AND height_cm <= 260),
  weight_kg numeric NOT NULL DEFAULT 70 CHECK (weight_kg >= 20 AND weight_kg <= 400),
  goal text NOT NULL DEFAULT 'recomposition' CHECK (goal IN ('bulk', 'fatLoss', 'maintenance', 'recomposition', 'bikini')),
  level text NOT NULL DEFAULT 'intermediate' CHECK (level IN ('beginner', 'intermediate', 'advanced')),
  activity_level text NOT NULL DEFAULT 'moderate' CHECK (activity_level IN ('sedentary', 'light', 'moderate', 'high', 'athlete')),
  training_days_per_week int NOT NULL DEFAULT 4 CHECK (training_days_per_week >= 1 AND training_days_per_week <= 7),
  training_time text NOT NULL DEFAULT '18:30',
  calories_goal int NOT NULL DEFAULT 2400 CHECK (calories_goal >= 500 AND calories_goal <= 8000),
  protein_goal_g int NOT NULL DEFAULT 150 CHECK (protein_goal_g >= 0 AND protein_goal_g <= 600),
  fat_goal_g int NOT NULL DEFAULT 70 CHECK (fat_goal_g >= 0 AND fat_goal_g <= 400),
  carbs_goal_g int NOT NULL DEFAULT 290 CHECK (carbs_goal_g >= 0 AND carbs_goal_g <= 1200),
  water_goal_ml int NOT NULL DEFAULT 2600 CHECK (water_goal_ml >= 500 AND water_goal_ml <= 10000),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- ----------------------------------------------------------------------------
-- 2.2 ROUTINES (Plantillas de rutinas personalizadas)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.routines (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (length(trim(name)) > 0),
  notes text NOT NULL DEFAULT '',
  category text NOT NULL DEFAULT 'strength',
  exercises jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- ----------------------------------------------------------------------------
-- 2.3 WORKOUT SESSIONS (Sesiones completadas de entrenamiento)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.workout_sessions (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  routine_id text NOT NULL DEFAULT '',
  routine_name text NOT NULL DEFAULT '',
  started_at timestamptz NOT NULL,
  ended_at timestamptz,
  duration_seconds int NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
  total_volume_kg numeric NOT NULL DEFAULT 0 CHECK (total_volume_kg >= 0),
  feeling text NOT NULL DEFAULT 'good',
  notes text NOT NULL DEFAULT '',
  personal_records jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- ----------------------------------------------------------------------------
-- 2.4 WORKOUT SETS (Series individuales con indexado rápido de progresión)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.workout_sets (
  id text NOT NULL PRIMARY KEY,
  session_id text NOT NULL REFERENCES public.workout_sessions(id) ON DELETE CASCADE,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  exercise_id text NOT NULL CHECK (length(trim(exercise_id)) > 0),
  exercise_name text NOT NULL DEFAULT '',
  set_number int NOT NULL CHECK (set_number >= 1),
  weight_kg numeric NOT NULL DEFAULT 0 CHECK (weight_kg >= 0),
  reps int NOT NULL DEFAULT 0 CHECK (reps >= 0),
  target_reps int NOT NULL DEFAULT 10 CHECK (target_reps >= 0),
  is_completed boolean NOT NULL DEFAULT true,
  is_warmup boolean NOT NULL DEFAULT false,
  rpe numeric CHECK (rpe IS NULL OR (rpe >= 1 AND rpe <= 10)),
  rir int CHECK (rir IS NULL OR (rir >= 0 AND rir <= 10)),
  rest_seconds int NOT NULL DEFAULT 90 CHECK (rest_seconds >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- ----------------------------------------------------------------------------
-- 2.5 CUSTOM MEALS (Biblioteca personal "Mis Comidas")
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.custom_meals (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (length(trim(name)) > 0),
  notes text NOT NULL DEFAULT '',
  calories numeric NOT NULL DEFAULT 0 CHECK (calories >= 0),
  protein_g numeric NOT NULL DEFAULT 0 CHECK (protein_g >= 0),
  carbs_g numeric NOT NULL DEFAULT 0 CHECK (carbs_g >= 0),
  fat_g numeric NOT NULL DEFAULT 0 CHECK (fat_g >= 0),
  photo_url text NOT NULL DEFAULT '',
  is_manual boolean NOT NULL DEFAULT false,
  ingredients jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- ----------------------------------------------------------------------------
-- 2.6 FOOD LOGS (Registros diarios de nutrición por día YYYY-MM-DD)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.food_logs (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  day text NOT NULL CHECK (day ~ '^\d{4}-\d{2}-\d{2}$'),
  entries jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL,
  CONSTRAINT unique_user_food_log_day UNIQUE (user_id, day)
);

-- ----------------------------------------------------------------------------
-- 2.7 BODY WEIGHTS (Registros de peso corporal por fecha YYYY-MM-DD)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.body_weights (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  date text NOT NULL CHECK (date ~ '^\d{4}-\d{2}-\d{2}$'),
  weight_kg numeric NOT NULL CHECK (weight_kg > 0 AND weight_kg <= 400),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL,
  CONSTRAINT unique_user_weight_date UNIQUE (user_id, date)
);

-- ============================================================================
-- 3. ÍNDICES DE RENDIMIENTO Y CONSULTA DE PROGRESIÓN
-- ============================================================================

-- Índice de alto rendimiento para consultar la serie previa de un ejercicio:
CREATE INDEX IF NOT EXISTS idx_workout_sets_user_exercise_time 
  ON public.workout_sets(user_id, exercise_id, created_at DESC)
  WHERE deleted_at IS NULL;

-- Índices de consulta rápida por usuario y fecha de modificación para sincronización diferencial:
CREATE INDEX IF NOT EXISTS idx_profiles_updated_at ON public.profiles(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_routines_user_updated ON public.routines(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_workout_sessions_user_time ON public.workout_sessions(user_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_custom_meals_user_updated ON public.custom_meals(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_food_logs_user_day ON public.food_logs(user_id, day DESC);
CREATE INDEX IF NOT EXISTS idx_body_weights_user_date ON public.body_weights(user_id, date DESC);

-- ============================================================================
-- 4. TRIGGERS AUTOMÁTICOS DE UPDATED_AT
-- ============================================================================

DROP TRIGGER IF EXISTS tr_profiles_updated_at ON public.profiles;
CREATE TRIGGER tr_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS tr_routines_updated_at ON public.routines;
CREATE TRIGGER tr_routines_updated_at
  BEFORE UPDATE ON public.routines
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS tr_workout_sessions_updated_at ON public.workout_sessions;
CREATE TRIGGER tr_workout_sessions_updated_at
  BEFORE UPDATE ON public.workout_sessions
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS tr_workout_sets_updated_at ON public.workout_sets;
CREATE TRIGGER tr_workout_sets_updated_at
  BEFORE UPDATE ON public.workout_sets
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS tr_custom_meals_updated_at ON public.custom_meals;
CREATE TRIGGER tr_custom_meals_updated_at
  BEFORE UPDATE ON public.custom_meals
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS tr_food_logs_updated_at ON public.food_logs;
CREATE TRIGGER tr_food_logs_updated_at
  BEFORE UPDATE ON public.food_logs
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS tr_body_weights_updated_at ON public.body_weights;
CREATE TRIGGER tr_body_weights_updated_at
  BEFORE UPDATE ON public.body_weights
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- ============================================================================
-- 5. TRIGGER DE AUTO-CREACIÓN DE PERFIL TRAS REGISTRO EN AUTH.USERS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user_profile()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (
    user_id,
    email,
    display_name,
    username,
    calories_goal,
    protein_goal_g,
    fat_goal_g,
    carbs_goal_g,
    water_goal_ml
  ) VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
    2400,
    150,
    70,
    290,
    2600
  )
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS tr_on_auth_user_created ON auth.users;
CREATE TRIGGER tr_on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user_profile();

-- ============================================================================
-- 6. CIBERSEGURIDAD ESTRICTA: ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Habilitar RLS en todas las tablas
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.routines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.workout_sets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.custom_meals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.body_weights ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- 6.1 POLÍTICAS RLS: PROFILES
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- 6.2 POLÍTICAS RLS: ROUTINES
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "routines_select_own" ON public.routines;
CREATE POLICY "routines_select_own" ON public.routines
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "routines_insert_own" ON public.routines;
CREATE POLICY "routines_insert_own" ON public.routines
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "routines_update_own" ON public.routines;
CREATE POLICY "routines_update_own" ON public.routines
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "routines_delete_own" ON public.routines;
CREATE POLICY "routines_delete_own" ON public.routines
  FOR DELETE USING (auth.uid() = user_id);

-- ----------------------------------------------------------------------------
-- 6.3 POLÍTICAS RLS: WORKOUT SESSIONS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "workout_sessions_select_own" ON public.workout_sessions;
CREATE POLICY "workout_sessions_select_own" ON public.workout_sessions
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "workout_sessions_insert_own" ON public.workout_sessions;
CREATE POLICY "workout_sessions_insert_own" ON public.workout_sessions
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "workout_sessions_update_own" ON public.workout_sessions;
CREATE POLICY "workout_sessions_update_own" ON public.workout_sessions
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "workout_sessions_delete_own" ON public.workout_sessions;
CREATE POLICY "workout_sessions_delete_own" ON public.workout_sessions
  FOR DELETE USING (auth.uid() = user_id);

-- ----------------------------------------------------------------------------
-- 6.4 POLÍTICAS RLS: WORKOUT SETS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "workout_sets_select_own" ON public.workout_sets;
CREATE POLICY "workout_sets_select_own" ON public.workout_sets
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "workout_sets_insert_own" ON public.workout_sets;
CREATE POLICY "workout_sets_insert_own" ON public.workout_sets
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "workout_sets_update_own" ON public.workout_sets;
CREATE POLICY "workout_sets_update_own" ON public.workout_sets
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "workout_sets_delete_own" ON public.workout_sets;
CREATE POLICY "workout_sets_delete_own" ON public.workout_sets
  FOR DELETE USING (auth.uid() = user_id);

-- ----------------------------------------------------------------------------
-- 6.5 POLÍTICAS RLS: CUSTOM MEALS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "custom_meals_select_own" ON public.custom_meals;
CREATE POLICY "custom_meals_select_own" ON public.custom_meals
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "custom_meals_insert_own" ON public.custom_meals;
CREATE POLICY "custom_meals_insert_own" ON public.custom_meals
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "custom_meals_update_own" ON public.custom_meals;
CREATE POLICY "custom_meals_update_own" ON public.custom_meals
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "custom_meals_delete_own" ON public.custom_meals;
CREATE POLICY "custom_meals_delete_own" ON public.custom_meals
  FOR DELETE USING (auth.uid() = user_id);

-- ----------------------------------------------------------------------------
-- 6.6 POLÍTICAS RLS: FOOD LOGS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "food_logs_select_own" ON public.food_logs;
CREATE POLICY "food_logs_select_own" ON public.food_logs
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "food_logs_insert_own" ON public.food_logs;
CREATE POLICY "food_logs_insert_own" ON public.food_logs
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "food_logs_update_own" ON public.food_logs;
CREATE POLICY "food_logs_update_own" ON public.food_logs
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "food_logs_delete_own" ON public.food_logs;
CREATE POLICY "food_logs_delete_own" ON public.food_logs
  FOR DELETE USING (auth.uid() = user_id);

-- ----------------------------------------------------------------------------
-- 6.7 POLÍTICAS RLS: BODY WEIGHTS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "body_weights_select_own" ON public.body_weights;
CREATE POLICY "body_weights_select_own" ON public.body_weights
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "body_weights_insert_own" ON public.body_weights;
CREATE POLICY "body_weights_insert_own" ON public.body_weights
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "body_weights_update_own" ON public.body_weights;
CREATE POLICY "body_weights_update_own" ON public.body_weights
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "body_weights_delete_own" ON public.body_weights;
CREATE POLICY "body_weights_delete_own" ON public.body_weights
  FOR DELETE USING (auth.uid() = user_id);

-- ============================================================================
-- FIN DE SCRIPT
-- ============================================================================
