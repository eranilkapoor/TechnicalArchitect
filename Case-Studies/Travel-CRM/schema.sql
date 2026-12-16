-- Travel Management CRM - MySQL 8 Schema
-- Date generated: 2025-08-26
-- Charset & engine defaults
SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE DATABASE IF NOT EXISTS travel_crm CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE travel_crm;

-- Phase 1: Core Entities
CREATE TABLE partners (
  id CHAR(36) PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  domain VARCHAR(150),
  country VARCHAR(60),
  currency CHAR(3) DEFAULT 'INR',
  status ENUM('active','suspended') DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE roles (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NULL,
  name VARCHAR(60) NOT NULL,
  permissions JSON NULL,
  CONSTRAINT fk_roles_partner FOREIGN KEY (partner_id) REFERENCES partners(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE users (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NULL,
  role_id CHAR(36) NOT NULL,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(120) NOT NULL UNIQUE,
  phone VARCHAR(30),
  password_hash VARCHAR(255) NOT NULL,
  status ENUM('active','invited','disabled') DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_users_partner FOREIGN KEY (partner_id) REFERENCES partners(id) ON DELETE SET NULL,
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(id)
) ENGINE=InnoDB;

CREATE TABLE leads (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  owner_id CHAR(36) NOT NULL,
  source ENUM('web','referral','walkin','import','api') DEFAULT 'web',
  name VARCHAR(140) NOT NULL,
  email VARCHAR(120),
  phone VARCHAR(30),
  status ENUM('new','in_progress','won','lost') DEFAULT 'new',
  notes TEXT,
  tags JSON,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_leads_partner (partner_id),
  INDEX idx_leads_owner (owner_id),
  CONSTRAINT fk_leads_partner FOREIGN KEY (partner_id) REFERENCES partners(id),
  CONSTRAINT fk_leads_owner FOREIGN KEY (owner_id) REFERENCES users(id)
) ENGINE=InnoDB;

CREATE TABLE customers (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  name VARCHAR(140) NOT NULL,
  email VARCHAR(120),
  phone VARCHAR(30),
  passport_no VARCHAR(40),
  dob DATE,
  gstin VARCHAR(20),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_customers_partner (partner_id),
  CONSTRAINT fk_customers_partner FOREIGN KEY (partner_id) REFERENCES partners(id)
) ENGINE=InnoDB;

-- Vendors & Products (Phase 2+)
CREATE TABLE vendors (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  type ENUM('hotel','transport','activity','agent','other') NOT NULL,
  name VARCHAR(160) NOT NULL,
  email VARCHAR(120),
  phone VARCHAR(30),
  country VARCHAR(60),
  city VARCHAR(60),
  tax_id VARCHAR(40),
  rating DECIMAL(3,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_vendors_partner (partner_id),
  CONSTRAINT fk_vendors_partner FOREIGN KEY (partner_id) REFERENCES partners(id)
) ENGINE=InnoDB;

CREATE TABLE destinations (
  id CHAR(36) PRIMARY KEY,
  name VARCHAR(140) NOT NULL,
  country VARCHAR(60),
  region VARCHAR(60),
  description TEXT
) ENGINE=InnoDB;

CREATE TABLE hotels (
  id CHAR(36) PRIMARY KEY,
  vendor_id CHAR(36) NOT NULL,
  destination_id CHAR(36) NOT NULL,
  name VARCHAR(180) NOT NULL,
  stars TINYINT,
  address VARCHAR(255),
  INDEX idx_hotels_vendor (vendor_id),
  INDEX idx_hotels_destination (destination_id),
  CONSTRAINT fk_hotels_vendor FOREIGN KEY (vendor_id) REFERENCES vendors(id),
  CONSTRAINT fk_hotels_destination FOREIGN KEY (destination_id) REFERENCES destinations(id)
) ENGINE=InnoDB;

CREATE TABLE activities (
  id CHAR(36) PRIMARY KEY,
  vendor_id CHAR(36) NOT NULL,
  destination_id CHAR(36) NOT NULL,
  name VARCHAR(180) NOT NULL,
  category VARCHAR(80),
  price_from DECIMAL(12,2) DEFAULT 0,
  INDEX idx_activities_vendor (vendor_id),
  INDEX idx_activities_destination (destination_id),
  CONSTRAINT fk_activities_vendor FOREIGN KEY (vendor_id) REFERENCES vendors(id),
  CONSTRAINT fk_activities_destination FOREIGN KEY (destination_id) REFERENCES destinations(id)
) ENGINE=InnoDB;

-- Itineraries (Phase 2)
CREATE TABLE itineraries (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  customer_id CHAR(36) NOT NULL,
  title VARCHAR(180) NOT NULL,
  destination_ids JSON,
  notes TEXT,
  total_price DECIMAL(12,2) DEFAULT 0,
  currency CHAR(3) DEFAULT 'INR',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_itineraries_partner FOREIGN KEY (partner_id) REFERENCES partners(id),
  CONSTRAINT fk_itineraries_customer FOREIGN KEY (customer_id) REFERENCES customers(id)
) ENGINE=InnoDB;

CREATE TABLE itinerary_days (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  itinerary_id CHAR(36) NOT NULL,
  day_no INT NOT NULL,
  date DATE,
  title VARCHAR(180),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_itinerary_days_itinerary (itinerary_id),
  CONSTRAINT fk_itinerary_days FOREIGN KEY (itinerary_id) REFERENCES itineraries(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE itinerary_items (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  itinerary_id CHAR(36) NOT NULL,
  day_no INT NOT NULL,
  item_type ENUM('hotel','activity','transport','note') NOT NULL,
  ref_id CHAR(36) NULL,
  description TEXT,
  start_time VARCHAR(10),
  end_time VARCHAR(10),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_itinerary_items_itinerary (itinerary_id),
  CONSTRAINT fk_itinerary_items FOREIGN KEY (itinerary_id) REFERENCES itineraries(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Bookings (Phase 1/2)
CREATE TABLE bookings (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  customer_id CHAR(36) NOT NULL,
  itinerary_id CHAR(36) NULL,
  type ENUM('hotel','flight','activity','package','custom') NOT NULL,
  status ENUM('pending','confirmed','cancelled','completed') DEFAULT 'pending',
  vendor_id CHAR(36) NULL,
  check_in DATE NULL,
  check_out DATE NULL,
  quantity INT DEFAULT 1,
  currency CHAR(3) DEFAULT 'INR',
  gross_amount DECIMAL(12,2) DEFAULT 0,
  tax_amount DECIMAL(12,2) DEFAULT 0,
  net_amount DECIMAL(12,2) DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_bookings_partner (partner_id),
  INDEX idx_bookings_customer (customer_id),
  CONSTRAINT fk_bookings_partner FOREIGN KEY (partner_id) REFERENCES partners(id),
  CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id) REFERENCES customers(id),
  CONSTRAINT fk_bookings_vendor FOREIGN KEY (vendor_id) REFERENCES vendors(id),
  CONSTRAINT fk_bookings_itinerary FOREIGN KEY (itinerary_id) REFERENCES itineraries(id)
) ENGINE=InnoDB;

-- Invoices (Phase 1)
CREATE TABLE invoices (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  booking_id CHAR(36) NOT NULL,
  number VARCHAR(40) UNIQUE,
  date DATE NOT NULL,
  due_date DATE,
  subtotal DECIMAL(12,2) DEFAULT 0,
  tax DECIMAL(12,2) DEFAULT 0,
  total DECIMAL(12,2) DEFAULT 0,
  currency CHAR(3) DEFAULT 'INR',
  status ENUM('draft','issued','paid','void') DEFAULT 'draft',
  gst_gstin VARCHAR(20),
  gst_cgst DECIMAL(12,2) DEFAULT 0,
  gst_sgst DECIMAL(12,2) DEFAULT 0,
  gst_igst DECIMAL(12,2) DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_invoices_partner (partner_id),
  INDEX idx_invoices_booking (booking_id),
  CONSTRAINT fk_invoices_partner FOREIGN KEY (partner_id) REFERENCES partners(id),
  CONSTRAINT fk_invoices_booking FOREIGN KEY (booking_id) REFERENCES bookings(id)
) ENGINE=InnoDB;

-- Payments (Phase 1/2)
CREATE TABLE payments (
  id CHAR(36) PRIMARY KEY,
  invoice_id CHAR(36) NOT NULL,
  method ENUM('upi','card','netbanking','paypal','stripe','cash','cheque') NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  currency CHAR(3) DEFAULT 'INR',
  status ENUM('initiated','success','failed','refunded') DEFAULT 'initiated',
  gateway_txn_id VARCHAR(80),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_payments_invoice (invoice_id),
  CONSTRAINT fk_payments_invoice FOREIGN KEY (invoice_id) REFERENCES invoices(id)
) ENGINE=InnoDB;

-- Offers & Promotions (Phase 3)
CREATE TABLE offers (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NULL,
  code VARCHAR(40) UNIQUE NOT NULL,
  title VARCHAR(160),
  description TEXT,
  discount_type ENUM('flat','percent') NOT NULL,
  discount_value DECIMAL(10,2) NOT NULL,
  valid_from DATE,
  valid_to DATE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_offers_partner (partner_id),
  CONSTRAINT fk_offers_partner FOREIGN KEY (partner_id) REFERENCES partners(id)
) ENGINE=InnoDB;

-- Files (Phase 2+)
CREATE TABLE files (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  owner_id CHAR(36) NULL,
  filename VARCHAR(255) NOT NULL,
  mime_type VARCHAR(120),
  storage_key VARCHAR(255) NOT NULL,
  size_bytes BIGINT DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_files_partner (partner_id),
  CONSTRAINT fk_files_partner FOREIGN KEY (partner_id) REFERENCES partners(id),
  CONSTRAINT fk_files_owner FOREIGN KEY (owner_id) REFERENCES users(id)
) ENGINE=InnoDB;

-- Notifications (Phase 2/4)
CREATE TABLE notifications (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  channel ENUM('email','sms','whatsapp','push') NOT NULL,
  recipient VARCHAR(160) NOT NULL,
  template_id VARCHAR(80),
  payload JSON,
  status ENUM('queued','sent','failed') DEFAULT 'queued',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_notifications_partner (partner_id),
  CONSTRAINT fk_notifications_partner FOREIGN KEY (partner_id) REFERENCES partners(id)
) ENGINE=InnoDB;

-- Integrations (Phase 2/4)
CREATE TABLE integration_providers (
  id CHAR(36) PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  category ENUM('gds','payments','accounting','messaging') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE integration_credentials (
  id CHAR(36) PRIMARY KEY,
  partner_id CHAR(36) NOT NULL,
  provider_id CHAR(36) NOT NULL,
  credentials JSON NOT NULL,
  status ENUM('active','revoked') DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_integrations_partner FOREIGN KEY (partner_id) REFERENCES partners(id),
  CONSTRAINT fk_integrations_provider FOREIGN KEY (provider_id) REFERENCES integration_providers(id)
) ENGINE=InnoDB;

-- Audit & Logs (Phase 4)
CREATE TABLE audit_logs (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  partner_id CHAR(36) NULL,
  user_id CHAR(36) NULL,
  entity VARCHAR(80) NOT NULL,
  entity_id CHAR(36) NULL,
  action VARCHAR(40) NOT NULL,
  before_json JSON NULL,
  after_json JSON NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_partner (partner_id),
  INDEX idx_audit_entity (entity, entity_id)
) ENGINE=InnoDB;
