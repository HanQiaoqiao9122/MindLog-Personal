## issues
Flutter current issues:
1. using setState() in notifier, should use ListenableBuilder instead;
2. using appView to change view, is like a direct jumping, missing 'back' function. should use navigator.


## backlogs

### auth
3. persistence of user login info, so if user exit after logged inm next time should open time line directly.
4. bio authentic should also be considered.


### data layer
Phase 1: Finalize the DiaryEntry Model (First Priority)
Before writing logic, she needs to know exactly what she is saving. A basic "content" field isn't enough for a pitch-ready app. She should start by extending the DiaryEntry model to support:

- Mood Score/Label: For the AI insights page.
- Tags/Keywords: Extracted from the text.
- Update/Delete Metadata: updatedAt and an isDeleted flag (for soft deletes, which helps with syncing).
- User ID: To ensure data is scoped correctly in Supabase.

Phase 2: Expand the Data Sources 
The current IDiaryRemoteDataSource and IDiaryLocalDataSource are very minimal. She should implement:

- Update and Delete: Adding these methods to both SQLite and Supabase data sources.
- Filtering & Search: Adding local search logic (SQLite WHERE clauses) so the UI can quickly filter entries by date or keyword.
- Pagination: For when the user has hundreds of entries, fetching them all at once will be too slow.

Phase 3: The "Writing" & Syncing Logic (The Core Task)
This is where the real complexity lies. She should focus on making the app rock-solid offline:

- Local-First Writing: When a user saves a diary, it should save to SQLite immediately and then try to sync to Supabase in the background.
- Conflict Strategy: What happens if the user edits the same entry on two different devices? She should implement a "Last-In-Wins" or timestamp-based merge strategy.
- Connectivity Handling: Using the NetworkService to queue up failed uploads and retry them once the internet is back.

Phase 4: AI Enrichment Logic (Bridge to Insights)
Since the app's unique value is "AI-powered logs," the repository developer should build the logic that:

- Sends the diary content to an AI service (or a Supabase Edge Function).
- Correctly parses the results into the structuredData field of the DiaryEntry.
