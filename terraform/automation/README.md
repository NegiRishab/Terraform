# DevSync lifecycle automation

This Terraform root owns the lifecycle Lambda, its dedicated execution role and policy, the Lambda CloudWatch log group, and the Lambda deployment package. It does not own or recreate the VPC, EC2 instances, database, RDS, SSM document, or temporary ALB.

## State isolation

Backend key: `automation/terraform.tfstate` in the existing private state bucket. The root reads the foundation and persistent staging data states through `terraform_remote_state`.

## Lambda actions

Invoke the function with one of these JSON events:

- `{"action":"start-infrastructure"}`: starts the two existing app EC2 instances, the existing database EC2 instance, and the existing RDS PostgreSQL instance. Already-running or transitional resources are left unchanged.
- `{"action":"stop-infrastructure"}`: stops those same persistent EC2 instances and RDS when they are in stoppable states. It never terminates instances or deletes storage.
- `{"action":"update-application-config","updates":{"ENV_KEY":"value"}}`: updates only the named keys in the one S3 `.env` object, preserving other lines. Supply the exact application variable names and ALB-derived values from the orchestration workflow. Values are never written to Lambda logs.
- `{"action":"start-application"}`: sends the existing `devsync-staging-app-refresh-and-start` SSM document to both app EC2 instances. The document retrieves the current S3 `.env`, validates Compose, and starts the existing app stack. It returns the SSM command ID; a later Step Functions task can poll command completion.

## Intended morning sequence

1. Invoke `start-infrastructure`.
2. Wait for EC2 status checks, database readiness and RDS availability.
3. Run the separate temporary-ALB Terraform root through CodeBuild.
4. Obtain the ALB DNS output and invoke `update-application-config` with the actual application environment keys that must reference the ALB.
5. Invoke `start-application` and wait for SSM command completion.
6. Verify both ALB target health states before declaring the application ready.

## Intended evening sequence

1. Drain/stop accepting new traffic at the ALB and allow the chosen connection-drain period.
2. Invoke `stop-infrastructure`.
3. Run the separate temporary-ALB Terraform root through CodeBuild to destroy only ALB resources.

The Lambda never creates or destroys the ALB. The temporary ALB Terraform state remains the only owner of those resources.

## Security and safety

- EC2 start/stop permissions are restricted to the two app instances and the database instance read from remote state.
- RDS start/stop permissions are restricted to the existing PostgreSQL DB instance ARN.
- SSM command permission is restricted to the existing startup document and app instances.
- S3 access is restricted to the exact `app-config/.env` object.
- No `.env` content, password, token or updated value is logged.
- The Lambda does not run database migrations and does not terminate EC2 instances.
- RDS automatically restarts after seven consecutive days stopped; lifecycle orchestration must account for this AWS behavior.

## Validation and deployment

From this directory, run `terraform fmt -check`, `terraform init`, `terraform validate`, and `terraform plan`. Review the plan before applying. These commands validate/build a plan; they do not start or stop the application resources.
