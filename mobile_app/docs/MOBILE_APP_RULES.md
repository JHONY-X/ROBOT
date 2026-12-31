# Rohobot Mobile App Rules

This document defines the rules for the Rohobot iOS and Android applications. The mobile app must provide the same product behavior as the web app. It may use mobile-native layouts and navigation, but it must not introduce different business rules, permissions, validation, or API meanings.

## Source of truth

When implementing or reviewing a mobile feature, use these sources in this order:

1. The backend API contract and authenticated response data.
2. The web app's implemented behavior.
3. [`docs/implemented_endpoints.md`](./implemented_endpoints.md) for the endpoint inventory.
4. [`docs/BACKEND_CHANGE_REQUESTS.md`](./BACKEND_CHANGE_REQUESTS.md) for known backend gaps.
5. [`Robot web improvement.md`](../Robot%20web%20improvement.md) for product decisions and pending work.

If the web app and mobile app disagree, correct the mobile behavior unless the API contract has intentionally changed. Do not silently create a mobile-only workaround for a backend defect; record the defect and coordinate a backend fix.

## Product rules

### Accounts and registration

- Do not expose a general candidate self-registration flow unless it is explicitly approved and implemented on the web app.
- Organization registration is the supported registration flow.
- Candidate onboarding must follow the approved invitation or QR-code flow.
- Do not request, display, store, or pass admin credentials in the mobile app.
- Keep login, logout, refresh-token, password-reset, email-verification, and OTP behavior consistent with the web app.
- Show clear loading, success, validation, expired-token, and server-error states for every authentication action.
- Never log passwords, access tokens, refresh tokens, OTPs, or complete personal documents.

### Roles and permissions

- Resolve the authenticated user's role from the server response or token claims; never trust a client-selected role.
- Render only the screens and actions allowed for the current role.
- Treat the API as the final authority. Hiding a button is not a permission check.
- Do not expose admin screens, admin payment actions, organization verification actions, or candidate-management actions to unauthorized users.
- Handle `401` by refreshing the session when safe, then redirecting to login if refresh fails.
- Handle `403` as a permission response, not as a generic network failure.

### Organizations and documents

- Organizations may create and update their own organization profile.
- Organization documents must support upload, listing, detail, update, and delete behavior matching the web app.
- Show document verification status and the server-provided reason for rejection when available.
- Admin organization and document approval/rejection details must be visible before an action is confirmed.
- Do not allow users to approve their own organization or documents.

### Invitations

- Display invitation IDs returned by the API; do not generate replacement IDs on the device.
- Keep invitation history in its own tab or screen.
- Support the web-defined filters for verified email, unverified email, and sent status.
- Use the invitation ID for detail, update, and delete requests.
- Verify invitation email links inside the approved mobile flow and show an actionable result for expired or invalid links.

### Candidates

- Candidate review must follow the same review behavior and status meanings as the web app.
- Use only these availability values and labels:

  | API value | Display label |
  | --- | --- |
  | `available` | Available |
  | `unavailable` | Unavailable |
  | `employed` | Employed |

- When a candidate selects “currently work here,” disable the experience end-date field and submit the same value expected by the web app.
- Work-experience documents, including experience letters, must use the same upload and submission rules as the web app.
- Do not show workflow-review actions that have been removed from the web product.

### Recruitment controls and permissions

- Recruitment controls must support only the actions currently available on the web app: add, update, and delete.
- Display rejection information where the web app displays it.
- Do not reintroduce removed descriptions, duplicate price-change flows, or removed “add note” actions.
- For granted permissions, display the candidate name supplied by the API.

### Subscriptions and payments

- Show subscription choices only to approved organizations.
- Use server-provided subscription plans, payment accounts, payment status, and approval state.
- Do not calculate or duplicate pricing rules independently on the device.
- Admin payment-account and payment-approval screens must be role-protected.
- Confirm payment submission only after the server accepts the request; display pending, approved, and rejected states distinctly.

## API and data rules

- Keep one typed API client and one source of truth for the API base URL per environment.
- Use the endpoint paths and HTTP methods defined by the backend; do not infer routes from screen names.
- Send the same field names, enum values, pagination parameters, and multipart field names used by the web app.
- Treat server responses as untrusted input: validate required fields and handle missing or unexpected fields safely.
- Preserve server error messages when they are safe and user-facing; otherwise use a clear generic message and retain technical details only in approved diagnostics.
- Cancel requests when a screen is disposed or a newer request supersedes an older one.
- Avoid duplicate submissions by disabling the relevant action while a request is pending.
- Use retry only for safe, idempotent requests and only with bounded backoff. Never automatically retry payments, uploads, deletes, or other mutating actions without an explicit idempotency strategy.
- Support offline-aware states, but never report a mutation as successful until the server confirms it.

## Mobile UX and accessibility

- Match the web app's labels, status names, validation rules, and confirmation wording unless a platform convention requires a small presentation change.
- Support small screens, large text, dark mode if enabled by the product, screen readers, keyboard navigation, and safe-area insets.
- Every interactive control must have an accessible name and a visible loading or disabled state when appropriate.
- Keep destructive actions behind an explicit confirmation and explain what will be removed or changed.
- Preserve unsent form data when navigation or a recoverable network failure would otherwise discard it.
- Provide empty, loading, error, and retry states for every list and detail screen.
- Use secure system storage for tokens and sensitive session data; do not store them in plain preferences or logs.

## Platform parity

- Test every feature on both iOS and Android before marking it complete.
- Verify behavior on supported phone sizes, slow networks, interrupted uploads, background/foreground transitions, and expired sessions.
- Keep navigation and gestures platform-appropriate, while preserving the same accessible actions and outcomes.
- Use platform file and camera permissions only when required, explain why they are needed, and handle denial gracefully.
- Keep API behavior identical across iOS, Android, and web; platform-specific code belongs only in presentation or OS integration layers.

## Required test coverage

Before release, test at minimum:

- Login, logout, token refresh, password reset, OTP verification, and expired-link handling.
- Organization registration, profile editing, document upload, document deletion, and verification outcomes.
- Invitation list, filters, detail, update, delete, email verification, and resend behavior.
- Candidate availability values, current-employment date handling, review, permissions, and experience-letter submission.
- Subscription visibility, payment submission, pending state, approval, rejection, and unauthorized access.
- Empty states, validation errors, `401`, `403`, `404`, `409`, `422`, `429`, `5xx`, timeout, and offline scenarios.
- Accessibility checks, device rotation where supported, app restart, background resume, and both iOS and Android builds.

## Definition of done

A mobile feature is complete only when:

- Its behavior matches the web app and backend contract.
- Role and permission checks are enforced by the API and reflected in the UI.
- Loading, empty, validation, offline, and server-error states are implemented.
- Sensitive data is protected and absent from logs.
- Tests pass on both iOS and Android, including the relevant failure paths.
- Any backend dependency or mismatch is documented in [`docs/BACKEND_CHANGE_REQUESTS.md`](./BACKEND_CHANGE_REQUESTS.md).
- The endpoint and user-facing behavior are documented when the feature introduces a new flow.

