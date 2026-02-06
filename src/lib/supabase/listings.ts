import { supabase } from './client';

export type ListingStatus = 'draft' | 'pending' | 'approved' | 'rejected' | 'hidden';

export interface Listing {
  id: string;
  user_id: string;
  category_id: string | null;
  city_id: string | null;
  title_fr: string;
  title_ar: string | null;
  slug: string;
  description_fr: string | null;
  description_ar: string | null;
  price: number | null;
  price_negotiable: boolean;
  condition: string | null;
  brand: string | null;
  model: string | null;
  status: ListingStatus;
  contact_phone: string | null;
  contact_whatsapp: string | null;
  contact_email: string | null;
  views_count: number;
  featured: boolean;
  featured_until: string | null;
  meta_title: string | null;
  meta_description: string | null;
  created_at: string;
  updated_at: string;
  approved_at: string | null;
  approved_by: string | null;
  category?: Category;
  city?: City;
  images?: ListingImage[];
}

export interface ListingImage {
  id: string;
  listing_id: string;
  image_url: string;
  alt_text: string | null;
  sort_order: number;
  is_primary: boolean;
  created_at: string;
}

export interface Category {
  id: string;
  name_fr: string;
  name_ar: string;
  slug: string;
  icon: string | null;
  parent_id: string | null;
  sort_order: number;
  is_active: boolean;
  created_at: string;
}

export interface City {
  id: string;
  name_fr: string;
  name_ar: string;
  slug: string;
  region_fr: string | null;
  region_ar: string | null;
  is_active: boolean;
  sort_order: number;
}

export interface ListingsFilter {
  categoryId?: string;
  cityId?: string;
  minPrice?: number;
  maxPrice?: number;
  condition?: string;
  search?: string;
  status?: ListingStatus;
  userId?: string;
  featured?: boolean;
}

export interface ListingsPagination {
  page: number;
  limit: number;
}

export interface ListingsSort {
  field: 'created_at' | 'price' | 'views_count';
  order: 'asc' | 'desc';
}

export async function getListings(
  filter: ListingsFilter = {},
  pagination: ListingsPagination = { page: 1, limit: 20 },
  sort: ListingsSort = { field: 'created_at', order: 'desc' }
) {
  let query = supabase
    .from('listings')
    .select(`
      *,
      category:categories(*),
      city:cities(*),
      images:listing_images(*)
    `, { count: 'exact' });

  if (filter.status) {
    query = query.eq('status', filter.status);
  } else {
    query = query.eq('status', 'approved');
  }

  if (filter.categoryId) {
    query = query.eq('category_id', filter.categoryId);
  }

  if (filter.cityId) {
    query = query.eq('city_id', filter.cityId);
  }

  if (filter.minPrice !== undefined) {
    query = query.gte('price', filter.minPrice);
  }

  if (filter.maxPrice !== undefined) {
    query = query.lte('price', filter.maxPrice);
  }

  if (filter.condition) {
    query = query.eq('condition', filter.condition);
  }

  if (filter.search) {
    query = query.or(`title_fr.ilike.%${filter.search}%,title_ar.ilike.%${filter.search}%,description_fr.ilike.%${filter.search}%`);
  }

  if (filter.userId) {
    query = query.eq('user_id', filter.userId);
  }

  if (filter.featured !== undefined) {
    query = query.eq('featured', filter.featured);
  }

  const from = (pagination.page - 1) * pagination.limit;
  const to = from + pagination.limit - 1;

  query = query
    .order(sort.field, { ascending: sort.order === 'asc' })
    .range(from, to);

  const { data, error, count } = await query;

  return {
    data: data as Listing[] | null,
    error,
    count,
    totalPages: count ? Math.ceil(count / pagination.limit) : 0,
  };
}

export async function getListingBySlug(slug: string) {
  const { data, error } = await supabase
    .from('listings')
    .select(`
      *,
      category:categories(*),
      city:cities(*),
      images:listing_images(*)
    `)
    .eq('slug', slug)
    .eq('status', 'approved')
    .single();

  return { data: data as Listing | null, error };
}

export async function getListingById(id: string) {
  const { data, error } = await supabase
    .from('listings')
    .select(`
      *,
      category:categories(*),
      city:cities(*),
      images:listing_images(*)
    `)
    .eq('id', id)
    .single();

  return { data: data as Listing | null, error };
}

export async function createListing(listing: Partial<Listing>) {
  const { data, error } = await supabase
    .from('listings')
    .insert(listing)
    .select()
    .single();

  return { data: data as Listing | null, error };
}

export async function updateListing(id: string, updates: Partial<Listing>) {
  const { data, error } = await supabase
    .from('listings')
    .update(updates)
    .eq('id', id)
    .select()
    .single();

  return { data: data as Listing | null, error };
}

export async function deleteListing(id: string) {
  const { error } = await supabase
    .from('listings')
    .delete()
    .eq('id', id);

  return { error };
}

export async function incrementListingViews(id: string) {
  const { error } = await supabase.rpc('increment_views', { listing_id: id });
  return { error };
}

export async function getCategories() {
  const { data, error } = await supabase
    .from('categories')
    .select('*')
    .eq('is_active', true)
    .order('sort_order');

  return { data: data as Category[] | null, error };
}

export async function getCities() {
  const { data, error } = await supabase
    .from('cities')
    .select('*')
    .eq('is_active', true)
    .order('sort_order');

  return { data: data as City[] | null, error };
}
