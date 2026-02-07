# AWS S3 Setup Guide

## Step 1: Create S3 Bucket

1. Go to [AWS S3 Console](https://console.aws.amazon.com/s3/)
2. Click **"Create bucket"**
3. Configure:
   - **Bucket name**: `crm-api-production` (or your preferred name)
   - **AWS Region**: Choose your region (e.g., `us-east-1`)
   - **Block Public Access**: Keep enabled (unless you need public files)
   - **Versioning**: Optional (enable if you want file versioning)
   - **Encryption**: Enable (SSE-S3 or SSE-KMS)
4. Click **"Create bucket"**

## Step 2: Create IAM User

1. Go to [AWS IAM Console](https://console.aws.amazon.com/iam/)
2. Click **"Users"** → **"Create user"**
3. **User name**: `crm-api-s3-user`
4. Click **"Next"**

### Create IAM Policy

1. Click **"Create policy"** (opens new tab)
2. Switch to **JSON** tab
3. Replace `YOUR_BUCKET_NAME` with your actual bucket name in the policy below:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:PutObject",
        "s3:GetObject",
        "s3:DeleteObject",
        "s3:PutObjectAcl"
      ],
      "Resource": "arn:aws:s3:::YOUR_BUCKET_NAME/*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket",
        "s3:GetBucketLocation"
      ],
      "Resource": "arn:aws:s3:::YOUR_BUCKET_NAME"
    }
  ]
}
```

4. Click **"Next"**
5. **Policy name**: `CrmApiS3Access`
6. Click **"Create policy"**

### Attach Policy to User

1. Go back to the user creation tab
2. Click **"Refresh"** next to policies
3. Search for `CrmApiS3Access`
4. Select the policy
5. Click **"Next"** → **"Create user"**

## Step 3: Create Access Keys

1. Click on the user you just created (`crm-api-s3-user`)
2. Go to **"Security credentials"** tab
3. Scroll to **"Access keys"** section
4. Click **"Create access key"**
5. Select **"Application running outside AWS"**
6. Click **"Next"** → **"Create access key"**
7. **IMPORTANT**: Copy both:
   - **Access key ID** (starts with `AKIA...`)
   - **Secret access key** (click "Show" to reveal)
   
   ⚠️ **Save these immediately - you won't be able to see the secret key again!**

## Step 4: Configure Credentials in Rails

You have **two options** for storing credentials:

### Option A: Rails Encrypted Credentials (Recommended for Production)

1. Edit Rails credentials:
   ```bash
   cd backend/crm_api
   EDITOR="nano" bin/rails credentials:edit
   # or use your preferred editor: vim, code, etc.
   ```

2. Add AWS credentials in YAML format:
   ```yaml
   aws:
     access_key_id: YOUR_ACCESS_KEY_ID_HERE
     secret_access_key: YOUR_SECRET_ACCESS_KEY_HERE
   ```

3. Save and close the file

4. The credentials are automatically encrypted and stored in `config/credentials.yml.enc`
   - The `config/master.key` file is used to decrypt (keep this secret!)

### Option B: Environment Variables (Recommended for Development)

1. Create a `.env` file in `backend/crm_api/` (if using dotenv gem) or set environment variables:

   ```bash
   # For development, create .env file:
   cd backend/crm_api
   cat > .env << EOF
   AWS_ACCESS_KEY_ID=YOUR_ACCESS_KEY_ID_HERE
   AWS_SECRET_ACCESS_KEY=YOUR_SECRET_ACCESS_KEY_HERE
   AWS_REGION=us-east-1
   AWS_S3_BUCKET=crm-api-production
   EOF
   ```

2. Add `.env` to `.gitignore`:
   ```bash
   echo ".env" >> .gitignore
   ```

3. If using dotenv gem, add to `Gemfile`:
   ```ruby
   gem 'dotenv-rails', groups: [:development, :test]
   ```

## Step 5: Configure Environment Variables

Set these environment variables (or use Rails credentials):

- `AWS_ACCESS_KEY_ID`: Your access key ID
- `AWS_SECRET_ACCESS_KEY`: Your secret access key  
- `AWS_REGION`: Your S3 bucket region (e.g., `us-east-1`)
- `AWS_S3_BUCKET`: Your bucket name (e.g., `crm-api-production`)

**Note**: The `config/storage.yml` file is already configured to read from:
1. Rails credentials first (`Rails.application.credentials.dig(:aws, ...)`)
2. Environment variables as fallback (`ENV.fetch("AWS_ACCESS_KEY_ID", "")`)

## Step 6: Test the Setup

### For Development (Local Storage)
Development is already configured to use local storage. No changes needed.

### For Production (S3)
1. Set `RAILS_ENV=production` or configure your production environment
2. Ensure credentials are set (via Rails credentials or environment variables)
3. Test uploading a file through your application

### Manual Test (Rails Console)

```bash
cd backend/crm_api
bin/rails console

# In console:
ActiveStorage::Blob.service # Should show S3 service in production
```

## Security Best Practices

1. ✅ **Never commit** `.env` files or `config/master.key` to git
2. ✅ **Use IAM roles** instead of access keys when running on EC2/ECS
3. ✅ **Rotate access keys** regularly (every 90 days)
4. ✅ **Use least privilege** - only grant necessary S3 permissions
5. ✅ **Enable MFA** on your AWS root account
6. ✅ **Enable CloudTrail** to monitor S3 access

## Troubleshooting

### Error: "Access Denied"
- Check IAM policy permissions
- Verify bucket name matches policy
- Ensure access keys are correct

### Error: "Bucket does not exist"
- Verify bucket name in `AWS_S3_BUCKET` environment variable
- Check region matches bucket region

### Error: "Invalid credentials"
- Verify access key ID and secret access key are correct
- Check for extra spaces or newlines in credentials
