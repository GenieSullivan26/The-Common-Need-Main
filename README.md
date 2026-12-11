# The Common Need — Standalone Rails 8 Federated Mutual Aid PWA

A lean, zero-Redis, offline-first **Ruby on Rails 8 Progressive Web App** uniting all 5 community roles (`Member`, `Volunteer Courier`, `Partner Non-Profit`, `Local Node Admin`, and `Central Hub Federation`) on a single **PostgreSQL + PostGIS** server.

## Architecture Highlights
- **Single Rails 8.0 Monolith:** All domain models, queries, services, policies, presenters, controllers, and views live in standard `app/`, `db/`, `config/`, and `spec/` directories (fully decoupled from Decidim).
- **Zero-Redis Backend Ops:** PostgreSQL + PostGIS (`activerecord-postgis-adapter`, `rgeo`) powers spatial hub lookup (`ST_DWithin` / `ST_Distance`), **Solid Queue** (`RecalculateRouteEtaJob`, `SyncFederatedNodesJob`), **Solid Cable** (`DeliveryWindowChannel`), and **Solid Cache**.
- **Asset Pipeline & Server:** Propshaft + Importmap + `dartsass-rails` (compiling `app/assets/stylesheets/common_need_pwa.scss` verbatim with zero external CSS frameworks), served by **Puma + Thruster** with `/up` health check.
- **Auth & Authorization:** Rails 8 built-in authentication (`User`, `Session`, `has_secure_password`, `Current.user`), **Pundit** policies enforced across all controllers, and a `partner_organizations` verification workflow (`pending`, `verified`, `suspended`).
- **Back-Office Operations:** `mission_control-jobs` mounted at `/admin/jobs` (restricted to `local_node_admin` / `federation_admin`).
- **Native Rails 8 PWA:** `/manifest` (`/manifest.json`) and `/service-worker` (`/service-worker.js`) rendered from `app/views/pwa/`.

## Quick Start
```bash
bin/setup
bundle exec thrust ./bin/rails server
```

## Running Tests
```bash
bundle exec rspec
```
