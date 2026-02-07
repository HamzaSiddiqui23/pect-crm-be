# AWS SES Inbound Email Setup Guide

This guide walks you through setting up AWS SES to receive inbound emails and forward them to your CRM application via webhooks.

## Overview

The setup process involves:
1. Setting up an S3 bucket to store inbound emails
2. Creating an SNS topic for notifications
3. Configuring SES to receive emails and store them in S3
4. Setting up SNS to notify your application via webhook
5. Configuring your domain's MX records to forward emails to SES

### Are S3 and SNS Required?

**For the current implementation: YES, both are required.**

- **S3**: Stores the raw email files. The job downloads and processes them from S3.
- **SNS**: Sends webhook notifications to your app when emails arrive. Without SNS, your app wouldn't know when to process emails.

**Alternative approaches** (would require code changes):
- **SES → Lambda → Direct processing**: No S3, no SNS webhook (but requires AWS Lambda setup)
- **SES → S3 only → Poll S3**: No SNS, but you'd need to poll S3 periodically (less efficient)
- **SES → SNS → Lambda**: No S3 storage, but requires Lambda to process immediately

The current architecture (S3 + SNS) is recommended because:
- ✅ Reliable: Emails are stored before processing
- ✅ Scalable: Can handle high email volumes
- ✅ Retry-friendly: Failed jobs can retry by re-downloading from S3
- ✅ Audit trail: Raw emails stored for compliance/debugging

## Prerequisites

- AWS account with appropriate permissions
- Domain name you control (for receiving emails)
- Rails application deployed and accessible via HTTPS (for webhook endpoint)
- AWS CLI installed (optional, but helpful)

## Step 1: Create S3 Bucket for Inbound Emails

1. Go to [AWS S3 Console](https://console.aws.amazon.com/s3/)
2. Click **"Create bucket"**
3. Configure:
   - **Bucket name**: `crm-inbound-emails` (or your preferred name)
   - **AWS Region**: Choose the same region as your SES (e.g., `us-east-1`)
   - **Block Public Access**: Keep enabled
   - **Versioning**: Optional (enable if you want email versioning)
   - **Encryption**: Enable (SSE-S3 or SSE-KMS)
4. Click **"Create bucket"**

### Configure S3 Bucket Policy

1. Go to your bucket → **Permissions** tab
2. Click **"Bucket policy"**
3. Add the following policy (replace `YOUR_BUCKET_NAME` and `YOUR_ACCOUNT_ID`):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowSESPuts",
      "Effect": "Allow",
      "Principal": {
        "Service": "ses.amazonaws.com"
      },
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::YOUR_BUCKET_NAME/*",
      "Condition": {
        "StringEquals": {
          "AWS:SourceAccount": "YOUR_ACCOUNT_ID"
        }
      }
    }
  ]
}
```

To find your AWS Account ID:
- Click on your username in the top-right corner of AWS Console
- Your Account ID is displayed there

## Step 2: Create SNS Topic for Notifications

1. Go to [AWS SNS Console](https://console.aws.amazon.com/sns/)
2. Click **"Create topic"**
3. Configure:
   - **Type**: Standard
   - **Name**: `crm-email-notifications` (or your preferred name)
   - **Display name**: (optional)
4. Click **"Create topic"**
5. **Copy the Topic ARN** - you'll need this later

### Create SNS Subscription

1. Click on your topic
2. Click **"Create subscription"**
3. Configure:
   - **Protocol**: HTTPS
   - **Endpoint**: `https://your-domain.com/webhooks/email` (your webhook URL)
   - **Enable raw message delivery**: Unchecked (default)
4. Click **"Create subscription"**
5. AWS will send a confirmation request to your endpoint
6. **Important**: Your endpoint must respond to the confirmation request (the webhook controller handles this automatically)

## Step 3: Verify Your Domain in SES

### Why Domain Verification is Required

**Domain verification is mandatory** for SES to receive emails. This is an AWS security requirement that:
- Prevents spam and abuse
- Proves you own the domain
- Enables email authentication (DKIM, SPF)

**Important**: You **CANNOT** directly use Hotmail, Gmail, Outlook, or other email providers with SES. SES only receives emails sent **TO your domain** (e.g., `leads@yourdomain.com`).

### Using External Email Providers (Hotmail, Gmail, etc.)

You have **two options** if you want to use external email addresses:

#### Option A: Forward Emails FROM External Provider TO Your Domain

1. Set up email forwarding in your external provider:
   - **Hotmail/Outlook**: Settings → Mail → Forwarding
   - **Gmail**: Settings → Forwarding and POP/IMAP → Add forwarding address
   - Forward emails to: `leads@yourdomain.com` (or your SES domain)

2. Verify your domain in SES (see below)
3. Configure MX records to point to SES
4. Emails sent to your Hotmail/Gmail will forward to SES → Your CRM

**Pros**: Use familiar email addresses, keep existing email
**Cons**: Requires forwarding setup, slight delay

#### Option B: Use a Catch-All Address at Your Domain

1. Verify your domain in SES
2. Configure a catch-all rule in SES receipt rules (matches all `*@yourdomain.com`)
3. Give out addresses like `leads@yourdomain.com`, `info@yourdomain.com`, etc.
4. All emails to your domain go to SES → Your CRM

**Pros**: Direct to CRM, no forwarding needed, professional addresses
**Cons**: Need to own/manage a domain

### Verify Your Domain in SES

1. Go to [AWS SES Console](https://console.aws.amazon.com/ses/)
2. Make sure you're in a region that supports SES (e.g., `us-east-1`, `us-west-2`, `eu-west-1`)
3. Click **"Verified identities"** in the left sidebar
4. Click **"Create identity"**
5. Select **"Domain"**
6. Enter your domain name (e.g., `example.com`)
7. Click **"Create identity"**

### Verify Domain Ownership

AWS will provide DNS records to add to your domain:

1. Go to your domain's DNS provider (e.g., Route 53, Cloudflare, GoDaddy)
2. Add the provided **TXT record** for domain verification
3. Add the provided **DKIM records** (CNAME records) for email authentication
4. Wait for verification (can take up to 72 hours, usually much faster)

**Note**: If you're in SES Sandbox mode, you can only send/receive emails from verified addresses. To move out of sandbox, request production access in SES Console.

### Don't Have a Domain?

If you don't own a domain, you have these options:
1. **Buy a domain** (cheap, ~$10-15/year from Namecheap, GoDaddy, etc.)
2. **Use a subdomain** of an existing domain you control
3. **Use email forwarding services** that forward to your SES domain (requires domain ownership)

## Step 4: Create SES Receipt Rule Set

1. In SES Console, go to **"Email receiving"** → **"Rule sets"**
2. Click **"Create rule set"**
3. Enter a name: `crm-inbound-rule-set`
4. Click **"Create rule set"**
5. **Activate** the rule set (click "Set as active rule set")

### Create Receipt Rule

1. Click **"Create rule"** in your active rule set
2. **Step 1 - Recipients**:
   - Select **"Use a recipient condition"**
   - Choose how to match recipients:
     - **"Recipient is"**: Enter specific email (e.g., `leads@example.com`)
     - **"Recipient ends with"**: Enter domain (e.g., `@example.com`) to catch all emails
   - Click **"Next"**

3. **Step 2 - Actions**:
   - Click **"Add action"** → **"S3"**
   - **S3 bucket**: Select your bucket (`crm-inbound-emails`)
   - **Object key prefix**: (optional) e.g., `emails/` to organize emails
   - **KMS key**: (optional) Leave default for SSE-S3
   - Click **"Add action"** again → **"SNS"**
   - **SNS topic**: Select your topic (`crm-email-notifications`)
   - **Encoding**: UTF-8
   - Click **"Next"**

4. **Step 3 - Rule details**:
   - **Rule name**: `crm-inbound-rule`
   - **Require TLS**: Recommended (enabled)
   - **Enable spam and virus scanning**: Recommended (enabled)
   - Click **"Next"**

5. **Step 4 - Review and create**:
   - Review your configuration
   - Click **"Create rule"**

## Step 5: Configure Email Forwarding (For Outlook/Microsoft 365 Hosted Domains)

**Best Approach: Subdomain Method** (Recommended for `pect.com.pk` with Outlook)

This approach keeps your main domain using Outlook while forwarding CRM emails to SES via a subdomain. This is the safest and most flexible option.

### Why This Approach?

- ✅ **No disruption**: Your main domain (`pect.com.pk`) continues using Outlook normally
- ✅ **Selective forwarding**: Only forward specific addresses (like `leads@pect.com.pk`) to CRM
- ✅ **Easy to manage**: Clear separation between regular email and CRM emails
- ✅ **Reversible**: Easy to change or remove without affecting existing email

### Step-by-Step Setup

#### Step 5.1: Create and Verify Subdomain in SES

1. **Choose a subdomain name** (e.g., `crm.pect.com.pk` or `mail.pect.com.pk`)
   - We'll use `crm.pect.com.pk` in this example

2. **Verify the subdomain in AWS SES**:
   - Go to [AWS SES Console](https://console.aws.amazon.com/ses/) → **Verified identities**
   - Click **"Create identity"** → Select **"Domain"**
   - Enter: `crm.pect.com.pk` (NOT `pect.com.pk`)
   - Click **"Create identity"**

3. **Add DNS records for verification**:
   - AWS will provide DNS records to add:
     - **TXT record** for domain verification
     - **DKIM records** (CNAME records) for email authentication
   - Go to your DNS provider (where `pect.com.pk` DNS is managed)
   - Add these records for the `crm` subdomain
   - Wait for verification (usually 5-30 minutes, can take up to 72 hours)

#### Step 5.2: Add MX Record for Subdomain

1. **In your DNS provider**, add an MX record for the subdomain:
   - **Name/Host**: `crmmail`
   - **Type**: `MX`
   - **Priority**: `10`
   - **Value/Target**: `inbound-smtp.us-east-2.amazonaws.com`
     - Replace `REGION` with your SES region:
       - **us-east-1**: `inbound-smtp.us-east-2.amazonaws.com`
       - **us-west-2**: `inbound-smtp.us-west-2.amazonaws.com`
       - **eu-west-1**: `inbound-smtp.eu-west-1.amazonaws.com`
       - **ap-southeast-1**: `inbound-smtp.ap-southeast-1.amazonaws.com`
       - **ap-southeast-2**: `inbound-smtp.ap-southeast-2.amazonaws.com`

2. **Example DNS record**:
   ```
   Name: crm
   Type: MX
   Priority: 10
   Value: inbound-smtp.us-east-1.amazonaws.com
   ```

3. **Verify MX record** (after DNS propagation, usually 5-30 minutes):
   ```bash
   dig MX crm.pect.com.pk
   ```
   Should return: `crm.pect.com.pk. IN MX 10 inbound-smtp.us-east-1.amazonaws.com.`

#### Step 5.3: Configure SES Receipt Rule for Subdomain

1. In SES Console → **Email receiving** → **Rule sets** → Your active rule set
2. Click **"Create rule"** (or edit existing rule)
3. **Step 1 - Recipients**:
   - Select **"Use a recipient condition"**
   - Choose **"Recipient ends with"**
   - Enter: `@crm.pect.com.pk` (to catch all emails to the subdomain)
   - Click **"Next"**

4. **Step 2 - Actions**:
   - Add **S3 action**: Select your bucket (`crm-inbound-emails`)
   - Add **SNS action**: Select your topic (`crm-email-notifications`)
   - Click **"Next"**

5. **Step 3 - Rule details**:
   - **Rule name**: `crm-subdomain-rule`
   - **Require TLS**: Enabled (recommended)
   - **Enable spam and virus scanning**: Enabled (recommended)
   - Click **"Next"** → **"Create rule"**

#### Step 5.4: Set Up Forwarding in Microsoft 365/Outlook

1. **Go to [Microsoft 365 Admin Center](https://admin.microsoft.com/)**
2. Navigate to **Users** → **Active users**
3. **Option A: Forward existing mailbox**:
   - Find the mailbox you want to forward (e.g., `support@pect.com.pk`)
   - Click on the user/mailbox
   - Go to **Mail** tab → **Email forwarding**
   - Enable **"Forward all emails sent to this mailbox"**
   - Enter forwarding address: `support@crmmail.pect.com.pk`
   - Click **Save**

4. **Option B: Create new shared mailbox** (if address doesn't exist):
   - Go to **Groups** → **Shared mailboxes** → **Add a mailbox**
   - Enter email: `support@pect.com.pk`
   - After creation, go to **Mail** tab → **Email forwarding**
   - Forward to: `support@crmmail.pect.com.pk`

5. **Microsoft 365 may require verification**:
   - If prompted, you may need to verify `crmmail.pect.com.pk` first
   - This is usually automatic if the subdomain is properly configured

### How It Works

**Email Flow**:
1. Customer sends email to: `leads@pect.com.pk`
2. Email arrives at Microsoft 365 (Outlook)
3. Outlook forwards to: `leads@crm.pect.com.pk`
4. Email goes to SES (via MX record on subdomain)
5. SES stores in S3 and sends SNS notification
6. Your webhook receives notification
7. Background job processes email → Creates Lead/Activity in CRM

**Result**:
- ✅ Regular emails (`user@pect.com.pk`) → Still go to Outlook normally
- ✅ CRM emails (`leads@pect.com.pk`) → Forwarded to `crm.pect.com.pk` → SES → Your CRM
- ✅ No disruption to existing email setup

### Testing the Setup

1. **Test email forwarding**:
   - Send a test email to `leads@pect.com.pk` from an external email
   - Check that it forwards to `leads@crm.pect.com.pk`
   - Verify it appears in your S3 bucket
   - Check your CRM for the new Lead/Activity

2. **Verify regular emails still work**:
   - Send email to a regular address (e.g., `info@pect.com.pk` without forwarding)
   - Should still arrive in Outlook normally

### Troubleshooting Forwarding

**Forwarding not working?**
- Check Microsoft 365 forwarding is enabled and saved
- Verify the forwarding address (`leads@crm.pect.com.pk`) is correct
- Check if Microsoft 365 requires verification of the forwarding address
- Wait a few minutes for changes to propagate

**Emails not reaching SES?**
- Verify MX record for `crm.pect.com.pk` is correct: `dig MX crm.pect.com.pk`
- Check subdomain is verified in SES
- Verify SES receipt rule matches `@crm.pect.com.pk`
- Check S3 bucket for stored emails

### Alternative: Multiple Addresses

You can forward multiple addresses:
- `leads@pect.com.pk` → `leads@crm.pect.com.pk`
- `info@pect.com.pk` → `info@crm.pect.com.pk`
- `support@pect.com.pk` → `support@crm.pect.com.pk`

All will be caught by the SES rule matching `@crm.pect.com.pk` and processed by your CRM.

## Step 6: Configure Your Rails Application

### Update Rails Credentials

1. Edit Rails credentials:
   ```bash
   cd backend/crm_api
   EDITOR="nano" bin/rails credentials:edit
   ```

2. Add AWS SES/S3 configuration:
   ```yaml
   aws:
     access_key_id: YOUR_ACCESS_KEY_ID
     secret_access_key: YOUR_SECRET_ACCESS_KEY
     region: us-east-1
     s3_bucket: crm-inbound-emails
     ses_region: us-east-1
   ```

3. Save and close

### Environment Variables (Alternative)

If using environment variables instead:

```bash
export AWS_ACCESS_KEY_ID=your_access_key_id
export AWS_SECRET_ACCESS_KEY=your_secret_access_key
export AWS_REGION=us-east-1
export AWS_S3_BUCKET=crm-inbound-emails
```

### Verify Webhook Endpoint is Accessible

1. Ensure your Rails application is deployed and accessible via HTTPS
2. Test the webhook endpoint:
   ```bash
   curl -X POST https://your-domain.com/webhooks/email \
     -H "Content-Type: application/json" \
     -d '{"Type":"SubscriptionConfirmation","SubscribeURL":"https://example.com"}'
   ```

3. The endpoint should return `200 OK`

## Step 7: Test the Setup

### Test Email Reception

1. Send a test email to your configured address (e.g., `test@example.com`)
2. Check S3 bucket - you should see the email file
3. Check SNS topic - you should see a notification
4. Check your Rails logs - you should see the webhook being called
5. Check your database - a new Lead or Activity should be created

### Monitor SNS Subscription

1. Go to SNS Console → Your topic → Subscriptions
2. Check subscription status:
   - **Confirmed**: ✅ Working correctly
   - **Pending confirmation**: ⚠️ Waiting for confirmation (check your webhook endpoint)
   - **Failed**: ❌ Check endpoint URL and HTTPS certificate

### Debugging Tips

1. **Check S3 bucket**: Verify emails are being stored
2. **Check SNS notifications**: View messages in SNS topic
3. **Check Rails logs**: Look for webhook requests and job processing
4. **Check background jobs**: Ensure `ProcessInboundEmailJob` is running
5. **Verify MX records**: Use `dig MX example.com` to verify DNS

## Step 8: Security Considerations

### SNS Message Verification (Recommended)

Update `EmailWebhookController` to verify SNS message signatures:

1. Add to `Gemfile`:
   ```ruby
   gem 'aws-sdk-sns'
   ```

2. Update webhook controller to verify signatures:
   ```ruby
   def verify_sns_message(body)
     verifier = Aws::SNS::MessageVerifier.new
     verifier.authentic?(body)
   rescue StandardError => e
     Rails.logger.error "SNS verification failed: #{e.message}"
     false
   end
   ```

### Rate Limiting

Consider adding rate limiting to the webhook endpoint to prevent abuse:

```ruby
# In config/application.rb or initializer
config.middleware.use Rack::Attack
```

### IP Whitelisting (Optional)

You can restrict webhook access to AWS IP ranges, though SNS signature verification is more secure.

## Step 9: Production Checklist

- [ ] Domain verified in SES
- [ ] MX records configured correctly
- [ ] S3 bucket created and configured
- [ ] SNS topic created and subscription confirmed
- [ ] SES receipt rule set active
- [ ] Webhook endpoint accessible via HTTPS
- [ ] SNS message verification enabled
- [ ] Background jobs processing emails
- [ ] Monitoring and logging configured
- [ ] Error handling and retry logic in place

## Troubleshooting

### Emails Not Being Received

1. **Check MX records**: Verify DNS propagation
   ```bash
   dig MX example.com
   ```

2. **Check SES verification**: Ensure domain is verified
3. **Check receipt rules**: Verify rule is active and matches recipients
4. **Check S3 bucket**: Verify emails are being stored
5. **Check SNS**: Verify notifications are being sent

### Webhook Not Receiving Notifications

1. **Check subscription status**: Should be "Confirmed"
2. **Check endpoint URL**: Must be HTTPS and accessible
3. **Check Rails logs**: Look for incoming requests
4. **Test manually**: Send test SNS notification
5. **Check CORS**: If applicable, ensure CORS is configured

### Emails Not Creating Leads/Activities

1. **Check background jobs**: Ensure jobs are processing
2. **Check Rails logs**: Look for job errors
3. **Check database**: Verify records are being created
4. **Check email parsing**: Verify Mail gem is parsing correctly
5. **Check service logic**: Review `EmailProcessingService` logs

### Common Errors

**"Access Denied" when storing in S3**
- Check S3 bucket policy allows SES service
- Verify AWS account ID matches

**"Subscription not confirmed"**
- Webhook endpoint must respond to confirmation request
- Check endpoint is accessible via HTTPS
- Verify webhook controller handles `SubscriptionConfirmation` type

**"Invalid SNS message signature"**
- Enable SNS signature verification
- Ensure request body is not modified before verification

## Additional Resources

- [AWS SES Inbound Email Documentation](https://docs.aws.amazon.com/ses/latest/dg/receiving-email.html)
- [AWS SNS Documentation](https://docs.aws.amazon.com/sns/latest/dg/welcome.html)
- [AWS S3 Documentation](https://docs.aws.amazon.com/s3/latest/userguide/)
- [SES Receipt Rules](https://docs.aws.amazon.com/ses/latest/dg/receiving-email-receipt-rules.html)

## Support

If you encounter issues:
1. Check AWS CloudWatch logs for SES, SNS, and S3
2. Review Rails application logs
3. Check background job queue status
4. Verify all AWS credentials and permissions
