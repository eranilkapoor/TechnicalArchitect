To automate the start and stop of an EC2 instance based on a schedule (e.g., stopping it at 11 PM and starting it at 8 AM), you can achieve this using **AWS Lambda** and **Amazon CloudWatch Events (EventBridge)**. Here's a step-by-step guide:

---

### **1. Use AWS Lambda for Automation**
AWS Lambda will execute a script to stop or start your EC2 instance based on the scheduled time.

#### **Steps:**
1. **Create a Lambda Function:**
   - Go to the AWS Lambda Console and create a new function.
   - Choose "Author from scratch" and select Python, Node.js, or another supported runtime.
   - Assign an IAM role with the necessary permissions to start/stop EC2 instances.

2. **Lambda Code to Stop and Start EC2:**

   **Stop EC2 Instance:**
   ```python
   import boto3

   def lambda_handler(event, context):
       ec2 = boto3.client('ec2', region_name='your-region')  # Replace 'your-region'
       instance_id = 'your-instance-id'  # Replace with your EC2 instance ID
       
       response = ec2.stop_instances(InstanceIds=[instance_id])
       return {
           'statusCode': 200,
           'body': f'Stopped instance {instance_id}'
       }
   ```

   **Start EC2 Instance:**
   ```python
   import boto3

   def lambda_handler(event, context):
       ec2 = boto3.client('ec2', region_name='your-region')  # Replace 'your-region'
       instance_id = 'your-instance-id'  # Replace with your EC2 instance ID
       
       response = ec2.start_instances(InstanceIds=[instance_id])
       return {
           'statusCode': 200,
           'body': f'Started instance {instance_id}'
       }
   ```

---

### **2. Configure CloudWatch Events (EventBridge)**
You will create two CloudWatch Event rules to trigger the Lambda functions.

#### **Steps:**
1. **Go to the CloudWatch Console:**
   - Open **Rules** under the "Events" section.
   - Create a new rule.

2. **Create the Stop Rule:**
   - Set the event source as **Schedule**.
   - Use a cron expression for 11 PM. For example:
     ```cron
     0 23 * * ? *
     ```
   - Attach the Lambda function for stopping the instance.

3. **Create the Start Rule:**
   - Set the event source as **Schedule**.
   - Use a cron expression for 8 AM. For example:
     ```cron
     0 8 * * ? *
     ```
   - Attach the Lambda function for starting the instance.

---

### **3. IAM Role and Permissions**
Ensure that the Lambda function's execution role has permissions to start and stop EC2 instances.

#### **Policy:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ec2:StartInstances",
        "ec2:StopInstances"
      ],
      "Resource": "arn:aws:ec2:your-region:your-account-id:instance/your-instance-id"
    }
  ]
}
```

---

### **4. Test the Setup**
- Test the Lambda functions manually from the Lambda console to ensure they start and stop the EC2 instance correctly.
- Verify that the CloudWatch Events trigger the functions at the scheduled time.

---

### **5. Optional: Use AWS Systems Manager (SSM) for State Management**
If you want centralized management, AWS Systems Manager can be used with a maintenance window for scheduling tasks like starting and stopping EC2 instances.

Would you like more details on implementing this or specific code adjustments?