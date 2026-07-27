# Spotly

Spotly is a vibe-based place discovery app built with ASP.NET Core 9, Entity Framework Core, PostgreSQL, and PostGIS.

## Prerequisites

- [.NET 9 SDK](https://dotnet.microsoft.com/download/dotnet/9.0)
- [Docker](https://www.docker.com/)

## Getting Started

1. **Start the database:**
   Run the following command to start the PostgreSQL instance with the PostGIS extension:
   ```bash
   docker-compose up -d
   ```

2. **Restore dependencies:**
   ```bash
   dotnet restore
   ```

3. **Apply migrations:**
   Apply the EF Core migrations to create the database schema:
   ```bash
   dotnet ef database update --project Spotly.Infrastructure --startup-project Spotly.Api
   ```

4. **Run the application:**
   ```bash
   dotnet run --project Spotly.Api
   ```

5. **Access the API Documentation:**
   Open a browser and navigate to `http://localhost:5000/swagger` (or the HTTPS port `https://localhost:5001/swagger`) to interact with the API endpoints.

## Features

- **Authentication:** JWT access tokens and refresh tokens.
- **Places:** CRUD operations with duplicate detection using spatial (PostGIS) and similarity (pg_trgm) queries.
