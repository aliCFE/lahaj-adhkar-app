import '../models/mutoon.dart';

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
