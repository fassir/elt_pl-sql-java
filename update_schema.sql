-- Add Customer Tier column for Segmentation Logic
ALTER TABLE dw_users ADD customer_tier VARCHAR2(20) DEFAULT 'STANDARD';
