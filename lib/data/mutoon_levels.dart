import '../models/mutoon.dart';

/// The متون content (PDFs + the transcribed text) is a verbatim copy of
/// copyrighted material belonging to Sheikh Abdul-Muhsin Al-Qasim / حلقات
/// القرآن الكريم والمتون العلمية بالمسجد النبوي (qm.edu.sa already ships
/// its own official "متون طالب العلم" app). Until written permission to
/// redistribute it is obtained, this stays false for any store build, so
/// the feature shows as "قريبًا" and no copyrighted content ships. Flip
/// this back to true once permission is confirmed.
const bool kMutoonContentAvailable = false;

/// The 6 مستوى levels of "متون طالب العلم", in the pedagogical reading
/// order the user asked for (تمهيدي first, then الأول..الخامس) — not the
/// file-list order the source PDFs happen to ship in.
const List<MutoonLevel> kMutoonLevels = [
  MutoonLevel(
    id: 'tamhidi',
    title: 'المستوى التمهيدي',
    subtitle: 'الأذكار والآداب — ١٤٠ فقرة، منسَّق بالكامل',
    pdfAsset: 'assets/mutoon/pdfs/tamhidi.pdf',
    textAsset: 'assets/mutoon/text/tamhidi.json',
  ),
  MutoonLevel(
    id: 'awwal',
    title: 'المستوى الأوَّل',
    subtitle: 'نواقض الإسلام، القواعد الأربع، الأصول الثلاثة، الأربعون النووية — منسَّق بالكامل',
    pdfAsset: 'assets/mutoon/pdfs/awwal.pdf',
    textAsset: 'assets/mutoon/text/awwal.json',
  ),
  MutoonLevel(
    id: 'thani',
    title: 'المستوى الثاني',
    subtitle: 'تحفة الأطفال، شروط الصلاة — منسَّق جزئيًا، والباقي من ملف PDF',
    pdfAsset: 'assets/mutoon/pdfs/thani.pdf',
    textAsset: 'assets/mutoon/text/thani.json',
    continuesAtPdfPage: 64,
  ),
  MutoonLevel(
    id: 'thalith',
    title: 'المستوى الثالث',
    subtitle: 'لم يُنسَّق بعد — يُعرض من ملف PDF الأصلي',
    pdfAsset: 'assets/mutoon/pdfs/thalith.pdf',
  ),
  MutoonLevel(
    id: 'rabi',
    title: 'المستوى الرابع',
    subtitle: 'لم يُنسَّق بعد — يُعرض من ملف PDF الأصلي',
    pdfAsset: 'assets/mutoon/pdfs/rabi.pdf',
  ),
  MutoonLevel(
    id: 'khamis',
    title: 'المستوى الخامس',
    subtitle: 'لم يُنسَّق بعد — يُعرض من ملف PDF الأصلي',
    pdfAsset: 'assets/mutoon/pdfs/khamis.pdf',
  ),
];
