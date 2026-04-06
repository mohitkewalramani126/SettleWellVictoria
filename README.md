# SettleWell Victoria

A relocation tool for older Victorians thinking about leaving Melbourne for a regional area. Pulls together data on isolation risk, rental affordability, health service access, and community life so retirees can compare areas before they move.

FIT5120 Industry Experience, Monash University - Semester 1, 2026.

## Team (Poplytics)

| Name | Degree | Role |
|------|--------|------|
| Anmol | MIT | Backend API, database, Azure deployment |
| Leticia | MIT | Frontend (Vue 3), dashboard UI, accessibility |
| Shunda | MBIS | UX, personas, wireframes, usability testing |
| Sheng | MDS | ABS Census data pipeline |
| Yash | MDS | Spatial data, SEIFA, aged care, OSM POIs |
| Mohit | MAI | Scoring models (Community Connectedness, Wellbeing Access) |

## Tech stack

- Frontend: Vue 3 + Vite, Leaflet.js (Vercel)
- Backend: Node.js + Express (Azure VM)
- Database: PostgreSQL 16 + PostGIS

## Project structure

```
/
├── frontend/     Vue 3 + Vite application
├── backend/      Node.js + Express REST API
└── docs/         Architecture diagrams, data models, API docs
```

## Getting started

**Backend**

```bash
cd backend
cp .env.example .env
# add your DB credentials to .env
npm install
npm run dev
```

**Frontend**

```bash
cd frontend
npm install
npm run dev
```

## Data sources

ABS Census (G01, G18, G20, VOLWP, HHCD), SEIFA, GEN Aged Care, Crime Statistics Agency Victoria, OpenStreetMap, PTV GTFS, ABS ASGS shapefiles, AIHW rural health data.
