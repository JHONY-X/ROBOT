# Mobile offline mode

## Behavior

- Candidate, Employer, and Admin screens cache successful authenticated GET responses in platform secure storage, scoped to the signed-in account.
- On a connection failure, screens use the last successful response for that endpoint and show the cache timestamp in the app-wide offline banner. A cache is available only after that screen has loaded successfully online at least once.
- Existing sessions are restored from the secure token store. If the access token has expired, the app refreshes it when online; when offline, it opens the previously signed-in account in cached-data mode. First-time sign-in still requires a connection, and signing out clears the cached session and account data.
- Safe profile, organization, notification-read, and selected detail-record `PUT`/`PATCH` operations are encrypted and queued per account. Reconnection, app resume, or an explicit Sync tap retries the queue.
- Payments, password changes, document uploads, deletes, and non-idempotent create/respond actions are never queued. They require a live server response and continue to show an error while offline.
- A queued edit is shown as pending, not as server-confirmed. If the server rejects it during sync, the queue item is removed and the banner tells the user to review and retry it online.
- Cached server responses are cleared at logout. Pending edits remain encrypted and isolated by account so they can sync after that same account signs in again.

## Limits

- Secure cache writes skip any single response larger than 1.5 MiB.
- Cached data can be stale. The banner identifies offline data and displays when the last cached response was saved.
- Placement and saved-talent demo workflows remain in-memory demo state; they are not part of the API cache or sync queue because the backend has no shared endpoints for them.
- This is foreground synchronization. Mobile operating systems may suspend the app in the background; pending edits retry on reconnection events, app resume, and subsequent successful API requests.
