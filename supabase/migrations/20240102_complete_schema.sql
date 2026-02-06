-- MobileMorocco Complete Database Schema
-- This migration creates all tables, indexes, and RLS policies

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================================
-- ENUMS
-- ============================================================================

CREATE TYPE user_role AS ENUM ('admin', 'seller_store', 'repair_shop', 'advertiser', 'user');
CREATE TYPE listing_status AS ENUM ('draft', 'pending', 'approved', 'rejected', 'hidden');
CREATE TYPE listing_condition AS ENUM ('new', 'used', 'refurbished');
CREATE TYPE shop_status AS ENUM ('pending', 'approved', 'rejected', 'hidden');
CREATE TYPE campaign_status AS ENUM ('pending', 'active', 'paused', 'completed', 'rejected');
CREATE TYPE booking_status AS ENUM ('pending', 'confirmed', 'cancelled');
CREATE TYPE ad_slot AS ENUM ('top', 'bottom');
CREATE TYPE page_key AS ENUM ('home', 'categories', 'listings', 'listing_details', 'repair_shops', 'repair_shop_details');
CREATE TYPE contact_type AS ENUM ('whatsapp', 'phone', 'email');
CREATE TYPE event_type AS ENUM ('impression', 'click');
CREATE TYPE social_platform AS ENUM ('facebook', 'tiktok');
CREATE TYPE social_post_status AS ENUM ('pending', 'scheduled', 'published', 'failed', 'manual');
CREATE TYPE target_type AS ENUM ('listing', 'ad_campaign');

-- ============================================================================
-- PROFILES TABLE (extends auth.users)
-- ============================================================================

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

CREATE INDEX idx_profiles_role ON profiles(role);
CREATE INDEX idx_profiles_city ON profiles(city);

-- ============================================================================
-- OTP REQUESTS TABLE (for WhatsApp OTP auth)
-- ============================================================================

CREATE TABLE otp_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  phone TEXT NOT NULL,
  otp_hash TEXT NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_otp_phone ON otp_requests(phone);
CREATE INDEX idx_otp_expires ON otp_requests(expires_at);

-- ============================================================================
-- CATEGORIES TABLE
-- ============================================================================

CREATE TABLE categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name_fr TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  icon TEXT,
  description_fr TEXT,
  description_ar TEXT,
  parent_id UUID REFERENCES categories(id) ON DELETE SET NULL,
  sort_order INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_categories_slug ON categories(slug);
CREATE INDEX idx_categories_parent ON categories(parent_id);

-- ============================================================================
-- CITIES TABLE
-- ============================================================================

CREATE TABLE cities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name_fr TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  region TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_cities_slug ON cities(slug);

-- ============================================================================
-- LISTINGS TABLE
-- ============================================================================

CREATE TABLE listings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  slug TEXT NOT NULL,
  description TEXT,
  price DECIMAL(12,2),
  is_price_negotiable BOOLEAN DEFAULT FALSE,
  condition listing_condition DEFAULT 'used',
  category_id UUID REFERENCES categories(id) ON DELETE SET NULL,
  city_id UUID REFERENCES cities(id) ON DELETE SET NULL,
  brand TEXT,
  model TEXT,
  phone TEXT,
  whatsapp TEXT,
  email TEXT,
  status listing_status DEFAULT 'draft',
  views_count INTEGER DEFAULT 0,
  contact_clicks_whatsapp INTEGER DEFAULT 0,
  contact_clicks_phone INTEGER DEFAULT 0,
  contact_clicks_email INTEGER DEFAULT 0,
  rejection_reason TEXT,
  published_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_listings_user ON listings(user_id);
CREATE INDEX idx_listings_status ON listings(status);
CREATE INDEX idx_listings_category ON listings(category_id);
CREATE INDEX idx_listings_city ON listings(city_id);
CREATE INDEX idx_listings_price ON listings(price);
CREATE INDEX idx_listings_created ON listings(created_at DESC);
CREATE INDEX idx_listings_slug ON listings(slug);
CREATE INDEX idx_listings_status_created ON listings(status, created_at DESC);
CREATE INDEX idx_listings_search ON listings(status, category_id, city_id, price);

-- ============================================================================
-- LISTING IMAGES TABLE
-- ============================================================================

CREATE TABLE listing_images (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  listing_id UUID NOT NULL REFERENCES listings(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  alt_text TEXT,
  sort_order INTEGER DEFAULT 0,
  is_primary BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_listing_images_listing ON listing_images(listing_id);

-- ============================================================================
-- REPAIR SHOPS TABLE
-- ============================================================================

CREATE TABLE repair_shops (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  slug TEXT NOT NULL,
  description TEXT,
  city_id UUID REFERENCES cities(id) ON DELETE SET NULL,
  address TEXT,
  latitude DECIMAL(10,8),
  longitude DECIMAL(11,8),
  phone TEXT,
  whatsapp TEXT,
  email TEXT,
  website TEXT,
  specialties TEXT[],
  working_hours JSONB,
  logo_url TEXT,
  cover_url TEXT,
  status shop_status DEFAULT 'pending',
  is_verified BOOLEAN DEFAULT FALSE,
  views_count INTEGER DEFAULT 0,
  average_rating DECIMAL(2,1) DEFAULT 0,
  reviews_count INTEGER DEFAULT 0,
  rejection_reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_shops_user ON repair_shops(user_id);
CREATE INDEX idx_shops_status ON repair_shops(status);
CREATE INDEX idx_shops_city ON repair_shops(city_id);
CREATE INDEX idx_shops_slug ON repair_shops(slug);
CREATE INDEX idx_shops_rating ON repair_shops(average_rating DESC);

-- ============================================================================
-- SHOP IMAGES TABLE
-- ============================================================================

CREATE TABLE shop_images (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  shop_id UUID NOT NULL REFERENCES repair_shops(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  alt_text TEXT,
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_shop_images_shop ON shop_images(shop_id);

-- ============================================================================
-- REVIEWS TABLE
-- ============================================================================

CREATE TABLE reviews (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  listing_id UUID REFERENCES listings(id) ON DELETE CASCADE,
  shop_id UUID REFERENCES repair_shops(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  is_hidden BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT review_target CHECK (
    (listing_id IS NOT NULL AND shop_id IS NULL) OR
    (listing_id IS NULL AND shop_id IS NOT NULL)
  )
);

CREATE UNIQUE INDEX idx_reviews_user_listing ON reviews(user_id, listing_id) WHERE listing_id IS NOT NULL;
CREATE UNIQUE INDEX idx_reviews_user_shop ON reviews(user_id, shop_id) WHERE shop_id IS NOT NULL;
CREATE INDEX idx_reviews_listing ON reviews(listing_id);
CREATE INDEX idx_reviews_shop ON reviews(shop_id);

-- ============================================================================
-- AD CAMPAIGNS TABLE
-- ============================================================================

CREATE TABLE ad_campaigns (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  target_url TEXT NOT NULL,
  slot ad_slot NOT NULL,
  banner_url TEXT NOT NULL,
  banner_url_mobile TEXT,
  duration_days INTEGER NOT NULL CHECK (duration_days IN (7, 15, 30)),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  status campaign_status DEFAULT 'pending',
  rejection_reason TEXT,
  total_impressions INTEGER DEFAULT 0,
  total_clicks INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_campaigns_user ON ad_campaigns(user_id);
CREATE INDEX idx_campaigns_status ON ad_campaigns(status);
CREATE INDEX idx_campaigns_dates ON ad_campaigns(start_date, end_date);
CREATE INDEX idx_campaigns_slot ON ad_campaigns(slot);

-- ============================================================================
-- AD BOOKINGS TABLE
-- ============================================================================

CREATE TABLE ad_bookings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  campaign_id UUID NOT NULL REFERENCES ad_campaigns(id) ON DELETE CASCADE,
  page page_key NOT NULL,
  slot ad_slot NOT NULL,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  status booking_status DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_bookings_campaign ON ad_bookings(campaign_id);
CREATE INDEX idx_bookings_page_slot ON ad_bookings(page, slot);
CREATE INDEX idx_bookings_dates ON ad_bookings(start_date, end_date);
CREATE INDEX idx_bookings_status ON ad_bookings(status);
CREATE INDEX idx_bookings_active ON ad_bookings(page, slot, status, start_date, end_date);

-- Function to check booking availability
CREATE OR REPLACE FUNCTION check_booking_availability(
  p_page page_key,
  p_slot ad_slot,
  p_start_date DATE,
  p_end_date DATE,
  p_exclude_campaign_id UUID DEFAULT NULL
)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN NOT EXISTS (
    SELECT 1 FROM ad_bookings
    WHERE page = p_page
      AND slot = p_slot
      AND status = 'confirmed'
      AND (p_exclude_campaign_id IS NULL OR campaign_id != p_exclude_campaign_id)
      AND (
        (start_date <= p_end_date AND end_date >= p_start_date)
      )
  );
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- AD EVENTS TABLE
-- ============================================================================

CREATE TABLE ad_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  campaign_id UUID NOT NULL REFERENCES ad_campaigns(id) ON DELETE CASCADE,
  booking_id UUID REFERENCES ad_bookings(id) ON DELETE SET NULL,
  event_type event_type NOT NULL,
  page page_key NOT NULL,
  user_agent TEXT,
  ip_hash TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_events_campaign ON ad_events(campaign_id);
CREATE INDEX idx_events_type ON ad_events(event_type);
CREATE INDEX idx_events_created ON ad_events(created_at);

-- ============================================================================
-- ADSENSE UNITS TABLE
-- ============================================================================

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

CREATE INDEX idx_adsense_page_slot ON adsense_units(page, slot);

-- ============================================================================
-- CONTACT EVENTS TABLE (track listing/shop contact clicks)
-- ============================================================================

CREATE TABLE contact_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  listing_id UUID REFERENCES listings(id) ON DELETE SET NULL,
  shop_id UUID REFERENCES repair_shops(id) ON DELETE SET NULL,
  contact_type contact_type NOT NULL,
  ip_hash TEXT,
  user_agent TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  CONSTRAINT contact_target CHECK (
    (listing_id IS NOT NULL AND shop_id IS NULL) OR
    (listing_id IS NULL AND shop_id IS NOT NULL)
  )
);

CREATE INDEX idx_contact_listing ON contact_events(listing_id);
CREATE INDEX idx_contact_shop ON contact_events(shop_id);
CREATE INDEX idx_contact_created ON contact_events(created_at);

-- ============================================================================
-- SOCIAL POSTS TABLE
-- ============================================================================

CREATE TABLE social_posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  target_type target_type NOT NULL,
  target_id UUID NOT NULL,
  platform social_platform NOT NULL,
  content_text TEXT,
  media_paths TEXT[],
  status social_post_status DEFAULT 'pending',
  scheduled_at TIMESTAMPTZ,
  published_at TIMESTAMPTZ,
  external_post_id TEXT,
  error_message TEXT,
  retry_count INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_social_target ON social_posts(target_type, target_id);
CREATE INDEX idx_social_platform ON social_posts(platform);
CREATE INDEX idx_social_status ON social_posts(status);
CREATE INDEX idx_social_scheduled ON social_posts(scheduled_at) WHERE status = 'scheduled';

-- ============================================================================
-- FUNCTIONS & TRIGGERS
-- ============================================================================

-- Update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_listings_updated_at
  BEFORE UPDATE ON listings
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_shops_updated_at
  BEFORE UPDATE ON repair_shops
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_campaigns_updated_at
  BEFORE UPDATE ON ad_campaigns
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_adsense_updated_at
  BEFORE UPDATE ON adsense_units
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_reviews_updated_at
  BEFORE UPDATE ON reviews
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_social_updated_at
  BEFORE UPDATE ON social_posts
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Function to update shop average rating
CREATE OR REPLACE FUNCTION update_shop_rating()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE repair_shops
  SET 
    average_rating = (
      SELECT COALESCE(AVG(rating), 0)
      FROM reviews
      WHERE shop_id = COALESCE(NEW.shop_id, OLD.shop_id)
        AND is_hidden = FALSE
    ),
    reviews_count = (
      SELECT COUNT(*)
      FROM reviews
      WHERE shop_id = COALESCE(NEW.shop_id, OLD.shop_id)
        AND is_hidden = FALSE
    )
  WHERE id = COALESCE(NEW.shop_id, OLD.shop_id);
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_shop_rating
  AFTER INSERT OR UPDATE OR DELETE ON reviews
  FOR EACH ROW
  WHEN (NEW.shop_id IS NOT NULL OR OLD.shop_id IS NOT NULL)
  EXECUTE FUNCTION update_shop_rating();

-- Function to handle profile creation on signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO profiles (id, email, full_name, role)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
    COALESCE((NEW.raw_user_meta_data->>'role')::user_role, 'user')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- ============================================================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================================================

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE listing_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE repair_shops ENABLE ROW LEVEL SECURITY;
ALTER TABLE shop_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE ad_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE ad_bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE ad_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE adsense_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE contact_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE social_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE cities ENABLE ROW LEVEL SECURITY;
ALTER TABLE otp_requests ENABLE ROW LEVEL SECURITY;

-- PROFILES POLICIES
CREATE POLICY "Public profiles are viewable by everyone"
  ON profiles FOR SELECT USING (true);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admin can manage all profiles"
  ON profiles FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- LISTINGS POLICIES
CREATE POLICY "Approved listings are viewable by everyone"
  ON listings FOR SELECT USING (status = 'approved');

CREATE POLICY "Users can view own listings"
  ON listings FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own listings"
  ON listings FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own listings"
  ON listings FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own listings"
  ON listings FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Admin can manage all listings"
  ON listings FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- LISTING IMAGES POLICIES
CREATE POLICY "Listing images viewable with listing"
  ON listing_images FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM listings 
      WHERE id = listing_images.listing_id 
        AND (status = 'approved' OR user_id = auth.uid())
    )
  );

CREATE POLICY "Users can manage own listing images"
  ON listing_images FOR ALL USING (
    EXISTS (SELECT 1 FROM listings WHERE id = listing_images.listing_id AND user_id = auth.uid())
  );

CREATE POLICY "Admin can manage all listing images"
  ON listing_images FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- REPAIR SHOPS POLICIES
CREATE POLICY "Approved shops are viewable by everyone"
  ON repair_shops FOR SELECT USING (status = 'approved');

CREATE POLICY "Users can view own shop"
  ON repair_shops FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own shop"
  ON repair_shops FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own shop"
  ON repair_shops FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Admin can manage all shops"
  ON repair_shops FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- SHOP IMAGES POLICIES
CREATE POLICY "Shop images viewable with shop"
  ON shop_images FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM repair_shops 
      WHERE id = shop_images.shop_id 
        AND (status = 'approved' OR user_id = auth.uid())
    )
  );

CREATE POLICY "Users can manage own shop images"
  ON shop_images FOR ALL USING (
    EXISTS (SELECT 1 FROM repair_shops WHERE id = shop_images.shop_id AND user_id = auth.uid())
  );

CREATE POLICY "Admin can manage all shop images"
  ON shop_images FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- REVIEWS POLICIES
CREATE POLICY "Visible reviews are viewable by everyone"
  ON reviews FOR SELECT USING (is_hidden = FALSE);

CREATE POLICY "Users can insert reviews"
  ON reviews FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own reviews"
  ON reviews FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own reviews"
  ON reviews FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Admin can manage all reviews"
  ON reviews FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- AD CAMPAIGNS POLICIES
CREATE POLICY "Active campaigns viewable for banner display"
  ON ad_campaigns FOR SELECT USING (status = 'active');

CREATE POLICY "Advertisers can view own campaigns"
  ON ad_campaigns FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Advertisers can create campaigns"
  ON ad_campaigns FOR INSERT WITH CHECK (
    auth.uid() = user_id AND
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'advertiser')
  );

CREATE POLICY "Advertisers can update own pending campaigns"
  ON ad_campaigns FOR UPDATE USING (
    auth.uid() = user_id AND status = 'pending'
  );

CREATE POLICY "Admin can manage all campaigns"
  ON ad_campaigns FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- AD BOOKINGS POLICIES
CREATE POLICY "Confirmed bookings viewable for banner display"
  ON ad_bookings FOR SELECT USING (status = 'confirmed');

CREATE POLICY "Advertisers can view own bookings"
  ON ad_bookings FOR SELECT USING (
    EXISTS (SELECT 1 FROM ad_campaigns WHERE id = ad_bookings.campaign_id AND user_id = auth.uid())
  );

CREATE POLICY "System can create bookings with campaign"
  ON ad_bookings FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM ad_campaigns WHERE id = ad_bookings.campaign_id AND user_id = auth.uid())
  );

CREATE POLICY "Admin can manage all bookings"
  ON ad_bookings FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- AD EVENTS POLICIES
CREATE POLICY "Anyone can insert ad events"
  ON ad_events FOR INSERT WITH CHECK (true);

CREATE POLICY "Campaign owners can view own events"
  ON ad_events FOR SELECT USING (
    EXISTS (SELECT 1 FROM ad_campaigns WHERE id = ad_events.campaign_id AND user_id = auth.uid())
  );

CREATE POLICY "Admin can view all events"
  ON ad_events FOR SELECT USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- ADSENSE UNITS POLICIES
CREATE POLICY "Active adsense units viewable for fallback"
  ON adsense_units FOR SELECT USING (is_active = TRUE);

CREATE POLICY "Admin can manage adsense units"
  ON adsense_units FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- CONTACT EVENTS POLICIES
CREATE POLICY "Anyone can insert contact events"
  ON contact_events FOR INSERT WITH CHECK (true);

CREATE POLICY "Listing/shop owners can view own contact events"
  ON contact_events FOR SELECT USING (
    EXISTS (SELECT 1 FROM listings WHERE id = contact_events.listing_id AND user_id = auth.uid())
    OR
    EXISTS (SELECT 1 FROM repair_shops WHERE id = contact_events.shop_id AND user_id = auth.uid())
  );

CREATE POLICY "Admin can view all contact events"
  ON contact_events FOR SELECT USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- SOCIAL POSTS POLICIES
CREATE POLICY "Admin can manage social posts"
  ON social_posts FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- CATEGORIES POLICIES
CREATE POLICY "Categories viewable by everyone"
  ON categories FOR SELECT USING (is_active = TRUE);

CREATE POLICY "Admin can manage categories"
  ON categories FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- CITIES POLICIES
CREATE POLICY "Cities viewable by everyone"
  ON cities FOR SELECT USING (is_active = TRUE);

CREATE POLICY "Admin can manage cities"
  ON cities FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- OTP REQUESTS POLICIES
CREATE POLICY "OTP requests insertable by anyone"
  ON otp_requests FOR INSERT WITH CHECK (true);

CREATE POLICY "OTP requests viewable by phone owner"
  ON otp_requests FOR SELECT USING (true);

CREATE POLICY "Admin can manage OTP requests"
  ON otp_requests FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- ============================================================================
-- SEED DATA: Categories
-- ============================================================================

INSERT INTO categories (name_fr, name_ar, slug, icon, description_fr, description_ar, sort_order) VALUES
('Smartphones', 'الهواتف الذكية', 'smartphones', 'smartphone', 'Téléphones neufs et d''occasion', 'هواتف جديدة ومستعملة', 1),
('Accessoires', 'الإكسسوارات', 'accessories', 'headphones', 'Coques, chargeurs, écouteurs...', 'أغطية، شواحن، سماعات...', 2),
('Pièces Détachées', 'قطع الغيار', 'spare-parts', 'wrench', 'Écrans, batteries, composants', 'شاشات، بطاريات، قطع', 3),
('Services Réparation', 'خدمات الإصلاح', 'repair-services', 'tool', 'Réparation et maintenance', 'الإصلاح والصيانة', 4);

-- ============================================================================
-- SEED DATA: Cities
-- ============================================================================

INSERT INTO cities (name_fr, name_ar, slug, region) VALUES
('Casablanca', 'الدار البيضاء', 'casablanca', 'Casablanca-Settat'),
('Rabat', 'الرباط', 'rabat', 'Rabat-Salé-Kénitra'),
('Marrakech', 'مراكش', 'marrakech', 'Marrakech-Safi'),
('Fès', 'فاس', 'fes', 'Fès-Meknès'),
('Tanger', 'طنجة', 'tanger', 'Tanger-Tétouan-Al Hoceïma'),
('Agadir', 'أكادير', 'agadir', 'Souss-Massa'),
('Meknès', 'مكناس', 'meknes', 'Fès-Meknès'),
('Oujda', 'وجدة', 'oujda', 'Oriental'),
('Kénitra', 'القنيطرة', 'kenitra', 'Rabat-Salé-Kénitra'),
('Tétouan', 'تطوان', 'tetouan', 'Tanger-Tétouan-Al Hoceïma'),
('Salé', 'سلا', 'sale', 'Rabat-Salé-Kénitra'),
('Nador', 'الناظور', 'nador', 'Oriental'),
('Mohammedia', 'المحمدية', 'mohammedia', 'Casablanca-Settat'),
('El Jadida', 'الجديدة', 'el-jadida', 'Casablanca-Settat'),
('Béni Mellal', 'بني ملال', 'beni-mellal', 'Béni Mellal-Khénifra'),
('Safi', 'آسفي', 'safi', 'Marrakech-Safi'),
('Khouribga', 'خريبكة', 'khouribga', 'Béni Mellal-Khénifra'),
('Laâyoune', 'العيون', 'laayoune', 'Laâyoune-Sakia El Hamra'),
('Taza', 'تازة', 'taza', 'Fès-Meknès'),
('Settat', 'سطات', 'settat', 'Casablanca-Settat');

-- ============================================================================
-- STORAGE BUCKETS (run via Supabase dashboard or API)
-- ============================================================================

-- Note: Storage buckets should be created via Supabase dashboard:
-- 1. listing-images (public)
-- 2. shop-images (public)
-- 3. ad-creatives (public)
-- 4. avatars (public)
