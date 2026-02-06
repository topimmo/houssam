import { useState } from "react";
import { Routes, Route, useNavigate, useLocation } from "react-router-dom";
import { Suspense } from "react";
import VendorDashboard from "@/components/dashboard/VendorDashboard";
import { HomePage } from "@/components/pages/HomePage";
import { ProductPage } from "@/components/pages/ProductPage";
import { VendorProfilePage } from "@/components/pages/VendorProfilePage";
import { CategoryPage } from "@/components/pages/CategoryPage";
import { SearchResultsPage } from "@/components/pages/SearchResultsPage";
import { RegisterPage } from "@/components/pages/RegisterPage";
import { SiteMapPage } from "@/components/pages/SiteMapPage";
import { StoresPage } from "@/components/pages/StoresPage";
import { ServicesPage } from "@/components/pages/ServicesPage";
import { AdsProvider } from "@/lib/ads-context";
import { PublicLayout } from "@/components/layout";
import {
  Menu,
  X,
  Home,
  Smartphone,
  Wrench,
  Monitor,
  Cpu,
  HardDrive,
  Settings,
  MonitorSmartphone,
  Store,
  Scale,
  PlusCircle,
  LogOut,
  ChevronLeft,
  LayoutGrid
} from "lucide-react";

// Arabic menu items - EXACTLY as specified, no extras
const ARABIC_MENU_ITEMS = [
  { path: "/", label: "الرئيسية", icon: Home },
  { path: "/phones", label: "الهواتف", icon: Smartphone },
  { path: "/phone-parts", label: "قطع الغيار للهواتف", icon: Wrench },
  { path: "/computers", label: "الحواسيب", icon: Monitor },
  { path: "/computer-parts", label: "قطع الحاسوب", icon: Cpu },
  { path: "/equipment", label: "المعدات", icon: HardDrive },
  { path: "/repair/phones", label: "إصلاح الهواتف", icon: Settings },
  { path: "/repair/computers", label: "إصلاح الحواسيب", icon: MonitorSmartphone },
  { path: "/stores", label: "المتاجر", icon: Store, highlight: true },
  { path: "/compare", label: "مقارنة", icon: Scale },
];

// Developer Preview Panel Component - Arabic RTL Mobile Drawer
function DevPreviewPanel() {
  const [isOpen, setIsOpen] = useState(false);
  const navigate = useNavigate();
  const location = useLocation();

  // Only show in development mode
  if (!import.meta.env.DEV) {
    return null;
  }

  const handleNavigate = (path: string) => {
    navigate(path);
    setIsOpen(false);
  };

  return (
    <>
      {/* Floating Menu Button */}
      <button
        onClick={() => setIsOpen(!isOpen)}
        className="fixed bottom-6 left-6 z-[9999] flex h-14 w-14 items-center justify-center rounded-full bg-gradient-to-br from-[#E67E22] to-[#D35400] text-white shadow-lg shadow-orange-500/30 transition-all duration-300 hover:scale-110 hover:shadow-xl hover:shadow-orange-500/40"
        title="القائمة"
      >
        {isOpen ? (
          <X className="h-6 w-6" />
        ) : (
          <Menu className="h-6 w-6" />
        )}
      </button>

      {/* Panel Overlay */}
      {isOpen && (
        <div
          className="fixed inset-0 z-[9998] bg-black/70 backdrop-blur-sm"
          onClick={() => setIsOpen(false)}
        />
      )}

      {/* Mobile Drawer - RTL Arabic */}
      <div
        className={`fixed inset-y-0 right-0 z-[9999] w-[300px] transform transition-transform duration-300 ease-out ${
          isOpen ? "translate-x-0" : "translate-x-full"
        }`}
        dir="rtl"
      >
        <div className="flex h-full flex-col bg-[#0F1419] shadow-2xl">
          {/* Header */}
          <div className="flex items-center justify-between border-b border-white/10 px-5 py-4">
            <h2 className="font-['Tajawal'] text-lg font-bold text-white">
              القائمة
            </h2>
            <button
              onClick={() => setIsOpen(false)}
              className="flex h-9 w-9 items-center justify-center rounded-full bg-white/10 text-white transition-colors hover:bg-white/20"
            >
              <X className="h-5 w-5" />
            </button>
          </div>

          {/* Menu Items */}
          <div className="flex-1 overflow-y-auto py-2">
            {ARABIC_MENU_ITEMS.map((item) => {
              const isActive = location.pathname === item.path;
              const Icon = item.icon;
              
              return (
                <button
                  key={item.path}
                  onClick={() => handleNavigate(item.path)}
                  className={`flex w-full items-center gap-4 px-5 py-3.5 transition-all duration-200 ${
                    item.highlight
                      ? "bg-[#E67E22]/15 text-[#E67E22]"
                      : isActive
                      ? "bg-white/10 text-white"
                      : "text-[#A0AEC0] hover:bg-white/5 hover:text-white"
                  }`}
                >
                  <Icon className={`h-5 w-5 ${item.highlight ? "text-[#E67E22]" : ""}`} />
                  <span className="flex-1 text-right font-['Tajawal'] text-[15px] font-medium">
                    {item.label}
                  </span>
                  <ChevronLeft className="h-4 w-4 opacity-50" />
                </button>
              );
            })}
          </div>

          {/* Bottom Actions */}
          <div className="border-t border-white/10 p-4 space-y-3">
            {/* Post Ad - Large Orange CTA Button */}
            <button
              onClick={() => handleNavigate("/post-ad")}
              className="flex w-full items-center justify-center gap-3 rounded-xl bg-gradient-to-l from-[#E67E22] to-[#D35400] px-6 py-4 font-['Tajawal'] text-base font-bold text-white shadow-lg shadow-orange-500/25 transition-all duration-200 hover:shadow-xl hover:shadow-orange-500/35 active:scale-[0.98]"
            >
              <PlusCircle className="h-5 w-5" />
              <span>نشر إعلان</span>
            </button>

            {/* Logout - Red with exit icon */}
            <button
              onClick={() => handleNavigate("/logout")}
              className="flex w-full items-center justify-center gap-3 rounded-xl border border-red-500/30 bg-red-500/10 px-6 py-3 font-['Tajawal'] text-sm font-medium text-red-400 transition-all duration-200 hover:bg-red-500/20 hover:text-red-300"
            >
              <LogOut className="h-4 w-4" />
              <span>تسجيل الخروج</span>
            </button>
          </div>

          {/* Dev Mode Footer */}
          <div className="border-t border-white/5 bg-white/5 px-4 py-2">
            <p className="text-center font-['JetBrains_Mono'] text-[10px] text-[#64748B]">
              DEV MODE • {location.pathname}
            </p>
          </div>
        </div>
      </div>
    </>
  );
}

// Placeholder for missing routes
function PlaceholderPage({ title }: { title: string }) {
  return (
    <PublicLayout>
      <div className="flex min-h-[60vh] items-center justify-center">
        <div className="text-center">
          <h1 className="font-grotesk text-3xl font-bold text-white">
            {title}
          </h1>
          <p className="mt-2 font-outfit text-[#A0AEC0]">
            Cette page sera bientôt disponible
          </p>
        </div>
      </div>
    </PublicLayout>
  );
}

export default function UiFrame() {
  return (
    <AdsProvider>
      <Suspense fallback={<div className="flex min-h-screen items-center justify-center bg-background"><p className="text-[#A0AEC0]">Chargement...</p></div>}>
        <div className="dark">
          <Routes>
            {/* Site Map */}
            <Route path="/sitemap" element={<SiteMapPage />} />

            {/* Admin Dashboard - Ads Manager for controlling ads */}
            <Route path="/dashboard" element={<VendorDashboard />} />

            {/* Public Marketplace Pages */}
            <Route path="/" element={<HomePage />} />
            <Route path="/home" element={<HomePage />} />

            {/* Category Pages */}
            <Route path="/category" element={<CategoryPage />} />
            <Route path="/category/:slug" element={<CategoryPage />} />
            <Route path="/phones" element={<CategoryPage />} />
            <Route path="/phone-parts" element={<CategoryPage />} />
            <Route path="/computers" element={<CategoryPage />} />
            <Route path="/computer-parts" element={<CategoryPage />} />
            <Route path="/equipment" element={<CategoryPage />} />

            {/* Product/Listing */}
            <Route path="/listing/:id" element={<ProductPage />} />
            <Route path="/product" element={<ProductPage />} />

            {/* Search */}
            <Route path="/search" element={<SearchResultsPage />} />

            {/* Stores */}
            <Route path="/stores" element={<StoresPage />} />

            {/* Services / Repair */}
            <Route path="/repair/phones" element={<ServicesPage />} />
            <Route path="/repair/computers" element={<ServicesPage />} />

            {/* Vendor / Seller */}
            <Route path="/seller/:id" element={<VendorProfilePage />} />
            <Route path="/vendor/:id" element={<VendorProfilePage />} />

            {/* Authentication */}
            <Route path="/register" element={<RegisterPage />} />

            {/* Placeholder routes */}
            <Route path="/compare" element={<PlaceholderPage title="Comparer les Produits" />} />
            <Route path="/post-ad" element={<PlaceholderPage title="Publier une Annonce" />} />
            <Route path="/logout" element={<PlaceholderPage title="Déconnexion..." />} />
          </Routes>

          {/* Developer Preview Panel */}
          <DevPreviewPanel />
        </div>
      </Suspense>
    </AdsProvider>
  );
}
