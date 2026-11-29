# STAGING environment

This root module composes reusable Terraform modules for persistent STAGING resources in `ap-southeast-2`.

The two application EC2 instances and their AZ-local EBS data volumes are owned by the persistent `foundation/` root. This STAGING root is reserved for persistent database/data-tier resources such as the database EC2 instance and RDS.

Keep persistent foundation/application compute and database/data resources separate from temporary daily resources such as the ALB. The ALB belongs in a separate temporary Terraform root/state and registers both existing application EC2 instances in its target group.

Do not run a daily destroy against this root. Protect persistent EC2 and EBS resources from accidental deletion.
