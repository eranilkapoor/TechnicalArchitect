# Deep Dive: Scheduled Start and Stop of EC2 Instances

> Part of the [Solution Architect Study Guide](../README.md). Background: [chapter 08, FinOps and cost architecture](../08-Cloud-Architecture.md#9-finops-and-cost-architecture).

Stopping non-production EC2 instances outside working hours is one of the quickest cloud cost savings. An instance running only 08:00 to 23:00 on weekdays runs about 75 hours a week instead of 168, which cuts its compute cost by roughly 55%. (Storage on EBS volumes is still charged while an instance is stopped.)

This guide shows three ways to automate it, from simplest to most flexible.

| Option | Best for | Needs code |
| --- | --- | --- |
| 1. EventBridge Scheduler calling EC2 directly | A few instances, fixed schedule | No |
| 2. EventBridge Scheduler + Lambda, tag-based | Many instances, teams opt in with tags | Small Lambda |
| 3. AWS Instance Scheduler solution | Organisation-wide schedules across accounts and regions, including RDS | No (deploy the solution) |

---

## Option 1: EventBridge Scheduler calling EC2 directly (no Lambda)

**Amazon EventBridge Scheduler** can call over 200 AWS service APIs directly through **universal targets**, and it supports **time zones**, so you do not need a Lambda function for a simple schedule.

### Steps

1. **Create an IAM role** that EventBridge Scheduler can assume (`scheduler.amazonaws.com` trust), with this policy:

   ```json
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Effect": "Allow",
         "Action": ["ec2:StartInstances", "ec2:StopInstances"],
         "Resource": "arn:aws:ec2:<region>:<account-id>:instance/<instance-id>"
       }
     ]
   }
   ```

2. **Create the stop schedule** (EventBridge console → Scheduler → Create schedule):
   - Recurring schedule, cron-based: `cron(0 23 ? * MON-FRI *)`
   - Time zone: your local time zone, for example `Asia/Kolkata`
   - Target: **All APIs** → Amazon EC2 → `StopInstances`
   - Input: `{ "InstanceIds": ["<instance-id>"] }`
   - Execution role: the role from step 1

3. **Create the start schedule** the same way:
   - Cron: `cron(0 8 ? * MON-FRI *)`
   - Target API: `StartInstances` with the same input

### AWS CLI equivalent

```bash
aws scheduler create-schedule \
  --name stop-dev-instance \
  --schedule-expression "cron(0 23 ? * MON-FRI *)" \
  --schedule-expression-timezone "Asia/Kolkata" \
  --flexible-time-window Mode=OFF \
  --target '{
    "Arn": "arn:aws:scheduler:::aws-sdk:ec2:stopInstances",
    "RoleArn": "arn:aws:iam::<account-id>:role/<scheduler-role>",
    "Input": "{\"InstanceIds\":[\"<instance-id>\"]}"
  }'
```

> **Cron format reminder:** AWS cron expressions have six fields: minutes, hours, day-of-month, month, day-of-week, year. One of day-of-month or day-of-week must be `?`. Older **EventBridge rules** (formerly CloudWatch Events) always run in **UTC**; **EventBridge Scheduler** lets you set a time zone and handles daylight saving time.

---

## Option 2: Tag-based Lambda for many instances

Teams tag the instances they want scheduled (for example `Schedule = office-hours`). One Lambda function finds them by tag, so no instance IDs are hard-coded.

### Lambda code (Python)

```python
import os
import boto3

ec2 = boto3.client("ec2")
TAG_KEY = os.environ.get("TAG_KEY", "Schedule")
TAG_VALUE = os.environ.get("TAG_VALUE", "office-hours")


def find_instances(state: str) -> list[str]:
    paginator = ec2.get_paginator("describe_instances")
    ids = []
    for page in paginator.paginate(Filters=[
        {"Name": f"tag:{TAG_KEY}", "Values": [TAG_VALUE]},
        {"Name": "instance-state-name", "Values": [state]},
    ]):
        for reservation in page["Reservations"]:
            ids += [i["InstanceId"] for i in reservation["Instances"]]
    return ids


def lambda_handler(event, context):
    action = event.get("action")  # "start" or "stop", passed by the schedule
    if action == "stop":
        ids = find_instances("running")
        if ids:
            ec2.stop_instances(InstanceIds=ids)
    elif action == "start":
        ids = find_instances("stopped")
        if ids:
            ec2.start_instances(InstanceIds=ids)
    else:
        raise ValueError("event.action must be 'start' or 'stop'")
    print({"action": action, "instances": ids})
    return {"action": action, "instances": ids}
```

### IAM policy for the Lambda execution role

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "ec2:DescribeInstances",
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": ["ec2:StartInstances", "ec2:StopInstances"],
      "Resource": "arn:aws:ec2:<region>:<account-id>:instance/*",
      "Condition": {
        "StringEquals": { "aws:ResourceTag/Schedule": "office-hours" }
      }
    }
  ]
}
```

The condition means the function can only start or stop instances carrying the schedule tag. Add `AWSLambdaBasicExecutionRole` for CloudWatch logging. If instances use EBS volumes encrypted with a customer-managed KMS key, the role also needs `kms:CreateGrant` on that key to start them.

### Schedules

Create two EventBridge Scheduler schedules targeting the Lambda function, with input `{"action": "stop"}` at `cron(0 23 ? * MON-FRI *)` and `{"action": "start"}` at `cron(0 8 ? * MON-FRI *)`, in your time zone.

---

## Option 3: AWS Instance Scheduler

For an organisation, deploy the **Instance Scheduler on AWS** solution (an AWS Solutions Library CloudFormation template). It:

- schedules EC2 and RDS instances (and Auto Scaling groups) by tag,
- supports many named schedules with periods and time zones,
- works across accounts and regions,
- is configured centrally, without writing code.

**Alternatives:** AWS Systems Manager (Automation runbooks `AWS-StopEC2Instance` / `AWS-StartEC2Instance` with State Manager or Maintenance Windows), Quick Setup's Resource Scheduler, or third-party FinOps tools.

---

## Testing and operations

1. Test the target manually first (run the Lambda with a test event, or use the CLI).
2. Watch the first scheduled runs in CloudWatch Logs and the EC2 console.
3. Alert on failures: EventBridge Scheduler supports a dead-letter queue and retry policy; add a CloudWatch alarm on Lambda errors.
4. Tell teams the schedule, and give them a way to opt out (remove or change the tag) for late work.

## Things to watch

- **Auto Scaling groups:** do not stop their instances directly (the group replaces them). Set the desired capacity to 0 with a scheduled scaling action instead.
- **Instance store volumes:** data is lost when an instance stops.
- **Public IP addresses:** an instance without an Elastic IP gets a new public IP after restart.
- **Dependencies:** start databases before application servers.
- **Better long-term options:** for non-production environments, consider containers or serverless services that scale to zero, or Infrastructure as Code that creates environments on demand and destroys them after use.
