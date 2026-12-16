// Define what information an object should contain.

class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final String role;
  final bool isActive;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isActive,
  });

  // Converts a Firestore document into an object.
  factory AppUser.fromMap(
    String uid,
    Map<String, dynamic> data,
  ) {
    return AppUser(
      uid: uid,
      fullName: data['fullName'] ?? 'CampusEats User',
      email: data['email'] ?? '',
      role: data['role'] ?? '',
      isActive: data['isActive'] == true,
    );
  }
}
