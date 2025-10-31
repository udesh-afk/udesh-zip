#!/bin/bash

# MAP-HMS AWS Credentials Setup and Test Script
# This script helps configure AWS CLI and test your credentials

echo "🔐 MAP-HMS AWS Credentials Setup and Test"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[⚠]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[ℹ]${NC} $1"
}

# AWS Credentials from your information
# IMPORTANT: Replace these with your actual AWS credentials
AWS_ACCESS_KEY_ID="your_aws_access_key_id_here"
AWS_SECRET_ACCESS_KEY="your_aws_secret_access_key_here"
AWS_DEFAULT_REGION="eu-north-1"

echo ""
print_info "Setting up AWS CLI with your credentials..."

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    print_error "AWS CLI is not installed"
    echo ""
    print_info "Installing AWS CLI..."
    
    # Detect OS and install AWS CLI
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        if command -v brew &> /dev/null; then
            brew install awscli
        else
            print_error "Homebrew not found. Please install AWS CLI manually:"
            echo "curl 'https://awscli.amazonaws.com/AWSCLIV2.pkg' -o 'AWSCLIV2.pkg'"
            echo "sudo installer -pkg AWSCLIV2.pkg -target /"
        fi
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
        unzip awscliv2.zip
        sudo ./aws/install
        rm -rf awscliv2.zip aws/
    else
        print_error "Unsupported OS. Please install AWS CLI manually from:"
        echo "https://aws.amazon.com/cli/"
        exit 1
    fi
    
    # Check if installation was successful
    if command -v aws &> /dev/null; then
        print_status "AWS CLI installed successfully"
    else
        print_error "AWS CLI installation failed"
        exit 1
    fi
else
    print_status "AWS CLI is already installed"
fi

# Configure AWS credentials
print_info "Configuring AWS credentials..."

# Create AWS credentials file
mkdir -p ~/.aws

# Write credentials to file
cat > ~/.aws/credentials << EOF
[default]
aws_access_key_id = $AWS_ACCESS_KEY_ID
aws_secret_access_key = $AWS_SECRET_ACCESS_KEY
EOF

# Write config file
cat > ~/.aws/config << EOF
[default]
region = $AWS_DEFAULT_REGION
output = json
EOF

print_status "AWS credentials configured"

# Test AWS credentials
print_info "Testing AWS credentials..."

if aws sts get-caller-identity &> /dev/null; then
    ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
    USER=$(aws sts get-caller-identity --query Arn --output text)
    print_status "AWS credentials are valid!"
    echo "  Account: $ACCOUNT"
    echo "  User: $USER"
else
    print_error "AWS credentials are invalid"
    echo ""
    print_info "Possible issues:"
    echo "  - Access key is incorrect"
    echo "  - Secret key is incorrect"
    echo "  - Credentials are expired"
    echo "  - Account is suspended"
    echo ""
    print_info "Please verify the credentials with your colleague"
    exit 1
fi

# Test EC2 access
print_info "Testing EC2 access..."
if aws ec2 describe-instances --region eu-north-1 --max-items 1 &> /dev/null; then
    print_status "EC2 access is working"
else
    print_error "EC2 access failed"
    echo "Check if your AWS user has EC2 permissions"
fi

# Test S3 access
print_info "Testing S3 access..."
if aws s3 ls s3://map-hms-files &> /dev/null; then
    print_status "S3 bucket access is working"
else
    print_error "S3 bucket access failed"
    echo "Check if your AWS user has S3 permissions for bucket: map-hms-files"
fi

# Test RDS access
print_info "Testing RDS access..."
if aws rds describe-db-clusters --region eu-north-1 --db-cluster-identifier map-hms-db &> /dev/null; then
    print_status "RDS access is working"
else
    print_error "RDS access failed"
    echo "Check if your AWS user has RDS permissions"
fi

# Check EC2 instance status
print_info "Checking EC2 instance status..."
INSTANCE_INFO=$(aws ec2 describe-instances \
  --region eu-north-1 \
  --filters "Name=ip-address,Values=13.60.92.37" \
  --query 'Reservations[*].Instances[*].[InstanceId,State.Name,PublicIpAddress,InstanceType]' \
  --output text 2>/dev/null)

if [ -n "$INSTANCE_INFO" ]; then
    INSTANCE_ID=$(echo "$INSTANCE_INFO" | awk '{print $1}')
    STATE=$(echo "$INSTANCE_INFO" | awk '{print $2}')
    PUBLIC_IP=$(echo "$INSTANCE_INFO" | awk '{print $3}')
    INSTANCE_TYPE=$(echo "$INSTANCE_INFO" | awk '{print $4}')
    
    echo ""
    print_info "EC2 Instance Details:"
    echo "  Instance ID: $INSTANCE_ID"
    echo "  State: $STATE"
    echo "  Public IP: $PUBLIC_IP"
    echo "  Instance Type: $INSTANCE_TYPE"
    
    if [ "$STATE" = "running" ]; then
        print_status "Instance is running"
        
        # Check security groups
        print_info "Checking security groups..."
        SECURITY_GROUPS=$(aws ec2 describe-instances \
          --region eu-north-1 \
          --instance-ids "$INSTANCE_ID" \
          --query 'Reservations[*].Instances[*].SecurityGroups[*].[GroupId,GroupName]' \
          --output text 2>/dev/null)
        
        echo "$SECURITY_GROUPS" | while read -r group_id group_name; do
            echo "  Security Group: $group_name ($group_id)"
            
            # Check SSH rule
            SSH_RULE=$(aws ec2 describe-security-groups \
              --region eu-north-1 \
              --group-ids "$group_id" \
              --query 'SecurityGroups[*].IpPermissions[?IpProtocol==`tcp` && FromPort==`22` && ToPort==`22`]' \
              --output text 2>/dev/null)
            
            if [ -n "$SSH_RULE" ]; then
                print_status "SSH rule (port 22) exists"
            else
                print_error "SSH rule (port 22) missing"
                echo "    Add SSH rule: Type=SSH, Port=22, Source=0.0.0.0/0"
            fi
        done
        
    elif [ "$STATE" = "stopped" ]; then
        print_error "Instance is stopped"
        echo ""
        print_info "Starting the instance..."
        if aws ec2 start-instances --region eu-north-1 --instance-ids "$INSTANCE_ID" &> /dev/null; then
            print_status "Instance start command sent"
            echo "Wait 2-3 minutes for the instance to start, then try connecting"
        else
            print_error "Failed to start instance"
        fi
        
    else
        print_warning "Instance state: $STATE"
    fi
    
else
    print_error "No instance found with IP: 13.60.92.37"
    echo ""
    print_info "Listing all instances in eu-north-1:"
    aws ec2 describe-instances \
      --region eu-north-1 \
      --query 'Reservations[*].Instances[*].[InstanceId,State.Name,PublicIpAddress,Tags[?Key==`Name`].Value|[0]]' \
      --output table
fi

# Test SSH connection
print_info "Testing SSH connection..."
if timeout 10 ssh -i map-hms-key.pem -o ConnectTimeout=5 -o StrictHostKeyChecking=no ec2-user@13.60.92.37 "echo 'SSH connection successful!'" 2>/dev/null; then
    print_status "SSH connection successful!"
    echo ""
    print_info "🎉 SUCCESS! You can now deploy the application:"
    echo ""
    echo "1. Upload files:"
    echo "   ./upload-to-aws.sh"
    echo ""
    echo "2. SSH into instance:"
    echo "   ssh -i map-hms-key.pem ec2-user@13.60.92.37"
    echo ""
    echo "3. Deploy application:"
    echo "   cd /home/ec2-user/map-hms-deployment"
    echo "   ./deploy-aws.sh"
    
else
    print_error "SSH connection failed"
    echo ""
    print_info "Troubleshooting steps:"
    echo "1. Check if instance is running (should be 'running' state)"
    echo "2. Check security group has SSH rule (port 22)"
    echo "3. Try different SSH usernames: ubuntu, admin, root"
    echo "4. Check instance system logs for errors"
    echo ""
    print_info "Run detailed troubleshooting:"
    echo "   ./troubleshoot-ssh.sh"
fi

echo ""
print_status "AWS credentials setup and test completed!"



