# STAGING environment

This root module composes reusable Terraform modules for persistent STAGING resources in `ap-southeast-2`.

It will own two persistent application EC2 instances, one in each AZ, plus one same-AZ persistent EBS data volume and attachment per instance. Daily lifecycle automation starts and stops the same two instances; it does not terminate or replace them.

Keep persistent foundation/data resources separate from temporary daily resources such as the ALB. The ALB belongs in a separate temporary Terraform root/state and registers both existing application EC2 instances in its target group.

Do not run a daily destroy against this root. Protect persistent EC2 and EBS resources from accidental deletion.
