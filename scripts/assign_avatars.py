#!/usr/bin/env python3
"""
Assigns strict `gender` ("male" | "female") and matching `avatar_key`
(`male_*` or `female_*`) to every single role in assets/data/offline_cases.json
and asserts 0 mismatches.
"""
import json
import os

PATH = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "data", "offline_cases.json")

FEMALE_NAMES = [
    "نهى", "ياسمين", "سلمى", "نورهان", "مي", "هبة", "ريهام", "ندى",
    "مروة", "سارة", "أميرة", "رنا", "فريدة", "آية", "لينا", "داليا",
    "نهال", "مايا", "سماح", "دينا", "جيهان", "رشا", "نور", "هند",
    "منى", "إيمان", "عزة", "رانيا", "لوجي", "نيفين", "إسراء", "هالة",
    "مريم", "شروق", "ساشا", "أمينة", "شادية", "سلوى", "عبير", "كارمن",
    "نجلاء", "نورين", "ميادة", "سالي", "سعاد", "نادية", "زينب", "ليلى",
]

FEMALE_JOBS = [
    "طبيبة", "دكتورة", "ممرضة", "محاسبة", "محامية", "صحفية", "مصممة", "مدبرة",
    "خياطة", "عارضة", "ميكب", "ممثلة", "مرشدة", "مترجمة", "شاعرة", "طباخة",
    "مراسلة", "مذيعة", "مضيفة", "سكرتيرة", "مساعدة", "مديرة", "موظفة",
    "أخصائية", "باحثة", "أستاذة", "خبيرة", "لاعبة", "مصففة", "بلوجر",
    "ستايلست", "خالة", "عمة", "ابنة", "مرات", "صاحبة", "جامعة", "مسؤولة",
]


def detect_gender_and_avatar(name: str, job: str) -> tuple[str, str]:
    n = name.strip()
    j = job.strip()
    is_female = (
        n.startswith(("مدام", "الحاجة", "طنط", "أم ", "أستاذة", "دكتورة"))
        or any(k in j for k in FEMALE_JOBS)
        or any(fn in n for fn in FEMALE_NAMES)
    )
    if is_female:
        if any(k in n for k in ("الحاجة", "طنط", "أم ")) or any(k in j for k in ("عمة", "خالة")):
            return ("female", "female_hijab_elder")
        if any(k in j for k in ("طبيبة", "دكتورة", "ممرضة", "تحاليل", "باحثة", "أستاذة", "خبيرة")) or n.startswith("د."):
            return ("female", "female_doctor")
        if any(k in j for k in ("مصممة", "ميكب", "مصففة", "فنانة", "ستايلست", "موضة", "جاليري")):
            return ("female", "female_designer")
        if any(k in j for k in ("مدبرة", "خياطة", "طباخة", "حلويات", "ملابس", "مضيفة")):
            return ("female", "female_homemaker")
        if any(k in j for k in ("محاسبة", "محامية", "مديرة", "مشتريات", "تأمين", "موارد", "منسقة", "سكرتيرة", "علاقات")):
            return ("female", "female_business")
        return ("female", "female_young")
    else:
        if n.startswith(("عم ", "الحاج", "الشيخ", "الريس", "أبو ")) or any(k in j for k in ("خفير", "متقاعد", "خطاط")):
            return ("male", "male_elder")
        if any(k in j for k in ("طبيب", "دكتور", "جراح", "مراقب جودة", "أستاذ", "باحث")):
            return ("male", "male_doctor")
        if any(k in j for k in ("نجار", "كهربائي", "ميكانيكي", "صيانة", "نحاس", "نحّاس", "فني", "خياط", "إضاءة", "مرمم")):
            return ("male", "male_craftsman")
        if any(k in j for k in ("شيف", "حلواني", "قهوجي", "بوفيه", "ويتر", "غسيل", "نظافة", "مورّد", "مهرج")):
            return ("male", "male_chef_worker")
        if any(k in j for k in ("محامي", "مدير", "منتج", "مستثمر", "تاجر", "سمسار", "مثمّن", "صندوق", "تمويل", "ناقد", "مقاول", "مؤلف", "شريك", "مهندس")):
            return ("male", "male_suit")
        return ("male", "male_young")


with open(PATH, "r", encoding="utf-8") as f:
    cases = json.load(f)

total = 0
for c in cases:
    for r in c["roles"]:
        gender, avatar = detect_gender_and_avatar(r["name"], r["job"])
        assert (gender == "female" and avatar.startswith("female_")) or (
            gender == "male" and avatar.startswith("male_")
        ), f"Mismatch on {r['name']} ({r['job']}): {gender} vs {avatar}"
        r["gender"] = gender
        r["avatar_key"] = avatar
        total += 1

with open(PATH, "w", encoding="utf-8") as f:
    json.dump(cases, f, ensure_ascii=False, indent=2)

print(f"Verified & updated {total} roles across {len(cases)} cases with 0 gender/avatar mismatches!")
