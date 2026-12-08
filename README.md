# Punjab Education Bot (n8n + AI + WhatsApp)

An n8n automation that collects **Punjab (Pakistan) education news and Punjab Assembly bill updates** every morning, explains each story in **simple Roman Urdu** using AI, and delivers them to **WhatsApp**, with the original source link.

> Teachers, students and parents often hear about school timings, holidays, transfers and new laws late, and mostly in English. This bot brings the update to their phone, in their language, every morning.

---

## Demo

| WhatsApp message | n8n workflow |
|---|---|
| ![WhatsApp](screenshots/whatsapp.png) | ![Workflow](screenshots/workflow.png) |

---

## Features

- Pulls news on **3 topics**: Punjab school education, higher education, and Punjab Assembly bills
- Uses **Pakistani news sites only** (Dawn, Express Tribune, The News, ProPakistani, ARY, Dunya, Business Recorder), so Indian Punjab stories never get in
- Keeps only stories from the **last 48 hours**
- **Never sends the same story twice** (deduplication across runs)
- Picks the **top 5 newest** stories
- **AI explanation in Roman Urdu** (2-3 lines: what happened, who it affects)
- Every story includes its **source link**
- Delivered to **WhatsApp** through a self-hosted WhatsApp API (WAHA)
- Runs on demand with **Execute workflow**, or **automatically on your own schedule** with a Schedule Trigger (see below)

---

## How it works

```
Manual Trigger (or Schedule Trigger)
   ├─► RSS: School Education ─┐
   ├─► RSS: Higher Education ─┼─► Merge ─► Filter (48h) ─► Remove Duplicates ─► Sort ─► Limit (5)
   └─► RSS: Assembly Bills ───┘
                                                                                          │
WhatsApp ◄─ HTTP Request (WAHA) ◄─ Format Message ◄─ Aggregate ◄─ Add Explanation ◄─ AI (Basic LLM Chain) ◄─ Clean Fields
```

| Node | Purpose |
|---|---|
| Manual Trigger | Starts the workflow when you click **Execute workflow** (swap for a Schedule Trigger to automate) |
| RSS Read (x3) | Fetches news from Google News search feeds limited to Pakistani news sites |
| Merge | Combines the three feeds into one list |
| Filter | Keeps stories from the last 48 hours |
| Remove Duplicates | Skips links already sent in earlier runs |
| Sort + Limit | Newest first, top 5 only |
| Edit Fields (Clean Fields) | Keeps only title, link, snippet, date |
| Basic LLM Chain + Chat Model | Writes a Roman Urdu explanation for each story |
| Edit Fields (Add Explanation) | Joins title + link + AI explanation |
| Aggregate | Turns 5 items into one list |
| Edit Fields (Format Message) | Builds the final WhatsApp message |
| HTTP Request | Sends the message through WAHA |

---

## Tech stack

| Part | Tool | Cost |
|---|---|---|
| Automation | [n8n](https://n8n.io) (self-hosted, Docker) | Free |
| News | Google News RSS (Pakistani sources via `site:` filters) | Free |
| AI | [OpenRouter](https://openrouter.ai) free models (`openrouter/free`); any n8n chat model works | Free |
| WhatsApp | [WAHA](https://github.com/devlikeapro/waha) (self-hosted, Docker) | Free |

---

## Setup

### 1. Requirements
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (with WSL 2 on Windows)
- A free [OpenRouter](https://openrouter.ai) API key (or any LLM supported by n8n)
- A WhatsApp number to link with WAHA (a secondary number is recommended)

### 2. Start n8n
```bash
docker volume create n8n_data
docker run -it --rm --name n8n -p 5678:5678 -e GENERIC_TIMEZONE=Asia/Karachi -e TZ=Asia/Karachi -v n8n_data:/home/node/.n8n docker.n8n.io/n8nio/n8n
```
Open `http://localhost:5678`. (Windows users can double-click `start-n8n.bat`.)

### 3. Start WAHA (WhatsApp API)
```bash
docker volume create waha_sessions
docker run -it --rm --name waha -p 3000:3000 -v waha_sessions:/app/.sessions -e WAHA_API_KEY=YOUR_API_KEY -e WAHA_DASHBOARD_USERNAME=admin -e WAHA_DASHBOARD_PASSWORD=YOUR_PASSWORD devlikeapro/waha
```
Open `http://localhost:3000/dashboard`, start a session, and scan the QR code from WhatsApp > Linked devices.

### 4. Import the workflow
1. In n8n: **Workflows > Import from File** > select `workflow.json`
2. Add your credentials:
   - **LLM** chat model: your API key
   - **HTTP Request** > Header Auth: name `X-Api-Key`, value = your WAHA API key
3. In the **HTTP Request** node, set:
   - `session` = your WAHA session name
   - `chatId` = recipient number in the format `923001234567@c.us`
4. Click **Execute workflow** to test.

### 5. Run it on your own schedule (optional)
The workflow ships with a **Manual Trigger**, so it runs only when you click **Execute workflow**. To make it run by itself, replace it with a **Schedule Trigger** set to whatever timing suits you:

1. Add a **Schedule Trigger** node and choose your rhythm, for example:
   - every day at 8:00 AM
   - every 12 hours
   - weekdays only (use a cron expression such as `0 8 * * 1-5`)
2. Connect it to the three **RSS Read** nodes (you can keep the Manual Trigger for testing).
3. In **Workflow Settings**, set your **Timezone** (for example `Asia/Karachi`).
4. Switch the workflow to **Active** in the top-right corner.

> A schedule only fires while n8n is running. On a local setup, keep your computer, Docker, n8n and WAHA on at the scheduled time.

> n8n reaches WAHA at `http://host.docker.internal:3000` because both run in separate Docker containers.

---

## News feeds

Each RSS Read node uses a Google News search limited to Pakistani news sites and the last 2 days. Example (school education):

```
https://news.google.com/rss/search?q=Punjab+school+education+%28site%3Adawn.com+OR+site%3Atribune.com.pk+OR+site%3Athenews.com.pk+OR+site%3Apropakistani.pk+OR+site%3Aarynews.tv+OR+site%3Adunyanews.tv%29+when%3A2d&hl=en-PK&gl=PK&ceid=PK:en
```

| Part | Meaning |
|---|---|
| `Punjab school education` | Keywords the story must contain |
| `(site:dawn.com OR site:tribune.com.pk OR ...)` | Only these Pakistani news sites |
| `when:2d` | Only the last 2 days |

To cover all of Pakistan instead of Punjab, replace `Punjab` with `Pakistan` in the query.

---

## AI prompt

```
You explain Punjab (Pakistan) education news and legislative updates to ordinary people in simple Roman Urdu.

News title: {{ $json.title }}
Summary: {{ $json.snippet }}

Write a 2-3 line explanation of this news in Roman Urdu (Urdu written in English letters), covering:
- what happened
- who it affects (students, teachers, parents, or the general public)

Rules:
- Use only the information given above. Do not invent dates, numbers or names.
- If the information is too limited, write only: "Tafseel ke liye link dekhein."
- Stay neutral. Do not give political opinions, praise or criticism.
- Write only the explanation, with no heading, no emoji and no English translation.
```

---

## Notes

- Explanations are **AI-generated from headlines** and may be incomplete; every message links the original source.
- WAHA is an **unofficial** WhatsApp API. Use a secondary number and keep message volume low.
- Running locally means the bot only runs while the computer, Docker, n8n and WAHA are on.

---

## What I learned

Triggers and scheduling, items and JSON, expressions, Merge / Filter / Sort / Limit, deduplication across executions, AI nodes (root node + sub-node), prompt writing, paired items, Aggregate, HTTP Request with header auth, running multiple services in Docker, and container-to-host networking.

---

## Author

**Ateeb Qaiser**