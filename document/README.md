# documents

This place for documentation of public introduction and final designs.

## Architecture Overview

```mermaid
graph TD
    subgraph Presentation Layer
        TimelinePage --> TimelineViewModel
        CapturePage --> CaptureViewModel
        LoginPage --> LoginViewModel
        InsightsPage --> InsightsViewModel
    end

    subgraph Repository Layer
        TimelineViewModel --> DiaryRepository[DiaryRepository]
        CaptureViewModel --> DiaryRepository
        InsightsViewModel --> DiaryRepository
        LoginViewModel --> AuthRepository[AuthRepository]
    end

    subgraph Data Layer
        DiaryRepository --> RemoteDS[DiaryRemoteDataSource]
        DiaryRepository --> LocalDS[DiaryLocalDataSource]
        DiaryRepository --> Network[NetworkService]
        DiaryRepository --> Sync[LocalStorageService]
        
        AuthRepository --> Supabase[SupabaseService]
        
        RemoteDS --> Supabase
        LocalDS --> SQLite[(SQLite DB)]
    end
```

### Layer Details

- **UI Layer**: Feature-specific widgets and pages using `Provider` to access ViewModels.
- **Logic Layer (ViewModels)**: Holds UI state, handles user interactions, and communicates with Repositories.
- **Repository Layer**: Coordinate data flow and implement sync logic.
- **Data Layer**: 
    - **Data Sources**: Handle specific storage or network operations (Supabase, SQLite).
    - **Services**: Shared infrastructure utilities.