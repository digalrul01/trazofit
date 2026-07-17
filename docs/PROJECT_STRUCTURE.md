# Trazofit MVP Project Structure

This document is the source of truth for the cleaned MVP rebuild.

## Active Stack

- Flutter
- Riverpod
- GoRouter
- Freezed + json_serializable
- Supabase
- Isar
- flutter_local_notifications

## Active MVP Features

- Auth
- Onboarding
- Home
- Profile
- Exercises
- Routines
- Workout session
- History
- Habits
- Reminders
- Basic nutrition

## Future Backlog

- Social feed
- Friends and followers
- Likes
- Comments
- Rankings
- Challenges
- AI recommendations
- Advanced privacy

## Folder Tree

```text
lib/
  main.dart
  app/
    app.dart
    config/
    router/
    theme/
  core/
    database/
    errors/
    network/
    notifications/
    providers/
    storage/
    supabase/
    sync/
    utils/
  shared/
    extensions/
    utils/
    widgets/
  features/
    auth/
      data/
        dto/
        mappers/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        controllers/
        pages/
        providers/
    onboarding/
      data/
        dto/
        local/
        repositories/
        sources/
      domain/
        entities/
        services/
        use_cases/
      presentation/
        controllers/
        pages/
        providers/
    home/
      presentation/
        controllers/
        pages/
        widgets/
    profile/
      data/
        dto/
        local/
        mappers/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        controllers/
        pages/
        providers/
    exercises/
      data/
        dto/
        local/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        controllers/
        pages/
        widgets/
    routines/
      data/
        dto/
        local/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        controllers/
        pages/
        widgets/
    workout_session/
      data/
        dto/
        local/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        services/
        use_cases/
      presentation/
        controllers/
        pages/
        widgets/
    history/
      data/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        controllers/
        pages/
        widgets/
    habits/
      data/
        dto/
        local/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        services/
        use_cases/
      presentation/
        controllers/
        pages/
        widgets/
    reminders/
      data/
        local/
        repositories/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        controllers/
        pages/
    nutrition/
      data/
        dto/
        local/
        repositories/
        sources/
      domain/
        entities/
        repositories/
        services/
        use_cases/
      presentation/
        controllers/
        pages/
        widgets/
```

## Navigation MVP

Public routes:

- `/splash`
- `/auth`
- `/auth/reset-password`

Onboarding:

- `/onboarding`

Authenticated shell:

- `/app/home`
- `/app/routines`
- `/app/history`
- `/app/habits`
- `/app/profile`

Fullscreen/detail routes:

- `/exercises`
- `/exercises/:exerciseId`
- `/routines/new`
- `/routines/:routineId`
- `/routines/:routineId/edit`
- `/workout/start/:routineId`
- `/workout/active/:sessionId`
- `/workout/summary/:sessionId`
- `/nutrition`
- `/profile/edit`
- `/reminders`

## Backend MVP Entities

- `auth.users`
- `user_profiles`
- `exercises`
- `exercise_media`
- `workout_routines`
- `routine_exercises`
- `workout_sessions`
- `workout_session_sets`
- `habit_definitions`
- `user_habits`
- `habit_logs`
- `reminders`
- `nutrition_goals`
- `body_metrics`
- `sync_events`

`workout_history` is derived from completed `workout_sessions` and should not duplicate session data in the MVP.
