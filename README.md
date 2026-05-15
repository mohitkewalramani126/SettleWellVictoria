# SettleWell Victoria

A relocation tool for older Victorians considering a move from Melbourne to a regional area. Pulls together data on healthcare access, rental affordability, community connectedness, and safety so people can assess an area before committing to a move.

FIT5120 Industry Experience, Monash University, Semester 1, 2026. Team: Poplytics (TP-22).

**Live build:** hosted on Vercel (frontend) + Azure VM (API).
**Access password:** protected - see team for credentials.

---

## Team

| Name | Degree | Role |
|------|--------|------|
| Anmol | MIT | Backend API, PostgreSQL + PostGIS, Azure deployment, CI/CD |
| Leticia | MIT | Frontend (Vue 3), dashboard UI, accessibility |
| Shunda | MBIS | UX, personas, wireframes, usability testing |
| Sheng | MDS | ABS Census data pipeline (G01, G18, G19, G20, G23, G27, G32, G33) |
| Yash | MDS | Spatial data, SEIFA, aged care, OpenStreetMap POIs |
| Mohit | MAI | Community Connectedness Score, Wellbeing Access Score |

---

## Tech stack

| Layer | Technology |
|-------|-----------|
| Frontend | Vue 3 + Vite, Leaflet.js, deployed to Vercel |
| Backend | Node.js + Express REST API, running on Azure VM via pm2 |
| Database | PostgreSQL 16 + PostGIS |
| CI/CD | GitHub Actions, auto-deploys to VM on push to `dev` or `main` |

---

## Project structure

```
/
├── frontend/          Vue 3 + Vite application
│   ├── src/
│   │   ├── components/    AppNavbar, MetricCard, ServiceCard, ScoreBar, PasswordGate
│   │   ├── views/         HomeView, AreaDashboardView, NotFoundView
│   │   ├── stores/        Pinia store (area data)
│   │   ├── services/      API client
│   │   └── router/        Vue Router config
│   ├── public/            favicon.svg, logo.jpeg
│   └── index.html         SEO meta, Open Graph, font preloading
├── backend/
│   ├── src/
│   │   ├── controllers/   areaController (area profile, search)
│   │   ├── routes/        Express route definitions
│   │   ├── db/            Pool config, migration scripts
│   │   └── index.js       Server entry point
│   └── .env.example
├── docs/              Architecture, CI/CD setup, DB fix notes
└── .github/workflows/ deploy-dev.yml, deploy-main.yml
```

---

## Getting started

**Backend**

```bash
cd backend
cp .env.example .env
# Fill in DB_HOST, DB_USER, DB_PASSWORD, DB_NAME, PORT, FRONTEND_URL
npm install
npm run dev
```

**Frontend**

```bash
cd frontend
npm install
npm run dev
```

The frontend proxies all `/api/*` requests through `vercel.json` rewrites to avoid mixed-content errors between HTTPS Vercel and HTTP Azure VM.

---

## Key API endpoints

| Endpoint | Description |
|----------|-------------|
| `GET /api/area/:sa2_code` | Full area profile as JSON, target <300ms |
| `GET /api/search?q=:query` | Postcode/suburb search, returns matching SA2s |

---

## Database schema (Iteration 1)

`sa2_profile`, `health_indicators`, `community_scores`, `affordability_metrics`, `safety_metrics`, `facility_locations`

Community scores are pre-computed via `002_compute_community_scores.sql` using `PERCENT_RANK()` with `::numeric` casts (required because `ROUND(value, precision)` rejects `double precision`).

---

## Data sources

| Source | Used for |
|--------|----------|
| ABS Census 2021 (G01, G18, G20, VOLWP, HHCD) | Population, income, household composition at SA2 |
| SEIFA 2021 | Socio-economic advantage/disadvantage scores |
| AIHW 2024 | Aged care places, home care packages |
| GEN Aged Care | Residential care and home care at LGA level |
| Crime Statistics Agency Victoria | Recorded offence rates by LGA |
| OpenStreetMap | GP clinics, hospitals, pharmacies, community facilities |
| PTV GTFS | Public transport frequency |
| ABS ASGS shapefiles | SA2 and LGA boundary geometries |

---

## Security measures

- Rate limiting (express-rate-limit)
- CORS restricted to Vercel origin only
- Input validation and parameterised SQL queries throughout
- Helmet.js HTTP security headers
- Environment variables only, no secrets in code
- Full security plan maintained in `/docs/`

---

## Deployment

CI/CD runs on push to `dev` (deploys to dev VM process) and `main` (deploys to production VM process) via `appleboy/ssh-action`. The VM runs pm2 with systemd persistence so the API survives reboots. See `docs/cicd-and-db-fixes.md` for full setup steps.
