class SecurityQuestionsHelper {
  static const List<String> securityQuestions = [
    'What is your mother\'s maiden name?',
    'What was the name of your first pet?',
    'In what city were you born?',
    'What is your favorite book?',
    'What is the name of your elementary school?',
    'What is your favorite color?',
    'What was the make of your first car?',
    'What is your favorite movie?',
    'What is your favorite sport?',
    'What is your favorite food?',
  ];

  /// Validate security answer (case-insensitive, trimmed)
  static bool validateAnswer(String providedAnswer, String storedAnswer) {
    return providedAnswer.trim().toLowerCase() ==
        storedAnswer.trim().toLowerCase();
  }

  /// Prepare answer for storage (lowercase, trimmed)
  static String prepareAnswer(String answer) {
    return answer.trim().toLowerCase();
  }
}
