-- ============================================================================
-- TrazoFit: Nuevos usuarios sin onboarding completado + RPC eliminar cuenta
-- ============================================================================

ALTER TABLE public.tf_profiles
  ALTER COLUMN onboarding_completed SET DEFAULT false;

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

CREATE OR REPLACE FUNCTION public.tf_delete_own_account()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_uid uuid := auth.uid();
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

  -- Tablas de compatibilidad heredadas si existen en el proyecto remoto
  IF to_regclass('public.body_weight_entries') IS NOT NULL THEN
    DELETE FROM public.body_weight_entries WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.weight_logs') IS NOT NULL THEN
    DELETE FROM public.weight_logs WHERE user_id = v_uid;
  END IF;
  IF to_regclass('public.profiles') IS NOT NULL THEN
    DELETE FROM public.profiles WHERE user_id = v_uid;
  END IF;

  DELETE FROM auth.users WHERE id = v_uid;
END;
$$;

REVOKE ALL ON FUNCTION public.tf_delete_own_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.tf_delete_own_account() TO authenticated;

NOTIFY pgrst, 'reload schema';
