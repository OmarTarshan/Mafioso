# تحديث لعبة مافيوسو إلى الإصدار 2.0 وبناء APK

## الملفات التي تحتاج تحديثها على GitHub:
1. استبدل محتوى `www/index.html` بالملف الجديد.
2. استبدل محتوى `www/next.html` و `www/sw.js` و `www/manifest.json`.
3. استبدل `.github/workflows/build-apk.yml` بالملف المحدّث.
4. افتح تبويب **Actions** ← **Release Mafioso APK** ← **Run workflow** واكتب `2.0.0` و `2` لتحصل على `Mafioso.apk` جاهز في **Releases** و **Artifacts**.
