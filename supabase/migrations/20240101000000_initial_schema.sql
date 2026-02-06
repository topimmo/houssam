-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ENUM Types
CREATE TYPE user_role AS ENUM ('admin', 'seller_store', 'repair_shop', 'advertiser', 'user');
CREATE TYPE listing_status AS ENUM ('draft', 'pending', 'approved', 'rejected', 'hidden');
CREATE TYPE shop_status AS ENUM ('pending', 'approved', 'rejected', 'hidden');
CREATE TYPE campaign_status AS ENUM ('pending', 'active', 'paused', 'completed', 'rejected');
CREATE TYPE booking_status AS ENUM ('pending', 'confirmed', 'cancelled');
CREATE TYPE ad_slot AS ENUM ('top', 'bottom');
CREATE TYPE page_key AS ENUM ('home', 'categories', 'listings', 'listing_details', 'repair_shops', 'repair_shop_details');
CREATE TYPE contact_type AS ENUM ('whatsapp', 'phone', 'email');
CREATE TYPE review_target_type AS ENUM ('listing', 'repair_shop');
CREATE TYPE social_platform AS ENUM ('facebook', 'tiktok');
CREATE TYPE social_post_status AS ENUM ('pending', 'scheduled', 'published', 'failed', 'manual');

-- Profiles table
CREATE TABLE profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT,
  phone TEXT,
  whatsapp TEXT,
  avatar_url TEXT,
  role user_role DEFAULT 'user',
  city TEXT,
  is_verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Categories table
CREATE TABLE categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name_fr TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  icon TEXT,
  parent_id UUID REFERENCES categories(id),
  sort_order INT DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Cities table
CREATE TABLE cities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name_fr TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  region_fr TEXT,
  region_ar TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  sort_order INT DEFAULT 0
);

-- Listings table
CREATE TABLE listings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  category_id UUID REFERENCES categories(id),
  city_id UUID REFERENCES cities(id),
  title_fr TEXT NOT NULL,
  title_ar TEXT,
  slug TEXT UNIQUE NOT NULL,
  description_fr TEXT,
  description_ar TEXT,
  price DECIMAL(12,2),
  price_negotiable BOOLEAN DEFAULT FALSE,
  condition TEXT,
  brand TEXT,
  model TEXT,
  status listing_status DEFAULT 'draft',
  contact_phone TEXT,
  contact_whatsapp TEXT,
  contact_email TEXT,
  views_count INT DEFAULT 0,
  featured BOOLEAN DEFAULT FALSE,
  featured_until TIMESTAMPTZ,
  meta_title TEXT,
  meta_description TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  approved_at TIMESTAMPTZ,
  approved_by UUID REFERENCES profiles(id)
);

-- Listing images table
CREATE TABLE listing_images (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  alt_text TEXT,
  sort_order INT DEFAULT 0,
  is_primary BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Repair shops table
CREATE TABLE repair_shops (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  city_id UUID REFERENCES cities(id),
  name_fr TEXT NOT NULL,
  name_ar TEXT,
  slug TEXT UNIQUE NOT NULL,
  description_fr TEXT,
  description_ar TEXT,
  address TEXT,
  latitude DECIMAL(10,8),
  longitude DECIMAL(11,8),
  phone TEXT,
  whatsapp TEXT,
  email TEXT,
  website TEXT,
  logo_url TEXT,
  cover_url TEXT,
  specialties TEXT[],
  working_hours JSONB,
  status shop_status DEFAULT 'pending',
  views_count INT DEFAULT 0,
  rating_avg DECIMAL(3,2) DEFAULT 0,
  rating_count INT DEFAULT 0,
  featured BOOLEAN DEFAULT FALSE,
  meta_title TEXT,
  meta_description TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  approved_at TIMESTAMPTZ,
  approved_by UUID REFERENCES profiles(id)
);

-- Shop images table
CREATE TABLE shop_images (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  shop_id UUID NOT NULL REFERENCES repair_shops(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  alt_text TEXT,
  sort_order INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Reviews table
CREATE TABLE reviews (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  target_type review_target_type NOT NULL,
  target_id UUID NOT NULL,
  rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  is_visible BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, target_type, target_id)
);

-- Contact clicks tracking
CREATE TABLE contact_clicks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  target_type review_target_type NOT NULL,
  target_id UUID NOT NULL,
  contact_type contact_type NOT NULL,
  user_id UUID REFERENCES profiles(id),
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Ad campaigns table
CREATE TABLE ad_campaigns (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  advertiser_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  target_url TEXT NOT NULL,
  slot ad_slot NOT NULL,
  banner_desktop_url TEXT NOT NULL,
  banner_mobile_url TEXT,
  duration_days INT NOT NULL CHECK (duration_days IN (7, 15, 30)),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  status campaign_status DEFAULT 'pending',
  total_impressions INT DEFAULT 0,
  total_clicks INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  approved_at TIMESTAMPTZ,
  approved_by UUID REFERENCES profiles(id)
);

-- Ad bookings table
CREATE TABLE ad_bookings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  campaign_id UUID NOT NULL REFERENCES ad_campaigns(id) ON DELETE CASCADE,
  page page_key NOT NULL,
  slot ad_slot NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  status booking_status DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT no_overlap EXCLUDE USING gist (
    page WITH =,
    slot WITH =,
    daterange(start_date, end_date, '[]') WITH &&
  ) WHERE (status = 'confirmed')
);

-- Ad events table
CREATE TABLE ad_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  campaign_id UUID NOT NULL REFERENCES ad_campaigns(id) ON DELETE CASCADE,
  booking_id UUID REFERENCES ad_bookings(id) ON DELETE SET NULL,
  event_type TEXT NOT NULL CHECK (event_type IN ('impression', 'click')),
  page page_key,
  user_id UUID REFERENCES profiles(id),
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- AdSense units table
CREATE TABLE adsense_units (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  page page_key NOT NULL,
  slot ad_slot NOT NULL,
  client_id TEXT NOT NULL,
  unit_id TEXT NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(page, slot)
);

-- OTP requests table
CREATE TABLE otp_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  phone TEXT NOT NULL,
  otp_hash TEXT NOT NULL,
  attempts INT DEFAULT 0,
  expires_at TIMESTAMPTZ NOT NULL,
  verified_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Social posts table
CREATE TABLE social_posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  target_type TEXT NOT NULL CHECK (target_type IN ('listing', 'ad_campaign')),
  target_id UUID NOT NULL,
  platform social_platform NOT NULL,
  content_text TEXT,
  media_paths TEXT[],
  status social_post_status DEFAULT 'pending',
  scheduled_at TIMESTAMPTZ,
  published_at TIMESTAMPTZ,
  external_post_id TEXT,
  error_message TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for performance
CREATE INDEX idx_listings_status ON listings(status);
CREATE INDEX idx_listings_category ON listings(category_id);
CREATE INDEX idx_listings_city ON listings(city_id);
CREATE INDEX idx_listings_price ON listings(price);
CREATE INDEX idx_listings_created ON listings(created_at DESC);
CREATE INDEX idx_listings_user ON listings(user_id);
CREATE INDEX idx_listings_slug ON listings(slug);

CREATE INDEX idx_repair_shops_status ON repair_shops(status);
CREATE INDEX idx_repair_shops_city ON repair_shops(city_id);
CREATE INDEX idx_repair_shops_user ON repair_shops(user_id);
CREATE INDEX idx_repair_shops_slug ON repair_shops(slug);

CREATE INDEX idx_reviews_target ON reviews(target_type, target_id);
CREATE INDEX idx_reviews_user ON reviews(user_id);

CREATE INDEX idx_ad_campaigns_advertiser ON ad_campaigns(advertiser_id);
CREATE INDEX idx_ad_campaigns_status ON ad_campaigns(status);
CREATE INDEX idx_ad_campaigns_dates ON ad_campaigns(start_date, end_date);

CREATE INDEX idx_ad_bookings_campaign ON ad_bookings(campaign_id);
CREATE INDEX idx_ad_bookings_page_slot ON ad_bookings(page, slot);
CREATE INDEX idx_ad_bookings_dates ON ad_bookings(start_date, end_date);
CREATE INDEX idx_ad_bookings_status ON ad_bookings(status);

CREATE INDEX idx_ad_events_campaign ON ad_events(campaign_id);
CREATE INDEX idx_ad_events_created ON ad_events(created_at);

CREATE INDEX idx_contact_clicks_target ON contact_clicks(target_type, target_id);

-- Functions
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Triggers for updated_at
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_listings_updated_at BEFORE UPDATE ON listings FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_repair_shops_updated_at BEFORE UPDATE ON repair_shops FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_reviews_updated_at BEFORE UPDATE ON reviews FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_ad_campaigns_updated_at BEFORE UPDATE ON ad_campaigns FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_adsense_units_updated_at BEFORE UPDATE ON adsense_units FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_social_posts_updated_at BEFORE UPDATE ON social_posts FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Function to handle new user signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO profiles (id, email, full_name)
  VALUES (NEW.id, NEW.email, NEW.raw_user_meta_data->>'full_name');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger for new user signup
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- Function to update shop rating
CREATE OR REPLACE FUNCTION update_shop_rating()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
    IF NEW.target_type = 'repair_shop' THEN
      UPDATE repair_shops SET
        rating_avg = (SELECT COALESCE(AVG(rating), 0) FROM reviews WHERE target_type = 'repair_shop' AND target_id = NEW.target_id AND is_visible = TRUE),
        rating_count = (SELECT COUNT(*) FROM reviews WHERE target_type = 'repair_shop' AND target_id = NEW.target_id AND is_visible = TRUE)
      WHERE id = NEW.target_id;
    END IF;
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    IF OLD.target_type = 'repair_shop' THEN
      UPDATE repair_shops SET
        rating_avg = (SELECT COALESCE(AVG(rating), 0) FROM reviews WHERE target_type = 'repair_shop' AND target_id = OLD.target_id AND is_visible = TRUE),
        rating_count = (SELECT COUNT(*) FROM reviews WHERE target_type = 'repair_shop' AND target_id = OLD.target_id AND is_visible = TRUE)
      WHERE id = OLD.target_id;
    END IF;
    RETURN OLD;
  END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_shop_rating_trigger
  AFTER INSERT OR UPDATE OR DELETE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_shop_rating();

-- Function to increment campaign stats
CREATE OR REPLACE FUNCTION increment_campaign_stats()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.event_type = 'impression' THEN
    UPDATE ad_campaigns SET total_impressions = total_impressions + 1 WHERE id = NEW.campaign_id;
  ELSIF NEW.event_type = 'click' THEN
    UPDATE ad_campaigns SET total_clicks = total_clicks + 1 WHERE id = NEW.campaign_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER increment_campaign_stats_trigger
  AFTER INSERT ON ad_events
  FOR EACH ROW EXECUTE FUNCTION increment_campaign_stats();

-- Function to get active banner for page/slot
CREATE OR REPLACE FUNCTION get_active_banner(p_page page_key, p_slot ad_slot)
RETURNS TABLE (
  campaign_id UUID,
  booking_id UUID,
  target_url TEXT,
  banner_desktop_url TEXT,
  banner_mobile_url TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as campaign_id,
    b.id as booking_id,
    c.target_url,
    c.banner_desktop_url,
    c.banner_mobile_url
  FROM ad_bookings b
  JOIN ad_campaigns c ON c.id = b.campaign_id
  WHERE b.page = p_page
    AND b.slot = p_slot
    AND b.status = 'confirmed'
    AND c.status = 'active'
    AND CURRENT_DATE BETWEEN b.start_date AND b.end_date
  LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- Function to check booking availability
CREATE OR REPLACE FUNCTION check_booking_availability(
  p_page page_key,
  p_slot ad_slot,
  p_start_date DATE,
  p_end_date DATE
)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN NOT EXISTS (
    SELECT 1 FROM ad_bookings
    WHERE page = p_page
      AND slot = p_slot
      AND status = 'confirmed'
      AND daterange(start_date, end_date, '[]') && daterange(p_start_date, p_end_date, '[]')
  );
END;
$$ LANGUAGE plpgsql;
