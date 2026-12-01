# DevSync lifecycle automation

This Terraform root owns the lifecycle Lambda, its dedicated execution role and policy, the Lambda CloudWatch log group, the Lambda deployment package, and the CodeBuild project used for temporary ALB lifecycle operations. It does not own or recreate the VPC, EC2 instances, database, RDS, SSM document, or temporary ALB.

## State isolation

Backend key: `automation/terraform.tfstate` in the existing private state bucket. The root reads the foundation and persistent staging data states through `terraform_remote_state`.

The CodeBuild project runs only `terraform/environments/staging-temporary`, whose backend key is `staging/temporary-alb/terraform.tfstate`. It cannot select the foundation, staging data, or automation root through its buildspec.

## Lambda actions

Invoke the function with one of these JSON events:

- `{"action":"start-infrastructure"}`: starts the two existing app EC2 instances, the existing database EC2 instance, and the existing RDS PostgreSQL instance. Already-running or transitional resources are left unchanged.
- `{"action":"stop-infrastructure"}`: stops those same persistent EC2 instances and RDS when they are in stoppable states. It never terminates instances or deletes storage.
- `{"action":"update-application-config","updates":{"ENV_KEY":"value"}}`: updates only the named keys in the one S3 `.env` object, preserving other lines. Supply only actual application variable names that need changing. Values are never written to Lambda logs.
- `{"action":"start-application"}`: sends the existing `devsync-staging-app-refresh-and-start` SSM document to both app EC2 instances. The document retrieves the current S3 `.env`, validates Compose, and starts the existing app stack. It returns the SSM command ID; a later Step Functions task can poll command completion.

## CodeBuild: temporary ALB only

The `devsync-staging-alb-terraform` CodeBuild project is provisioned by this root. It clones the public `NegiRishab/Terraform` repository and runs Terraform only from `terraform/environments/staging-temporary`.

Start a build with these environment-variable overrides:

- Create: `TF_OPERATION=create`
- Destroy: `TF_OPERATION=destroy` and `CONFIRM_DESTROY=YES`

The buildspec rejects missing/unknown operations and blocks destroy unless the explicit confirmation value is supplied. It runs `terraform init`, `terraform validate`, creates a saved plan, applies that exact plan, and prints Terraform outputs as JSON. CodeBuild has a dedicated IAM role, restricted S3 state/lock access, ALB API permissions, and a single concurrent build limit.

Example manual create invocation after the project has been applied:

```bash
aws codebuild start-build \
  --project-name devsync-staging-alb-terraform \
  --environment-variables-override name=TF_OPERATION,value=create,type=PLAINTEXT \
  --region ap-southeast-2
```

Example manual destroy invocation (only when intentionally taking the temporary ALB offline):

```bash
aws codebuild start-build \
  --project-name devsync-staging-alb-terraform \
  --environment-variables-override name=TF_OPERATION,value=destroy,type=PLAINTEXT name=CONFIRM_DESTROY,value=YES,type=PLAINTEXT \
  --region ap-southeast-2
```

Do not run destroy during normal testing until the morning/evening Step Functions workflow is implemented and reviewed.

## Intended morning sequence

1. Invoke `start-infrastructure`.
2. Wait for EC2 status checks, database readiness and RDS availability.
3. Invoke `start-application` and wait for SSM command completion.
4. Run CodeBuild with `TF_OPERATION=create` against the separate temporary-ALB state.
5. Verify both ALB target health states and test the ALB endpoint before declaring the application ready.

The application currently uses same-origin relative frontend paths (`/api` and `/chat`), so do not write the ALB DNS name into `.env` unless a verified application setting requires it.

## Intended evening sequence

1. Drain/stop accepting new traffic at the ALB and allow the chosen connection-drain period.
2. Invoke `stop-infrastructure`.
3. Run CodeBuild with `TF_OPERATION=destroy` and `CONFIRM_DESTROY=YES` to destroy only the temporary ALB resources.
4. Verify the persistent EC2 and RDS resources are stopped, not terminated or deleted.

## Security and safety

- EC2 start/stop permissions in the Lambda role are restricted to the two app instances and the database instance read from remote state.
- RDS start/stop permissions are restricted to the existing PostgreSQL DB instance ARN.
- SSM command permission is restricted to the existing startup document and app instances.
- Lambda S3 access is restricted to the exact `app-config/.env` object.
- CodeBuild uses a separate role. Its S3 state access is limited to the foundation state (read-only) and temporary-ALB state/lock (read/write); it has no permissions to start, stop, terminate or modify persistent EC2/RDS resources.
- No `.env` content, password, token or updated value is logged.
- The Lambda does not run database migrations and does not terminate EC2 instances.
- RDS automatically restarts after seven consecutive days stopped; lifecycle orchestration must account for this AWS behavior.

## Validation and deployment

From this directory, run `terraform fmt -check`, `terraform init`, `terraform validate`, and `terraform plan`. Review the plan before applying. These commands validate/build a plan; they do not start or stop the application resources.
