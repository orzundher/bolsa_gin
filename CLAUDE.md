# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run in development
go run main.go

# Build
go build -o bolsa_gin.exe

# Download dependencies
go mod download
```

The server starts on `http://localhost:8080` by default (override with `PORT` env var).

**Note:** The SQL Server driver is pure Go; no C compiler is required.

## Architecture

**Bolsa Gin** is a Spanish-language stock portfolio dashboard. It tracks buy/sell transactions, calculates Weighted Average Cost (WAC), and shows portfolio performance metrics.

### Structure

- **`main.go`** (~2,900 lines) — single-file monolith: all GORM models, Gin routes, and business logic live here
- **`notes_model.go`** — `Note` and `TickerNote` models
- **`templates/`** — 10 server-rendered Go HTML templates (header.html is a partial included by all pages; login.html is the authentication page)
- **`static/`** — CSS, vanilla JS, and images; Tailwind + Flowbite via CDN

### Key data models

| Model | Purpose |
|---|---|
| `Ticker` | Stock symbol, current price, group, Yahoo Finance ticker |
| `Investment` | Buy transaction (date, shares, price, operation cost) |
| `Sale` | Sell transaction (date, shares, price) |
| `PriceHistory` | Historical price snapshots grouped by `SnapshotID` |
| `TickerGroup` | Category labels for tickers |
| `Note` / `TickerNote` | User annotations |

### Core calculation: `getInvestmentData()`

This is the central function. For each ticker it computes:
- **WAC** (Weighted Average Cost) — average cost per share across all buys
- **Performance %** — `((currentPrice - WAC) / WAC) * 100`
- **Profit/Loss** — `(currentPrice - WAC) * shares`

### External dependency: price service

Price updates call a **separate microservice** at `http://localhost:3010`:
- `GET /precio/{ticker}` — single price lookup
- `POST /precios` — batch update

This service is **not** part of this repo. Routes `/api/fetch-price/:yahoo_ticker` and the batch update on `/precios` will fail if it is not running.

## Environment

Requires a `.env` file (not committed):

```
DB_SERVER=revilla-data.database.windows.net
DB_PORT=1433
DB_NAME=inversiones
DB_USER=azuresql@revilla-data
DB_PASSWORD=change-me
PORT=8080
AUTH_USER=admin
AUTH_PASSWORD=change-me
AUTH_SECRET=a-long-random-secret-for-cookie-signing
```

- `AUTH_USER` / `AUTH_PASSWORD`: credenciales para iniciar sesión en la interfaz web y para autenticación Basic Auth en endpoints `/api/*`.
- `AUTH_SECRET`: clave usada para firmar las cookies de sesión. Genera un valor aleatorio largo en producción.

Database is Azure SQL Server (`gorm.io/driver/sqlserver`, pure Go, no C compiler needed). DSN is built from the `DB_*` vars.

## Database migrations

There is no automatic migration system. The app does not create or alter the schema on startup; schema changes are applied manually (SQL run directly against the Azure SQL database).

## API specification

`openapi.yaml` contains a complete OpenAPI 3.0.3 spec for all 38 endpoints. Use it as the source of truth for route contracts when adding or changing endpoints.
