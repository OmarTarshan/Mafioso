/// Exact data models for Mafioso Case Bank, Supabase, and Gemini AI.
class RoleModel {
  static const List<String> maleAvatarKeys = [
    'male_craftsman',
    'male_doctor',
    'male_suit',
    'male_elder',
    'male_young',
    'male_chef_worker',
  ];

  static const List<String> femaleAvatarKeys = [
    'female_hijab_elder',
    'female_designer',
    'female_doctor',
    'female_business',
    'female_young',
    'female_homemaker',
  ];

  static const List<String> validAvatarKeys = [
    ...maleAvatarKeys,
    ...femaleAvatarKeys,
  ];

  static const List<String> _femaleNameMarkers = [
    'نهى', 'ياسمين', 'سلمى', 'نورهان', 'مي', 'هبة', 'ريهام', 'ندى',
    'مروة', 'سارة', 'أميرة', 'رنا', 'فريدة', 'آية', 'لينا', 'داليا',
    'نهال', 'مايا', 'سماح', 'دينا', 'جيهان', 'رشا', 'نور', 'هند',
    'منى', 'إيمان', 'عزة', 'رانيا', 'لوجي', 'نيفين', 'إسراء', 'هالة',
    'مريم', 'شروق', 'ساشا', 'أمينة', 'شادية', 'سلوى', 'عبير', 'كارمن',
    'نجلاء', 'نورين', 'ميادة', 'سالي', 'سعاد', 'نادية', 'زينب', 'ليلى',
  ];

  static const List<String> _femaleJobMarkers = [
    'طبيبة', 'دكتورة', 'ممرضة', 'محاسبة', 'محامية', 'صحفية', 'مصممة', 'مدبرة',
    'خياطة', 'عارضة', 'ميكب', 'ممثلة', 'مرشدة', 'مترجمة', 'شاعرة', 'طباخة',
    'مراسلة', 'مذيعة', 'مضيفة', 'سكرتيرة', 'مساعدة', 'مديرة', 'موظفة',
    'أخصائية', 'باحثة', 'أستاذة', 'خبيرة', 'لاعبة', 'مصففة', 'بلوجر',
    'ستايلست', 'خالة', 'عمة', 'ابنة', 'مرات', 'صاحبة', 'جامعة', 'مسؤولة',
  ];

  final String id;
  final String name;
  final String job;
  final String stance;
  final String gender; // "male" or "female"
  final String avatarKey;

  RoleModel({
    required this.id,
    required this.name,
    required this.job,
    required this.stance,
    String? gender,
    String? avatarKey,
  })  : gender = detectGender(name: name, job: job, explicitGender: gender),
        avatarKey = resolveAvatarKey(
          name: name,
          job: job,
          gender: gender,
          rawKey: avatarKey,
        );

  String get fullLabel => '$name — $job';

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString();
    final job = (json['job'] ?? '').toString();
    final explicitGender = json['gender']?.toString();
    final rawKey = json['avatar_key']?.toString();

    return RoleModel(
      id: (json['id'] ?? '').toString(),
      name: name,
      job: job,
      stance: (json['stance'] ?? '').toString(),
      gender: explicitGender,
      avatarKey: rawKey,
    );
  }

  /// Strictly detects whether a character is "female" or "male".
  static String detectGender({
    required String name,
    required String job,
    String? explicitGender,
  }) {
    final n = name.trim();
    final j = job.trim();

    // Unambiguous Arabic title/job markers override any bad metadata
    final definitelyFemale = n.startsWith('مدام') ||
        n.startsWith('الحاجة') ||
        n.startsWith('طنط') ||
        n.startsWith('أم ') ||
        n.startsWith('أستاذة') ||
        n.startsWith('دكتورة') ||
        _femaleJobMarkers.any((k) => j.contains(k)) ||
        _femaleNameMarkers.any((fn) => n.contains(fn));

    if (definitelyFemale) return 'female';

    final definitelyMale = n.startsWith('أبو ') ||
        n.startsWith('الحاج ') ||
        n.startsWith('الأسطى') ||
        n.startsWith('الأستاذ ') ||
        n.startsWith('الدكتور') ||
        n.startsWith('عم ') ||
        n.startsWith('الشيخ ') ||
        n.startsWith('الريس ');

    if (definitelyMale) return 'male';

    if (explicitGender == 'female' || explicitGender == 'male') {
      return explicitGender!;
    }
    return 'male';
  }

  /// Strict Gender/Avatar Validation:
  /// - Female characters ALWAYS resolve to a `female_*` key.
  /// - Male characters ALWAYS resolve to a `male_*` key.
  /// - Never blindly defaults everyone to `male_suit`.
  static String resolveAvatarKey({
    required String name,
    required String job,
    String? gender,
    String? rawKey,
  }) {
    final resolvedGender =
        detectGender(name: name, job: job, explicitGender: gender);
    final candidate = (rawKey ?? '').trim();

    if (resolvedGender == 'female') {
      if (femaleAvatarKeys.contains(candidate)) return candidate;
      final n = name.trim();
      final j = job.trim();
      if (n.contains('الحاجة') ||
          n.contains('طنط') ||
          n.contains('أم ') ||
          j.contains('عمة') ||
          j.contains('خالة')) {
        return 'female_hijab_elder';
      }
      if (j.contains('طبيبة') ||
          j.contains('دكتورة') ||
          n.startsWith('د.') ||
          j.contains('ممرضة') ||
          j.contains('تحاليل') ||
          j.contains('باحثة') ||
          j.contains('أستاذة') ||
          j.contains('خبيرة')) {
        return 'female_doctor';
      }
      if (j.contains('مصممة') ||
          j.contains('ميكب') ||
          j.contains('مصففة') ||
          j.contains('فنانة') ||
          j.contains('ستايلست') ||
          j.contains('موضة') ||
          j.contains('جاليري')) {
        return 'female_designer';
      }
      if (j.contains('مدبرة') ||
          j.contains('خياطة') ||
          j.contains('طباخة') ||
          j.contains('حلويات') ||
          j.contains('ملابس') ||
          j.contains('مضيفة')) {
        return 'female_homemaker';
      }
      if (j.contains('محاسبة') ||
          j.contains('محامية') ||
          j.contains('مديرة') ||
          j.contains('مشتريات') ||
          j.contains('تأمين') ||
          j.contains('موارد') ||
          j.contains('منسقة') ||
          j.contains('سكرتيرة') ||
          j.contains('علاقات')) {
        return 'female_business';
      }
      return 'female_young';
    } else {
      if (maleAvatarKeys.contains(candidate)) return candidate;
      final n = name.trim();
      final j = job.trim();
      if (n.startsWith('عم ') ||
          n.startsWith('الحاج') ||
          n.startsWith('الشيخ') ||
          n.startsWith('الريس') ||
          n.startsWith('أبو ') ||
          j.contains('خفير') ||
          j.contains('متقاعد') ||
          j.contains('خطاط')) {
        return 'male_elder';
      }
      if (j.contains('طبيب') ||
          j.contains('دكتور') ||
          j.contains('جراح') ||
          j.contains('مراقب جودة') ||
          j.contains('أستاذ') ||
          j.contains('باحث')) {
        return 'male_doctor';
      }
      if (j.contains('نجار') ||
          j.contains('كهربائي') ||
          j.contains('ميكانيكي') ||
          j.contains('صيانة') ||
          j.contains('نحاس') ||
          j.contains('نحّاس') ||
          j.contains('فني') ||
          j.contains('خياط') ||
          j.contains('إضاءة') ||
          j.contains('مرمم')) {
        return 'male_craftsman';
      }
      if (j.contains('شيف') ||
          j.contains('حلواني') ||
          j.contains('قهوجي') ||
          j.contains('بوفيه') ||
          j.contains('ويتر') ||
          j.contains('غسيل') ||
          j.contains('نظافة') ||
          j.contains('مورّد') ||
          j.contains('مهرج')) {
        return 'male_chef_worker';
      }
      if (j.contains('محامي') ||
          j.contains('مدير') ||
          j.contains('منتج') ||
          j.contains('مستثمر') ||
          j.contains('تاجر') ||
          j.contains('سمسار') ||
          j.contains('مثمّن') ||
          j.contains('صندوق') ||
          j.contains('تمويل') ||
          j.contains('ناقد') ||
          j.contains('مقاول') ||
          j.contains('مؤلف') ||
          j.contains('شريك') ||
          j.contains('مهندس')) {
        return 'male_suit';
      }
      return 'male_young';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'job': job,
        'stance': stance,
        'gender': gender,
        'avatar_key': avatarKey,
      };
}

class ClueModel {
  final int order;
  final String title;
  final String text;

  const ClueModel({
    required this.order,
    required this.title,
    required this.text,
  });

  factory ClueModel.fromJson(Map<String, dynamic> json) {
    return ClueModel(
      order: (json['order'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'order': order,
        'title': title,
        'text': text,
      };
}

class CaseModel {
  final String id;
  final String title;
  final String crimeSummary;
  final String victim;
  final List<RoleModel> roles;
  final List<ClueModel> clues;
  final String solutionStory;
  final bool isAiGenerated;

  const CaseModel({
    required this.id,
    required this.title,
    required this.crimeSummary,
    required this.victim,
    required this.roles,
    required this.clues,
    required this.solutionStory,
    this.isAiGenerated = false,
  });

  factory CaseModel.fromJson(Map<String, dynamic> json) {
    final rawRoles = (json['roles'] as List<dynamic>? ?? []);
    final rawClues = (json['clues'] as List<dynamic>? ?? []);
    final parsedClues = rawClues
        .map((e) => ClueModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return CaseModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      crimeSummary: (json['crime_summary'] ?? '').toString(),
      victim: (json['victim'] ?? '').toString(),
      roles: rawRoles
          .map((e) => RoleModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      clues: parsedClues,
      solutionStory: (json['solution_story'] ?? '').toString(),
      isAiGenerated: json['is_ai_generated'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'crime_summary': crimeSummary,
        'victim': victim,
        'roles': roles.map((r) => r.toJson()).toList(),
        'clues': clues.map((c) => c.toJson()).toList(),
        'solution_story': solutionStory,
        'is_ai_generated': isAiGenerated,
      };
}
