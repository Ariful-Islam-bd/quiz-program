# Quiz Content Addition Guide

> **Purpose:** নতুন প্রশ্ন কুইজে যোগ করার সম্পূর্ণ workflow  
> **Files Involved:** `mainQuizData.js`, `assortedData.js`, **MongoDB Seeder**  
> **Version:** 2.0.0 (Critical Fix — Seeder step added)  
> **Last Updated:** 2026-11-29

---

## 🚨 প্রথমেই যেটা জানা জরুরি

আপনার project-এ **দুটি সম্পূর্ণ আলাদা content system** আছে। এদের update mechanism **সম্পূর্ণ ভিন্ন**:

| System | Source File | Sync Command | Runtime DB |
|---|---|---|---|
| 🧠 **Quiz** (প্রশ্ন) | `mainQuizData.js` + `assortedData.js` | `node seed/seeder.js -i` | MongoDB `questions` |
| 📚 **Academia** (HTML নোট) | `content/*.html` + `content-metadata.json` | `node scripts/migrate-content.js` | MongoDB `contents` |

**এই গাইডটি শুধু QUIZ system-এর জন্য।** Academia update করতে চাইলে আলাদা গাইড দেখুন।

---

## ⚠️ সবচেয়ে গুরুত্বপূর্ণ Rule — Git Push যথেষ্ট নয়

**অনেকে ভুল করে:** `mainQuizData.js` edit করে → Git push করে → Browser-এ reload দেয় → কিছু দেখে না। তারপর ভাবে কোড কাজ করছে না।

**সত্যিটা:**

```
┌────────────────────────────────────────────────────────────────┐
│  ✅ mainQuizData.js edit (local filesystem)                    │
│        ↓                                                       │
│  ✅ Git commit + push                                          │
│        ↓                                                       │
│  ✅ Render auto-deploy → backend restart                       │
│        ↓                                                       │
│  ✅ backend/mainQuizData.js নতুন data load                     │
│        ↓                                                       │
│  ❌ MongoDB === পুরনো data (শেষ seeder run-এর)                 │
│        ↓                                                       │
│  ❌ API return → 404 / empty / old questions                   │
│        ↓                                                       │
│  ❌ Browser-এ কোনো পরিবর্তন দেখা যায় না                        │
└────────────────────────────────────────────────────────────────┘
```

**সমাধান:** Commit/push-এর **পরে** আবার `seeder.js` চালাতে হবে। শুধু তবেই MongoDB update হবে।

```
┌────────────────────────────────────────────────────────────────┐
│  ✅ mainQuizData.js edit                                       │
│        ↓                                                       │
│  ✅ node seed/seeder.js -i   ← ⚠️ CRITICAL STEP ⚠️             │
│        ↓                                                       │
│  ✅ MongoDB === নতুন data                                      │
│        ↓                                                       │
│  ✅ Git commit + push                                          │
│        ↓                                                       │
│  ✅ Render deploy → backend restart                            │
│        ↓                                                       │
│  ✅ Browser-এ নতুন প্রশ্ন দেখা যায়                              │
└────────────────────────────────────────────────────────────────┘
```

---

## 📋 Overview — ৩টা File/DB-এ কাজ করতে হবে

| # | Target | Purpose | Key Structure |
|---|---|---|---|
| 1 | **`mainQuizData.js`** | Question Content (প্রশ্নের বিস্তারিত) | Array of objects: `{ id, q, options, answer, ... }` |
| 2 | **`assortedData.js`** | Category Index (কোন প্রশ্ন কোন ফিল্টারে) | Nested: Board → Class → Subject → Chapter → Exercise → `[Question IDs]` |
| 3 | **MongoDB `questions`** | Runtime data storage | শুধু seeder দিয়েই sync হয় |

**Critical Rule:** `mainQuizData.js` এবং `assortedData.js`-এ **একই Question ID** থাকতে হবে।

---

## 🎯 সম্পূর্ণ Workflow — ৯টি ধাপ

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 📝 STEP 1: Question ID তৈরি করুন
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**Naming Convention:**

```
<Board><Class><Subject><Chapter><Exercise>_<Type>_q<Number>
```

**Examples:**

```
class9_gmath_ch2_exer2.1_q0301
hsc_ict_ch3_exer3_1_q0325
class9_eng2_ch2_blank_q0221
```

**Sub-questions (Group MCQ):**

```
<Base ID>-sq1
<Base ID>-sq2
```

Example:

```
class9_gmath_ch2_exer2.1_q0301-sq1-sq2
```

**⚠️ Rule:** একটা প্রশ্নের ID **unique** হতে হবে — `mainQuizData.js`-এ duplicate থাকলে seeder fail করবে (MongoDB `unique: true` constraint)।

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 📝 STEP 2: `mainQuizData.js` — Question Content Add
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**File open:**

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0
code mainQuizData.js
```

**Array-এর শেষ `];` খুঁজুন → তার আগে new question object paste করুন।**

#### Template 1 — Single MCQ

```javascript
{
    id: "class9_gmath_ch2_exer2.1_q0301",
    group: false,
    stimulant: "",
    q: "প্রশ্নের লেখা এখানে (MathML বা HTML সহ)",
    type: "MCQ",
    options: ["Option A", "Option B", "Option C", "Option D"],
    answer: [0],              // সঠিক option-এর index (0-based)
    explain: ["ব্যাখ্যা এখানে"],
    marks: 1
},
```

#### Template 2 — Group MCQ (Stimulant সহ)

```javascript
{
    id: "class9_gmath_ch2_exer2.1_q0302",
    group: true,
    stimulant: "উদ্দীপক বা stimulant text/SVG এখানে",
    questions: [
        { subId: "sq1", order: 1, q: "প্রশ্ন ১?", type: "MCQ", options: ["A", "B", "C", "D"], answer: [0], explain: "", marks: 1 },
        { subId: "sq2", order: 2, q: "প্রশ্ন ২?", type: "MCQ", options: ["A", "B", "C", "D"], answer: [2], explain: "", marks: 1 }
    ]
},
```

#### Template 3 — Blank-Type-A (Word Box)

```javascript
{
    id: "class9_eng2_ch2_blank_q0221",
    group: false,
    stimulant: "",
    instruction: "Read the text below and complete it with suitable words given in the box.",
    q: "The text with __Aa__ placeholders...",
    type: "Blank-Type-A",
    options: ["word1", "word2", "word3", "word4", "word5"],
    answer: [0, 1, 2, 3, 4],
    explain: [
        { word: "word1", desc: "Explanation for blank 1" },
        { word: "word2", desc: "Explanation for blank 2" }
    ],
    marks: 5
},
```

#### Template 4 — Blank-Type-B (Preposition)

```javascript
{
    id: "class9_eng2_ch1_blank_q0209",
    group: false,
    stimulant: "",
    instruction: "Read the text below and complete it with prepositions.",
    q: "A student should concentrate ____ his studies...",
    type: "Blank-Type-B",
    answer: ["on", "in", "to", "at", "for"],
    explain: [],
    marks: 5
},
```

#### Template 5 — Sentence Rearranging

```javascript
{
    id: "class9_eng2_ch3_rearrange_q0301",
    group: false,
    stimulant: "",
    q: "Rearrange the following sentences in the correct order.",
    type: "Sentence-Rearranging",
    options: ["Sentence A", "Sentence B", "Sentence C", "Sentence D"],
    answer: [2, 0, 3, 1],       // সঠিক order-এর index
    explain: ["ব্যাখ্যা"],
    marks: 4
},
```

**Save করুন:** `Ctrl + S`

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 📝 STEP 3: `assortedData.js` — Index Entry Add
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**File open:**

```powershell
code assortedData.js
```

**Appropriate hierarchy-তে question ID add করুন।**

#### Example 1 — ৯ম-১০ম গণিত অধ্যায় ২.১-এ নতুন প্রশ্ন

```javascript
"জাতীয় শিক্ষাবোর্ড": {
    "৯ম ও ১০ম শ্রেণি": {
        "সাধারণ গণিত": {
            "অধ্যায় ২ (সেট ও ফাংশন), অনুশীলনী ২.১": {
                "অনুশীলনী ২.১ টেস্ট ১": [
                    "class9_gmath_ch2_exer2.1_q0001",
                    // ... existing
                    "class9_gmath_ch2_exer2.1_q0030",
                    
                    // 🆕 NEW — এখানে add করুন
                    "class9_gmath_ch2_exer2.1_q0301",
                    "class9_gmath_ch2_exer2.1_q0302-sq1-sq2"   // Group MCQ
                ],
            },
        },
    },
},
```

#### Example 2 — সম্পূর্ণ নতুন Exercise যোগ

```javascript
"অধ্যায় ২ (সেট ও ফাংশন), অনুশীলনী ২.১": {
    "অনুশীলনী ২.১ টেস্ট ১": [...existing...],
    // ... existing tests
    
    // 🆕 NEW TEST
    "অনুশীলনী ২.১ টেস্ট ৮": [
        "class9_gmath_ch2_exer2.1_q0301",
        "class9_gmath_ch2_exer2.1_q0302-sq1-sq2",
        "class9_gmath_ch2_exer2.1_q0303",
    ],
},
```

#### ⚠️ Group MCQ-এর জন্য ID format

| Question Type | `assortedData.js`-এ ID |
|---|---|
| Single MCQ | `class9_gmath_ch2_q0301` |
| Group MCQ (2 sub) | `class9_gmath_ch2_q0302-sq1-sq2` |
| Group MCQ (3 sub) | `class9_gmath_ch2_q0302-sq1-sq2-sq3` |

**Seeder `-sqN` suffix strip করে base ID বের করে MongoDB-তে মেলায়।** তাই group-এর ক্ষেত্রে **সব sub-questions** এর suffix একসাথে দিতে হয়।

**Save করুন:** `Ctrl + S`

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 🔍 STEP 4: Syntax Verify (Local)
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**PowerShell-এ syntax check:**

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0

node -c mainQuizData.js
node -c assortedData.js
```

**Expected output:** কিছুই দেখাবে না (silent success)।

**⚠️ Error আসলে:**

```
SyntaxError: Unexpected token ...
```

→ Missing comma, bracket mismatch, quote mismatch। Line number দেখে manually check করুন।

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 🧪 STEP 5: Data Load Verification
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0

# Test 1: assortedData.js load হয় কিনা
node -e "const {ASSORTED_QUIZ_INDEX}=require('./assortedData.js'); console.log('✅ Boards:', Object.keys(ASSORTED_QUIZ_INDEX).length)"

# Test 2: mainQuizData.js load হয় কিনা
node -e "const {MAIN_QUIZ_DATA_MAP}=require('./mainQuizData.js'); console.log('✅ Questions:', MAIN_QUIZ_DATA_MAP.length)"

# Test 3: Specific new question আছে কিনা (ID replace করুন)
node -e "const {MAIN_QUIZ_DATA_MAP}=require('./mainQuizData.js'); const q=MAIN_QUIZ_DATA_MAP.find(x=>x.id==='class9_gmath_ch2_exer2.1_q0301'); console.log(q ? '✅ Found: ' + q.q.substring(0,50) : '❌ NOT found')"
```

**Expected:**

```
✅ Boards: 2
✅ Questions: XXX
✅ Found: প্রশ্নের লেখা এখানে...
```

**`❌ NOT found` আসলে:**
- ID mismatch check করুন (`mainQuizData.js`-এ exact ID)
- Syntax error থাকতে পারে
- Comma/quote verify করুন

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### ⚠️⚠️⚠️ STEP 6: MongoDB Seeder (CRITICAL)
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**এই ধাপটি সবচেয়ে গুরুত্বপূর্ণ এবং সবচেয়ে বেশি missed হয়।**

#### 6.1 — `.env`-এ Atlas URI confirm করুন

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0
Select-String -Path ".env" -Pattern "^MONGO_URI"
```

**Expected:**

```
MONGO_URI=mongodb+srv://username:password@cluster0.xxxxx.mongodb.net/quiz_program?...
```

| URI শুরু | Meaning | Action |
|---|---|---|
| `mongodb+srv://` | ✅ Atlas (production DB) | এগিয়ে যান |
| `mongodb://localhost:` | ⚠️ Local DB | শুধু local test-এ কাজ করবে, production update হবে না |

#### 6.2 — Seeder চালান

**Option A (সহজ):** Root directory থেকে

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0

# .env থেকে MONGO_URI নিয়ে seeder-এ pass করুন
cd backend
$env:MONGO_URI = (Select-String -Path ..\.env -Pattern "^MONGO_URI=(.+)$").Matches.Groups[1].Value.Trim()
node seed\seeder.js -i
```

**Option B (Recommended — path fix করুন আগে):**

`backend/seed/seeder.js`-এ line খুঁজুন:

```javascript
dotenv.config({ path: './.env' });   // ❌ Fragile
```

**পরিবর্তন করুন:**

```javascript
const path = require('path');
dotenv.config({ path: path.resolve(__dirname, '../../.env') });   // ✅ Fixed
```

**তারপর যেকোনো directory থেকে:**

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0
node backend\seed\seeder.js -i
```

#### 6.3 — Expected output

```
MongoDB Connected for Seeding...
🗑️  Cleared existing questions.
--- Success: Data successfully imported to MongoDB! ---
📊 Total questions: XXX
📊 Questions with multiple categories: YYY
```

#### ⚠️ Seeder সম্পর্কে যা জানা জরুরি

| Fact | Implication |
|---|---|
| `Question.deleteMany()` — সব মুছে ফেলে | MongoDB-র সব প্রশ্ন হারাবে → শুধু `mainQuizData.js` থেকে নতুন করে আসবে |
| `Question.insertMany()` — সব আবার insert করে | প্রতি seeder run-এ পুরো collection rewrite |
| **Destructive** | যদি কেউ MongoDB-তে directly edit করে, seeder মুছে দেবে |
| **Idempotent** | একই `mainQuizData.js` দিয়ে 100 বার চালালেও same result |

**এই মুহূর্তে:** শুধু `mainQuizData.js` + `assortedData.js` আপনার source of truth। Seeder destructive হলেও safe কারণ admin panel থেকে কেউ MongoDB-তে directly প্রশ্ন edit করে না।

#### 6.4 — Error handling

| Error | Cause | Fix |
|---|---|---|
| `MONGO_URI not set` | `.env` missing বা path ভুল | `.env` root-এ আছে verify করুন |
| `bad auth` | Atlas password ভুল | `.env`-এ password update |
| `ECONNREFUSED 127.0.0.1` | URI local, MongoDB service off | `.env`-এ Atlas URI দিন |
| `MongooseServerSelectionError` | Network/firewall | Atlas → Network Access → `0.0.0.0/0` |
| `Duplicate key error` | `mainQuizData.js`-এ duplicate ID | ID unique করুন |

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 🚀 STEP 7: Local Frontend Test
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**Terminal #1 — Backend:**

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0
npm run dev
```

**Backend restart হলে seeder-এর নতুন data load হবে** — কারণ `quizController.js` module-এর top-এ `require('../../assortedData')` একবার load হয়।

**Terminal #2 — Frontend:**

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0
npx http-server frontend -p 3000 -c-1
```

**Browser Test:**

1. **Incognito window** খুলুন (`Ctrl + Shift + N`)
2. `http://localhost:3000`
3. Navigate: Quiz → Board → Class → Subject → Chapter → Exercise
4. **Verify:** নতুন প্রশ্নগুলো load হচ্ছে কিনা
5. নতুন exercise select করলে সঠিক questions আসছে কিনা

**⚠️ Backend restart ছাড়া local test-এ stale data আসবে** — কারণ `assortedData` module cache-এ থাকে।

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### 📤 STEP 8: Git Commit + Push
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**Terminal #3 (নতুন window):**

```powershell
cd D:\complete_quiz_for-Hosting_ver-2-0-0

# Status check
git status

# Stage files
git add mainQuizData.js assortedData.js

# Commit
git commit -m "feat(quiz): Add new questions for [subject/chapter]

- Added X new questions to class9_gmath_ch2_exer2.1
- Added new test: অনুশীলনী ২.১ টেস্ট ৮
- Ran seeder — MongoDB synced"

# Push
git push origin main
```

**Expected:**

```
Enumerating objects: X, done.
...
To https://github.com/Ariful-Islam-bd/quiz-program.git
   XXXXXXX..XXXXXXX  main -> main
```

---

### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
### ☁️ STEP 9: Production Verify
### ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

**⚠️ Deploy timing:**
- **Cloudflare (frontend):** ~14s auto-deploy
- **Render (backend):** ~2 min auto-deploy

**Wait 60-120 seconds, তারপর:**

```powershell
# Health check
Invoke-RestMethod "https://quiz-program.onrender.com/api/v1/health" | ConvertTo-Json

# Categories — নতুন filter আসছে?
Invoke-RestMethod "https://quiz-program.onrender.com/api/v1/categories" | ConvertTo-Json -Depth 3

# Specific filter with new data
Invoke-RestMethod "https://quiz-program.onrender.com/api/v1/quizzes/filter?board=জাতীয়+শিক্ষাবোর্ড&className=৯ম+ও+১০ম+শ্রেণি&subject=সাধারণ+গণিত&chapter=অধ্যায়+২+(সেট+ও+ফাংশন),+অনুশীলনী+২.১&exercise=অনুশীলনী+২.১+টেস্ট+৮" | ConvertTo-Json -Depth 3
```

**Browser Production Test:**

1. **Incognito window**
2. `https://school-college.pages.dev`
3. Quiz → filter select
4. নতুন প্রশ্ন visible?

---

## 📋 Complete Command Sequence — একনজরে

```powershell
# ═══════════════════════════════════════════════════════
# ⚠️ START: File Edit Complete করার পরে
# ═══════════════════════════════════════════════════════

# 1️⃣ Navigate
cd D:\complete_quiz_for-Hosting_ver-2-0-0

# 2️⃣ Syntax check
node -c mainQuizData.js
node -c assortedData.js

# 3️⃣ Data verify
node -e "const {ASSORTED_QUIZ_INDEX}=require('./assortedData.js'); console.log('Boards:', Object.keys(ASSORTED_QUIZ_INDEX).length)"
node -e "const {MAIN_QUIZ_DATA_MAP}=require('./mainQuizData.js'); console.log('Questions:', MAIN_QUIZ_DATA_MAP.length)"

# 4️⃣ ⚠️⚠️⚠️ SEEDER — MUST RUN ⚠️⚠️⚠️
cd backend
$env:MONGO_URI = (Select-String -Path ..\.env -Pattern "^MONGO_URI=(.+)$").Matches.Groups[1].Value.Trim()
node seed\seeder.js -i
cd ..

# 5️⃣ Local test — Terminal #1
npm run dev
# (চালু রাখুন)

# 6️⃣ Local test — Terminal #2 (frontend)
npx http-server frontend -p 3000 -c-1
# → http://localhost:3000 (Incognito)
# → Quiz → verify new questions load

# 7️⃣ Git — Terminal #3
git status
git add mainQuizData.js assortedData.js
git commit -m "feat(quiz): Add new questions"
git push origin main

# 8️⃣ Verify production (~2 min wait)
Invoke-RestMethod "https://quiz-program.onrender.com/api/v1/health" | ConvertTo-Json
# → https://school-college.pages.dev (Incognito test)

# ═══════════════════════════════════════════════════════
# ✅ DONE
# ═══════════════════════════════════════════════════════
```

---

## ⚠️ Common Issues & Fixes

### Issue 1 — `node -c` Syntax Error

**Cause:** Missing comma, bracket mismatch, quote mismatch

**Fix:**

```powershell
# Error-এ line number আছে → সেখানে যান
code mainQuizData.js
# Line X-এ comma/quote verify করুন
```

---

### Issue 2 — `❌ Question NOT found`

**Cause:** ID mismatch between `assortedData.js` and `mainQuizData.js`

**Fix:**

```powershell
# 1. assortedData-তে যেই ID আছে
node -e "const {ASSORTED_QUIZ_INDEX}=require('./assortedData.js'); const ids=ASSORTED_QUIZ_INDEX['জাতীয় শিক্ষাবোর্ড']['৯ম ও ১০ম শ্রেণি']['সাধারণ গণিত']['অধ্যায় ২ (সেট ও ফাংশন), অনুশীলনী ২.১']['অনুশীলনী ২.১ টেস্ট ৮']; console.log(ids)"

# 2. mainQuizData-তে exact ID check
node -e "const {MAIN_QUIZ_DATA_MAP}=require('./mainQuizData.js'); const ids=MAIN_QUIZ_DATA_MAP.filter(q=>q.id.includes('q0301')).map(q=>q.id); console.log(ids)"

# 3. Compare → mismatch পেলে দুটো file-এ fix করুন
```

---

### Issue 3 — Browser Shows Old Data (সবচেয়ে সাধারণ)

**Cause:** Seeder চালানো হয়নি অথবা browser cache

**Fix:**

```powershell
# 1. Seeder চালান (আবার)
cd backend
$env:MONGO_URI = (Select-String -Path ..\.env -Pattern "^MONGO_URI=(.+)$").Matches.Groups[1].Value.Trim()
node seed\seeder.js -i

# 2. Backend restart (Terminal #1 — Ctrl+C → npm run dev)
# 3. Browser: Ctrl+Shift+R (hard reload) বা Incognito
```

---

### Issue 4 — Production-এ নতুন প্রশ্ন নেই (local-এ আছে)

**Cause:** Local MongoDB update হয়েছে, Atlas update হয়নি

**Fix:**

```powershell
# Local .env-এ Atlas URI আছে কিনা check
Select-String -Path ".env" -Pattern "^MONGO_URI"

# mongodb+srv:// হলে → Atlas-এ seeder চালাচ্ছেন
# mongodb://localhost: হলে → local-এ চালাচ্ছেন (⚠️ production-এ যাবে না)
```

**Production-এ sync করতে:** Atlas URI দিয়ে seeder চালান।

---

### Issue 5 — Render Deploy Failed

**Cause:** Syntax error (backend)

**Fix:**

```powershell
# Local debug
node -c mainQuizData.js
node -c assortedData.js

# Render dashboard logs
# https://dashboard.render.com → Logs → deploy failed reason
```

---

### Issue 6 — Question Shows But Blank

**Cause:** `q` field empty, বা MathML render issue

**Fix:**

```powershell
# Verify q field
node -e "const {MAIN_QUIZ_DATA_MAP}=require('./mainQuizData.js'); const q=MAIN_QUIZ_DATA_MAP.find(x=>x.id==='YOUR_QUESTION_ID'); console.log('q:', q?.q); console.log('options:', q?.options); console.log('answer:', q?.answer);"
```

---

## 📊 Quick Reference — Question Types

| Type | Group? | Required Fields |
|---|---|---|
| `MCQ` | false | `id, q, type, options, answer, explain, marks` |
| Group MCQ | true | `id, stimulant, questions[]` (each: `subId, order, q, type, options, answer, marks`) |
| `Blank-Type-A` | false | `id, instruction, q, type, options, answer, explain, marks` |
| `Blank-Type-B` | false | `id, instruction, q, type, answer, explain, marks` |
| `Sentence-Rearranging` | false | `id, q, type, options, answer, explain, marks` |

---

## 🎯 Best Practices

### ✅ DO

- ✅ একবারে ১০-২০টা প্রশ্ন add করুন (bulk efficient)
- ✅ Same exercise-এ সব প্রশ্ন রাখুন
- ✅ ID suffix follow করুন (`q0301`, `q0302`, ইত্যাদি)
- ✅ Sub-question IDs স্পষ্ট রাখুন (`-sq1-sq2`)
- ✅ Commit-এ description দিন (কোন chapter-এ কী যোগ হয়েছে)
- ✅ **Seeder চালানোর পরে** Git push করুন
- ✅ Seeder output-এ question count দেখুন — expected number আসছে কিনা

### ❌ DON'T

- ❌ একবারে একটা প্রশ্ন (10 commits unnecessary)
- ❌ Duplicate ID (`unique: true` constraint fail করবে)
- ❌ Missing comma between objects
- ❌ Backend restart ছাড়া local test
- ❌ Seeder না চালিয়ে production test
- ❌ `mongodb://localhost:` URI দিয়ে production seeder চালানো

---

## 🚀 Quick Test Script (Optional)

`scripts/test-quiz-data.js` তৈরি করে রাখুন:

```javascript
// scripts/test-quiz-data.js
const { ASSORTED_QUIZ_INDEX } = require('../assortedData.js');
const { MAIN_QUIZ_DATA_MAP } = require('../mainQuizData.js');

console.log('═══════════════════════════════════════');
console.log('📊 Quiz Data Verification');
console.log('═══════════════════════════════════════');

console.log('Assorted boards:', Object.keys(ASSORTED_QUIZ_INDEX).length);
console.log('Quiz questions:', MAIN_QUIZ_DATA_MAP.length);

// Check all IDs in assorted exist in mainQuizData
const mainIds = new Set(MAIN_QUIZ_DATA_MAP.map(q => q.id));
const groupMainIds = new Set();
MAIN_QUIZ_DATA_MAP.forEach(q => {
    if (q.group && q.questions) {
        q.questions.forEach(sq => {
            groupMainIds.add(`${q.id}-${sq.subId}`);
        });
    }
});
const allMainIds = new Set([...mainIds, ...groupMainIds]);

let orphans = 0;
function checkHierarchy(obj, path = '') {
    for (const key in obj) {
        const val = obj[key];
        if (Array.isArray(val)) {
            val.forEach(id => {
                if (!allMainIds.has(id)) {
                    console.log(`❌ ORPHAN: ${path}/${key} → ${id}`);
                    orphans++;
                }
            });
        } else if (typeof val === 'object') {
            checkHierarchy(val, `${path}/${key}`);
        }
    }
}
checkHierarchy(ASSORTED_QUIZ_INDEX);

console.log('═══════════════════════════════════════');
console.log(orphans === 0 ? '✅ All IDs match!' : `❌ ${orphans} orphan IDs found`);
console.log('═══════════════════════════════════════');
```

**Run:**

```powershell
node scripts/test-quiz-data.js
```

**Expected output:**

```
Assorted boards: 2
Quiz questions: 350
✅ All IDs match!
```

**Orphan পাওয়া মানে:** `assortedData.js`-এ এমন ID আছে যার content `mainQuizData.js`-এ নেই → user click করলে 404।

---

## 🩺 Sanity Check Script — Seeder-এর পরে (Recommended)

`scripts/verify-mongodb-sync.js` তৈরি করুন:

```javascript
// scripts/verify-mongodb-sync.js
const mongoose = require('mongoose');
const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../.env') });

const Question = require('../backend/models/Question');
const { MAIN_QUIZ_DATA_MAP } = require('../mainQuizData.js');

(async () => {
    try {
        await mongoose.connect(process.env.MONGO_URI);
        console.log('✅ Connected to MongoDB');

        const mongoCount = await Question.countDocuments();
        console.log(`📊 MongoDB questions: ${mongoCount}`);
        console.log(`📊 mainQuizData questions: ${MAIN_QUIZ_DATA_MAP.length}`);

        if (mongoCount === MAIN_QUIZ_DATA_MAP.length) {
            console.log('✅ In sync!');
        } else {
            console.log(`⚠️ OUT OF SYNC — run seeder`);
        }

        // Sample check
        const sample = await Question.findOne({ id: MAIN_QUIZ_DATA_MAP[0].id });
        console.log(`✅ Sample found: ${sample ? 'YES' : 'NO'}`);

        await mongoose.disconnect();
    } catch (err) {
        console.error('❌ Error:', err.message);
        process.exit(1);
    }
})();
```

**Run after seeder:**

```powershell
node scripts/verify-mongodb-sync.js
```

---

## 📝 Report Format — কাজ শেষ হলে

```
✅ Files modified: mainQuizData.js, assortedData.js
✅ Syntax check: Pass
✅ Data verify: Pass (XXX questions loaded)
✅ Seeder: Pass (MongoDB synced, XXX questions)
✅ Local test: Pass (questions load)
✅ Git commit: XXXXXXX
✅ Git push: Success
✅ Cloudflare deploy: Success
✅ Render deploy: Success
✅ Production verify: Pass (new questions visible)
```

---

## 📚 Related Guides

| Guide | Purpose |
|---|---|
| `docs/quiz-content-addition-guide.md` | এই ফাইল — Quiz প্রশ্ন যোগ করা |
| `docs/content-management.md` | Academia HTML content management |
| `docs/SESSION-HANDOFF-*.md` | Development session notes |

---

## 📞 Support

**Bug পেলে:**
1. Browser console-এ error check করুন
2. Backend terminal-এ log check করুন
3. `node scripts/test-quiz-data.js` চালান
4. Git history দেখুন — কী change হয়েছিল

**Document Version:** 2.0.0  
**Last Updated:** 2026-11-29  
**Maintainer:** Ariful Islam