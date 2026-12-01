import '../models/mutoon.dart';

/// The 6 مستوى levels of "متون طالب العلم", in the pedagogical reading
/// order the user asked for (تمهيدي first, then الأول..الخامس) — not the
/// file-list order the source files happen to ship in.
///
/// Only the formatted text is shipped in the app; the original scanned PDF
/// books were removed entirely (not bundled as assets) over copyright
/// concerns, since they are verbatim copies of copyrighted material. Levels
/// that have not been transcribed to text yet have no content to show, so
/// they stay "قريبًا" until their text is ready.
const List<MutoonLevel> kMutoonLevels = [
  MutoonLevel(
    id: 'tamhidi',
    title: 'المستوى التمهيدي',
    subtitle: 'الأذكار والآداب — ١٤٠ فقرة، منسَّق بالكامل',
    textAsset: 'assets/mutoon/text/tamhidi.json',
  ),
  MutoonLevel(
    id: 'awwal',
    title: 'المستوى الأوَّل',
    subtitle: 'نواقض الإسلام، القواعد الأربع، الأصول الثلاثة، الأربعون النووية — منسَّق بالكامل',
    textAsset: 'assets/mutoon/text/awwal.json',
  ),
  MutoonLevel(
    id: 'thani',
    title: 'المستوى الثاني',
    subtitle: 'تحفة الأطفال، شروط الصلاة — منسَّق جزئيًا',
    textAsset: 'assets/mutoon/text/thani.json',
    partialNote: 'هذا ما تمَّ تنسيقه من هذا المستوى إلى الآن، والباقي قيد الإعداد.',
  ),
  MutoonLevel(
    id: 'thalith',
    title: 'المستوى الثالث',
    subtitle: 'قيد التفريغ — قريبًا بإذن الله',
  ),
  MutoonLevel(
    id: 'rabi',
    title: 'المستوى الرابع',
    subtitle: 'قيد التفريغ — قريبًا بإذن الله',
  ),
  MutoonLevel(
    id: 'khamis',
    title: 'المستوى الخامس',
    subtitle: 'قيد التفريغ — قريبًا بإذن الله',
  ),
];
