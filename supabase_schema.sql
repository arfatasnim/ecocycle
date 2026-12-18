-- =============================================================================
-- EcoCycle — Supabase PostgreSQL Schema & Row Level Security (RLS) Setup
-- =============================================================================
-- Execute this entire script in your Supabase Dashboard:
-- Project -> SQL Editor -> New Query -> Paste -> Run
-- =============================================================================

-- 1. PROFILES TABLE (User Profile & Sustainability Impact Metrics)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  name TEXT NOT NULL DEFAULT 'Eco Member',
  email TEXT NOT NULL,
  bio TEXT DEFAULT 'Passionate about zero-waste living and circular reuse. 🌱',
  eco_points INT DEFAULT 100,
  carbon_saved_kg NUMERIC DEFAULT 5.0,
  listed_items_count INT DEFAULT 0,
  reused_items_count INT DEFAULT 0,
  donation_count INT DEFAULT 0,
  avatar_url TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- 2. PRODUCTS TABLE (Recycling & Circular Economy Items)
CREATE TABLE IF NOT EXISTS public.products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  price NUMERIC DEFAULT 0.0,
  listing_type TEXT NOT NULL DEFAULT 'sell', -- 'sell' or 'donate'
  category TEXT NOT NULL DEFAULT 'General',
  condition TEXT NOT NULL DEFAULT 'good',    -- 'likeNew', 'good', 'fair'
  status TEXT NOT NULL DEFAULT 'available',  -- 'available', 'requested', 'sold', 'donated'
  image_url TEXT DEFAULT '',
  seller_name TEXT NOT NULL DEFAULT 'Community Member',
  seller_email TEXT NOT NULL DEFAULT '',
  seller_avatar TEXT DEFAULT '',
  seller_rating NUMERIC DEFAULT 4.9,
  location TEXT DEFAULT 'EcoHub Center',
  saved_count INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 3. FAVORITES TABLE (Saved / Wishlist Items)
CREATE TABLE IF NOT EXISTS public.favorites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  product_id UUID REFERENCES public.products(id) ON DELETE CASCADE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, product_id)
);

-- 4. EXCHANGE REQUESTS TABLE (Circular Economy Barter & Item Requests)
CREATE TABLE IF NOT EXISTS public.exchange_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  product_id UUID REFERENCES public.products(id) ON DELETE CASCADE NOT NULL,
  product_title TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'Pending',    -- 'Pending', 'Accepted', 'Completed'
  note TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT now()
);

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================================================

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exchange_requests ENABLE ROW LEVEL SECURITY;

-- -----------------------------------------------------------------------------
-- Policies for 'profiles' table
-- -----------------------------------------------------------------------------
-- Anyone can view community profiles and sustainability impact scores
CREATE POLICY "Public profiles are viewable by everyone"
  ON public.profiles FOR SELECT
  USING (true);

-- Authenticated users can insert their own profile record upon sign up
CREATE POLICY "Users can insert their own profile"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

-- Users can only modify their own profile data (bio, points, settings)
CREATE POLICY "Users can update their own profile"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- -----------------------------------------------------------------------------
-- Policies for 'products' table
-- -----------------------------------------------------------------------------
-- All users (and visitors) can browse and search the recycling marketplace
CREATE POLICY "Products are viewable by everyone"
  ON public.products FOR SELECT
  USING (true);

-- Authenticated users can list new items under their own auth.uid()
CREATE POLICY "Authenticated users can create products"
  ON public.products FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Only the owner of an item can update its details or change its status
CREATE POLICY "Users can update their own products"
  ON public.products FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Only the owner of an item can delete it from the marketplace
CREATE POLICY "Users can delete their own products"
  ON public.products FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- Policies for 'favorites' (Wishlist) table
-- -----------------------------------------------------------------------------
-- Users can only see their own private wishlist
CREATE POLICY "Users can view their own favorites"
  ON public.favorites FOR SELECT
  USING (auth.uid() = user_id);

-- Users can only add items to their own wishlist
CREATE POLICY "Users can add favorites"
  ON public.favorites FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Users can only remove items from their own wishlist
CREATE POLICY "Users can remove their own favorites"
  ON public.favorites FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- Policies for 'exchange_requests' table
-- -----------------------------------------------------------------------------
-- Requesters and owners of the requested product can view the exchange request
CREATE POLICY "Users can view their incoming or outgoing exchange requests"
  ON public.exchange_requests FOR SELECT
  USING (
    auth.uid() = requester_id OR
    auth.uid() IN (SELECT user_id FROM public.products WHERE id = exchange_requests.product_id)
  );

-- Authenticated users can initiate a circular exchange request
CREATE POLICY "Authenticated users can create exchange requests"
  ON public.exchange_requests FOR INSERT
  WITH CHECK (auth.uid() = requester_id);

-- Requesters and product owners can update the status (e.g. Accept, Complete)
CREATE POLICY "Involved users can update exchange requests"
  ON public.exchange_requests FOR UPDATE
  USING (
    auth.uid() = requester_id OR
    auth.uid() IN (SELECT user_id FROM public.products WHERE id = exchange_requests.product_id)
  );

-- Requesters can cancel their own pending exchange request
CREATE POLICY "Requesters can delete their own requests"
  ON public.exchange_requests FOR DELETE
  USING (auth.uid() = requester_id);

-- =============================================================================
-- AUTOMATIC PROFILE TRIGGER (Convenience Automation)
-- Creates a profile row in public.profiles whenever a new user signs up in auth.users
-- =============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, name)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'Eco Member')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop trigger if it already exists, then recreate
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

