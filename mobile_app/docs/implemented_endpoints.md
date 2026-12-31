
# Implemented API Endpoints

## User

- [ ] `POST /user/login/`
- [ ] `POST /user/register/`
- [ ] `POST /user/logout/`
- [ ] `POST /user/refresh/`
- [ ] `PUT /user/change-profile/`
- [ ] `PATCH /user/change-password/`
- [ ] `POST /user/forget-password/`
- [ ] `PUT /user/reset-password/`
- [ ] `GET /user/reset-password-confirm/{uidb64}/{token}/`
- [ ] `POST /user/verify-email/`
- [ ] `POST /user/resend-otp/`

## Subscriptions

- [ ] `GET /subscriptions/plans/`
- [ ] `POST /subscriptions/plans/`
- [ ] `GET /subscriptions/plans/{id}/`
- [ ] `PATCH /subscriptions/plans/{id}/`
- [ ] `DELETE /subscriptions/plans/{id}/`
- [ ] `GET /subscriptions/payment-accounts/`
- [ ] `GET /subscriptions/payments/`
- [ ] `POST /subscriptions/payments/`
- [ ] `GET /subscriptions/`
- [ ] `GET /subscriptions/{id}/`
- [ ] `GET /subscriptions/admin/payment-accounts/`
- [ ] `POST /subscriptions/admin/payment-accounts/`
- [ ] `GET /subscriptions/admin/payment-accounts/{id}/`
- [ ] `PATCH /subscriptions/admin/payment-accounts/{id}/`
- [ ] `DELETE /subscriptions/admin/payment-accounts/{id}/`
- [ ] `GET /subscriptions/admin/payments/pending/`
- [ ] `POST /subscriptions/admin/payments/{id}/approve/`
- [ ] `POST /subscriptions/admin/payments/{id}/reject/`

## Organizations

- [ ] `GET /organizations/organization/me/`
- [ ] `POST /organizations/organization/me/`
- [ ] `PATCH /organizations/organization/me/`
- [ ] `GET /organizations/documents/`
- [ ] `POST /organizations/documents/`
- [ ] `GET /organizations/documents/{id}/`
- [ ] `PATCH /organizations/documents/{id}/`
- [ ] `DELETE /organizations/documents/{id}/`
- [ ] `GET /organizations/admin/organizations/`
- [ ] `GET /organizations/admin/organizations/{id}/`
- [ ] `PATCH /organizations/admin/organizations/{id}/verification/`
- [ ] `GET /organizations/admin/documents/`
- [ ] `PATCH /organizations/admin/documents/{id}/verification/`

## Invitations

- [ ] `GET /invite/control/`
- [ ] `PATCH /invite/control/`
- [ ] `POST /invite/create/`
- [ ] `GET /invite/manage/`
- [ ] `GET /invite/manage/{id}/`
- [ ] `PATCH /invite/manage/{id}/`
- [ ] `DELETE /invite/manage/{id}/`
- [ ] `POST /invite/verify-email/`
