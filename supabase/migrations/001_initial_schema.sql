-- HomeClean Cloud Schema (Supabase / PostgreSQL)
-- Enables user authentication, multi-robot registry, cleaning session history,
-- and cloud monitoring events with strict Row Level Security (RLS).

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ---------------------------------------------------------------------------
-- 1. User Profiles
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles_select_own"
  ON public.profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "profiles_insert_own"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "profiles_update_own"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- ---------------------------------------------------------------------------
-- 2. Registered Robots (supports multi-robot expansion)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.robots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT 'HomeClean Bot',
  local_ip TEXT,
  ws_port INTEGER NOT NULL DEFAULT 81,
  firmware_version TEXT,
  last_seen_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_robots_user_id ON public.robots(user_id);

ALTER TABLE public.robots ENABLE ROW LEVEL SECURITY;

CREATE POLICY "robots_select_own"
  ON public.robots FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "robots_insert_own"
  ON public.robots FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "robots_update_own"
  ON public.robots FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "robots_delete_own"
  ON public.robots FOR DELETE
  USING (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- 3. Cleaning Sessions (History & Analytics)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cleaning_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  robot_id UUID REFERENCES public.robots(id) ON DELETE SET NULL,
  robot_name TEXT NOT NULL DEFAULT 'HomeClean Bot',
  mode TEXT NOT NULL CHECK (mode IN ('auto', 'manual', 'spot')),
  status TEXT NOT NULL CHECK (
    status IN (
      'completed',
      'stopped_by_user',
      'interrupted_estop',
      'interrupted_fault',
      'interrupted_disconnect'
    )
  ),
  started_at TIMESTAMPTZ NOT NULL,
  ended_at TIMESTAMPTZ NOT NULL,
  duration_seconds INTEGER NOT NULL CHECK (duration_seconds >= 0),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_cleaning_sessions_user_started
  ON public.cleaning_sessions(user_id, started_at DESC);

ALTER TABLE public.cleaning_sessions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "sessions_select_own"
  ON public.cleaning_sessions FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "sessions_insert_own"
  ON public.cleaning_sessions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "sessions_update_own"
  ON public.cleaning_sessions FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "sessions_delete_own"
  ON public.cleaning_sessions FOR DELETE
  USING (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- 4. Robot Monitoring Events (Faults, E-Stops, Alerts)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.robot_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  robot_id UUID REFERENCES public.robots(id) ON DELETE SET NULL,
  event_type TEXT NOT NULL,
  severity TEXT NOT NULL CHECK (severity IN ('info', 'warning', 'critical')),
  message TEXT NOT NULL,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_robot_events_user_created
  ON public.robot_events(user_id, created_at DESC);

ALTER TABLE public.robot_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "events_select_own"
  ON public.robot_events FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "events_insert_own"
  ON public.robot_events FOR INSERT
  WITH CHECK (auth.uid() = user_id);
