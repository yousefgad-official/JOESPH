# JOESPH — الفجوات بين المواصفات والكود

المواصفات الأصلية موجودة في الريبو نفسه: `README.md` (جدول الأقسام A–P و«Known
limits»)، و`docs/architecture.md`، و`docs/debt.md`، و`docs/phase2-plan.md`.
الجدول ده بند بند على كلام الـREADME، والدليل من الكود أو من تست، مش من الذاكرة.

الحالة: **معمول** = الكود موجود وليه دليل تشغيل (تست أو لقطة من المحاكي على نفس
الكوميت) · **ناقص** = مطلوب في المواصفات ومش موجود · **غلط** = موجود ومش بيعمل
اللي مكتوب عليه · **محتاج دليل** = الكود موجود والتست موجود، وناقصه لقطة من جهاز
على الكوميت النهائي.

| القسم | البند | الحالة | الدليل |
| --- | --- | --- | --- |
| A | داشبورد بكروت قابلة للإخفاء والإظهار وإعادة الترتيب، والتخطيط محفوظ | معمول | `lib/features/dashboard/dashboard_page.dart` · `test/dashboard/` (4 ملفات) · لقطة `dashboard-*` في الـgoldens |
| B | حسابات (كاش، بنك، محفظة، توفير، ائتمان) برصيد محسوب | معمول | `lib/features/finance/accounts_tab.dart` · `test/data/` |
| B | دخل/مصروف/تحويل، وحدات صحيحة (قروش) | معمول | `lib/domain/models/txn.dart` · `test/domain/` |
| B | تصنيفات: **يقدر يكتب تصنيفاته** بنوع ولون وأيقونة، ويعدّل ويحذف | معمول (`e57885d`) | `lib/features/finance/categories_page.dart` · `test/data/category_manage_test.dart` (7) · `test/widget/categories_page_test.dart` (2) |
| B | الحذف بيحوّل المعاملات ومستحيل يمسحها | معمول | `DriftCategoryRepository.remove` · نفس التستات |
| B | ميزانيات شهرية وللكاتيجوري بعتبات 50/75/90/100 | معمول | `lib/features/finance/budgets_tab.dart` · `test/domain/budget_engine_test.dart` |
| B | ديون وأهداف ومتكرر (يتسجل عند الفتح والرجوع) | معمول | `lib/features/finance/extras_tabs.dart` · `test/data/finance_extras_test.dart` |
| B | تقارير + تصدير CSV/PDF | معمول | `lib/features/finance/reports_tab.dart` · `test/export/` |
| C | ملاحظات: مجلدات، وسوم، قوائم تحقق، بحث، أرشيف، سلة واسترجاع | معمول | `lib/features/notes/` · `test/*notes*` |
| D | مهام: قوائم، مشاريع، مهام فرعية، أولويات، تواريخ، اليوم/القادم/المتأخر، بورد | معمول | `lib/features/tasks/` · `test/widget/app_flow_test.dart` |
| E | تقويم: يوم/أسبوع/شهر/سنة، هجري اختياري، ربط المهام | معمول | `lib/features/calendar/calendar_page.dart` · `test/widget/app_flow_test.dart` |
| F | تذكيرات وأدوية: إشعارات محلية + سجل دواء | معمول | `lib/features/health/medication_page.dart` · `test/*medication*` |
| G | أذكار وتسبيح: نصوص مراجعة، عدّاد بأهداف، سجل جلسات | معمول | `lib/features/worship/` · 5 ملفات تست |
| G | عدّ التكرار من الكتاب نفسه مش رقم البند | معمول (`6df53cb`) | `test/*adhkar*` |
| H | عادات وأهداف: سلاسل، خريطة حرارية، ملخصات | معمول | `lib/features/tasks/habits_tab.dart` · 3 ملفات تست |
| I | QR: مسح بالكاميرا عند الطلب، توليد، سجل بنسخ وحذف، روابط LTR | معمول | `lib/features/qr/qr_page.dart` · `test/*qr*` |
| J | مشغل صوت: مكتبة محلية، قائمة انتظار، مؤقت نوم، تحكم في الخلفية | معمول | `lib/features/media/` · `test/*media*` |
| K | مشغل فيديو بسرعة وترجمة واستكمال | **محتاج دليل** | الكود موجود؛ الصورة نفسها مش مثبتة على المحاكي (`EGL_BAD_ATTRIBUTE`) — مكتوبة في `README.md` كحد معروف |
| L | ماسح مستندات → PDF متعدد الصفحات | معمول | `lib/features/documents/scanner_page.dart` · `test/scanner/` |
| L | OCR | **مشيل بطلب يوسف** (قرار: مفيش محرك على الجهاز) | `README.md` known limits · `REMOVED.md` |
| M | قارئ PDF ومركز ملفات: عرض، تكبير، بحث، علامات، استكمال، طباعة، ملفات مقفولة، مكتبة | معمول | `lib/features/documents/` · `test/*pdf*` |
| N | مساعد ذكي: مقفول افتراضيًا، مفتاح المستخدم بنفسه | معمول (`f111546`) | `lib/features/assistant/assistant_page.dart` · `lib/features/settings/api_key_section.dart` · `test/widget/api_key_section_test.dart` (3) |
| N | المفتاح مخفي بعد الحفظ، ومكان واحد بيقراه، ومش في الداتابيز ولا النسخة الاحتياطية | معمول | `lib/core/assistant/assistant_key_store.dart` · `test/data/assistant_key_test.dart` · `test/data/backup_test.dart` |
| O | نسخة احتياطية مشفرة، جدول تلقائي، JSON تصدير/استيراد، PIN، بصمة، سجل تدقيق | معمول | `lib/features/settings/backup_section.dart` · 7 ملفات تست |
| O | نسخ احتياطي على Drive ومزامنة بين الأجهزة | **مشيل بطلب يوسف** | `README.md` known limits · `REMOVED.md` |
| P | عربي RTL، تستات تباين، نص قابل للتكبير، تلميحات، تخطيطات متجاوبة | معمول | `test/a11y/` (4 ملفات) · `test/theme/contrast_test.dart` |
| P | تباين 4.5:1 للنص و3:1 للأيقونات في الوضعين | معمول | `test/a11y/contrast_test.dart` بيمشي على كل قسم في light وdark ويقيس كل نص وأيقونة على الخلفية اللي وراها فعليًا |
| P | مقاسات خط من سلّم واحد | معمول (`668a969`) | `test/design/ui_consistency_test.dart` |
| P | اتجاهات start/end، وSafeArea على كل شاشة | معمول (`668a969`) | نفس الملف |
| P | لقطتين لكل شاشة رئيسية (فاتح/غامق) من المحاكي | **ناقص** | المحاكي في CI بيصوّر شاشات محددة؛ التوسيع لسه |

## حاجات الكود فيها وسم «مؤجل بوعي» مش فجوة

`docs/debt.md` فيه بندين مكتوبين كقرار مش كنقص: أزرار الهيدر بتنزل تحت العنوان
على الموبايل، وإطار كاميرا QR كارت مش شيت. لو يوسف عايزهم يتغيّروا، دول شغل
تناسق مش عيب.

## محتاج قرار من يوسف

1. **الخط العربي.** البرومبت اللي بعته بيقول «Noto Sans Arabic/Cairo»، والتطبيق
   حاليًا بـ**Tajawal** (وCairo موجود في `assets/fonts` ومش مستخدم). تبديل الخط
   بيغيّر شكل كل شاشة، فمش عملته من نفسي: عايز Cairo؟ سطر واحد + إعادة توليد
   الـgoldens.
2. **أذكار من غير رقم.** 251 ذكر في الكتاب مفيهمش رقم تكرار منصوص، فافتراضيًا
   بقوا ١. اللي عايز أعرفه: تفضل ١، ولا فيه مصدر تاني للرقم؟
3. **«الوظايف بتعتها بايظة» في المستندات.** مش عارف أنهي وظيفة بالظبط. راجعت
   الإضافة والتصدير والبحث والفلتر والترتيب في الكود ومش لاقي عيب ظاهر — محتاج
   يقولي هو بيعمل إيه بدل إيه.
