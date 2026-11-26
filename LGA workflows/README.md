# Lead Radar

An n8n pipeline that watches job and freelance platforms for companies that need automation work, scores each listing with an open-weight LLM, stores the results, and emails the best leads.

**Status:** working prototype. Two sources are live; more are planned.


## Architecture

flowchart LR
    A[Schedule<br/>every hour] --> B[Fetch<br/>RemoteOK]
    A --> C[Fetch<br/>Freelancer.com]
    B --> D[Normalize]
    C --> E[Normalize]
    D --> F[Merge]
    E --> F
    F --> G[Age + checkpoint<br/>filter]
    G --> H[Qualify<br/>LLM score]
    H --> I[Parse JSON]
    I --> J[(Supabase<br/>Postgres)]
    J --> K{Score >= 70?}
    K -- yes --> L[Email alert]

    X[Any node fails] --> Y[Error workflow]
    Y --> Z[(failed_items)]
    Y --> W[Email alert]
```

## Stack

| Layer | Tool |
|---|---|
| Orchestration | n8n |
| Database | Supabase (Postgres) |
| LLM | `openai/gpt-oss-120b` on Groq |
| Email | Resend |
| Sources | RemoteOK and Freelancer.com public APIs |

## Setup

1. Create a Supabase project and run `db/schema.sql` in the SQL Editor.
2. Run n8n (for example `docker run -p 5678:5678 n8nio/n8n`) and open `http://localhost:5678`.
3. Import both files from `workflows/`.
4. Create three credentials in n8n:
   - **Postgres**: Supabase transaction pooler (port 6543, SSL on)
   - **Header Auth** for Groq: `Authorization: Bearer <key>`
   - **Header Auth** for Resend: `Authorization: Bearer <key>`
5. Replace the `YOUR_EMAIL_HERE` placeholders.
6. In the main pipeline: **Settings -> Error Workflow -> Lead Gen - Error Workflow**.
7. Run once manually, then switch the workflow to **Active**.

## Data sources and attribution

- RemoteOK: its terms require linking back and crediting RemoteOK as the source wherever listings are shown.
- Freelancer.com: read through its public project API; check its terms before any commercial use.

## Notes from building it

- Groq retired the original model mid-build, so the model name is the first thing to check when scoring fails.
- Supabase free projects pause after 7 quiet days, so a daily heartbeat write keeps the database awake.

## Roadmap

- [x] Ingest, normalize, recency filter
- [x] LLM scoring with structured JSON output
- [x] Storage with deduplication
- [x] Email alerts and error workflow
- [x] Second source (Freelancer.com)