# Single source of truth for the lab. Every script reads this file.
@{
    # Parents must be listed before their children.
    OUs = @(
        '_USERS'
        '_USERS/HR'
        '_USERS/IT'
        '_USERS/Finance'
        '_USERS/Sales'
        '_USERS/Management'
        '_GROUPS'
        '_GROUPS/Security_Groups'
        '_GROUPS/Role_Groups'
        '_COMPUTERS'
        '_COMPUTERS/Workstations'
        '_COMPUTERS/Servers'
        '_SERVICE_ACCOUNTS'
        '_DISABLED_USERS'
    )

    # Department OU name -> the group that grants that department's access.
    Departments = @{
        HR         = 'GG_HR_Users'
        IT         = 'GG_IT_Users'
        Finance    = 'GG_Finance_Users'
        Sales      = 'GG_Sales_Users'
        Management = 'GG_Management'
    }

    Groups = @(
        @{ Name = 'GG_Finance_Users'; Description = 'Finance resources' }
        @{ Name = 'GG_HR_Users';      Description = 'HR resources' }
        @{ Name = 'GG_IAM_Admins';    Description = 'IAM administration' }
        @{ Name = 'GG_IT_Users';      Description = 'IT resources' }
        @{ Name = 'GG_Management';    Description = 'Management resources' }
        @{ Name = 'GG_Sales_Users';   Description = 'Sales resources' }
    )
}
