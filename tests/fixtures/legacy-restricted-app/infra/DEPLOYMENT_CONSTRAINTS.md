# Deployment & Infrastructure Constraints

- Hosting: Single on-premise Windows Server 2019 VM on air-gapped intranet (no outbound internet, no Docker/Kubernetes, no cloud services).
- Runtime: .NET Framework 4.8 installed by IT operations; new runtime installs require CAB approval.
- Database: Shared SQL Server 2016 managed strictly by central DBA team. Application account has read/execute privileges only; all schema changes require manual DBA-reviewed SQL migration scripts.
