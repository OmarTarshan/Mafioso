<div align="center">

# مافيوسو — Mafioso

**لعبة تحقيق وخداع جماعية باللهجة المصرية (4 إلى 8 لاعبين) — مبنية كـ Native Flutter Android App**

*An Arabic (Egyptian dialect) social deduction & mystery investigation party game for 4–8 players, built natively with Flutter, Supabase, and Gemini AI.*

[[https://img.shields.io/github/v/release/OmarTarshan/Mafioso?style=for-the-badge&color=C81E3A]](https://github.com/OmarTarshan/Mafioso/releases/latest)
[[https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white]](https://github.com/OmarTarshan/Mafioso/releases/latest)
[[https://img.shields.io/badge/Flutter-Native-02569B?style=for-the-badge&logo=flutter&logoColor=white]](#tech-stack)
[[https://img.shields.io/badge/Supabase-Realtime%20%26%20RLS-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white]](#tech-stack)

**[Download Latest Android APK](https://github.com/OmarTarshan/Mafioso/releases/latest)**

</div>

---

## عن اللعبة (Overview)

**مافيوسو** هي لعبة جماعية للصحاب والعيلة بتجمع بين التحقيق في القضايا وكشف الكذب. كل لاعب بيستلم شخصية بوظيفة وموقف في القضية، وواحد (أو اتنين في وضع العصابة) هو **المافيوسو** اللي ارتكب الجريمة وبيحاول يرتجل ويلبّس التهمة في غيره، بينما الأبرياء بيربطوا الأدلة المتدرجة في كل جولة عشان يقفشوه قبل ما يكسب.

---

## المميزات الرئيسية (Key Features)

- **غرف أونلاين متعددة الأجهزة (Online Multi-Device Rooms):** أنشئ غرفة بكود من 6 حروف أو امسح QR للانضمام، مع مزامنة لحظية عبر Supabase Realtime، حماية كاملة للأدوار السرية بـ RLS، انتقال تلقائي للـ Host، وإعادة لعب بضغطة واحدة.
- **وضع الموبايل الواحد + بطاقات QR هجينة (Single-Device + Hybrid QR):** العبوا بجهاز واحد عبر كروت سرية تفاعلية أونلاين (Zero-server على GitHub Pages) مع تحول تلقائي للوضع الأوفلاين بالكامل عند عدم وجود إنترنت، وميزة الضغط المطوّل لكشف الدور.
- **توليد قضايا بالذكاء الاصطناعي (AI Case Generator):** توليد قضايا مصرية جديدة ومتنوعة بضغطة زر عبر Gemini API، بجانب بنك قضايا جاهز يعمل أوفلاين.
- **مرونة عدد اللاعبين ووضع العصابة (4–8 Players & Gang Mode):** دعم 1 مافيوسو (كلاسيكي) أو 2 مافيوسو (عصابة) تلقائيًا من 6 إلى 8 لاعبين حيث يعرف أعضاء العصابة بعضهم البعض.
- **دورة تحقيق وحسم متكاملة:** أدلة متدرجة لكل جولة، مؤقت نقاش، تصويت مع جولة فاصلة عند التعادل، مواجهة نهائية (VS)، هيئة محلفين من الأبرياء المستبعدين لحسم النتيجة، وكشف ملف القضية الكامل في النهاية.
- **تصميم عصري وتجربة Native سلسة:** وضع ليلي (Dark Noir) ووضع نهاري (Soft Light)، واجهة عربية 100% RTL، شاشة بداية متحركة خفيفة، أفاتار متوافقة مع كل شخصية، ومؤثرات صوتية واهتزازات تفاعلية.

---

## التقنيات المستخدمة (Tech Stack)

- **Mobile App:** Flutter & Dart (Material 3, Android)
- **Backend & Sync:** Supabase (Anonymous Auth, PostgreSQL RLS & Atomic RPCs, Realtime Broadcast & Postgres Changes, Edge Functions)
- **AI Generation:** Google Gemini API (invoked securely via Supabase Edge Function)
- **Online QR Card:** Zero-server static HTML/CSS/JS companion (`card.html`) hosted on GitHub Pages

---

## التحميل والتشغيل (Download)

1. افتح صفحة **[Releases](https://github.com/OmarTarshan/Mafioso/releases/latest)**.
2. حمّل أحدث ملف **`.apk`** وثبّته مباشرة على جهازك الأندرويد.

---

## المطور (Developer)

Developed by **[Eng/ Omar Tarshan](https://omartarshan.github.io/Portfolio/links.html)**
