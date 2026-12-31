# Backend change requests

This file records backend behavior that the frontend cannot correct without changing the protected `Robot_JobMatch_Backend/` source.

## Candidate rescheduling, placements, and saved talent

- **Evidence:** The API service has no interview reschedule route or placement CRUD routes. The website interview/placement flows use in-memory demo data; the website saved-talent action also uses a session-local set.
- **Current mobile behavior:** Candidate interview acceptance and rejection use the live recruitment API. Rescheduling is not offered as a fake successful action. Placement and saved-candidate demo changes live only in the app session, matching the website's in-memory demo behavior; placement pages disclose this limitation.
- **Required behavior:** Add authenticated APIs to update interview schedule, list placements for the current candidate/organization, confirm selection/employment, and list/add/remove saved professionals per organization.
- **Suggested patch:** Define resource endpoints and ownership checks for interviews/placements/saved professionals, document request and response schemas, and return updated objects from each mutation. Once available, replace the local mobile demo stores with these endpoints.

## Registration response and verification delivery

- **Evidence:** `Robot_JobMatch_Backend/accounts/views.py:46-52` saves the user, then returns `None` for registrations without an invitation. `Robot_JobMatch_Backend/accounts/serializers.py:147-176` creates the user and assigns a group, but does not create or deliver an OTP. `Robot_JobMatch_Backend/accounts/views.py:112-120` requires an existing OTP to verify.
- **Current behavior:** Ordinary registration creates a user but returns no DRF response. It also does not create or send the OTP expected by verification.
- **Required behavior:** Return a documented `201` JSON response for normal registration and create/persist/send an OTP before reporting the registration as successful. Preserve the invitation registration behavior.
- **Suggested patch:** In `User_Signup_Views.post`, return `Response({"msg": ...}, status=201)` for both registration types; implement OTP creation and delivery in the normal registration path, preferably in a transaction-safe service called by the serializer/view.

## OTP resend and rate limiting

- **Evidence:** `Robot_JobMatch_Backend/accounts/views.py:66-94` checks the email and verification state, then returns a success message without creating or sending a code. `Robot_JobMatch_Backend/accounts/throttles.py` and `Robot_JobMatch_Backend/Backend/settings.py:79-82` configure login and password-reset throttles only.
- **Current behavior:** A successful response claims an OTP was sent, but none is generated or delivered; this endpoint has no server-side throttle/cooldown.
- **Required behavior:** Generate and persist a new OTP, deliver it, and apply a server-side resend throttle with a documented retry value (for example, `Retry-After`).
- **Suggested patch:** Add a resend throttle class/rate, replace or renew the user's OTP, send it through the configured mail/SMS channel, and return success only after queueing delivery.

## Password-reset email URL

- **Evidence:** `Robot_JobMatch_Backend/accounts/serializers.py:250-253` constructs `http://localhost:8000/api/v1/user/reset-password-confirm/{uidb64}/{token}`. The route in `Robot_JobMatch_Backend/accounts/urls.py:26` requires the trailing slash.
- **Current behavior:** The email points at a hardcoded backend localhost host, omits the trailing slash, and routes to a backend API response rather than a frontend reset experience. A frontend running on another host cannot intercept that link.
- **Required behavior:** Generate a link using a configured public frontend base URL and the frontend reset-confirm route, with both path components URL-safe and a trailing slash where required by the frontend route.
- **Suggested patch:** Add a server-side `FRONTEND_BASE_URL` setting and build `${FRONTEND_BASE_URL}/reset-password-confirm/${uidb64}/${token}/`; keep the token check on the existing backend confirmation endpoint.

## Profile response fields for frontend hydration

- **Evidence:** The user account profile serializer in `Robot_JobMatch_Backend/accounts/serializers.py:324-337` returns first name, last name, phone number, and read-only email. No GET route for the `Get_Profile` view is registered in `Robot_JobMatch_Backend/accounts/urls.py:18-29`.
- **Current behavior:** The frontend can submit updates but cannot retrieve current user account fields from a registered user endpoint.
- **Required behavior:** Expose an authenticated GET profile endpoint returning the same account fields, so account forms can be prefilled and refreshed after edits.
- **Suggested patch:** Register `path("profile/", Get_Profile.as_view())` (or an equivalent explicit route) and document the response shape.

## Professional names in the employer candidate list

- **Evidence:** `professionals/views.py` serves `/professionals/candidate/` with `ProfessionalProfileSerializer`, whose model fields expose `user` as a user ID. It does not include the user's name. The recruitment application serializer does include `professional_name`, but that only covers professionals who already have an application.
- **Current mobile behavior:** The request form displays a name when the candidate response includes `full_name`, `name`, or first/middle/last-name fields. If it receives only a numeric `user` ID, it shows “Name unavailable” rather than presenting the profile ID as a person's name.
- **Required behavior:** Include a read-only professional display name in each `/professionals/candidate/` result so employers can identify the person before creating a request.
- **Suggested patch:** Add a `professional_name` field sourced from `user.get_full_name` to the list serializer (or return a documented nested user summary with first, middle, and last names). Keep the profile `id` as the request's `professional_id`.

## Invitation management routes and email helpers

- **Evidence:** `Robot_JobMatch_Backend/invitation/urls.py:14-15` maps `manage/<int:id>/`; `invitation/views.py:81-87` uses `ListAPIView` for the management view, so a GET to the detail path still executes list behavior. `invitation/serializers.py:12-22` does not expose the invitation `id`. `invitation/views.py:149-155` attempts to read `kwargs["email"]` for DELETE, although the route provides `id`.
- **Current behavior:** The frontend can load the invitation list, but the list response contains no ID for detail/update/delete calls. Detail GET returns the list view's result, and DELETE raises a missing-key error instead of using the route ID.
- **Required behavior:** Include `id` in invitation serializer output, implement retrieve behavior for `GET manage/{id}/`, and delete by the `id` URL parameter.
- **Suggested patch:** Add `id` to `Invitation_Serializer`; use a view that handles list and retrieve, or split the views; change the delete lookup to `Invitation.objects.get(id=kwargs["id"])`.

## Invitation email creation and resend functions

- **Evidence:** `Robot_JobMatch_Backend/invitation/views.py:70-75` calls `send_verification_link(invitation)` after saving a new invitation, and `invitation/views.py:117-118` calls `send_invite(invitation)` on resend. No definitions or imports for either helper exist in the `invitation` backend module tree.
- **Current behavior:** Invitation create/resend reaches an undefined function and returns a server error. Creation may have already persisted the invitation before failing.
- **Required behavior:** Define and import the email delivery helpers, and document the verification-link URL shape and response behavior.
- **Suggested patch:** Implement the helpers in the invitation app using configured email delivery; return a documented response, and include the frontend verification route in the email link.
