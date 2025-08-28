
##########################################################################

#Export-EntraIDPIMRole.ps1
#Author : Sujin Nelladath
#LinkedIn : https://www.linkedin.com/in/sujin-nelladath-8911968a/

##########################################################################

# Connect to Microsoft Graph
Connect-MgGraph -Scopes "RoleManagement.Read.Directory", "Directory.Read.All", "Application.Read.All" -NoWelcome

# Get role definitions and build a lookup table
$roleMap = Get-MgRoleManagementDirectoryRoleDefinition -All | 
    Group-Object -Property Id -AsHashTable -AsString |
    ForEach-Object { $_.Value.DisplayName }

# Get eligible and active role assignments
$eligible = Get-MgRoleManagementDirectoryRoleEligibilitySchedule -All
$assigned = Get-MgRoleManagementDirectoryRoleAssignmentSchedule -All

# Build principal resolver

function Resolve-Principal 

{
    param ($id)
    if (-not $id) 
    
    { 
    
      return @{Type='Unknown'; Name=$null; UPN=$null} 
    
    }

    $user = Get-MgUser -UserId $id -ErrorAction SilentlyContinue

    if ($user) 
    
    { 
    
      return @{Type='User'; Name=$user.DisplayName; UPN=$user.UserPrincipalName} 
      
    }

    $group = Get-MgGroup -GroupId $id -ErrorAction SilentlyContinue

    if ($group) 
    
    { 
    
      return @{Type='Group'; Name=$group.DisplayName; UPN=$group.Mail} 
      
    }

    $sp = Get-MgServicePrincipal -ServicePrincipalId $id -ErrorAction SilentlyContinue


    if ($sp)
    
    { 
    
      return @{Type='ServicePrincipal'; Name=$sp.DisplayName; UPN=$sp.AppId}
      
    }

    return @{Type='Unknown'; Name=$id; UPN=$null}
}

# Export function

function Export-PIMData 

{
    param ($data, $filePath)

    $data | Select-Object `
        @{Name='RoleName'; Expression={ $roleMap[$_.RoleDefinitionId] }},
        RoleDefinitionId,
        @{Name='PrincipalType'; Expression={ (Resolve-Principal $_.PrincipalId).Type }},
        @{Name='PrincipalName'; Expression={ (Resolve-Principal $_.PrincipalId).Name }},
        @{Name='PrincipalUPN_Mail'; Expression={ (Resolve-Principal $_.PrincipalId).UPN }},
        DirectoryScopeId, MemberType, Status, StartDateTime, EndDateTime |
        Export-Csv -Path $filePath -NoTypeInformation
}

# Run exports
Export-PIMData -data $eligible -filePath "C:\Temp\PIM_Eligible.csv"
Export-PIMData -data $assigned -filePath "C:\Temp\PIM_Assigned.csv"

Write-Host "Export complete. Files saved to C:\Temp"