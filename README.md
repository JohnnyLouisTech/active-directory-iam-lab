# Active Directory IAM Lab: Role-Based Access Control

I built a Windows domain in VirtualBox, filled it with more than 1,000 test users, and replaced one flat list of accounts with a structure where department groups decide access.

Read the full write-up on Medium: [I Gave 1,000 Fake Employees a Real Access Model in Active Directory](https://medium.com/@jlouis26/i-gave-1-000-fake-employees-a-real-access-model-in-active-directory-f5cde70673c5)

![Lab architecture](images/architecture.png)

## At a glance

| Item | Value |
|---|---|
| Domain | `mylabdomain.com` |
| Users and groups in the directory at the start | **1,052** |
| Department OUs | HR, IT, Finance, Sales, Management |
| Global security groups | 6 |
| Domain-joined client | `CLIENTPC` (Windows 10) |

## Tools used

- **Virtualization:** Oracle VirtualBox
- **Identity:** Windows Server, Active Directory Domain Services, Active Directory Users and Computers (ADUC)
- **Automation:** PowerShell and its ActiveDirectory module

## How I built it

### 1. Set up the domain controller

The domain controller has two network adapters. One uses NAT to reach the internet. The other sits on an internal VirtualBox network, which keeps lab traffic away from my home network.

![Domain controller VM settings](images/dc-vm-settings.png)

### 2. Create test users

I used Josh Madakor's [AD_PS](https://github.com/joshmadakor1/AD_PS) script to create test accounts in bulk. The names are randomly generated.

Every account landed in a single `_USERS` OU. That is enough for sign-in, but nothing shows who works where or what they should reach.

![All users in one OU](images/users-flat-ou.png)

An ADUC search for users, contacts and groups returned 1,052 items. That count includes built-in accounts and groups, so the number of test users is slightly lower.

![Directory search showing 1,052 items](images/directory-search-1052.png)

### 3. Join a client

`CLIENTPC` joined the domain. New computers go to the default `Computers` container, which cannot have a Group Policy Object linked to it, so the design below adds a `_COMPUTERS` OU.

![CLIENTPC in the domain](images/client-domain-joined.png)

### 4. Design the OU structure

```text
mylabdomain.com
├── _USERS
│   ├── HR
│   ├── IT
│   ├── Finance
│   ├── Sales
│   └── Management
├── _GROUPS
│   ├── Security_Groups
│   └── Role_Groups
├── _COMPUTERS
│   ├── Workstations
│   └── Servers
├── _SERVICE_ACCOUNTS
└── _DISABLED_USERS
```

The main rule is that **OUs are for management and groups are for access**. An OU decides which policies apply and who can administer an account. It does not grant access to a file share or an application. Groups do that.

### 5. Create the security groups

![Security groups in ADUC](images/security-groups.png)

| Group | Purpose |
|---|---|
| `GG_HR_Users` | HR resources |
| `GG_IT_Users` | IT resources |
| `GG_Finance_Users` | Finance resources |
| `GG_Sales_Users` | Sales resources |
| `GG_Management` | Management resources |
| `GG_IAM_Admins` | IAM administration |

`GG` stands for global group. Permissions go to the group, never to a person, so a job change means changing one membership.

## Scripts

These scripts make the design repeatable and cover the joiner, mover and leaver process.

| Script | What it does |
|---|---|
| [`01-New-OUStructure.ps1`](scripts/01-New-OUStructure.ps1) | Creates the OUs |
| [`02-New-SecurityGroups.ps1`](scripts/02-New-SecurityGroups.ps1) | Creates the six groups |
| [`03-Set-UserDepartment.ps1`](scripts/03-Set-UserDepartment.ps1) | **Joiner and mover:** removes the old department's access, then adds the new one |
| [`04-Disable-Leaver.ps1`](scripts/04-Disable-Leaver.ps1) | **Leaver:** disables the account, logs and removes its groups, moves it to `_DISABLED_USERS` |
| [`05-Export-AccessReview.ps1`](scripts/05-Export-AccessReview.ps1) | Exports group members to CSV and flags what needs a decision |

OU names, groups and department mappings live in one file, [`config/lab.psd1`](config/lab.psd1).

Run these on the domain controller, from the `scripts` folder:

```powershell
# Preview first. Nothing changes with -WhatIf.
.\01-New-OUStructure.ps1 -WhatIf

.\01-New-OUStructure.ps1
.\02-New-SecurityGroups.ps1

# Assign several users from a CSV file
Import-Csv ..\data\department-assignments.sample.csv | .\03-Set-UserDepartment.ps1 -WhatIf

# Move one user to a new department
.\03-Set-UserDepartment.ps1 -Identity aabrev -Department Finance

# Offboard a user
.\04-Disable-Leaver.ps1 -Identity aabrev -Reference TICKET-101

# Review access (read-only)
.\05-Export-AccessReview.ps1
```

> **Status:** I built the lab in the screenshots before adding these scripts. They have been tested against a simulated ActiveDirectory module, not yet against a live domain controller. Use them in a lab, and preview changes with `-WhatIf`.

## What I would fix before production

| Risk | Control |
|---|---|
| By default, the bulk-user script gives every account the same password, and it never expires | Unique random passwords, changed at first sign-in, plus an expiry and lockout policy |
| One domain controller is a single point of failure | A second domain controller and tested backups |
| Admin work done from everyday accounts | Separate admin accounts and time-limited access to `GG_IAM_Admins` |
| Group membership drifts over time | Scheduled access reviews using script 05 |
| Department groups mix "who" and "what" | Put global groups inside resource groups that hold the permissions (the AGDLP model) |

## Next steps

- [ ] Run the scripts on the live domain controller and add the results
- [ ] Create a file share for each department and test access from `CLIENTPC`
- [ ] Move `CLIENTPC` into the Workstations OU and apply a Group Policy Object
- [ ] Sync the domain to Microsoft Entra ID

## Credits

The base lab and the bulk-user script come from [Josh Madakor](https://github.com/joshmadakor1/AD_PS). The access model, group design and lifecycle scripts are additions to it.

## Author

**Johnny Louis**, IAM and Cloud Security Engineer
[LinkedIn](https://linkedin.com/in/johnnylouis) | [GitHub](https://github.com/JohnnyLouisTech) | [Medium](https://medium.com/@jlouis26)
