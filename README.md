# Azure Data Platform - Learning Project

End-to-end Azure data platform using the medallion architecture (bronze/silver/gold).

## Architecture

```
┌─────────────┐     ┌─────────────────┐     ┌──────────────────────────────────┐
│  Source Data │────▶│  Landing Zone   │────▶│  ADLS Gen2 (Data Lake)           │
│  (CSV/JSON)  │     │  (Blob Storage) │     │  ┌────────┬────────┬──────────┐  │
└─────────────┘     └─────────────────┘     │  │ Bronze │ Silver │  Gold    │  │
                            │                │  │ (raw)  │(clean) │(business)│  │
                            │                │  └────────┴────────┴──────────┘  │
                     ┌──────▼──────┐         └──────────────────────────────────┘
                     │  Azure Data  │
                     │   Factory    │─── orchestrates ──▶ copy & transform
                     └─────────────┘
                            │
                     ┌──────▼──────┐
                     │  Key Vault   │─── stores secrets & connection strings
                     └─────────────┘
```

## Prerequisites

- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli-windows) installed
- Python 3.9+
- An Azure subscription (free tier works)
- Logged in: `az login`

## Quick Start

```bash
# 1. Deploy everything (infra + sample data upload)
deploy.bat
```

That's it. The script will:
1. Create a resource group `rg-dataplatform-dev`
2. Deploy all Azure resources via Bicep
3. Generate 5,000 sample sales orders
4. Upload them to the landing zone

## What Gets Deployed

| Resource | Purpose |
|----------|---------|
| ADLS Gen2 | Data Lake with bronze/silver/gold containers |
| Blob Storage | Landing zone for raw source files |
| Azure Data Factory | Orchestration (you build the pipelines!) |
| Key Vault | Secret management |

ADF gets a **managed identity** with:
- `Storage Blob Data Contributor` on the Data Lake
- `Storage Blob Data Reader` on Landing Storage
- `Key Vault Secrets User` on Key Vault

## Step 2: Build Your ADF Pipeline (YOUR TASK)

### Goal
Copy `sales_orders.csv` from the **landing zone** → **bronze** container in ADLS Gen2, converting to **Parquet** format.

### Hints

1. **Create Linked Services** (ADF Studio → Manage → Linked Services):
   - `ls_landing_blob` → points to the landing storage account
   - `ls_adls_datalake` → points to the ADLS Gen2 account
   - Use **Managed Identity** auth for both (already configured via RBAC)

2. **Create Datasets**:
   - Source: `ds_landing_csv` → DelimitedText, container=`landing`, file=`sales_orders.csv`
   - Sink: `ds_bronze_parquet` → Parquet, container=`bronze`, folder=`sales/`

3. **Create Pipeline** (`pl_ingest_sales`):
   - Add a **Copy Activity**
   - Source → `ds_landing_csv`
   - Sink → `ds_bronze_parquet` (set sink folder to `sales/{year}/{month}/{day}` using dynamic content for partitioning)
   - Enable **column mapping** (auto-detect works fine for first pass)

4. **Add a Trigger**:
   - Start with **Manual trigger** to test
   - Then try a **Schedule trigger** (daily at 6 AM) or **Storage event trigger** (fires when new file lands)

### Bonus Challenges
- Add a **Validation Activity** before copy to check the file exists
- Add a **Delete Activity** after successful copy to clean landing zone
- Parameterize the pipeline to accept filename dynamically
- Add **logging** to a metadata table

## Project Structure

```
azure-data-platform/
├── infra/
│   ├── main.bicep          # All Azure resources
│   └── main.bicepparam     # Parameters (region, env, project name)
├── data/
│   ├── sales_orders.csv    # Generated sample data
│   └── sales_orders.jsonl  # JSON Lines format (for future streaming)
├── scripts/
│   └── generate_sales_data.py  # Data generator
├── deploy.bat              # One-click deploy
└── README.md
```

## Cleanup

```bash
az group delete --name rg-dataplatform-dev --yes --no-wait
```

## Next Phases

- **Step 3**: Databricks/Synapse Spark notebooks (bronze → silver → gold)
- **Step 4**: Synapse Dedicated SQL Pool with star schema
- **Step 5**: Event Hubs + Stream Analytics for real-time
