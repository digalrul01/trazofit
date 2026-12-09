-- ============================================================================
-- TRAZOFIT - SUPABASE BACKEND SCHEMA & STRICT CYBERSECURITY (RLS)
-- Idempotent schema: Safe to run multiple times in Supabase SQL Editor.
-- All TrazoFit objects use the 'tf_' prefix to avoid collisions with other apps.
-- ============================================================================

-- 1. EXTENSIONS & HELPER FUNCTIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Trigger function for automatic updated_at timestamp
CREATE OR REPLACE FUNCTION public.tf_handle_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

-- ============================================================================
-- 2. TABLAS PRINCIPALES (Prefijo tf_)
-- ============================================================================

-- 2.1 TF_PROFILES (Objetivos nutricionales, datos físicos y perfil)
CREATE TABLE IF NOT EXISTS public.tf_profiles (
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
  onboarding_completed boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- 2.2 TF_ROUTINES (Plantillas de rutinas personalizadas)
CREATE TABLE IF NOT EXISTS public.tf_routines (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (length(trim(name)) > 0),
  notes text NOT NULL DEFAULT '',
  category text NOT NULL DEFAULT 'strength',
  exercises jsonb NOT NULL DEFAULT '[]'::jsonb,
  is_template boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- 2.3 TF_WORKOUT_SESSIONS (Sesiones completadas de entrenamiento)
CREATE TABLE IF NOT EXISTS public.tf_workout_sessions (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  routine_id text NOT NULL DEFAULT '',
  routine_name text NOT NULL DEFAULT '',
  started_at timestamptz NOT NULL,
  completed_at timestamptz,
  duration_seconds int NOT NULL DEFAULT 0 CHECK (duration_seconds >= 0),
  total_volume_kg numeric NOT NULL DEFAULT 0 CHECK (total_volume_kg >= 0),
  notes text NOT NULL DEFAULT '',
  photo_path text NOT NULL DEFAULT '',
  privacy text NOT NULL DEFAULT 'privateOnly',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- 2.4 TF_WORKOUT_SETS (Series individuales con indexado rápido de progresión)
CREATE TABLE IF NOT EXISTS public.tf_workout_sets (
  id text NOT NULL PRIMARY KEY,
  session_id text NOT NULL REFERENCES public.tf_workout_sessions(id) ON DELETE CASCADE,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  exercise_id text NOT NULL CHECK (length(trim(exercise_id)) > 0),
  exercise_name text NOT NULL DEFAULT '',
  set_number int NOT NULL CHECK (set_number >= 1),
  weight_kg numeric NOT NULL DEFAULT 0 CHECK (weight_kg >= 0),
  reps int NOT NULL DEFAULT 0 CHECK (reps >= 0),
  is_warmup boolean NOT NULL DEFAULT false,
  completed boolean NOT NULL DEFAULT false,
  rest_seconds int NOT NULL DEFAULT 90 CHECK (rest_seconds >= 0),
  total_volume_kg numeric NOT NULL DEFAULT 0 CHECK (total_volume_kg >= 0),
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- 2.5 TF_CUSTOM_MEALS (Biblioteca personal "Mis Comidas")
CREATE TABLE IF NOT EXISTS public.tf_custom_meals (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (length(trim(name)) > 0),
  mode text NOT NULL DEFAULT 'manual',
  calories numeric NOT NULL DEFAULT 0 CHECK (calories >= 0),
  protein_g numeric NOT NULL DEFAULT 0 CHECK (protein_g >= 0),
  carbs_g numeric NOT NULL DEFAULT 0 CHECK (carbs_g >= 0),
  fat_g numeric NOT NULL DEFAULT 0 CHECK (fat_g >= 0),
  ingredients jsonb NOT NULL DEFAULT '[]'::jsonb,
  photo_url text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- 2.6 TF_FOOD_LOGS (Registros diarios de nutrición por alimento)
CREATE TABLE IF NOT EXISTS public.tf_food_logs (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  day text NOT NULL CHECK (day ~ '^\d{4}-\d{2}-\d{2}$'),
  meal_type text NOT NULL CHECK (meal_type IN ('breakfast', 'lunch', 'snack', 'dinner', 'extra')),
  name text NOT NULL,
  brand text NOT NULL DEFAULT '',
  barcode text NOT NULL DEFAULT '',
  calories numeric NOT NULL DEFAULT 0 CHECK (calories >= 0),
  protein_g numeric NOT NULL DEFAULT 0 CHECK (protein_g >= 0),
  carbs_g numeric NOT NULL DEFAULT 0 CHECK (carbs_g >= 0),
  fat_g numeric NOT NULL DEFAULT 0 CHECK (fat_g >= 0),
  grams numeric NOT NULL DEFAULT 0 CHECK (grams >= 0),
  source text NOT NULL DEFAULT 'manual',
  custom_meal_id text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL
);

-- 2.7 TF_BODY_WEIGHTS (Registros de peso corporal por fecha YYYY-MM-DD)
CREATE TABLE IF NOT EXISTS public.tf_body_weights (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  date text NOT NULL CHECK (date ~ '^\d{4}-\d{2}-\d{2}$'),
  weight_kg numeric NOT NULL CHECK (weight_kg > 0 AND weight_kg <= 400),
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL,
  CONSTRAINT unique_tf_user_weight_date UNIQUE (user_id, date)
);

-- ============================================================================
-- 3. ÍNDICES DE RENDIMIENTO Y CONSULTA DE PROGRESIÓN (Prefijo tf_)
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_tf_workout_sets_user_exercise_time
  ON public.tf_workout_sets(user_id, exercise_id, created_at DESC)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_tf_profiles_updated_at ON public.tf_profiles(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_tf_routines_user_updated ON public.tf_routines(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_tf_workout_sessions_user_time ON public.tf_workout_sessions(user_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_tf_custom_meals_user_updated ON public.tf_custom_meals(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_tf_food_logs_user_day ON public.tf_food_logs(user_id, day DESC);
CREATE INDEX IF NOT EXISTS idx_tf_body_weights_user_date ON public.tf_body_weights(user_id, date DESC);

-- ============================================================================
-- 4. TRIGGERS AUTOMÁTICOS DE UPDATED_AT (Prefijo tf_)
-- ============================================================================
DROP TRIGGER IF EXISTS tr_tf_profiles_updated_at ON public.tf_profiles;
CREATE TRIGGER tr_tf_profiles_updated_at
  BEFORE UPDATE ON public.tf_profiles
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

DROP TRIGGER IF EXISTS tr_tf_routines_updated_at ON public.tf_routines;
CREATE TRIGGER tr_tf_routines_updated_at
  BEFORE UPDATE ON public.tf_routines
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

DROP TRIGGER IF EXISTS tr_tf_workout_sessions_updated_at ON public.tf_workout_sessions;
CREATE TRIGGER tr_tf_workout_sessions_updated_at
  BEFORE UPDATE ON public.tf_workout_sessions
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

DROP TRIGGER IF EXISTS tr_tf_workout_sets_updated_at ON public.tf_workout_sets;
CREATE TRIGGER tr_tf_workout_sets_updated_at
  BEFORE UPDATE ON public.tf_workout_sets
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

DROP TRIGGER IF EXISTS tr_tf_custom_meals_updated_at ON public.tf_custom_meals;
CREATE TRIGGER tr_tf_custom_meals_updated_at
  BEFORE UPDATE ON public.tf_custom_meals
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

DROP TRIGGER IF EXISTS tr_tf_food_logs_updated_at ON public.tf_food_logs;
CREATE TRIGGER tr_tf_food_logs_updated_at
  BEFORE UPDATE ON public.tf_food_logs
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

DROP TRIGGER IF EXISTS tr_tf_body_weights_updated_at ON public.tf_body_weights;
CREATE TRIGGER tr_tf_body_weights_updated_at
  BEFORE UPDATE ON public.tf_body_weights
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

-- ============================================================================
-- 5. AUTO-CREACIÓN DE PERFIL EN NUEVOS USUARIOS (Prefijo tf_)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.handle_tf_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.tf_profiles (
    user_id,
    email,
    display_name,
    username,
    calories_goal,
    protein_goal_g,
    fat_goal_g,
    carbs_goal_g,
    water_goal_ml,
    onboarding_completed
  ) VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)),
    COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
    2400,
    150,
    70,
    290,
    2600,
    false
  )
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tr_tf_on_auth_user_created ON auth.users;
CREATE TRIGGER tr_tf_on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_tf_new_user();

-- ============================================================================
-- 6. CIBERSEGURIDAD ESTRICTA: ROW LEVEL SECURITY (RLS) (Prefijo tf_)
-- ============================================================================
ALTER TABLE public.tf_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_routines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_workout_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_workout_sets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_custom_meals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_food_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tf_body_weights ENABLE ROW LEVEL SECURITY;

-- 6.1 POLÍTICAS RLS: TF_PROFILES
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

-- 6.2 POLÍTICAS RLS: TF_ROUTINES
DROP POLICY IF EXISTS "tf_routines_select_own" ON public.tf_routines;
CREATE POLICY "tf_routines_select_own" ON public.tf_routines
  FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_routines_insert_own" ON public.tf_routines;
CREATE POLICY "tf_routines_insert_own" ON public.tf_routines
  FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_routines_update_own" ON public.tf_routines;
CREATE POLICY "tf_routines_update_own" ON public.tf_routines
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_routines_delete_own" ON public.tf_routines;
CREATE POLICY "tf_routines_delete_own" ON public.tf_routines
  FOR DELETE USING (auth.uid() = user_id);

-- 6.3 POLÍTICAS RLS: TF_WORKOUT_SESSIONS
DROP POLICY IF EXISTS "tf_workout_sessions_select_own" ON public.tf_workout_sessions;
CREATE POLICY "tf_workout_sessions_select_own" ON public.tf_workout_sessions
  FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_workout_sessions_insert_own" ON public.tf_workout_sessions;
CREATE POLICY "tf_workout_sessions_insert_own" ON public.tf_workout_sessions
  FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_workout_sessions_update_own" ON public.tf_workout_sessions;
CREATE POLICY "tf_workout_sessions_update_own" ON public.tf_workout_sessions
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_workout_sessions_delete_own" ON public.tf_workout_sessions;
CREATE POLICY "tf_workout_sessions_delete_own" ON public.tf_workout_sessions
  FOR DELETE USING (auth.uid() = user_id);

-- 6.4 POLÍTICAS RLS: TF_WORKOUT_SETS
DROP POLICY IF EXISTS "tf_workout_sets_select_own" ON public.tf_workout_sets;
CREATE POLICY "tf_workout_sets_select_own" ON public.tf_workout_sets
  FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_workout_sets_insert_own" ON public.tf_workout_sets;
CREATE POLICY "tf_workout_sets_insert_own" ON public.tf_workout_sets
  FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_workout_sets_update_own" ON public.tf_workout_sets;
CREATE POLICY "tf_workout_sets_update_own" ON public.tf_workout_sets
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_workout_sets_delete_own" ON public.tf_workout_sets;
CREATE POLICY "tf_workout_sets_delete_own" ON public.tf_workout_sets
  FOR DELETE USING (auth.uid() = user_id);

-- 6.5 POLÍTICAS RLS: TF_CUSTOM_MEALS
DROP POLICY IF EXISTS "tf_custom_meals_select_own" ON public.tf_custom_meals;
CREATE POLICY "tf_custom_meals_select_own" ON public.tf_custom_meals
  FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_custom_meals_insert_own" ON public.tf_custom_meals;
CREATE POLICY "tf_custom_meals_insert_own" ON public.tf_custom_meals
  FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_custom_meals_update_own" ON public.tf_custom_meals;
CREATE POLICY "tf_custom_meals_update_own" ON public.tf_custom_meals
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_custom_meals_delete_own" ON public.tf_custom_meals;
CREATE POLICY "tf_custom_meals_delete_own" ON public.tf_custom_meals
  FOR DELETE USING (auth.uid() = user_id);

-- 6.6 POLÍTICAS RLS: TF_FOOD_LOGS
DROP POLICY IF EXISTS "tf_food_logs_select_own" ON public.tf_food_logs;
CREATE POLICY "tf_food_logs_select_own" ON public.tf_food_logs
  FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_food_logs_insert_own" ON public.tf_food_logs;
CREATE POLICY "tf_food_logs_insert_own" ON public.tf_food_logs
  FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_food_logs_update_own" ON public.tf_food_logs;
CREATE POLICY "tf_food_logs_update_own" ON public.tf_food_logs
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "tf_food_logs_delete_own" ON public.tf_food_logs;
CREATE POLICY "tf_food_logs_delete_own" ON public.tf_food_logs
  FOR DELETE USING (auth.uid() = user_id);

-- 6.7 POLÍTICAS RLS: TF_BODY_WEIGHTS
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

-- ============================================================================
-- 5.8 TABLA Y SEGURIDAD: TF_WATER_LOGS (Registro de hidratación / agua diaria)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.tf_water_logs (
  id text NOT NULL PRIMARY KEY,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  day text NOT NULL CHECK (day ~ '^\d{4}-\d{2}-\d{2}$'),
  amount_ml int NOT NULL DEFAULT 0 CHECK (amount_ml >= 0 AND amount_ml <= 20000),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz DEFAULT NULL,
  CONSTRAINT unique_tf_user_water_day UNIQUE (user_id, day)
);

CREATE INDEX IF NOT EXISTS idx_tf_water_logs_user_day
  ON public.tf_water_logs(user_id, day DESC);

DROP TRIGGER IF EXISTS tr_tf_water_logs_updated_at ON public.tf_water_logs;
CREATE TRIGGER tr_tf_water_logs_updated_at
  BEFORE UPDATE ON public.tf_water_logs
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

ALTER TABLE public.tf_water_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "tf_water_logs_select_own" ON public.tf_water_logs;
CREATE POLICY "tf_water_logs_select_own" ON public.tf_water_logs
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_water_logs_insert_own" ON public.tf_water_logs;
CREATE POLICY "tf_water_logs_insert_own" ON public.tf_water_logs
  FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_water_logs_update_own" ON public.tf_water_logs;
CREATE POLICY "tf_water_logs_update_own" ON public.tf_water_logs
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "tf_water_logs_delete_own" ON public.tf_water_logs;
CREATE POLICY "tf_water_logs_delete_own" ON public.tf_water_logs
  FOR DELETE USING (auth.uid() = user_id);

-- ============================================================================
-- 5.9 TABLA Y SEGURIDAD: TF_BARCODE_CACHE (Caché compartida de códigos de barras)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.tf_barcode_cache (
  barcode text NOT NULL PRIMARY KEY CHECK (char_length(trim(barcode)) > 0),
  product_name text NOT NULL,
  brand text NOT NULL DEFAULT '',
  image_url text NOT NULL DEFAULT '',
  calories_per_100g numeric NOT NULL DEFAULT 0 CHECK (calories_per_100g >= 0),
  protein_per_100g numeric NOT NULL DEFAULT 0 CHECK (protein_per_100g >= 0),
  carbs_per_100g numeric NOT NULL DEFAULT 0 CHECK (carbs_per_100g >= 0),
  fat_per_100g numeric NOT NULL DEFAULT 0 CHECK (fat_per_100g >= 0),
  sugars_per_100g numeric NOT NULL DEFAULT 0 CHECK (sugars_per_100g >= 0),
  fiber_per_100g numeric NOT NULL DEFAULT 0 CHECK (fiber_per_100g >= 0),
  salt_per_100g numeric NOT NULL DEFAULT 0 CHECK (salt_per_100g >= 0),
  sodium_per_100g numeric NOT NULL DEFAULT 0 CHECK (sodium_per_100g >= 0),
  saturated_fat_per_100g numeric NOT NULL DEFAULT 0 CHECK (saturated_fat_per_100g >= 0),
  serving_quantity_g numeric NOT NULL DEFAULT 100 CHECK (serving_quantity_g > 0),
  serving_label text NOT NULL DEFAULT '100 g',
  nova_group int,
  nutriscore_grade text,
  nutriscore_score int,
  additives_count int NOT NULL DEFAULT 0 CHECK (additives_count >= 0),
  source text NOT NULL DEFAULT 'openfoodfacts' CHECK (source IN ('openfoodfacts', 'user_corrected')),
  updated_by uuid DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_tf_barcode_cache_updated_at
  ON public.tf_barcode_cache(updated_at DESC);

DROP TRIGGER IF EXISTS tr_tf_barcode_cache_updated_at ON public.tf_barcode_cache;
CREATE TRIGGER tr_tf_barcode_cache_updated_at
  BEFORE UPDATE ON public.tf_barcode_cache
  FOR EACH ROW EXECUTE FUNCTION public.tf_handle_updated_at();

ALTER TABLE public.tf_barcode_cache ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "tf_barcode_cache_select_authenticated" ON public.tf_barcode_cache;
CREATE POLICY "tf_barcode_cache_select_authenticated" ON public.tf_barcode_cache
  FOR SELECT USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "tf_barcode_cache_insert_authenticated" ON public.tf_barcode_cache;
CREATE POLICY "tf_barcode_cache_insert_authenticated" ON public.tf_barcode_cache
  FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "tf_barcode_cache_update_authenticated" ON public.tf_barcode_cache;
CREATE POLICY "tf_barcode_cache_update_authenticated" ON public.tf_barcode_cache
  FOR UPDATE USING (auth.uid() IS NOT NULL) WITH CHECK (auth.uid() IS NOT NULL);

-- ============================================================================
-- 7. RPC DE ELIMINACIÓN DE CUENTA PROPIA (Prefijo tf_)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.tf_delete_own_account()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_uid uuid := auth.uid();
  fk_rec record;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF to_regclass('public.tf_barcode_cache') IS NOT NULL THEN
    UPDATE public.tf_barcode_cache SET updated_by = NULL WHERE updated_by = v_uid;
  END IF;

  IF to_regclass('public.tf_workout_sets') IS NOT NULL THEN
    DELETE FROM public.tf_workout_sets WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_workout_sessions') IS NOT NULL THEN
    DELETE FROM public.tf_workout_sessions WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_food_logs') IS NOT NULL THEN
    DELETE FROM public.tf_food_logs WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_custom_meals') IS NOT NULL THEN
    DELETE FROM public.tf_custom_meals WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_water_logs') IS NOT NULL THEN
    DELETE FROM public.tf_water_logs WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_body_weights') IS NOT NULL THEN
    DELETE FROM public.tf_body_weights WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_routines') IS NOT NULL THEN
    DELETE FROM public.tf_routines WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.tf_profiles') IS NOT NULL THEN
    DELETE FROM public.tf_profiles WHERE user_id = v_uid;
  END IF;

  -- Limpia dinámicamente cualquier tabla adicional en public (p. ej. profiles(id),
  -- weight_logs, body_weight_entries) que referencie a auth.users(id), sin fallar
  -- por nombres de columna heredados ni restricciones sin CASCADE.
  FOR fk_rec IN
    SELECT
      n.nspname AS schema_name,
      c.relname AS table_name,
      a.attname AS column_name,
      con.confdeltype AS del_action
    FROM pg_constraint con
    JOIN pg_class c ON c.oid = con.conrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum = con.conkey[1]
    WHERE con.contype = 'f'
      AND con.confrelid = 'auth.users'::regclass
      AND n.nspname = 'public'
      AND c.relname <> 'tf_barcode_cache'
      AND array_length(con.conkey, 1) = 1
  LOOP
    IF fk_rec.del_action = 'n' THEN
      EXECUTE format(
        'UPDATE %I.%I SET %I = NULL WHERE %I = $1',
        fk_rec.schema_name,
        fk_rec.table_name,
        fk_rec.column_name,
        fk_rec.column_name
      ) USING v_uid;
    ELSE
      EXECUTE format(
        'DELETE FROM %I.%I WHERE %I = $1',
        fk_rec.schema_name,
        fk_rec.table_name,
        fk_rec.column_name
      ) USING v_uid;
    END IF;
  END LOOP;

  DELETE FROM auth.users WHERE id = v_uid;
END;
$$;

REVOKE ALL ON FUNCTION public.tf_delete_own_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.tf_delete_own_account() TO authenticated;

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- FIN DE SCRIPT
-- ============================================================================