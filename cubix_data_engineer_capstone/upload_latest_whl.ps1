# Configuration
$dbfsPath = "dbfs:/mnt/packages"
$profile = "cubix_live"

# Step 1: Set the distPath based on the environment (GitHub Actions or local)
if ($env:GITHUB_WORKSPACE) {
    # Running in GitHub Actions, use the GitHub workspace path
    $distPath = "$env:GITHUB_WORKSPACE/dist"
} else {
    # Running locally, use the local path
    $distPath = "C:/Users/balog/python_projects/cubix_data_engineer_capstone/dist"
}

# Step 2: Change to the project root and build the wheel using Poetry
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

# Step 3: Clear the DBFS packages folder
Write-Output "Truncating $dbfsPath..."
databricks fs rm -r $dbfsPath --profile $profile
databricks fs mkdirs $dbfsPath --profile $profile
Write-Output "Truncated $dbfsPath."

# Step 4: Find the latest .whl file in the correct dist folder
Write-Output "Finding the latest .whl file in $distPath..."
$latestWhl = Get-ChildItem -Path $distPath -Filter *.whl | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $latestWhl) {
    Write-Output "No .whl files found in $distPath. Exiting."
    exit 1
}
Write-Output "Latest .whl file found: $($latestWhl.FullName)"

# Step 5: Copy the latest .whl file to DBFS
Write-Output "Copying $($latestWhl.FullName) to $dbfsPath..."
databricks fs cp $latestWhl.FullName "$dbfsPath/" --profile $profile --overwrite
if ($LASTEXITCODE -ne 0) {
    Write-Output "Failed to copy the .whl file to DBFS. Exiting."
    exit 1
}
Write-Output "Copied $($latestWhl.FullName) to $dbfsPath."

# Completion message
Write-Output "Latest .whl file built and uploaded to $dbfsPath successfully."
