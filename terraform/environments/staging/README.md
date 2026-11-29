# STAGING environment

This root module composes reusable Terraform modules for persistent STAGING resources in `ap-southeast-2`.

It will own the single persistent application EC2 instance, its same-AZ persistent EBS data volume and attachment, plus persistent data-tier resources. Daily lifecycle automation starts and stops the same application EC2 instance; it does not terminate or replace it.

Keep persistent foundation/data resources separate from temporary daily resources such as the ALB. The ALB belongs in a separate temporary Terraform root/state and registers the existing application EC2 instance in its target group.

Do not run a daily destroy against this root. Protect persistent EC2 and EBS resources from accidental deletion.
