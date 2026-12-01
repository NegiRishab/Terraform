import json
import os
import re

import boto3
ec2 = boto3.client("ec2")
rds = boto3.client("rds")
ssm = boto3.client("ssm")
s3 = boto3.client("s3")
elbv2 = boto3.client("elbv2")

APP_INSTANCE_IDS = json.loads(os.environ["APP_INSTANCE_IDS"])
DATABASE_INSTANCE_ID = os.environ["DATABASE_INSTANCE_ID"]
RDS_INSTANCE_ID = os.environ["RDS_INSTANCE_ID"]
SSM_DOCUMENT_NAME = os.environ["SSM_DOCUMENT_NAME"]
CONFIG_BUCKET = os.environ["CONFIG_BUCKET"]
CONFIG_KEY = os.environ["CONFIG_KEY"]
ALB_NAME = os.environ["ALB_NAME"]
ALL_INSTANCE_IDS = APP_INSTANCE_IDS + [DATABASE_INSTANCE_ID]


def _instance_states(instance_ids):
    response = ec2.describe_instances(InstanceIds=instance_ids)
    states = {}
    for reservation in response.get("Reservations", []):
        for instance in reservation.get("Instances", []):
            states[instance["InstanceId"]] = instance["State"]["Name"]
    return states


def _change_ec2_state(desired):
    states = _instance_states(ALL_INSTANCE_IDS)
    to_change = []
    skipped = {}

    for instance_id in ALL_INSTANCE_IDS:
        state = states.get(instance_id, "not-found")
        if desired == "running" and state == "stopped":
            to_change.append(instance_id)
        elif desired == "stopped" and state == "running":
            to_change.append(instance_id)
        else:
            skipped[instance_id] = state

    if to_change:
        if desired == "running":
            ec2.start_instances(InstanceIds=to_change)
        else:
            ec2.stop_instances(InstanceIds=to_change)

    return {"requested_state": desired, "submitted_instance_ids": to_change, "unchanged_or_transitioning": skipped}


def _change_rds_state(desired):
    response = rds.describe_db_instances(DBInstanceIdentifier=RDS_INSTANCE_ID)
    db = response["DBInstances"][0]
    status = db["DBInstanceStatus"]

    if desired == "running" and status == "stopped":
        rds.start_db_instance(DBInstanceIdentifier=RDS_INSTANCE_ID)
        return {"requested_state": desired, "submitted": True, "previous_status": status}

    if desired == "stopped" and status == "available":
        rds.stop_db_instance(DBInstanceIdentifier=RDS_INSTANCE_ID)
        return {"requested_state": desired, "submitted": True, "previous_status": status}

    return {"requested_state": desired, "submitted": False, "current_status": status}


def _update_application_config(updates):
    if not isinstance(updates, dict) or not updates:
        raise ValueError("The updates object must contain at least one KEY: VALUE pair.")

    for key, value in updates.items():
        if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key):
            raise ValueError("Invalid environment variable name.")
        if not isinstance(value, str) or any(char in value for char in "\r\n\x00"):
            raise ValueError("Environment variable values must be single-line strings.")

    obj = s3.get_object(Bucket=CONFIG_BUCKET, Key=CONFIG_KEY)
    original = obj["Body"].read().decode("utf-8")
    lines = original.splitlines()
    updated_keys = set()
    output = []

    for line in lines:
        match = re.match(r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=", line)
        if match and match.group(1) in updates:
            key = match.group(1)
            output.append(f"{key}={updates[key]}")
            updated_keys.add(key)
        else:
            output.append(line)

    for key, value in updates.items():
        if key not in updated_keys:
            output.append(f"{key}={value}")

    body = "\n".join(output) + "\n"
    s3.put_object(
        Bucket=CONFIG_BUCKET,
        Key=CONFIG_KEY,
        Body=body.encode("utf-8"),
        ContentType="text/plain",
    )

    # Never log the .env contents or any updated values.
    return {"updated_keys": sorted(updates.keys()), "object_updated": True}


def _sync_alb_urls_to_application_config():
    response = elbv2.describe_load_balancers(Names=[ALB_NAME])
    load_balancers = response.get("LoadBalancers", [])
    if len(load_balancers) != 1:
        raise RuntimeError(f"Expected exactly one ALB named {ALB_NAME}.")

    dns_name = load_balancers[0]["DNSName"]
    origin = f"http://{dns_name}"
    result = _update_application_config({
        "FRONTEND_URL": origin,
        "PUBLIC_FRONTEND_URL": origin,
    })
    # Return only the ALB DNS and updated key names; never return .env contents.
    return {"alb_dns_name": dns_name, **result}


def _start_application():
    response = ssm.send_command(
        InstanceIds=APP_INSTANCE_IDS,
        DocumentName=SSM_DOCUMENT_NAME,
        Parameters={
            "S3Bucket": [CONFIG_BUCKET],
            "S3Key": [CONFIG_KEY],
        },
        Comment="DevSync scheduled application configuration refresh and startup",
    )
    command = response["Command"]
    return {
        "command_id": command["CommandId"],
        "target_instance_ids": APP_INSTANCE_IDS,
        "document_name": SSM_DOCUMENT_NAME,
        "status": command.get("Status", "Pending"),
    }


def lambda_handler(event, context):
    action = event.get("action")

    if action == "start-infrastructure":
        return {
            "action": action,
            "ec2": _change_ec2_state("running"),
            "rds": _change_rds_state("running"),
        }

    if action == "stop-infrastructure":
        return {
            "action": action,
            "ec2": _change_ec2_state("stopped"),
            "rds": _change_rds_state("stopped"),
        }

    if action == "update-application-config":
        return {
            "action": action,
            "config": _update_application_config(event.get("updates")),
        }

    if action == "sync-alb-urls":
        return {
            "action": action,
            "config": _sync_alb_urls_to_application_config(),
        }

    if action == "start-application":
        return {
            "action": action,
            "ssm": _start_application(),
        }

    raise ValueError(
        "Unsupported action. Use start-infrastructure, stop-infrastructure, "
        "update-application-config, sync-alb-urls, or start-application."
    )
