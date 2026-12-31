import '../../core/network/api_client.dart';

bool isCandidateProfileUnavailable(Object error) {
  if (error is! ApiException) return false;
  return error.statusCode == 403 &&
      RegExp(
        r'must create your professional profile first|you do not have permission to perform this action',
        caseSensitive: false,
      ).hasMatch(error.message);
}
