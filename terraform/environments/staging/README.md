# STAGING environment

This root module will compose reusable Terraform modules for the STAGING environment in `ap-southeast-2`.

Keep persistent foundation/data resources separate from daily temporary resources such as the ALB. Do not combine them into a state that is routinely destroyed.

The application compute module is intentionally blocked until the EC2 stop/start and Auto Scaling design is resolved.
