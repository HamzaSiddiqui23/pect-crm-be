This is a custom CRM backend.

Tech stack:
- Rails 7.1 API-only
- PostgreSQL
- AWS SES (inbound + outbound)
- AWS S3 for attachments & PDFs
- JWT auth (HttpOnly cookies)
- SolidQueue for background jobs

Core features:
- Users with roles (admin, sales)
- Leads created via inbound email (SES → S3 → SNS)
- File attachments per lead
- Quote generation as PDFs
- Email replies tracked per lead

Please follow Rails best practices.
Prefer service objects over fat controllers.