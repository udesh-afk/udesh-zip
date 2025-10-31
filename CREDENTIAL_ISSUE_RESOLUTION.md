# MAP-HMS AWS Deployment - Credential Issue Resolution

## 🚨 **Current Status: AWS Credentials Invalid**

The diagnostic shows that your AWS credentials are not working:
- ❌ Network connectivity to AWS STS failed
- ❌ Credentials don't work in any region
- ❌ All AWS service access failed

## 🔧 **Immediate Solutions**

### **Option 1: Get Fresh Credentials (Recommended)**

The credentials provided by your colleague appear to be invalid. Please ask your colleague to:

1. **Generate new AWS access keys**:
   - Go to AWS Console → IAM → Users → [Your User]
   - Security credentials → Create access key
   - Choose "Application running outside AWS"
   - Copy the new Access Key ID and Secret Access Key

2. **Verify the credentials work**:
   - Test them in AWS Console
   - Ensure they have the necessary permissions

3. **Provide updated credentials**:
   - Send you the new Access Key ID and Secret Access Key
   - Confirm the region is still `eu-north-1`

### **Option 2: Use AWS Console Direct Access**

If you can't get fresh credentials, you can deploy directly through AWS Console:

1. **Access EC2 via AWS Console**:
   - Go to AWS Console → EC2 → Instances
   - Find instance with IP `13.60.92.37`
   - Click "Connect" → "EC2 Instance Connect" or "Session Manager"

2. **Upload files manually**:
   - Use AWS Console file upload
   - Or use SCP/SFTP if SSH works

### **Option 3: Alternative Deployment Methods**

#### **A. Use AWS Systems Manager Session Manager**

1. **Enable Session Manager**:
   - Go to EC2 → Instances → Select instance
   - Actions → Security → Modify IAM role
   - Attach role: `AmazonSSMManagedInstanceCore`

2. **Connect via Session Manager**:
   - Go to Systems Manager → Session Manager
   - Start session with your instance

#### **B. Use AWS CloudShell**

1. **Open AWS CloudShell**:
   - Go to AWS Console → CloudShell
   - Upload your deployment files

2. **Deploy from CloudShell**:
   - Use CloudShell to connect to EC2
   - Run deployment commands

## 🚀 **Manual Deployment Process**

Once you have access to the EC2 instance (via any method above):

### **Step 1: Check Instance Status**

```bash
# Check if instance is running
sudo systemctl status httpd
sudo systemctl status php-fpm

# Check disk space
df -h

# Check memory
free -h
```

### **Step 2: Install Required Software**

```bash
# Update system
sudo yum update -y

# Install PHP and extensions
sudo yum install -y php php-pgsql php-redis php-gd php-mbstring php-xml php-zip php-curl php-fpm

# Install Composer
curl -sS https://getcomposer.org/installer | php
sudo mv composer.phar /usr/local/bin/composer

# Install Node.js
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs
```

### **Step 3: Deploy Application**

```bash
# Navigate to web directory
cd /var/www/html

# Create project directory
sudo mkdir -p map-hms
sudo chown ec2-user:ec2-user map-hms
cd map-hms

# Upload your project files here
# (Use SCP, SFTP, or AWS Console file upload)

# Install dependencies
composer install --no-dev --optimize-autoloader
npm install
npm run build
```

### **Step 4: Configure Environment**

```bash
# Create .env file
cat > .env << 'EOF'
APP_NAME=MAP-HMS
APP_ENV=production
APP_DEBUG=false
APP_KEY=base64:fAeBz1853U3BOlXL7KV9qdJz/ou0WT0E9klfxMl57MQ=
APP_URL=http://13.60.92.37

DB_CONNECTION=pgsql
DB_HOST=map-hms-db.cluster-c9iwqm6g8hmt.eu-north-1.rds.amazonaws.com
DB_HOST_READ=map-hms-db.cluster-ro-c9iwqm6g8hmt.eu-north-1.rds.amazonaws.com
DB_PORT=5432
DB_DATABASE=map-hms-db
DB_USERNAME=map-hms-user
DB_PASSWORD=a201be1M

REDIS_HOST=clustercfg.map-hms-redis.53gilo.eun1.cache.amazonaws.com
REDIS_PORT=6379
REDIS_PASSWORD=null
REDIS_CLIENT=phpredis
CACHE_DRIVER=redis
SESSION_DRIVER=redis
QUEUE_CONNECTION=redis

FILESYSTEM_DISK=s3
AWS_ACCESS_KEY_ID=your_aws_access_key_id_here
AWS_SECRET_ACCESS_KEY=your_aws_secret_access_key_here
AWS_DEFAULT_REGION=eu-north-1
AWS_BUCKET=map-hms-files
AWS_URL=https://map-hms-files-nagraj.s3.eu-north-1.amazonaws.com
AWS_USE_PATH_STYLE_ENDPOINT=false

FEATURE_ATTENDANCE=true
FEATURE_GATE_MODULE=true
FEATURE_LAUNDRY_MODULE=false
FEATURE_SPORTS_MODULE=false
FEATURE_OTP_STEPUP=false
FEATURE_ATTENDANCE_V2=true
FEATURE_ATTENDANCE_LEGACY_SOFTKILL=true
GATE_DEVICE_ENFORCEMENT=false
NOTICES_MODULE=true
FEATURE_SUPER_ADMIN_STAFF_MGMT=true
FEATURE_SUPER_ADMIN_REPORTS=true
FEATURE_ONBOARDING_V2=false

SESSION_LIFETIME=120
LOG_CHANNEL=stack
LOG_LEVEL=info
BROADCAST_DRIVER=log
EOF
```

### **Step 5: Run Laravel Setup**

```bash
# Generate application key
php artisan key:generate --force

# Set permissions
sudo chown -R apache:apache storage/
sudo chown -R apache:apache bootstrap/cache/
sudo chmod -R 775 storage/
sudo chmod -R 775 bootstrap/cache/

# Run migrations
php artisan migrate --force

# Seed database
php artisan db:seed --force

# Clear and cache configurations
php artisan optimize:clear
php artisan config:cache
php artisan route:cache
php artisan view:cache

# Create storage link
php artisan storage:link
```

### **Step 6: Configure Web Server**

```bash
# Configure Apache virtual host
sudo tee /etc/httpd/conf.d/map-hms.conf << 'EOF'
<VirtualHost *:80>
    ServerName 13.60.92.37
    DocumentRoot /var/www/html/map-hms/public
    
    <Directory /var/www/html/map-hms/public>
        AllowOverride All
        Require all granted
    </Directory>
    
    ErrorLog /var/log/httpd/map-hms_error.log
    CustomLog /var/log/httpd/map-hms_access.log combined
</VirtualHost>
EOF

# Restart web server
sudo systemctl restart httpd
sudo systemctl restart php-fpm
sudo systemctl enable httpd
sudo systemctl enable php-fpm
```

### **Step 7: Test Application**

```bash
# Test database connection
php artisan tinker --execute="DB::connection()->getPdo(); echo 'Database OK';"

# Test Redis connection
php artisan tinker --execute="Redis::ping(); echo 'Redis OK';"

# Test S3 connection
php artisan tinker --execute="Storage::disk('s3')->put('test.txt', 'OK'); echo 'S3 OK';"

# Test web access
curl http://13.60.92.37/healthz
curl http://13.60.92.37/admin
```

## 🆘 **Emergency Contact Information**

If you need immediate help:

1. **Contact your colleague** for fresh AWS credentials
2. **Check AWS Console** for instance status
3. **Use AWS Support** if account issues persist
4. **Consider alternative deployment** methods above

## 📋 **Quick Checklist**

- [ ] Get fresh AWS credentials from colleague
- [ ] Verify credentials work in AWS Console
- [ ] Check EC2 instance is running
- [ ] Verify security groups allow SSH/HTTP
- [ ] Access instance via AWS Console or SSH
- [ ] Upload and deploy application files
- [ ] Configure environment variables
- [ ] Run Laravel setup commands
- [ ] Test application functionality

## 🎯 **Expected Timeline**

- **Get fresh credentials**: 15 minutes
- **Deploy application**: 30-45 minutes
- **Test and verify**: 15 minutes
- **Total**: 1-2 hours

---

**Status**: Waiting for fresh AWS credentials  
**Priority**: High - Credential issue blocking deployment  
**Next Action**: Contact colleague for updated AWS credentials



