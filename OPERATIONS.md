# Operations Manual

## Routine Deployments
Deployments are handled via GitHub Actions:
1. **Pull Request**: Triggers `terraform-format` and `terraform-plan`.
2. **Merge to main**: Triggers `terraform-apply` (requires approval in production environment).

## Monitoring & Scaling
- **CPU Scaling**: ASG scales based on a 50% average CPU utilization target.
- **Alarms**: CloudWatch alarms are configured to trigger scaling policies.

## Drift Detection
- A scheduled workflow runs daily to detect any manual changes to the infrastructure and report drift.

## Rollback
To rollback:
1. Revert the commit in the `main` branch.
2. The `terraform-apply` workflow will re-align the infrastructure with the previous state.

## Disaster Recovery
- S3 versioning allows restoring previous states of application data.
- Terraform state is versioned in the S3 backend.
