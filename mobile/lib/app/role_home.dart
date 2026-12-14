/// Home route for a given role, used by the redirect guard.
String roleHome(String? role) {
  switch (role) {
    case 'teacher':
      return '/teacher/discover';
    case 'institution':
      return '/institution/dashboard';
    case 'student':
    default:
      return '/student/discover';
  }
}
