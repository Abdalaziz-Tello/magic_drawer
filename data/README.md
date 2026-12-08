# Session data

Recorded magnet-drawing sessions, one `.jsonl` file per session, exactly as
the app writes them. The schema is documented in
[docs/session_log_format.md](../docs/session_log_format.md).

## Contributing a session

1. Record a session in the app, then export it from the **Recorded Sessions**
   screen.
2. Put the file in `data/sessions/` without renaming it. The file name is the
   session id and is already unique and sortable.
3. Open a pull request. Say which phone you used, what magnet, and whether you
   traced a printed guide sheet.

Sessions are append-only: never edit or re-filter a file that has been merged.
Raw readings are the point. Filtering and calibration are modelling choices
that live in code, not in the data.

## Licence

The data in this directory is CC BY 4.0, not MIT. See [LICENSE](LICENSE).

---

<div dir="rtl">

## بيانات الجلسات

جلسات الرسم بالمغناطيس كما يسجّلها التطبيق، ملف `.jsonl` لكل جلسة. صيغة
الملف موثّقة في [docs/session_log_format.md](../docs/session_log_format.md).

### كيف تساهم بجلسة

سجّل جلسة في التطبيق، وصدّرها من شاشة «الجلسات المسجّلة»، وضع الملف في
`data/sessions/` دون إعادة تسميته، ثم افتح طلب دمج واذكر الهاتف ونوع
المغناطيس وهل استعملت ورقة الدليل المطبوعة.

الجلسات لا تُعدَّل بعد دمجها. القراءات الخام هي المقصودة، أما الترشيح
والمعايرة فقرارات نمذجة مكانها الكود لا البيانات.

### الرخصة

بيانات هذا المجلد تخضع لرخصة CC BY 4.0 لا MIT.

</div>
