#!/bin/bash

# MAP-HMS AWS Credentials Detailed Diagnostic
# This script provides detailed information about AWS credential issues

echo "🔍 MAP-HMS AWS Credentials Detailed Diagnostic"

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
print_info "Analyzing AWS credentials..."

# Check credential format
print_info "Checking credential format..."

# Check access key format (should start with AKIA and be 20 characters)
if [[ $AWS_ACCESS_KEY_ID =~ ^AKIA[A-Z0-9]{16}$ ]]; then
    print_status "Access Key ID format is correct"
else
    print_error "Access Key ID format is incorrect"
    echo "  Expected: AKIA followed by 16 alphanumeric characters"
    echo "  Got: $AWS_ACCESS_KEY_ID"
fi

# Check secret key format (should be 40 characters)
if [[ ${#AWS_SECRET_ACCESS_KEY} -eq 40 ]]; then
    print_status "Secret Access Key length is correct (40 characters)"
else
    print_error "Secret Access Key length is incorrect"
    echo "  Expected: 40 characters"
    echo "  Got: ${#AWS_SECRET_ACCESS_KEY} characters"
fi

# Check region format
if [[ $AWS_DEFAULT_REGION =~ ^[a-z]+-[a-z]+-[0-9]+$ ]]; then
    print_status "Region format is correct"
else
    print_error "Region format is incorrect"
    echo "  Expected: region-zone-number (e.g., eu-north-1)"
    echo "  Got: $AWS_DEFAULT_REGION"
fi

# Test with verbose output
print_info "Testing credentials with verbose output..."
echo ""
echo "Running: aws sts get-caller-identity --debug"
echo "----------------------------------------"

# Run AWS command with debug output
aws sts get-caller-identity --debug 2>&1 | head -20

echo ""
echo "----------------------------------------"

# Test different regions
print_info "Testing credentials in different regions..."

REGIONS=("eu-north-1" "us-east-1" "us-west-2" "eu-west-1")

for region in "${REGIONS[@]}"; do
    print_info "Testing in region: $region"
    if aws sts get-caller-identity --region "$region" &> /dev/null; then
        print_status "Credentials work in $region"
        break
    else
        print_warning "Credentials don't work in $region"
    fi
done

# Check if credentials are temporary
print_info "Checking if credentials are temporary..."
if aws sts get-caller-identity --query 'Arn' --output text 2>/dev/null | grep -q "assumed-role"; then
    print_warning "Credentials appear to be temporary (assumed role)"
    echo "  Temporary credentials expire and need to be refreshed"
else
    print_info "Credentials appear to be permanent (IAM user)"
fi

# Test specific AWS services
print_info "Testing specific AWS services..."

# Test S3
print_info "Testing S3 access..."
if aws s3 ls --region eu-north-1 &> /dev/null; then
    print_status "S3 access works"
else
    print_error "S3 access failed"
fi

# Test EC2
print_info "Testing EC2 access..."
if aws ec2 describe-regions --region eu-north-1 &> /dev/null; then
    print_status "EC2 access works"
else
    print_error "EC2 access failed"
fi

# Test RDS
print_info "Testing RDS access..."
if aws rds describe-db-instances --region eu-north-1 --max-items 1 &> /dev/null; then
    print_status "RDS access works"
else
    print_error "RDS access failed"
fi

# Check credential file
print_info "Checking AWS credential file..."
if [ -f ~/.aws/credentials ]; then
    print_status "AWS credentials file exists"
    echo "Contents:"
    cat ~/.aws/credentials | sed 's/aws_secret_access_key = .*/aws_secret_access_key = [HIDDEN]/'
else
    print_error "AWS credentials file does not exist"
fi

# Check config file
print_info "Checking AWS config file..."
if [ -f ~/.aws/config ]; then
    print_status "AWS config file exists"
    echo "Contents:"
    cat ~/.aws/config
else
    print_error "AWS config file does not exist"
fi

# Test with environment variables
print_info "Testing with environment variables..."
export AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY"
export AWS_DEFAULT_REGION="$AWS_DEFAULT_REGION"

if aws sts get-caller-identity &> /dev/null; then
    print_status "Credentials work with environment variables"
else
    print_error "Credentials don't work with environment variables"
fi

# Unset environment variables
unset AWS_ACCESS_KEY_ID
unset AWS_SECRET_ACCESS_KEY
unset AWS_DEFAULT_REGION

# Check for AWS CLI version
print_info "AWS CLI version:"
aws --version

# Check for proxy settings
print_info "Checking for proxy settings..."
if [ -n "$HTTP_PROXY" ] || [ -n "$HTTPS_PROXY" ]; then
    print_warning "Proxy settings detected:"
    echo "  HTTP_PROXY: $HTTP_PROXY"
    echo "  HTTPS_PROXY: $HTTPS_PROXY"
    echo "  This might interfere with AWS API calls"
else
    print_status "No proxy settings detected"
fi

# Check network connectivity
print_info "Testing network connectivity to AWS..."
if ping -c 3 sts.eu-north-1.amazonaws.com &> /dev/null; then
    print_status "Network connectivity to AWS STS is working"
else
    print_error "Network connectivity to AWS STS failed"
fi

# Summary and recommendations
echo ""
print_info "=== DIAGNOSTIC SUMMARY ==="

echo ""
print_info "Possible issues and solutions:"
echo ""
echo "1. **Invalid Credentials**:"
echo "   - Access key or secret key is incorrect"
echo "   - Credentials have been rotated/changed"
echo "   - Solution: Get fresh credentials from your colleague"
echo ""
echo "2. **Expired Credentials**:"
echo "   - Temporary credentials have expired"
echo "   - Solution: Refresh temporary credentials"
echo ""
echo "3. **Wrong Region**:"
echo "   - Credentials might be for a different region"
echo "   - Solution: Try different regions"
echo ""
echo "4. **Network Issues**:"
echo "   - Firewall blocking AWS API calls"
echo "   - Proxy interfering with requests"
echo "   - Solution: Check network settings"
echo ""
echo "5. **Account Issues**:"
echo "   - AWS account is suspended"
echo "   - User account is disabled"
echo "   - Solution: Contact AWS support"

echo ""
print_info "Next steps:"
echo "1. Verify credentials with your colleague"
echo "2. Check if credentials are temporary and need refresh"
echo "3. Try different regions if applicable"
echo "4. Check network connectivity"
echo "5. Contact AWS support if account issues"

echo ""
print_info "Manual credential test:"
echo "aws sts get-caller-identity --region eu-north-1"

echo ""
print_status "Diagnostic completed!"



