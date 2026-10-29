/// Signed-in identity, independent of the auth backend.
class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = true,
    this.providers = const [],
  });

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;
  final List<String> providers;

  bool get usesPassword => providers.contains('password');
  bool get usesGoogle => providers.contains('google.com');
}

/// Research profile stored at `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    this.email,
    this.photoUrl,
    this.ageRange,
    this.sex,
    this.handedness,
    this.education,
    this.region,
    this.stroopLanguage = 'en',
    this.consentScreening = false,
    this.consentResearch = false,
    this.consentAt,
    this.createdAt,
    this.complete = false,
  });

  final String uid;
  final String name;
  final String? email;
  final String? photoUrl;
  final String? ageRange;
  final String? sex;
  final String? handedness;
  final String? education;
  final String? region;
  final String stroopLanguage;
  final bool consentScreening;
  final bool consentResearch;
  final DateTime? consentAt;
  final DateTime? createdAt;
  final bool complete;

  String get firstName {
    final n = name.trim();
    if (n.isEmpty) return 'there';
    return n.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'N';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? ageRange,
    String? sex,
    String? handedness,
    String? education,
    String? region,
    String? stroopLanguage,
    bool? consentScreening,
    bool? consentResearch,
    DateTime? consentAt,
    bool? complete,
  }) =>
      UserProfile(
        uid: uid,
        name: name ?? this.name,
        email: email,
        photoUrl: photoUrl,
        ageRange: ageRange ?? this.ageRange,
        sex: sex ?? this.sex,
        handedness: handedness ?? this.handedness,
        education: education ?? this.education,
        region: region ?? this.region,
        stroopLanguage: stroopLanguage ?? this.stroopLanguage,
        consentScreening: consentScreening ?? this.consentScreening,
        consentResearch: consentResearch ?? this.consentResearch,
        consentAt: consentAt ?? this.consentAt,
        createdAt: createdAt,
        complete: complete ?? this.complete,
      );

  Map<String, Object?> toMap() => {
        'name': name,
        'email': email,
        'photoUrl': photoUrl,
        'ageRange': ageRange,
        'sex': sex,
        'handedness': handedness,
        'education': education,
        'region': region,
        'stroopLanguage': stroopLanguage,
        'consentScreening': consentScreening,
        'consentResearch': consentResearch,
        'consentAt': consentAt,
        'createdAt': createdAt,
        'complete': complete,
      };

  static UserProfile fromMap(String uid, Map<String, Object?> m) => UserProfile(
        uid: uid,
        name: (m['name'] as String?) ?? '',
        email: m['email'] as String?,
        photoUrl: m['photoUrl'] as String?,
        ageRange: m['ageRange'] as String?,
        sex: m['sex'] as String?,
        handedness: m['handedness'] as String?,
        education: m['education'] as String?,
        region: m['region'] as String?,
        stroopLanguage: (m['stroopLanguage'] as String?) ?? 'en',
        consentScreening: (m['consentScreening'] as bool?) ?? false,
        consentResearch: (m['consentResearch'] as bool?) ?? false,
        consentAt: m['consentAt'] as DateTime?,
        createdAt: m['createdAt'] as DateTime?,
        complete: (m['complete'] as bool?) ?? false,
      );
}

/// Choice lists used by profile setup.
abstract final class ProfileOptions {
  static const ageRanges = ['18–29', '30–44', '45–59', '60–74', '75+'];
  static const sexes = ['Female', 'Male', 'Intersex', 'Prefer not to say'];
  static const handedness = ['Right', 'Left', 'Both'];
  static const education = ['No formal schooling', 'Primary', 'Secondary', 'Graduate', 'Postgraduate'];

  /// Colour-word languages for Colour Clash. Reading fluency drives the Stroop
  /// effect, so the task should run in the language a person reads most.
  static const stroopLanguages = {
    'en': 'English',
    'hi': 'हिन्दी',
    'kn': 'ಕನ್ನಡ',
    'ta': 'தமிழ்',
    'te': 'తెలుగు',
    'bn': 'বাংলা',
    'mr': 'मराठी',
  };
}
