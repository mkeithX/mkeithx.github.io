$ErrorActionPreference = "Stop"

$packageName = "Microsoft.M365Companions"
$packageFamily = "Microsoft.M365Companions_8wekyb3d8bbwe"

$xpdInventoryKey =
"HKLM:\SOFTWARE\Microsoft\XPD\Inventory\$packageFamily"

try {
    Write-Output "Starting Microsoft 365 Companion Apps removal."

    # Remove provisioning to prevent registration for new users.
    $provisionedPackages = @(
        Get-AppxProvisionedPackage -Online -ErrorAction Stop |
        Where-Object DisplayName -eq $packageName |
        Sort-Object PackageName -Unique
    )

    if ($provisionedPackages.Count -eq 0) {
        Write-Output "No Companion provisioning was found."
    }

    foreach ($package in $provisionedPackages) {
        Write-Output "Removing provisioned package: $($package.PackageName)"

        Remove-AppxProvisionedPackage `
            -Online `
            -PackageName $package.PackageName `
            -AllUsers `
            -ErrorAction Stop |
        Out-Null
    }

    # Remove registrations for existing users.
    $installedPackages = @(
        Get-AppxPackage `
            -AllUsers `
            -Name $packageName `
            -PackageTypeFilter Main `
            -ErrorAction Stop |
        Sort-Object PackageFullName -Unique
    )

    if ($installedPackages.Count -eq 0) {
        Write-Output "No existing Companion registrations were found."
    }

    foreach ($package in $installedPackages) {
        Write-Output "Removing installed package: $($package.PackageFullName)"

        Remove-AppxPackage `
            -Package $package.PackageFullName `
            -AllUsers `
            -ErrorAction Stop
    }

    # Verify existing-user registrations are absent.
    $remainingInstalled = @(
        Get-AppxPackage `
            -AllUsers `
            -Name $packageName `
            -PackageTypeFilter Main `
            -ErrorAction Stop
    )

    if ($remainingInstalled.Count -gt 0) {
        $names = $remainingInstalled.PackageFullName -join ", "
        throw "Packages remain registered: $names"
    }

    Write-Output "Verified that no Companion registrations remain."

    # Verify future-user provisioning is absent.
    $remainingProvisioned = @(
        Get-AppxProvisionedPackage -Online -ErrorAction Stop |
        Where-Object DisplayName -eq $packageName
    )

    if ($remainingProvisioned.Count -gt 0) {
        $names = $remainingProvisioned.PackageName -join ", "
        throw "Packages remain provisioned: $names"
    }

    Write-Output "Verified that no Companion provisioning remains."

    # Reconcile package-specific XPD inventory.
    if (Test-Path $xpdInventoryKey) {
        Write-Output "Removing stale XPD inventory: $xpdInventoryKey"

        Remove-Item `
            -Path $xpdInventoryKey `
            -Recurse `
            -Force `
            -ErrorAction Stop
    }

    if (Test-Path $xpdInventoryKey) {
        throw "The stale XPD inventory key could not be removed."
    }

    Write-Output "Verified that no Companion XPD inventory remains."
    Write-Output "Microsoft 365 Companion Apps were removed successfully."
    exit 0
}
catch {
    Write-Error "Microsoft 365 Companion Apps removal failed: $($_.Exception.Message)"
    exit 1
}