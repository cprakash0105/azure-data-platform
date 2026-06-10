@echo off
REM ============================================================================
REM Azure Data Platform - Deploy Infrastructure & Upload Sample Data
REM Prerequisites: Azure CLI installed and logged in (az login)
REM ============================================================================

set RG_NAME=rg-dataplatform-dev
set LOCATION=uksouth

echo.
echo ====================================================
echo  Step 1: Create Resource Group
echo ====================================================
az group create --name %RG_NAME% --location %LOCATION%

echo.
echo ====================================================
echo  Step 2: Deploy Bicep Template
echo ====================================================
az deployment group create ^
  --resource-group %RG_NAME% ^
  --template-file infra\main.bicep ^
  --parameters infra\main.bicepparam ^
  --output table

echo.
echo ====================================================
echo  Step 3: Generate Sample Data
echo ====================================================
cd scripts
python generate_sales_data.py
cd ..

echo.
echo ====================================================
echo  Step 4: Upload Sample Data to Landing Zone
echo ====================================================
REM Get the landing storage account name from deployment output
for /f "tokens=*" %%i in ('az deployment group show --resource-group %RG_NAME% --name main --query "properties.outputs.landingStorageAccountName.value" -o tsv') do set LANDING_ACCOUNT=%%i

echo Uploading to storage account: %LANDING_ACCOUNT%

az storage blob upload-batch ^
  --account-name %LANDING_ACCOUNT% ^
  --destination landing ^
  --source data ^
  --auth-mode login ^
  --overwrite

echo.
echo ====================================================
echo  DONE! Infrastructure deployed and data uploaded.
echo ====================================================
echo.
echo  Next steps (for YOU to build in ADF):
echo  1. Go to Azure Portal ^> Data Factory ^> Launch Studio
echo  2. Create Linked Services:
echo     - Landing Storage (source)
echo     - ADLS Gen2 Data Lake (sink)
echo  3. Create Datasets:
echo     - Source: CSV in landing/sales_orders.csv
echo     - Sink: Parquet in bronze/sales/
echo  4. Create a Pipeline:
echo     - Copy Activity: landing CSV -^> bronze Parquet
echo     - Add a trigger (schedule or tumbling window)
echo.
echo  Resources created:
echo    - Data Lake (ADLS Gen2) with bronze/silver/gold containers
echo    - Landing Storage with sample data
echo    - Azure Data Factory (with managed identity)
echo    - Key Vault for secrets
echo.
pause
