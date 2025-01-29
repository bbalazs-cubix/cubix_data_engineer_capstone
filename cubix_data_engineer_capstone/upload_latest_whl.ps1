# Configuration
$dbfsPath = "dbfs:/mnt/packages"
$distPath = ""

# Detect if running in GitHub Actions and set the appropriate paths and profiles
if ($env:GITHUB_WORKSPACE) {
    # Running in GitHub Actions, set the distPath and use environment variables for Databricks authentication
    $distPath = "$env:GITHUB_WORKSPACE/dist"
    $databricksHost = $env:DATABRICKS_HOST
    $databricksToken = $env:DATABRICKS_TOKEN
} else {
    # Running locally, set the local distPath and profile for local use
    $distPath = "C:/Users/balog/python_projects/cubix_data_engineer_capstone/dist"
    $profile = "cubix_live"  # The profile you use locally with `databricks configure`
}

# Step 1: Change to the project root and build the wheel using Poetry
Write-Output "Changing to the project root directory..."
if ($env:GITHUB_WORKSPACE) {
    # If running in GitHub Actions, use the workspace path
    Set-Location -Path $env:GITHUB_WORKSPACE
} else {
    # If running locally, use the local project path
    Set-Location -Path "C:/Users/balog/python_projects/cubix_data_engineer_capstone"
}

Write-Output "Building wheel using Poetry..."
poetry build -f wheel
if ($LASTEXITCODE -ne 0) {
    Write-Output "Failed to build the wheel. Exiting."
    exit 1
}
Write-Output "Wheel build complete."

# Step 2: Clear the DBFS packages folder
Write-Output "Truncating $dbfsPath..."
if ($env:GITHUB_WORKSPACE) {
    # In GitHub Actions, authenticate using environment variables
    databricks fs rm -r $dbfsPath --host $databricksHost --token $databricksToken
    databricks fs mkdirs $dbfsPath --host $databricksHost --token $databricksToken
} else {
    # In local mode, use the profile
    databricks fs rm -r $dbfsPath --profile $profile
    databricks fs mkdirs $dbfsPath --profile $profile
}
Write-Output "Truncated $dbfsPath."

# Step 3: Find the latest .whl file in the correct dist folder
Write-Output "Finding the latest .whl file in $distPath..."
$latestWhl = Get-ChildItem -Path $distPath -Filter *.whl | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $latestWhl) {
    Write-Output "No .whl files found in $distPath. Exiting."
    exit 1
}
Write-Output "Latest .whl file found: $($latestWhl.FullName)"

# Step 4: Copy the latest .whl file to DBFS
Write-Output "Copying $($latestWhl.FullName) to $dbfsPath..."
if ($env:GITHUB_WORKSPACE) {
    # In GitHub Actions, authenticate using environment variables
    databricks fs cp $latestWhl.FullName "$dbfsPath/" --host $databricksHost --token $databricksToken --overwrite
} else {
    # In local mode, use the profile
    databricks fs cp $latestWhl.FullName "$dbfsPath/" --profile $profile --overwrite
}
Write-Output "Copied $($latestWhl.FullName) to $dbfsPath."

# Completion message
Write-Output "Latest .whl file built and uploaded to $dbfsPath successfully."
