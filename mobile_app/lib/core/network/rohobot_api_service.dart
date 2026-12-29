import 'package:http/http.dart' as http;

import 'api_client.dart';

/// Client for the active endpoints listed in Rohobot Backend API Documentation v1.
/// Request maps are intentionally exposed so screens can pass the exact Swagger schema.
class RohobotApiService {
  RohobotApiService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  // Notifications
  Future<dynamic> listNotifications() =>
      _client.get('/notifications/', authenticated: true);
  Future<dynamic> getUnreadNotificationCount() =>
      _client.get('/notifications/unread-count/', authenticated: true);
  Future<dynamic> markNotificationRead(Object id) =>
      _client.patch('/notifications/$id/mark-read/', authenticated: true);
  Future<dynamic> markAllNotificationsRead() =>
      _client.patch('/notifications/mark-all-read/', authenticated: true);

  // User profile
  Future<dynamic> getUserProfile() =>
      _client.get('/user/profile/', authenticated: true);

  // Voice
  Future<dynamic> listVoiceLanguages() => _client.get('/voice/languages/');
  Future<dynamic> generateVoice(
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) => _client.post(
    '/voice/generate/',
    body: body,
    authenticated: authenticated,
  );

  // Subscriptions (17)
  Future<dynamic> listSubscriptionPlans() =>
      _client.get('/subscriptions/plans/', authenticated: true);
  Future<dynamic> createSubscriptionPlan(Map<String, dynamic> body) =>
      _client.post('/subscriptions/plans/', body: body, authenticated: true);
  Future<dynamic> getSubscriptionPlan(Object id) =>
      _client.get('/subscriptions/plans/$id/', authenticated: true);
  Future<dynamic> updateSubscriptionPlan(
    Object id,
    Map<String, dynamic> body,
  ) => _client.patch(
    '/subscriptions/plans/$id/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> deleteSubscriptionPlan(Object id) =>
      _client.delete('/subscriptions/plans/$id/', authenticated: true);
  Future<dynamic> listPaymentAccounts() =>
      _client.get('/subscriptions/payment-accounts/', authenticated: true);
  Future<dynamic> listPayments() =>
      _client.get('/subscriptions/payments/', authenticated: true);
  Future<dynamic> submitPayment(Map<String, dynamic> body) =>
      _client.post('/subscriptions/payments/', body: body, authenticated: true);
  Future<dynamic> getCurrentSubscription() =>
      _client.get('/subscriptions/', authenticated: true);
  Future<dynamic> getSubscription(Object id) =>
      _client.get('/subscriptions/$id/', authenticated: true);
  Future<dynamic> listAdminPaymentAccounts() => _client.get(
    '/subscriptions/admin/payment-accounts/',
    authenticated: true,
  );
  Future<dynamic> createAdminPaymentAccount(Map<String, dynamic> body) =>
      _client.post(
        '/subscriptions/admin/payment-accounts/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> getAdminPaymentAccount(Object id) => _client.get(
    '/subscriptions/admin/payment-accounts/$id/',
    authenticated: true,
  );
  Future<dynamic> updateAdminPaymentAccount(
    Object id,
    Map<String, dynamic> body,
  ) => _client.patch(
    '/subscriptions/admin/payment-accounts/$id/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> deleteAdminPaymentAccount(Object id) => _client.delete(
    '/subscriptions/admin/payment-accounts/$id/',
    authenticated: true,
  );
  Future<dynamic> listPendingPayments() => _client.get(
    '/subscriptions/admin/payments/pending/',
    authenticated: true,
  );
  Future<dynamic> approvePayment(Object id) => _client.post(
    '/subscriptions/admin/payments/$id/approve/',
    authenticated: true,
  );
  Future<dynamic> rejectPayment(Object id) => _client.post(
    '/subscriptions/admin/payments/$id/reject/',
    authenticated: true,
  );

  // Professionals (28)
  Future<dynamic> createProfessionalProfile(Map<String, dynamic> body) =>
      _client.post('/professionals/profile/', body: body, authenticated: true);
  Future<dynamic> getMyProfessionalProfile() =>
      _client.get('/professionals/profile/me/', authenticated: true);
  Future<dynamic> updateMyProfessionalProfile(Map<String, dynamic> body) =>
      _client.put(
        '/professionals/profile/me/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> patchMyProfessionalProfile(Map<String, dynamic> body) =>
      _client.patch(
        '/professionals/profile/me/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> listCandidates() =>
      _client.get('/professionals/candidate/', authenticated: true);
  Future<dynamic> listQualifications() =>
      _client.get('/professionals/qualifications/', authenticated: true);
  Future<dynamic> createQualification(Map<String, dynamic> body) => _client
      .post('/professionals/qualifications/', body: body, authenticated: true);
  Future<dynamic> getQualification(Object id) =>
      _client.get('/professionals/qualifications/$id/', authenticated: true);
  Future<dynamic> updateQualification(Object id, Map<String, dynamic> body) =>
      _client.put(
        '/professionals/qualifications/$id/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> patchQualification(Object id, Map<String, dynamic> body) =>
      _client.patch(
        '/professionals/qualifications/$id/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> deleteQualification(Object id) =>
      _client.delete('/professionals/qualifications/$id/', authenticated: true);
  Future<dynamic> listSkills() =>
      _client.get('/professionals/skills/', authenticated: true);
  Future<dynamic> createSkill(Map<String, dynamic> body) =>
      _client.post('/professionals/skills/', body: body, authenticated: true);
  Future<dynamic> getSkill(Object id) =>
      _client.get('/professionals/skills/$id/', authenticated: true);
  Future<dynamic> updateSkill(Object id, Map<String, dynamic> body) => _client
      .put('/professionals/skills/$id/', body: body, authenticated: true);
  Future<dynamic> patchSkill(Object id, Map<String, dynamic> body) => _client
      .patch('/professionals/skills/$id/', body: body, authenticated: true);
  Future<dynamic> deleteSkill(Object id) =>
      _client.delete('/professionals/skills/$id/', authenticated: true);
  Future<dynamic> listExperiences() =>
      _client.get('/professionals/experiences/', authenticated: true);
  Future<dynamic> createExperience(Map<String, dynamic> body) => _client.post(
    '/professionals/experiences/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> getExperience(Object id) =>
      _client.get('/professionals/experiences/$id/', authenticated: true);
  Future<dynamic> updateExperience(Object id, Map<String, dynamic> body) =>
      _client.put(
        '/professionals/experiences/$id/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> patchExperience(Object id, Map<String, dynamic> body) =>
      _client.patch(
        '/professionals/experiences/$id/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> deleteExperience(Object id) =>
      _client.delete('/professionals/experiences/$id/', authenticated: true);
  Future<dynamic> listAdminProfessionalProfiles() =>
      _client.get('/professionals/admin/profiles/', authenticated: true);
  Future<dynamic> getAdminProfessionalProfile(Object id) =>
      _client.get('/professionals/admin/profiles/$id/', authenticated: true);
  Future<dynamic> verifyProfessionalProfile(
    Object id,
    Map<String, dynamic> body,
  ) => _client.patch(
    '/professionals/admin/profiles/$id/verification/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> listAdminQualifications() =>
      _client.get('/professionals/admin/qualifications/', authenticated: true);
  Future<dynamic> listAdminExperiences() =>
      _client.get('/professionals/admin/experiences/', authenticated: true);

  // Organizations (13)
  Future<dynamic> getMyOrganization() =>
      _client.get('/organizations/organization/me/', authenticated: true);
  Future<dynamic> createOrganization(Map<String, dynamic> body) => _client.post(
    '/organizations/organization/me/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> updateOrganization(Map<String, dynamic> body) =>
      _client.patch(
        '/organizations/organization/me/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> listOrganizationDocuments() async {
    final organization = await getMyOrganization();
    if (organization is Map && organization.containsKey('documents')) {
      return organization['documents'] ?? const <dynamic>[];
    }
    throw const ApiException(
      502,
      'The organization response did not include its documents. The backend must expose the organization documents list.',
    );
  }

  Future<dynamic> uploadOrganizationDocument({
    Map<String, String>? fields,
    http.MultipartFile? file,
  }) => _client.multipartPost(
    '/organizations/documents/',
    fields: fields,
    file: file,
    authenticated: true,
  );
  Future<dynamic> getOrganizationDocument(Object id) =>
      _client.get('/organizations/documents/$id/', authenticated: true);
  Future<dynamic> patchOrganizationDocument(
    Object id,
    Map<String, dynamic> body,
  ) => _client.patch(
    '/organizations/documents/$id/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> deleteOrganizationDocument(Object id) =>
      _client.delete('/organizations/documents/$id/', authenticated: true);
  Future<dynamic> listAdminOrganizations() =>
      _client.get('/organizations/admin/organizations/', authenticated: true);
  Future<dynamic> getAdminOrganization(Object id) => _client.get(
    '/organizations/admin/organizations/$id/',
    authenticated: true,
  );
  Future<dynamic> verifyOrganization(Object id, Map<String, dynamic> body) =>
      _client.patch(
        '/organizations/admin/organizations/$id/verification/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> listAdminOrganizationDocuments() =>
      _client.get('/organizations/admin/documents/', authenticated: true);
  Future<dynamic> verifyOrganizationDocument(
    Object id,
    Map<String, dynamic> body,
  ) => _client.patch(
    '/organizations/admin/documents/$id/verification/',
    body: body,
    authenticated: true,
  );

  // Recruitment (10)
  Future<dynamic> createApplication(Map<String, dynamic> body) => _client.post(
    '/recruitment/applications/create/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> listOrganizationApplications() => _client.get(
    '/recruitment/applications/organization/',
    authenticated: true,
  );
  Future<dynamic> listProfessionalApplications() => _client.get(
    '/recruitment/applications/professional/',
    authenticated: true,
  );
  Future<dynamic> respondToApplication(Object id, Map<String, dynamic> body) =>
      _client.post(
        '/recruitment/applications/$id/respond/',
        body: body,
        authenticated: true,
      );
  Future<dynamic> requestInterviewReschedule(
    Object id,
    Map<String, dynamic> body,
  ) => _client.post(
    '/recruitment/interviews/$id/reschedule/',
    body: body,
    authenticated: true,
  );
  Future<dynamic> cancelApplication(Object id) => _client.delete(
    '/recruitment/applications/$id/cancel/',
    authenticated: true,
  );
  Future<dynamic> listOrganizationRejections() =>
      _client.get('/recruitment/rejections/organization/', authenticated: true);
  Future<dynamic> listProfessionalRejections() =>
      _client.get('/recruitment/rejections/professional/', authenticated: true);
  Future<dynamic> listProfessionalRejectionHistory({int page = 1}) =>
      _client.get(
        '/recruitment/rejections/history/?page=$page&page_size=4',
        authenticated: true,
      );
  Future<dynamic> getProfessionalHistory({int page = 1, int pageSize = 2}) =>
      _client.get(
        '/recruitment/professional-history/?page=$page&page_size=$pageSize',
        authenticated: true,
      );
  Future<dynamic> getAllProfessionalHistory() =>
      _client.get('/recruitment/professional-history/', authenticated: true);
  Future<dynamic> markApplicationHired(Object id) => _client.post(
    '/recruitment/applications/$id/mark-hired/',
    authenticated: true,
  );
  Future<dynamic> markApplicationUnhired(Object id) => _client.post(
    '/recruitment/applications/$id/mark-unhired/',
    authenticated: true,
  );
  Future<dynamic> endEmployment(Object id) => _client.patch(
    '/recruitment/professionals/history/$id/end-employment/',
    authenticated: true,
  );
  Future<dynamic> getRecruitmentUsage() =>
      _client.get('/recruitment/usage/', authenticated: true);
  Future<dynamic> getRecruitmentUsageHistory() =>
      _client.get('/recruitment/usage/history/', authenticated: true);
  Future<dynamic> resetProfessionalRejections(Object id) => _client.post(
    '/recruitment/admin/professionals/$id/reset-rejections/',
    authenticated: true,
  );

  // Invitations (8)
  Future<dynamic> getInvitationControl() =>
      _client.get('/invite/control/', authenticated: true);
  Future<dynamic> updateInvitationControl(Map<String, dynamic> body) =>
      _client.patch('/invite/control/', body: body, authenticated: true);
  Future<dynamic> createInvitation(Map<String, dynamic> body) =>
      _client.post('/invite/create/', body: body, authenticated: true);
  Future<dynamic> listInvitations() =>
      _client.get('/invite/manage/', authenticated: true);
  Future<dynamic> getInvitation(Object id) =>
      _client.get('/invite/manage/$id/', authenticated: true);
  Future<dynamic> updateInvitation(Object id, Map<String, dynamic> body) =>
      _client.patch('/invite/manage/$id/', body: body, authenticated: true);
  Future<dynamic> deleteInvitation(Object id) =>
      _client.delete('/invite/manage/$id/', authenticated: true);
  Future<dynamic> verifyInvitationEmail(Map<String, dynamic> body) =>
      _client.post('/invite/verify-email/', body: body, authenticated: true);

  // Feedback (4)
  Future<dynamic> submitFeedback(Map<String, dynamic> body) =>
      _client.post('/feedback/submit/', body: body, authenticated: true);
  Future<dynamic> listFeedbackResponses() =>
      _client.get('/feedback/feedback/admin-response/', authenticated: true);
  Future<dynamic> listAdminFeedback() =>
      _client.get('/feedback/admin/', authenticated: true);
  Future<dynamic> getAdminFeedback(Object id) =>
      _client.get('/feedback/admin/$id/', authenticated: true);
  Future<dynamic> updateAdminFeedback(Object id, Map<String, dynamic> body) =>
      _client.patch('/feedback/admin/$id/', body: body, authenticated: true);

  // Events (10)
  Future<dynamic> listEvents() => _client.get('/events/', authenticated: true);
  Future<dynamic> getEvent(Object id) =>
      _client.get('/events/$id/', authenticated: true);
  Future<dynamic> expressEventInterest(Object eventId) =>
      _client.post('/events/$eventId/interest/', authenticated: true);
  Future<dynamic> removeEventInterest(Object eventId) =>
      _client.delete('/events/$eventId/interest/', authenticated: true);
  Future<dynamic> listAdminEvents() =>
      _client.get('/events/admin/', authenticated: true);
  Future<dynamic> createAdminEvent(Map<String, dynamic> body) =>
      _client.post('/events/admin/', body: body, authenticated: true);
  Future<dynamic> getAdminEvent(Object id) =>
      _client.get('/events/admin/$id/', authenticated: true);
  Future<dynamic> updateAdminEvent(Object id, Map<String, dynamic> body) =>
      _client.patch('/events/admin/$id/', body: body, authenticated: true);
  Future<dynamic> listEventRegistrations(Object eventId) =>
      _client.get('/events/admin/$eventId/registrations/', authenticated: true);
  Future<dynamic> clearEventRegistrations(Object eventId) => _client.delete(
    '/events/admin/$eventId/registrations/clear/',
    authenticated: true,
  );
}
